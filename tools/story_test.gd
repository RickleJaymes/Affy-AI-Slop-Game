## Goes through the whole campaign: is every place there, open and within reach when its turn comes, does
## every step end the way it should, are both endings told, and do the odd things in town happen the way they should?
## Run: godot --headless --path . -- --story-test[=open|leave|night|words|odd|seals]
extends "res://tools/test_base.gd"

const FACES: Array[String] = ["affy", "moist", "old_man", "bunny", "tdog", "rick", "bd", "lapper"]

var _game: Game
var _story: StoryLine
var _said: Array[String] = []


func _run() -> void:
	_game = get_tree().current_scene as Game
	_story = _game.story
	Events.spoken.connect(func(who: String, line: String, _time: float) -> void: _said.append(who + ": " + line))
	_story.unattended = true
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	if argument in ["", "words"]:
		_check_words()
	if argument in ["", "open", "leave"]:
		await _walk(argument != "leave")
	if argument in ["", "night"]:
		await _check_night()
	if argument in ["", "odd"]:
		await _check_odd()
	if argument in ["", "seals"]:
		await _check_seals()


# ---------------------------------------------------------------- the whole road

func _walk(opened: bool) -> void:
	_player.role.choose(CharacterData.find(&"affy"))
	_player.health.damage_scale = 0.0
	_check(_player.weapons.current == null and _player.inventory.count(&"bandage") <= 1, "nobody starts with a weapon")
	_story.automatic = true
	await _wait(1.0)
	_check(_story.current().id == &"wake" and RecipeData.learned == 0 and Sectors.of(_player.global_position) == 1, "it begins on Main Street")
	_check(_game.clock.clock_text() == "4:00 PM" and _game.clock.darkness == 0.0, "at four o'clock")
	_story._held = 60.0
	await _wait(2.5)
	_check(_story.current().id == &"crate", "then a crate falls")
	await _wait(8.0)
	_check(_said.any(func(s: String) -> bool: return s.begins_with("AFFY")), "somebody has a word to say about the wall")
	var lying := NoteData.all().filter(func(n: NoteData) -> bool: return not n.id in [&"day_one", &"save_47", &"ladders"])
	var lost := lying.filter(func(n: NoteData) -> bool: return get_tree().get_first_node_in_group(n.place_group()) == null).map(func(n: NoteData) -> StringName: return n.id)
	_check(lost.is_empty(), "every page has its place: %s" % [lost])
	var parts := 0
	while _story.current():
		var c := _story.current()
		var open := Sectors.current(get_tree()).open
		var place := _story._place(c)
		if c.place != "":
			var ok := place != null and Sectors.of(place.global_transform * Vector3(0, 0, -1.0 if c.kind == ChapterData.Kind.GATE else 0.0)) <= open
			var way := _way_to(place.global_position) if place else 99.0
			_check(ok and way < 3.2, "%s: sector %d of %d, path ends %.1f m away" % [c.id, Sectors.of(place.global_position) if place else 0, open, way])
		if c.kind == ChapterData.Kind.BUILD:
			await _build(c)
		elif c.kind == ChapterData.Kind.HOLD:
			await _hold(c)
		else:
			await _do(c, opened)
		if _story.current() == c:
			_check(false, "%s ends" % c.id)
			return
		if c.opens > 0:
			_check(Sectors.current(get_tree()).open == c.opens, "sector %d is open" % c.opens)
		if c.part != "":
			parts += 1
		if c.stage > 0:
			_check(Tower.current(get_tree()).built == c.stage, "%s: the tower is %d m high" % [c.id, Tower.current(get_tree()).height()])
		if c.id == &"drop":
			_check((_player.inventory.count(&"bat") > 0) == opened, "their own gear is in the crate, for those who open it")
		if c.id == &"home":
			await _check_saving()
	_check(parts == StoryLine.PARTS and _story.parts().size() == parts, "six pieces of the way over")
	_check(_story.choices == {&"drop": 0 if opened else 1, &"tell": 0 if opened else 1} and ("Took you long enough" in _story.epilogue()[1]) != opened, "the end knows what was done with the card")
	_check(not GameState.running, "the run is over at the top of the wall")


