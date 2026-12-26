## What the town does by itself, and nobody explains: crates fall out of nothing, a doorway is bricked shut
## every day, something goes missing at night and turns up on one of the dead, a shelf wants to be paid, and
## now and then all of them know where everybody is. The host decides; `happen` runs on every computer.
class_name OddTown
extends Node3D

const CRATE := preload("res://resources/containers/supply.tres")
const KYLE := preload("res://resources/zombies/kyle.tres")
const THUD := preload("res://assets/audio/generated/slam.wav")
const BRICKS := preload("res://assets/audio/generated/stone_hit.wav")
const KNOWN := preload("res://assets/audio/generated/dead_air.wav")
const DOG: Array[AudioStream] = [preload("res://assets/audio/generated/dog_bark_1.wav"), preload("res://assets/audio/generated/dog_bark_2.wav")]
const HORN := preload("res://assets/audio/generated/horn.wav")

const MARKS := 46                     ## scratched into the wall before day one
const CRATE_EVERY := Vector2(260.0, 430.0)
const CRATE_AWAY := Vector2(45.0, 135.0)
const CRATE_HEARD := 150.0
const FALL := 1.1
const SEAL_AWAY := 16.0               ## nobody sees it happen
const IN_THE_WALL := 0.12             ## share of the bricked doors with somebody in them
const BURST_AT := 2.7
const GEAR_CHANCE := 0.4
const MARKED_EVERY := 5
const TIP_EVERY := Vector2(240.0, 420.0)
const TRUTH := 0.55                   ## how often it means well
const OUTSIDE_EVERY := Vector2(90.0, 210.0)
const LEASH := 2.1

## What it asks for: item, how many, and how it says so.
const ASKS := [[&"canned_food", 2, "Bring me two cans. The shelf."], [&"water", 2, "Two bottles of water. Clean. The shelf."], [&"bandage", 2, "I need two bandages. Don't ask."],
		[&"tape", 1, "A roll of tape, please. On the shelf."], [&"scrap", 6, "Six pieces of scrap. I'm making something."], [&"wood", 5, "Bring me some wood. Five. I like the smell."],
		[&"rope", 1, "Rope. Just the one. The shelf."], [&"cloth", 3, "Three pieces of cloth. I'm cold."], [&"dirty_water", 1, "Dirty water. I mean it. I like it dirty."]]
const PAID: Array[String] = ["Thank you. Look up tomorrow.", "How kind. You'll hear it when it lands.", "Lovely. I'll put in a word for you."]
const UNPAID: Array[String] = ["I asked nicely.", "Nothing? Nothing at all?", "I waited all night."]
const TRUE_TIPS: Array[String] = ["I left something for you. I marked it.", "Go and look over there. Bring a bag.", "Somebody dropped this. They don't need it."]
const SEALED: Array[String] = ["You won't need that door.", "One less thing to worry about.", "I closed it. There was a draught."]

var story: StoryLine
var marked := false                   ## all of them know, until the next day
var demand := {}                      ## {ask: index} while it waits for something on the shelf
var seals: Array[BrickedUp] = []

var _player: Player
var _manager: ZombieManager
var _spawner: WaveSpawner
var _crate_in := 200.0
var _gift := false                    # paid: the next one lands close by and quietly
var _number := 0                      # crates and seals so far
var _tip_in := 300.0
var _outside_in := 60.0
var _press := 0.0                     # seconds until the next pack on a Marked Day
var _look := 0.0
var _gear := {}                       # {stack, at}: what went missing, and where it walks about
var _carrier: Zombie
var _pack: Node3D
var _kyle: Zombie
var _fallen := {}                     # story step -> the crate that belongs to it
var _nav: NavCuts
var _shelf: Interactable
var _tally: TallyWall
var _way: Waypoint


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
	_nav = NavCuts.new(get_tree())
	var wall := _spot("tally_wall")
	if wall:
		_tally = TallyWall.new()
		add_child(_tally)
		_tally.global_transform = wall.global_transform
		_tally.show_count(MARKS + 1)
	var shelf := _spot("blank_shelf")
	if shelf:
		_shelf = Interactable.create(Vector3(1.2, 0.7, 0.7), shelf.global_position + Vector3.UP * 0.2, "An empty shelf")
		_shelf.around_solid = true
		_shelf.hold_time = 0.6
		_shelf.focus_changed.connect(func(_on: bool) -> void: _shelf.prompt = _shelf_text())
		_shelf.interacted.connect(_pay)
		add_child(_shelf)
	Events.day_started.connect(_on_day)
	Events.night_started.connect(_on_night)


