## Things in the town everybody shares: buildings, cars and the gas pumps.
## The host keeps the books. It looks a few times a second at what changed and tells the others; they
## ask when they want to build, open or load something. A car belongs to whoever drives it.
class_name NetTown
extends Node

const POLL := 12                      ## physics ticks between two looks around
const CAR_EVERY := 3
const SONGS_EVERY := 25               ## looks around between two words on what the jukeboxes play

var _tick := 0
var _next := 1
var _known := {}                      # net id -> Structure
var _sent := {}                       # net id -> last state told
var _broken := {}                     # net id -> it was destroyed, not taken down
var _away := {}                       # guest: net ids taken down here already
var _cars_sent := {}                  # car index -> last state told
var _gas_sent := -1.0
var _songs_in := 0


## A new game scene: nothing from the last one counts any more.
func clear() -> void:
	for d: Dictionary in [_known, _sent, _broken, _away, _cars_sent]:
		d.clear()
	_gas_sent = -1.0


func _physics_process(_delta: float) -> void:
	if not Net.active or multiplayer.get_peers().is_empty():
		return
	_tick += 1
	if _tick % CAR_EVERY == 0:
		_report_cars()
	if not Net.guest and _tick % POLL == 0:
		_look_around()


func _look_around() -> void:
	_songs_in -= 1
	if _songs_in <= 0:
		_tell_songs()
	var news := []
	var there := {}
	for s: Structure in get_tree().get_nodes_in_group("structure"):
		_register(s)
		there[s.net_id] = true
		var now := s.net_state()
		if _sent.get(s.net_id) != now:
			_sent[s.net_id] = now
			news.append([s.net_id, now])
	var gone := {}
	for id: int in _sent.keys():
		if not there.has(id):
			gone[id] = _broken.has(id)
			_sent.erase(id)
			_known.erase(id)
	if not news.is_empty() or not gone.is_empty():
		_structures.rpc(news, gone)
	var pool := MotorPool.of(get_tree())
	if pool == null:
		return
	var cars := []
	for i in pool.cars.size():
		var now := pool.cars[i].net_state()
		if _cars_sent.get(i) != now:
			_cars_sent[i] = now
			cars.append([i, now])
	if not cars.is_empty() or pool.left != _gas_sent:
		_gas_sent = pool.left
		_cars.rpc(cars, pool.left)


func _register(s: Structure) -> void:
	if s.net_id == 0:
		s.net_id = _next
		_next += 1
	_known[s.net_id] = s


## What everybody calls this building.
func number_of(s: Structure) -> int:
	if not Net.guest:
		_register(s)
	return s.net_id


## Host: somebody has just come in and knows only what the welcome said.
func greet(id: int) -> void:
	var all := []
	for s: Structure in get_tree().get_nodes_in_group("structure"):
		_register(s)
		all.append([s.net_id, s.net_state()])
	_everything.rpc_id(id, all)
	for shelter: Shelter in get_tree().get_nodes_in_group(Shelter.GROUP):
		if shelter.is_open:
			_shelter_door.rpc_id(id, shelter.index, true)
	_songs_in = 0
	var pool := MotorPool.of(get_tree())
	if pool == null:
		return
	var cars := []
	for i in pool.cars.size():
		cars.append([i, pool.cars[i].net_state()])
	_cars.rpc_id(id, cars, pool.left)
	for i in pool.cars.size():
		var car := pool.cars[i]
		for who in car.inside():
			_sit.rpc_id(id, i, _peer_of(who), who == car.driver)


func person(peer: int) -> Player:
	return Party.me(get_tree()) if peer == Net.my_id() else Net.crew.mates.get(peer)


func _peer_of(who: Player) -> int:
	return (who as Teammate).peer if who is Teammate else Net.my_id()


# ---------------------------------------------------------------- buildings

@rpc("authority", "reliable")
func _everything(all: Array) -> void:
	var there := {}
	for entry: Array in all:
		there[entry[0]] = true
	for s: Structure in get_tree().get_nodes_in_group("structure"):
		if not there.has(s.net_id):
			s.take_away()
	_structures(all, {})