func _do(c: ChapterData, first: bool) -> void:
	match c.kind:
		ChapterData.Kind.READ:
			_story._open_note(c.note)
		ChapterData.Kind.LOOK:
			_story._held = c.hold_seconds
		ChapterData.Kind.MAKE:
			_player.inventory.add(Items.stack(&"spear", 1))
		ChapterData.Kind.QUIET:
			for i in c.count:
				Events.quiet_kill.emit()
		ChapterData.Kind.REST:
			Events.slept.emit()
		ChapterData.Kind.CHOICE:
			_check(_story._spots.size() == 2, "%s: there are two ways to do it" % c.id)
			_story._spots[0 if first else 1].interacted.emit(_player)
		_:
			_check(_story._spots.size() == 1, "%s can be done" % c.id)
			if c.id == &"crate":
				await _from_all_sides(_story._spots[0])
			_story._spots[0].interacted.emit(_player)
			if c.kind == ChapterData.Kind.TAKE and c.note:
				_check(_story.found.has(c.note.id), "and the page beside it is read")
	await _wait(0.1)


## Carries it there in two loads.
func _build(c: ChapterData) -> void:
	_player.global_position = _story._way.global_position
	var before := Tower.current(get_tree()).built
	_player.inventory.clear()
	_story._spots[0].interacted.emit(_player)
	_check(_story.given.is_empty() and _story.held() < 0.0, "%s: nothing comes of nothing" % c.id)
	for id: StringName in c.needs:
		_player.inventory.add(Items.stack(id, 2))
	_story._spots[0].interacted.emit(_player)
	_check(_story.held() < 0.0 and _story.missing().size() > 0 and "2/" in _story.hint(), "a part of it is a start (%s)" % ", ".join(_story.missing()))
	for id: StringName in c.needs:
		_player.inventory.add(Items.stack(id, c.needs[id]))
	_story._spots[0].interacted.emit(_player)
	await _wait(0.3)
	_check(_story.held() >= 0.0 and _player.inventory.count(&"wood") == 2, "all of it, and not more, and up it goes")
	_story._held = c.hold_seconds * 0.6
	await _wait(0.1)
	var mid := Tower.current(get_tree()).built
	_check(mid > before and mid < c.stage, "bit by bit (%d)" % mid)
	_story._held = c.hold_seconds
	await _wait(0.2)


func _hold(c: ChapterData) -> void:
	_player.global_position = _story._way.global_position
	_story._spots[0].interacted.emit(_player)
	await _wait(0.5)
	_check(_story.fraction() >= 0.0 and _game.spawner.phase != WaveSpawner.Phase.RESTING or _story.held() > 0.0, "%s: it runs" % c.id)
	_story._held = c.hold_seconds
	await _wait(0.2)


## Leaves in the middle and comes back.
func _check_saving() -> void:
	var state := _story.save_state()
	var other := StoryLine.new()
	other.automatic = false
	_game.add_child(other)
	other.load_state(state)
	_check(other.current().id == &"gate_6" and other.found.size() == _story.found.size() and other.choices == _story.choices and Sectors.current(get_tree()).open == 6, "a saved game goes on where it was")
	other.queue_free()
	await _wait(0.1)


## Metres between the place and the end of the way that leads there from the first shelter.
func _way_to(at: Vector3) -> float:
	var map := (get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).nav_map
	var from := (get_tree().get_first_node_in_group("shelter") as Node3D).global_position
	var ask := NavigationPathQueryParameters3D.new()
	ask.map = map
	ask.start_position = from
	ask.target_position = at
	ask.path_search_max_polygons = 0             # all the way across town
	var answer := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(ask, answer)
	var path := answer.path
	return INF if path.is_empty() else Vector2(path[-1].x - at.x, path[-1].z - at.z).length()


# ---------------------------------------------------------------- sleeping

func _check_night() -> void:
	_player.role.choose(CharacterData.find(&"moist"))
	var shelter: Shelter = get_tree().get_first_node_in_group(Shelter.GROUP)
	_player.global_position = shelter.global_transform * Vector3(0.6, 0.1, 0.6)
	await _wait(0.5)
	_check(shelter.holds(_player.global_position), "the cot is in a room with a door")
	_player.health.health = 30.0
	var slept := [0]
	Events.slept.connect(func() -> void: slept[0] += 1)
	var hour := _game.clock.hour
	shelter.swing(false)
	await _wait(0.3)
	_check(Shelter.trouble(get_tree()) == "", "nothing keeps anybody awake (%s)" % Shelter.trouble(get_tree()))
	_game.clock.running = true
	_game.spawner.end_siege()
	shelter.lie_down()
	for i in 30:
		await _wait(0.5)
		if slept[0] > 0:
			break
	while _game.clock.hurrying:
		await _wait(0.2)
	_check(slept[0] == 1 and absf(_game.clock.hour - hour) > 1.0, "sleeping takes hours (%.1f to %.1f)" % [hour, _game.clock.hour])
	_check(_player.health.health > 60.0, "and helps (%d)" % _player.health.health)