func _spot(group: String) -> Node3D:
	return get_tree().get_first_node_in_group(group) as Node3D


func in_charge() -> bool:
	return story.automatic and not Net.guest and GameState.running


## Host: it happens here and at everybody else's.
func make(what: StringName, args: Array = []) -> void:
	happen(what, args)
	Net.plot.odd(what, args)


func happen(what: StringName, args: Array) -> void:
	match what:
		&"say":
			story.radio.add(Radio.WHO, args[0], null, 0.6)
		&"crate":
			_drop_crate(args[0], args[1], args[2])
		&"seal":
			_brick_up(args[0], args[1], args[2])
		&"burst":
			for s in seals:
				if is_instance_valid(s) and s.number == args[0]:
					s.burst()
		&"marked":
			_set_marked(args[0])
		&"ask":
			demand = {"ask": args[0]}
			story.radio.add(Radio.WHO, ASKS[args[0]][2], null, 1.0)
		&"paid":
			demand = {}
			AudioManager.play_2d(preload("res://assets/audio/generated/reward.wav"), -8.0)
			story.radio.add(Radio.WHO, args[0], null, 0.8)
		&"unpaid":
			demand = {}
		&"tip":
			_point_at(args[0])
			story.radio.add(Radio.WHO, args[1], null, 0.3)
		&"wears":
			_load_up(args[0], args[1])


func _physics_process(delta: float) -> void:
	if not GameState.running or not story.automatic:
		return
	_hear_outside(delta)
	if Net.guest:
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	_watch_kyle()
	_watch_walls()
	_watch_gear()
	if marked:
		_hunt(0.4)
	if not story.is_done(&"save"):
		return
	if not story.is_done(&"fort"):
		_crate_in -= 0.4
		if _crate_in <= 0.0:
			_crate_in = randf_range(CRATE_EVERY.x, CRATE_EVERY.y)
			_send_crate()
	_tip_in -= 0.4
	if _tip_in <= 0.0 and not marked and not story.radio.is_talking():
		_tip_in = randf_range(TIP_EVERY.x, TIP_EVERY.y)
		_tip()


# ---------------------------------------------------------------- day by day

func _on_day(day: int) -> void:
	if _tally:
		_tally.show_count(MARKS + day)
	if not in_charge():
		return
	if marked:
		make(&"marked", [false])
	if not story.is_done(&"drop"):
		return
	var curse := -1
	if not demand.is_empty():
		make(&"unpaid")
		make(&"say", [UNPAID.pick_random()])
		curse = randi() % 3
	if curse == 0 or randf() < GEAR_CHANCE:
		_take_something(curse == 0)
	if curse == 1 or day % MARKED_EVERY == 0:
		make(&"marked", [true])
	for i in 2 if curse == 2 else 1:
		if _seal_one() and i == 0:
			make(&"say", [SEALED.pick_random()])
	var marks := MARKS + day
	if marks == 50:
		make(&"say", ["Fifty. Nobody ever made fifty. I had to look up what happens."])
	elif marks % 10 == 0:
		make(&"say", ["%d. I'm running out of wall." % marks])
	if marks % 10 == 0:
		_gift = true
		_crate_in = 25.0


func _on_night(day: int) -> void:
	if not in_charge() or not story.is_done(&"save") or (story.current() and story.current().id == &"tell"):
		return
	if day > 1 or story.is_done(&"strip"):
		make(&"ask", [randi() % ASKS.size()])


# ---------------------------------------------------------------- crates

## Dangerous open ground, never on top of anybody.
func _send_crate() -> void:
	var from := Party.random(get_tree()).global_position
	var reach := Vector2(14.0, 34.0) if _gift else CRATE_AWAY
	var spots: Array[Vector3] = []
	for group in ["job_supply", "zombie_spawn", "loot_spawn"]:
		for m: Node3D in get_tree().get_nodes_in_group(group):
			var d := m.global_position.distance_to(from)
			if d > reach.x and d < reach.y and Sectors.is_open(get_tree(), m.global_position):
				spots.append(m.global_position)
	spots.shuffle()
	for at: Vector3 in spots.slice(0, 25):
		var hit := _sky_ray(at)
		if hit.is_empty() or absf(hit.position.y - at.y) > 0.5:
			continue
		_number += 1
		make(&"crate", [hit.position, "crate%d" % _number, _gift])
		_gift = false
		return
	_crate_in = 20.0


func _sky_ray(at: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 3.0, Layers.WORLD | Layers.STRUCTURE)
	return get_world_3d().direct_space_state.intersect_ray(q)