@rpc("authority", "reliable")
func _structures(news: Array, gone: Dictionary) -> void:
	var root := get_tree().get_first_node_in_group("structure_root")
	if root == null:
		return
	for entry: Array in news:
		var id: int = entry[0]
		var state: Dictionary = entry[1]
		var s: Variant = _known.get(id)
		if is_instance_valid(s):
			s.show_state(state, true)
		elif not _away.has(id) and Items.has(state.id):
			var built := Structure.spawn(root, Items.get_item(state.id).structure, state.at)
			built.net_id = id
			_known[id] = built
			var maker := person(state.by)
			built.strengthen(maker.role if maker else Party.me(get_tree()).role)
			built.show_state(state, false)
			if state.by == Net.my_id():
				Events.structure_built.emit(built)
			else:
				AudioManager.play_3d(Structure.PLACE_SOUND, built.global_position, -2.0, 0.08, 6.0, 40.0)
	for id: int in gone:
		var s: Variant = _known.get(id)
		_known.erase(id)
		if is_instance_valid(s):
			if gone[id]:
				s.fall_apart()
			else:
				s.take_away()


func broke(s: Structure) -> void:
	_broken[s.net_id] = true


## Guest: puts a kit down. The host builds it.
func build(item: StringName, at: Transform3D) -> void:
	_build.rpc_id(1, item, at)


@rpc("any_peer", "reliable")
func _build(item: StringName, at: Transform3D) -> void:
	var id := multiplayer.get_remote_sender_id()
	var root := get_tree().get_first_node_in_group("structure_root")
	if Net.guest or root == null or not Items.has(item) or Items.get_item(item).structure == null:
		return
	var s := Structure.spawn(root, Items.get_item(item).structure, at)
	s.made_by = id
	if Net.crew.mates.has(id):
		s.strengthen(Net.crew.mates[id].role)
	AudioManager.play_3d(Structure.PLACE_SOUND, s.global_position, -2.0, 0.08, 6.0, 40.0)
	Events.noise_emitted.emit(s.global_position, 12.0, s)


## Guest: does something to a building. What it cost has been paid already.
func ask(s: Structure, what: StringName, amount := 0.0) -> void:
	if what == &"remove":
		_away[s.net_id] = true
	_asked.rpc_id(1, s.net_id, what, amount)


@rpc("any_peer", "reliable")
func _asked(id: int, what: StringName, amount: float) -> void:
	var s: Variant = _known.get(id)
	if not Net.guest and is_instance_valid(s) and not s.is_queued_for_deletion():
		s.do_for_friend(what, amount)


## Furniture somebody took apart is gone for everybody.
func taken(index: int) -> void:
	if Net.active:
		_taken.rpc(index)
	_taken(index)


@rpc("any_peer", "reliable")
func _taken(index: int) -> void:
	var things := Breakables.of(get_tree())
	if things:
		things.take(index, true)


## The steel door of a shelter.
func shelter_door(index: int, open: bool) -> void:
	if Net.active:
		_shelter_door.rpc(index, open)
	_shelter_door(index, open)


@rpc("any_peer", "reliable")
func _shelter_door(index: int, open: bool) -> void:
	for s: Shelter in get_tree().get_nodes_in_group(Shelter.GROUP):
		if s.index == index:
			s.swing(open)


# ---------------------------------------------------------------- jukeboxes

## Somebody pressed the button: the host puts the song on, for everybody.
func ask_song(title: String) -> void:
	if Net.guest:
		_song_please.rpc_id(1, title)
	else:
		_put_on(title)


@rpc("any_peer", "reliable")
func _song_please(title: String) -> void:
	if not Net.guest:
		_put_on(title)


func _put_on(title: String) -> void:
	for j: Jukebox in get_tree().get_nodes_in_group(Jukebox.GROUP):
		if j.title == title:
			j.put_on()
	_tell_songs()


func _tell_songs() -> void:
	_songs_in = SONGS_EVERY
	if Net.active and not Net.guest:
		_songs.rpc(get_tree().get_nodes_in_group(Jukebox.GROUP).map(func(j: Jukebox) -> Array: return j.net_state()))


@rpc("authority", "reliable")
func _songs(states: Array) -> void:
	for j: Jukebox in get_tree().get_nodes_in_group(Jukebox.GROUP):
		for s: Array in states:
			if s[0] == j.title:
				j.follow(s[1], s[2], s[3])


# ---------------------------------------------------------------- cars

func _car(index: int) -> Vehicle:
	var pool := MotorPool.of(get_tree())
	return pool.cars[index] if pool and index >= 0 and index < pool.cars.size() else null


func _index(car: Vehicle) -> int:
	return MotorPool.of(get_tree()).cars.find(car)