# ---------------------------------------------------------------- the odd things

func _begin_odd() -> OddTown:
	_player.role.choose(CharacterData.find(&"bd"))
	_player.health.invulnerable = true
	_story.automatic = true
	_game.clock.running = false
	await _wait(0.2)
	while _story.current().id != &"strip":
		_story.finish()
	_story.radio.hush()
	_player.global_position = (get_tree().get_first_node_in_group("tally_wall") as Node3D).global_transform * Vector3(0, -1.3, 1.5)
	await _wait(0.3)
	return _story.odd


func _check_odd() -> void:
	var odd := await _begin_odd()
	var manager := _game.spawner.manager
	# Crates
	var before := get_tree().get_nodes_in_group("loot_container").size()
	odd._send_crate()
	await _wait(2.5)
	var boxes := get_tree().get_nodes_in_group("loot_container").filter(func(b: LootContainer) -> bool: return b.has_meta(&"crate"))
	_check(boxes.size() == 1 and get_tree().get_nodes_in_group("loot_container").size() == before + 1, "a crate falls")
	if not boxes.is_empty():
		var box: LootContainer = boxes[0]
		var d := box.global_position.distance_to(_player.global_position)
		_check(d > 40.0 and box.global_position.y < 1.5 and Sectors.is_open(get_tree(), box.global_position), "somewhere else, on open ground (%.0f m away)" % d)
		_check(manager.alive_zombies().any(func(z: Zombie) -> bool: return z.global_position.distance_to(box.global_position) < 14.0), "and it isn't alone")
		box.fill(_player)
		_check(not box.inventory.is_empty(), "there is something in it")
	# The shelf
	_player.inventory.clear()
	odd.make(&"ask", [0])
	var ask: Array = OddTown.ASKS[0]
	_check(odd._shelf_text().begins_with("It wants"), "the shelf says what it wants: %s" % odd._shelf_text())
	odd._pay(_player)
	_check(not odd.demand.is_empty(), "nothing is not enough")
	_player.inventory.add(Items.stack(ask[0], ask[1]))
	odd._pay(_player)
	_check(odd.demand.is_empty() and _player.inventory.count(ask[0]) == 0 and odd._gift, "paid, and the next crate is a kind one")
	odd._send_crate()
	await _wait(2.0)
	boxes = get_tree().get_nodes_in_group("loot_container").filter(func(b: LootContainer) -> bool: return b.has_meta(&"crate"))
	_check(boxes.any(func(b: LootContainer) -> bool: return b.global_position.distance_to(_player.global_position) < 36.0), "it lands close by")
	# Gear that walks off
	var chest := Structure.spawn(get_tree().get_first_node_in_group("structure_root"), Items.get_item(&"chest").structure, Transform3D(Basis.IDENTITY, _player.global_position + Vector3(0, 0, 1.2))) as ChestStructure
	await _wait(0.2)
	chest.box.inventory.add(Items.stack(&"machete", 1))
	odd._take_something(true)
	_check(chest.box.inventory.is_empty(), "something is gone from the chest")
	await _wait(1.0)
	var thief := odd._carrier
	_check(is_instance_valid(thief) and thief.is_alive() and is_instance_valid(odd._pack), "and one of them wears it")
	if thief:
		thief.health.take_damage(DamageInfo.create(99999.0, DamageInfo.Type.MELEE, thief.global_position, Vector3.BACK, _player))
		await _wait(0.5)
		_check(get_tree().get_nodes_in_group("pickup").any(func(p: Pickup) -> bool: return p.stack.item.id == &"machete"), "until somebody takes it back")
	# Marked Day
	manager.despawn_all()
	for i in 6:
		manager.spawn(preload("res://resources/zombies/walker.tres"), Ground.nearest(manager.nav_map, Vector3(-46 + i * 9, 0, 0)))
	odd.make(&"marked", [true])
	await _wait(4.0)
	var after := manager.alive_zombies().filter(func(z: Zombie) -> bool: return z.state_id in [&"investigate", &"chase", &"attack", &"grab"])
	_check(after.size() >= 5, "they know: %d are on their way" % after.size())
	odd.make(&"marked", [false])
	_check(not manager.marked, "until the next day")
	# A tip, true or not
	odd._tip()
	_check(is_instance_valid(odd._way), "it points at something")
	# Kyle
	manager.despawn_all()
	_story.step = ChapterData.ORDER.find("taco")
	_player.global_position = Vector3(-13.0, 0.1, 22.0)
	await _wait(1.0)
	var kyle := odd._kyle
	_check(is_instance_valid(kyle) and kyle.is_alive() and kyle.data.id == &"kyle", "Kyle is there")
	if kyle:
		kyle.hear(_player.global_position)
		var farthest := 0.0
		for i in 40:
			await _wait(0.1)
			farthest = maxf(farthest, kyle.global_position.distance_to(kyle.leash))
		_check(farthest < OddTown.LEASH + 0.2, "on his chain (%.1f m)" % farthest)