func _drop_crate(at: Vector3, id: String, gently: bool) -> void:
	var box := LootContainer.new()
	box.data = CRATE
	box.set_meta(&"crate", id)
	box.position = at
	box.rotation.y = hash(id) % 628 * 0.01
	get_tree().current_scene.add_child(box)
	_fall(box, at, 0.0 if gently else CRATE_HEARD)
	if in_charge() and not gently:
		_guard.call_deferred(at)


## No plane and no whistle. There is sky, and then there is a crate in it.
func _fall(what: Node3D, at: Vector3, heard: float) -> void:
	what.position = at + Vector3.UP * 75.0
	what.reset_physics_interpolation()
	var tw := what.create_tween()
	tw.tween_property(what, "position", at, FALL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_land(at)
		if heard > 0.0 and not Net.guest:
			_manager.call_everybody(at, heard))


func _land(at: Vector3) -> void:
	AudioManager.play_3d(THUD, at, 9.0, 0.02, 30.0, 320.0, 0.55)
	SkillFx.dust(self, at, 5.0)
	var near := 1.0 - _player.global_position.distance_to(at) / 45.0
	if near > 0.0:
		_player.camera_rig.jolt(near * 1.2)


## They stand around it already.
func _guard(at: Vector3) -> void:
	for i in 3 + _spawner.strength() / 3:
		var z := _manager.spawn(_spawner.config.pick(_spawner.strength()), Ground.nearest(_manager.nav_map, at + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 9.0)),
				false, _spawner.config.health_multiplier(_spawner.strength()) * _spawner.toughness())
		if z:
			z.still = i % 2 == 0


# ---------------------------------------------------------------- what belongs to the story

## A step has begun: whatever falls, stands or waits there is put in its place.
func step_begun(c: ChapterData, live := true) -> void:
	if c.id == &"crate" or c.id == &"drop":
		_story_crate(c.id, live)
	elif c.id == &"tally" and not Net.guest and live:
		var door := _spot("story_barricade")
		if door:
			Structure.spawn(get_tree().get_first_node_in_group("structure_root"), Items.get_item(&"barricade").structure, door.global_transform)
	elif c.id == &"taco" and _fallen.has(&"drop") and story.choices.get(&"drop", 0) == 1:
		_fallen[&"drop"].queue_free()             # gone, as if it had never been there
		_fallen.erase(&"drop")


func _story_crate(id: StringName, live: bool) -> void:
	var spot := _spot("story_" + id)
	if spot == null or _fallen.has(id):
		return
	var crate := FallenCrate.new()
	crate.through_roof = id == &"drop"
	add_child(crate)
	crate.global_transform = spot.global_transform
	_fallen[id] = crate
	if not live:
		return
	if id == &"crate":
		_fall(crate, crate.position, CRATE_HEARD)
	else:
		_land(crate.global_position)
		if not Net.guest:
			_manager.call_everybody(crate.global_position, 60.0)


## The cook, on a chain. He is there before anybody comes, and stays where he is.
func _watch_kyle() -> void:
	if not story.is_done(&"edge") or story.is_done(&"taco"):
		return
	var at := _spot("kyle")
	if at == null or (is_instance_valid(_kyle) and _kyle.active and _kyle.data == KYLE) or not Party.anybody_near(get_tree(), at.global_position, 45.0):
		return
	if _kyle:                                  # somebody got rid of him already
		return
	_kyle = _manager.spawn(KYLE, at.global_position)
	if _kyle:
		_kyle.pinned = true
		_kyle.still = true
		_kyle.leash = at.global_position
		_kyle.leash_length = LEASH
		_kyle.rotation.y = at.global_rotation.y + PI


# ---------------------------------------------------------------- doors that were there yesterday

## Bricks up a doorway somewhere, but never the last way into a room.
func _seal_one() -> bool:
	var spots := get_tree().get_nodes_in_group("doorway").filter(func(m: Node3D) -> bool:
		return Sectors.is_open(get_tree(), m.global_position) and not Party.anybody_near(get_tree(), m.global_position, SEAL_AWAY) \
				and not seals.any(func(s: BrickedUp) -> bool: return is_instance_valid(s) and s.global_position.distance_to(m.global_position) < 0.5))
	spots.shuffle()
	# It likes doors that people use.
	var homes := get_tree().get_nodes_in_group("structure")
	var closest := func(m: Node3D) -> float:
		return homes.reduce(func(best: float, s: Node3D) -> float: return minf(best, s.global_position.distance_to(m.global_position)), INF)
	if not homes.is_empty() and randf() < 0.6:
		spots.sort_custom(func(a: Node3D, b: Node3D) -> bool: return closest.call(a) < closest.call(b))
	for m: Node3D in spots:
		if _nav.close_off(m.global_transform, m.get_meta("size")):
			_number += 1
			make(&"seal", [m.global_transform, m.get_meta("size"), _number])
			seals[-1].body = randf() < IN_THE_WALL
			return true
	return false