@rpc("authority", "reliable")
func _cars(news: Array, gas: float) -> void:
	var pool := MotorPool.of(get_tree())
	if pool == null:
		return
	pool.set_left(gas)
	for entry: Array in news:
		_car(entry[0]).show_state(entry[1])


func _report_cars() -> void:
	var pool := MotorPool.of(get_tree())
	if pool == null:
		return
	for i in pool.cars.size():
		var c := pool.cars[i]
		if c.mine() and c.is_physics_processing() and not c.wrecked:
			_drives.rpc(i, c.global_position, c.global_basis.get_rotation_quaternion(), c.velocity, c.controls(), c.hull, c.fuel)


@rpc("any_peer", "unreliable_ordered", "call_remote", 4)
func _drives(index: int, at: Vector3, turn: Quaternion, speed: Vector3, controls: Vector3i, hull: float, fuel: float) -> void:
	var c := _car(index)
	if c and not c.mine() and _peer_in_charge(c) == multiplayer.get_remote_sender_id():
		c.hear(at, turn, speed, controls, hull, fuel)


func _peer_in_charge(c: Vehicle) -> int:
	return _peer_of(c.driver) if c.driver else 1


## Somebody at this computer wants in.
func ask_seat(car: Vehicle) -> void:
	if Net.guest:
		_seat_please.rpc_id(1, _index(car))
	else:
		_give_seat(_index(car), 1)


@rpc("any_peer", "reliable")
func _seat_please(index: int) -> void:
	if not Net.guest:
		_give_seat(index, multiplayer.get_remote_sender_id())


func _give_seat(index: int, peer: int) -> void:
	var c := _car(index)
	if c == null or c.wrecked or c.locked != "" or person(peer) == null or not c.has_seat():
		return
	var at_wheel := c.driver == null
	_sit.rpc(index, peer, at_wheel)
	_sit(index, peer, at_wheel)


@rpc("authority", "reliable")
func _sit(index: int, peer: int, at_wheel: bool) -> void:
	var c := _car(index)
	var who := person(peer)
	if c and who and who.vehicle == null:
		c.take_in(who, at_wheel)


func got_out(car: Vehicle, at: Vector3, speed: Vector3) -> void:
	_got_out.rpc(_index(car), at, speed)


@rpc("any_peer", "reliable")
func _got_out(index: int, at: Vector3, speed: Vector3) -> void:
	var c := _car(index)
	var who := person(multiplayer.get_remote_sender_id())
	if c and who and who.vehicle == c:
		c.let_out(who, at, speed)


## Whoever left the game doesn't sit in a car any more.
func empty_seat(mate: Teammate) -> void:
	if mate.vehicle:
		mate.vehicle.let_out(mate, mate.global_position, Vector3.ZERO)


## Guest: does something to a parked car, or dents one somebody else drives.
func ask_car(car: Vehicle, what: StringName, amount := 0.0) -> void:
	_car_asked.rpc_id(_peer_in_charge(car) if what == &"dent" else 1, _index(car), what, amount)


@rpc("any_peer", "reliable")
func _car_asked(index: int, what: StringName, amount: float) -> void:
	var c := _car(index)
	if c and not c.wrecked and (not Net.guest or what == &"dent"):
		c.do_for_friend(what, amount)


func honk(car: Vehicle) -> void:
	if Net.active:
		_honk.rpc(_index(car))


@rpc("any_peer", "reliable")
func _honk(index: int) -> void:
	var c := _car(index)
	if c:
		c.sound_horn()


func bang(car: Vehicle) -> void:
	if Net.active:
		_bang.rpc(_index(car))


@rpc("any_peer", "reliable")
func _bang(index: int) -> void:
	var c := _car(index)
	if c and not c.wrecked:
		c.go_up(false)


## Guest: cranks a pump.
func crank(pump: int) -> void:
	_crank.rpc_id(1, pump)


@rpc("any_peer", "reliable")
func _crank(pump: int) -> void:
	var pool := MotorPool.of(get_tree())
	if Net.guest or pool == null:
		return
	var id := multiplayer.get_remote_sender_id()
	_cranked.rpc_id(id, pool.crank_for_friend(pump))


## What came out of it: "" nothing, "can", or a line about the car.
@rpc("authority", "reliable")
func _cranked(what: String) -> void:
	var pool := MotorPool.of(get_tree())
	if pool:
		pool.cranked(what)
