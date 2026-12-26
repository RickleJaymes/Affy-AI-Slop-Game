## Goes through the whole campaign: is every place there, open and within reach when its turn comes, does
## every step end the way it should, are both endings told, and is everything that is said recorded?
## Run: godot --headless --path . -- --story-test[=told|kind|night|voices]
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
	if argument in ["", "voices"]:
		_check_voices()
	if argument in ["", "told", "kind"]:
		await _walk(argument != "kind")
	if argument in ["", "night"]:
		await _check_night()


# ---------------------------------------------------------------- the whole road

func _walk(told: bool) -> void:
	_player.role.choose(CharacterData.find(&"affy"))
	_player.health.damage_scale = 0.0
	_story.automatic = true
	await _wait(12.0)
	_check(_said.any(func(s: String) -> bool: return s.begins_with(Radio.WHO)), "Nora is on the radio")
	_check(_story.current().id == &"wake" and RecipeData.learned == 0, "it begins with a letter in the first shelter")
	_check(NoteData.all().size() == NoteData.ORDER.size() and NoteData.all().all(func(n: NoteData) -> bool: return get_tree().get_first_node_in_group(n.place_group()) != null), "every page has its place: %s" % [NoteData.all().filter(func(n: NoteData) -> bool: return get_tree().get_first_node_in_group(n.place_group()) == null).map(func(n: NoteData) -> StringName: return n.id)])
	var parts := 0
	while _story.current():
		var c := _story.current()
		var open := Sectors.current(get_tree()).open
		var place := _story._place(c)
		if c.place != "":
			var ok := place != null and Sectors.of(place.global_transform * Vector3(0, 0, -1.0 if c.kind == ChapterData.Kind.GATE else 0.0)) <= open
			var way := _way_to(place.global_position) if place else 99.0
			_check(ok and way < 3.2, "%s: sector %d of %d, path ends %.1f m away" % [c.id, Sectors.of(place.global_position) if place else 0, open, way])
		if c.id == &"nora" and not told:
			await _farewell_quiet()
		elif c.kind == ChapterData.Kind.HOLD:
			await _hold(c)
		else:
			await _do(c, told)
		if _story.current() == c:
			_check(false, "%s ends" % c.id)
			return
		if c.opens > 0:
			_check(Sectors.current(get_tree()).open == c.opens, "sector %d is open" % c.opens)
		if c.part != "":
			parts += 1
		if c.id == &"home":
			await _check_saving()
	_check(parts == StoryLine.PARTS and _story.parts().size() == parts, "six parts for the engine")
	_check(_story.told == told and _story.epilogue()[0] == "THE 4:15" and ("Walt Vance" in _story.epilogue()[1]) == told, "the end knows what was said to her")
	_check(not GameState.running, "the run is over once the train has left")


func _do(c: ChapterData, told: bool) -> void:
	match c.kind:
		ChapterData.Kind.READ:
			_story._open_note(c.note)
		ChapterData.Kind.MAKE:
			_player.inventory.add(Items.stack(&"spear", 1))
		ChapterData.Kind.QUIET:
			for i in c.count:
				Events.quiet_kill.emit()
		ChapterData.Kind.REST:
			Events.slept.emit()
		ChapterData.Kind.CHOICE:
			_check(_story._spots.size() == 2, "there are two things to say")
			_story._spots[0 if told else 1].interacted.emit(_player)
		_:
			_check(_story._spots.size() == 1, "%s can be done" % c.id)
			_story._spots[0].interacted.emit(_player)
			if c.kind == ChapterData.Kind.TAKE:
				_check(_story.found.has(c.note.id), "and the page beside it is read")
	await _wait(0.1)


func _hold(c: ChapterData) -> void:
	_player.global_position = _story._way.global_position
	_story._spots[0].interacted.emit(_player)
	await _wait(0.5)
	_check(_story.fraction() >= 0.0 and _game.spawner.phase != WaveSpawner.Phase.RESTING or _story.held() > 0.0, "%s: it runs" % c.id)
	_story._held = c.hold_seconds
	await _wait(0.2)


func _farewell_quiet() -> void:
	_player.global_position = _story._way.global_position + Vector3(0, 0, 14)
	await _wait(0.4)
	_check(is_instance_valid(_story._nora) and _story._nora.data == StoryLine.NORA, "she walks by the coaches")
	_story._nora.health.take_damage(DamageInfo.create(99999.0, DamageInfo.Type.MELEE, _story._nora.global_position, Vector3.BACK, _player))
	await _wait(0.4)


## Leaves in the middle and comes back.
func _check_saving() -> void:
	var state := _story.save_state()
	var other := StoryLine.new()
	other.automatic = false
	_game.add_child(other)
	other.load_state(state)
	_check(other.current().id == &"tell" and other.found.size() == _story.found.size() and Sectors.current(get_tree()).open == 6, "a saved game goes on where it was")
	other.queue_free()
	_story.add_to_group("story")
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


# ---------------------------------------------------------------- voices

func _check_voices() -> void:
	var missing := 0
	for c in ChapterData.all():
		for list: Array in [[String(c.id) + "_start", c.calls], [String(c.id) + "_done", c.done_calls], [String(c.id) + "_hold", c.hold_calls], [String(c.id) + "_told", c.told_calls], [String(c.id) + "_told_done", c.told_done]]:
			for i: int in list[1].size():
				if not ResourceLoader.exists(Radio.VOICES % ("%s_%d" % [list[0], i])):
					missing += 1
					print("       ", list[0], " ", i)
	for topic: StringName in [&"mornings", &"nights", &"wounded", &"bitten", &"quiet", &"noise"]:
		for i in (StoryLine.RADIO.get(topic) as Array).size():
			if not ResourceLoader.exists(Radio.VOICES % ("%s_%d" % [topic, i])):
				missing += 1
				print("       ", topic, " ", i)
	_check(missing == 0, "everything Nora says is recorded")
	for note in NoteData.all():
		if note.tape:
			_check(note.spoken_lines().all(func(s: String) -> bool: return VoiceSet.recording(&"walt", s) != null), "Walt recorded \"%s\"" % note.title)
	for who in FACES:
		var words := CharacterData.find(StringName(who)).looks.words
		var silent := 0
		for occasion: StringName in Banter.OCCASIONS:
			if (words.lines.get(occasion, []) as Array).is_empty():
				silent += 1
				print("       ", who, " has nothing to say to ", occasion)
			for line: String in words.lines.get(occasion, []):
				if who != "bd" and words.clip(line) == null:
					silent += 1
					print("       ", who, ": ", line)
		for key: StringName in [&"clinic", &"pharmacy", &"home", &"nora", &"nora_told"]:
			if not words.replies.has(key) or (who != "bd" and words.clip(words.replies[key]) == null):
				silent += 1
				print("       ", who, " reply ", key)
		_check(silent == 0, "%s has a word for everything" % who)