func _check_seals() -> void:
	var odd := await _begin_odd()
	var doors := get_tree().get_nodes_in_group("doorway").size()
	_check(doors > 60, "%d doorways that could be gone tomorrow" % doors)
	var map := _game.spawner.manager.nav_map
	for i in 3:
		odd._seal_one()
	_check(odd.seals.size() == 3, "%d doors in three days" % odd.seals.size())
	var end := Time.get_ticks_msec() + 12000          # the map is put together on another thread
	var round := func(s: BrickedUp) -> bool:
		var to := s.global_transform * Vector3(0, 0.1, -1.5)
		var path := NavigationServer3D.map_get_path(map, s.global_transform * Vector3(0, 0.1, 1.5), to, true)
		return path.size() > 2 and path[-1].distance_to(to) < 1.0 and Array(path).all(func(p: Vector3) -> bool: return s.global_position.distance_to(p) > 0.5)
	while Time.get_ticks_msec() < end and not odd.seals.all(round):
		await get_tree().physics_frame
	for s in odd.seals:
		_check(round.call(s), "bricked up at %v, and there is another way in" % s.global_position.round())
	if odd.seals.is_empty():
		return
	var wall: BrickedUp = odd.seals[0]
	wall.body = true
	_player.global_position = wall.global_transform * Vector3(0, 0.1, 1.6)
	await _wait(1.0)
	_check(wall.broken, "somebody was in it")
	var state := odd.save_state()
	_check(state.seals.size() == 2, "the others are in the saved game")


# ---------------------------------------------------------------- words

func _check_words() -> void:
	for who in FACES:
		var words := CharacterData.find(StringName(who)).looks.words
		var silent := 0
		for occasion: StringName in Banter.OCCASIONS:
			if (words.lines.get(occasion, []) as Array).is_empty():
				silent += 1
				print("       ", who, " has nothing to say to ", occasion)
		for c in ChapterData.all():
			var keys: Array = [] if not c.answers else [c.id] if c.kind != ChapterData.Kind.CHOICE else [StringName(String(c.id) + "_0"), StringName(String(c.id) + "_1")]
			for key: StringName in keys:
				if words.replies.get(key, "") == "":
					silent += 1
					print("       ", who, " reply ", key)
		_check(silent == 0, "%s has a word for everything" % who)
	_check(ChapterData.all().all(func(c: ChapterData) -> bool: return c.summary != "" and c.title != ""), "the journal has something for every step")


## The prompt is there wherever one stands next to the crate, by looking roughly at it.
func _from_all_sides(spot: Interactable) -> void:
	_game.get_node("Zombies").despawn_all()
	var seen := 0
	var tried := 0
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var at := spot.global_position + way * 1.9
		at.y = 0.1
		_player.global_position = at
		_player.velocity = Vector3.ZERO
		_player.reset_physics_interpolation()
		_player.camera_rig.yaw = atan2(way.x, way.z) + 0.25
		_player.camera_rig.pitch = -0.15
		await _wait(0.35)
		if _player.global_position.distance_to(at) > 0.8:
			continue
		tried += 1
		seen += int(_player.get_node("Interactor").focused == spot)
	_check(tried >= 5 and seen == tried, "the crate can be opened from every side (%d of %d)" % [seen, tried])
	_check(_player.global_position.distance_to(spot.global_position) < 3.0, "and it is right there")
	_game.get_node("Zombies").despawn_all()