func _brick_up(at: Transform3D, size: Vector2, number: int) -> BrickedUp:
	var s := BrickedUp.new()
	s.size = size
	s.number = number
	add_child(s)
	s.global_transform = at
	seals.append(s)
	return s


## Now and then there is somebody in it.
func _watch_walls() -> void:
	for s in seals:
		if s.body and Party.standing(get_tree()).any(func(p: Player) -> bool: return p.global_position.distance_to(s.global_position) < BURST_AT):
			s.body = false
			make(&"burst", [s.number])
			var z := _manager.spawn(_spawner.config.pick(1), Ground.nearest(_manager.nav_map, s.global_position), true, _spawner.toughness())
			if z:
				z.play_voice(preload("res://assets/audio/generated/zombie_alert.wav"), 2.0)
			return


# ---------------------------------------------------------------- your gear walks off

## Something is gone from a chest, and somebody outside has it on their back.
func _take_something(best: bool) -> void:
	if not _gear.is_empty():
		return
	var finds := []
	for box: LootContainer in get_tree().get_nodes_in_group("chest_box"):
		for i in box.inventory.slots.size():
			if box.inventory.slots[i]:
				finds.append([box, i])
	if finds.is_empty():
		return
	finds.shuffle()
	if best:
		finds.sort_custom(func(a: Array, b: Array) -> bool: return _worth(a) > _worth(b))
	var box: LootContainer = finds[0][0]
	var stack := box.inventory.remove_at(finds[0][1])
	var at := SpawnScout.entries(_player, 3)
	_gear = {"stack": stack.save_state(), "at": at.pick_random() if not at.is_empty() else box.global_position + Vector3(30, 0, 0)}
	make(&"say", ["One of them is wearing your %s. By %s, I think." % [stack.item.display_name.to_lower(), BigMap.nearest_place(_gear.at)]])


func _worth(find: Array) -> int:
	var item: ItemData = find[0].inventory.slots[find[1]].item
	return 2 if item.is_weapon() else int(item.max_stack == 1)


func _watch_gear() -> void:
	if _gear.is_empty() or (is_instance_valid(_carrier) and _carrier.active and _carrier.has_meta(&"gear")):
		return
	_carrier = _manager.spawn(_spawner.config.pick(1), Ground.nearest(_manager.nav_map, _gear.at), false, _spawner.toughness())
	if _carrier == null:
		return
	_carrier.pinned = true
	_carrier.set_meta(&"gear", true)
	for i in 3:
		_carrier.beat.append(Ground.nearest(_manager.nav_map, _gear.at + Vector3(9, 0, 0).rotated(Vector3.UP, i * TAU / 3.0)))
	_carrier.died.connect(_give_back, CONNECT_ONE_SHOT)
	make(&"wears", [_carrier.index, _gear.stack])


func _give_back(z: Zombie) -> void:
	z.remove_meta(&"gear")
	if _gear.is_empty():
		return
	Net.loot.drop(ItemStack.from_state(_gear.stack), z.global_position + Vector3.UP * 0.5)
	_gear = {}
	_carrier = null


## So that it can be seen from afar who has it.
func _load_up(index: int, stack: Array) -> void:
	if is_instance_valid(_pack):
		_pack.queue_free()
	var z := _manager.pool()[index]
	_pack = z.model.carry(ItemStack.from_state(stack).item)


# ---------------------------------------------------------------- they know

func _set_marked(on: bool) -> void:
	marked = on
	_manager.marked = on
	if not on:
		return
	story.radio.hush()
	AudioManager.play_2d(KNOWN, -2.0)
	story.radio.add(Radio.WHO, "They know.", null, 0.2)
	Events.marked_day.emit()
	_press = 6.0


func _hunt(delta: float) -> void:
	for z in _manager.alive_zombies():
		if z.is_unaware() and not z.pinned and z.state_id != &"investigate":
			z.hear(Party.nearest(get_tree(), z.global_position).global_position)
	_press -= delta
	if _press <= 0.0:
		_press = 55.0
		_spawner.prowl(4 + _spawner.strength() / 3, 3.0)


# ---------------------------------------------------------------- it wants to help

