## Things in the town everybody shares: buildings and the gas pumps.
## The host keeps the books. It looks a few times a second at what changed and tells the others; they
## ask when they want to build, open or load something.
class_name NetTown
extends Node

const POLL := 12                      ## physics ticks between two looks around
const SONGS_EVERY := 25               ## looks around between two words on what the jukeboxes play

var _tick := 0
var _next := 1
var _known := {}                      # net id -> Structure
var _sent := {}                       # net id -> last state told
var _broken := {}                     # net id -> it was destroyed, not taken down
var _away := {}                       # guest: net ids taken down here already
var _gas_sent := -1.0
var _songs_in := 0


## A new game scene: nothing from the last one counts any more.
func clear() -> void:
	for d: Dictionary in [_known, _sent, _broken, _away]:
		d.clear()
	_gas_sent = -1.0


func _physics_process(_delta: float) -> void:
	if not Net.active or multiplayer.get_peers().is_empty():
		return
	_tick += 1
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
	var pumps := GasPumps.of(get_tree())
	if pumps and pumps.left != _gas_sent:
		_gas_sent = pumps.left
		_gas.rpc(pumps.left)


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
	if GasPumps.of(get_tree()):
		_gas.rpc_id(id, GasPumps.of(get_tree()).left)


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


# ---------------------------------------------------------------- gas

@rpc("authority", "reliable")
func _gas(left: float) -> void:
	var pumps := GasPumps.of(get_tree())
	if pumps:
		pumps.set_left(left)


## Guest: cranks a pump.
func crank(pump: int) -> void:
	_crank.rpc_id(1, pump)


@rpc("any_peer", "reliable")
func _crank(pump: int) -> void:
	var pumps := GasPumps.of(get_tree())
	if pumps and not Net.guest:
		_cranked.rpc_id(multiplayer.get_remote_sender_id(), pumps.crank(pump))


@rpc("authority", "reliable")
func _cranked(can: bool) -> void:
	var pumps := GasPumps.of(get_tree())
	if pumps:
		pumps.cranked(can)