func _tip() -> void:
	var from := Party.random(get_tree()).global_position
	var spots := get_tree().get_nodes_in_group("loot_spawn").filter(func(m: Node3D) -> bool:
		var d := m.global_position.distance_to(from)
		return d > 28.0 and d < 85.0 and Sectors.is_open(get_tree(), m.global_position) and Sectors.of(m.global_position) == Sectors.of(from))
	if spots.is_empty():
		return
	var at: Vector3 = spots.pick_random().global_position
	if randf() < TRUTH:
		var good := [[&"canned_food", 1], [&"water", 1], [&"bandage", 1], [&"tape", 2], [&"nails", 8], [&"alcohol", 1], [&"pistol_parts", 1], [&"rope", 1]]
		var pick: Array = good.pick_random()
		Net.loot.drop(Items.stack(pick[0], pick[1]), at + Vector3.UP * 0.3)
	else:
		for i in 3:
			var z := _manager.spawn(_spawner.config.pick(_spawner.strength()), Ground.nearest(_manager.nav_map, at + Vector3(3, 0, 0).rotated(Vector3.UP, i * TAU / 3.0)), false, _spawner.toughness())
			if z:
				z.still = true
	make(&"tip", [at, TRUE_TIPS.pick_random()])           # the same words, whether it is true or not


func _point_at(at: Vector3) -> void:
	if is_instance_valid(_way):
		_way.queue_free()
	_way = Waypoint.create(self, "???", Color(0.75, 0.75, 0.78), at + Vector3.UP * 0.6)
	get_tree().create_timer(110.0, false).timeout.connect(_way.queue_free)


# ---------------------------------------------------------------- the shelf

func _shelf_text() -> String:
	if demand.is_empty():
		return "An empty shelf"
	var ask: Array = ASKS[demand.ask]
	var name_of := Items.get_item(ask[0]).display_name
	return "Leave %d %s" % [ask[1], name_of] if _player.inventory.count(ask[0]) >= ask[1] else "It wants %d %s  ·  you have %d" % [ask[1], name_of, _player.inventory.count(ask[0])]


func _pay(player: Player) -> void:
	if demand.is_empty():
		return
	var ask: Array = ASKS[demand.ask]
	if player.inventory.count(ask[0]) < ask[1]:
		return
	player.inventory.take(ask[0], ask[1])
	if Net.guest:
		Net.plot.pay_shelf()
	else:
		paid()


## Host: somebody left it there.
func paid() -> void:
	if demand.is_empty():
		return
	_gift = true
	_crate_in = minf(_crate_in, 60.0)
	make(&"paid", [PAID.pick_random()])


# ---------------------------------------------------------------- the other side

## The only sounds in town that aren't the dead. Everybody hears their own.
func _hear_outside(delta: float) -> void:
	_outside_in -= delta
	if _outside_in > 0.0:
		return
	_outside_in = randf_range(OUTSIDE_EVERY.x, OUTSIDE_EVERY.y)
	var here := _player.global_position
	var side := Vector3(signf(here.x), 0, 0) if absf(here.x) > absf(here.z) else Vector3(0, 0, signf(here.z))
	var at := here * (Vector3.ONE - side.abs()) + side * (SectorMap.WALL + 25.0)
	if here.distance_to(at) > 95.0:
		return
	if randf() < 0.3:
		AudioManager.play_3d(HORN, at, -6.0, 0.02, 25.0, 160.0, 0.92)
		return
	for i in randi_range(2, 5):
		get_tree().create_timer(i * randf_range(0.5, 0.8), false).timeout.connect(func() -> void: AudioManager.play_3d(DOG.pick_random(), at, 0.0, 0.05, 25.0, 160.0, 0.95))


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	return {"marked": marked, "demand": demand, "gift": _gift, "crate_in": _crate_in, "number": _number, "gear": _gear,
			"seals": seals.filter(func(s: BrickedUp) -> bool: return not s.broken).map(func(s: BrickedUp) -> Array: return [s.global_transform, s.size, s.number, s.body])}


func load_state(s: Dictionary) -> void:
	demand = s.get("demand", {})
	_gift = s.get("gift", false)
	_crate_in = s.get("crate_in", 200.0)
	_number = s.get("number", 0)
	_gear = s.get("gear", {})
	for old: Array in s.get("seals", []):
		var wall := _brick_up(old[0], old[1], old[2])
		wall.body = old[3]
		if not Net.guest:
			_nav.close_known(old[0], old[1])
	if s.get("marked", false):
		marked = true
		_manager.marked = true
	for id: StringName in [&"crate", &"drop"]:
		if story.is_done(id) and not (id == &"drop" and story.choices.get(id, 0) == 1):
			_story_crate(id, false)
	if _tally:
		var clock := get_tree().get_first_node_in_group("day_night") as DayNight
		_tally.show_count(MARKS + (clock.day if clock else 1))
