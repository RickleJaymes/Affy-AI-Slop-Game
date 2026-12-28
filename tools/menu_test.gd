## Plays through the menus like a player would: new game, save, continue, dying, rebinding keys.
## Lives next to the scenes, because those get swapped. Uses its own save folder.
## Run: godot --path . -- --menu-test[=flow|state|death|keys|measure|shots:<dir>]
extends Node

var argument := ""

var _failures: Array[String] = []


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var part := argument.get_slice(":", 0)
	# A folder of its own, so several can run side by side.
	SaveSystem.folder = "user://menu_test_%d" % OS.get_process_id()
	Records.path = SaveSystem.folder.path_join("records.cfg")
	Controls.path = SaveSystem.folder.path_join("controls.cfg")
	DirAccess.make_dir_recursive_absolute(SaveSystem.folder)
	Records.load_file()
	Controls.load_file()
	seed(5)
	await _to_menu()            # again, now with the empty folder
	match part:
		"shots":
			await _shots(argument.get_slice(":", 1))
		"state":
			await _test_state()
		"death":
			await _test_death()
		"keys":
			await _test_keys()
		"flow":
			await _test_flow()
		"measure":
			await _test_measure(argument.get_slice(":", 1) if ":" in argument else "")
		_:
			await _test_flow()
			await _test_state()
			await _test_death()
			await _test_keys()
	print("SMOKE TEST PASSED" if _failures.is_empty() else "SMOKE TEST FAILED:\n  - " + "\n  - ".join(_failures))
	SaveSystem.enabled = false
	for file in DirAccess.get_files_at(SaveSystem.folder):
		DirAccess.remove_absolute(SaveSystem.folder.path_join(file))
	DirAccess.remove_absolute(SaveSystem.folder)
	App.quit(get_tree(), 0 if _failures.is_empty() else 1)


# ---------------------------------------------------------------- parts

func _test_flow() -> void:
	_check(_find("CONTINUE") == null and _find("NEW GAME") != null, "without a save there is nothing to continue")
	await _click("RECORDS")
	_check(_find("BACK") != null and _find("QUIT") == null, "the records page opens")
	await _click("BACK")
	await _click("CREDITS")
	var text: String = get_tree().current_scene._credits.text
	_check(_find("BACK") != null and "Permission is hereby granted" in text and "FreeType" in text, "the credits show the engine's licenses (%d characters)" % text.length())
	await _click("BACK")
	await _start_run()
	_check(_game() != null and GameState.running and not get_tree().paused, "a new game starts after picking a character")
	_check(Records.values.runs == 1, "the run is counted")
	_game().get_node("PauseMenu").set_paused(true)
	await _wait(0.1)
	await _click("SAVE & MAIN MENU", _is_menu)
	_check(_find("CONTINUE") != null, "after saving the menu offers to continue")
	_check(not get_tree().paused, "the menu isn't frozen")
	await _click("NEW GAME")
	_check(_find("START OVER") != null, "starting over asks first")
	await _click("KEEP IT")
	await _click("CONTINUE", _is_game)
	_check(GameState.running and _game().player.role.data != null, "continue goes straight into the run")
	_check(Records.values.runs == 1, "continuing doesn't count as another run")
	await _to_menu()
	await _click("NEW GAME")
	await _click("START OVER", _is_game)
	_check(not SaveSystem.has_run(), "starting over deletes the old run")
	await _click("BACK", _is_menu)
	_check(_find("CONTINUE") == null, "and going back leaves nothing to continue")


## The benchmark goes round, shows its result, and leaves the saved run and the settings alone.
func _test_measure(dir: String) -> void:
	SaveSystem.write(SaveSystem.RUN, {"clock": {"day": 4}, "stats": {"kills": 212}, "player": {"role": {"id": &"gunner", "level": 3}}})
	await _to_menu()
	Benchmark.hurry = true
	Settings.set_value("quality", 1.0, false)
	Settings.set_value("gfx_ssao", 0.0, false)
	await _click("SETTINGS")
	await _click("GRAPHICS")
	if dir != "":
		await _shot(dir, "graphics")
	_check(_find("16x") == null and _find("4x") != null and _find("On (very costly)") == null, "the page shows what the quality in use is made of")
	await _click("MEASURE FRAME RATE", _is_game)
	_check(_game() != null, "it goes to town")
	await _until(func() -> bool: return _find("BACK TO THE MENU") != null, 200.0 if dir == "" else 900.0)
	if dir != "":
		await _shot(dir, "measured")
	_check(_text_shown("One effect at a time") and _text_shown("Ultra") and _find("COPY THE RESULT") != null, "the result is on the screen")
	_check(Graphics.strength("ssao") == 0 and Graphics.level() == 1 and Graphics.strength("gi") == 0, "the settings are what they were")
	_check(FileAccess.file_exists(Benchmark.PATH) and "FPS" in FileAccess.get_file_as_string(Benchmark.PATH), "and it is in a file")
	await _click("BACK TO THE MENU", _is_menu)
	_check(_find("CONTINUE") != null, "the saved run is still there")
	Benchmark.hurry = false


## Everything worth keeping survives a trip through the menu.
func _test_state() -> void:
	await _start_run()
	var game := _game()
	var p := game.player
	p.health.invulnerable = true
	game.clock.running = false
	await _wait(1.0)
	p.role.add_xp(400)
	p.role.take_perk(p.role.data.perks[0])
	p.inventory.clear()
	p.inventory.add(Items.stack(&"rifle"))
	p.inventory.add(Items.stack(&"wood", 7))
	p.inventory.add(Items.stack(&"pistol"))
	var pistol := p.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item.id == &"pistol")
	p.inventory.slots[pistol].rounds = 3
	p.weapons.equip(pistol)
	p.needs.food = 41.0
	p.flashlight.set_on(true)
	p.global_position = Vector3(3.0, 0.1, 24.0)
	p.camera_rig.yaw = 1.2
	GameState.kills = 77
	game.clock.set_time(4, 15.5)
	game.spawner.wave = 3
	var root := get_tree().get_first_node_in_group("structure_root")
	for id: StringName in [&"door", &"turret", &"wood_wall", &"spikes"]:
		if Items.has(id):
			var s := Structure.spawn(root, Items.get_item(id).structure, Transform3D(Basis(Vector3.UP, 0.4), Vector3(4.0 + root.get_child_count() * 3.0, 0, 30)))
			s.strengthen(p.role)
			if s is DoorStructure:
				s.toggle()
			if s is TurretStructure:
				s.gun.rounds = 21
				s.gun.process_mode = Node.PROCESS_MODE_DISABLED       # or it shoots at whoever wanders by
			s.health.health = s.health.max_health * 0.5
	var box := get_tree().get_first_node_in_group("loot_container") as LootContainer
	var place := box.place()
	box.searched = true
	box.inventory.add(Items.stack(&"scrap", 5))
	get_tree().call_group("pickup", "queue_free")
	await _wait(0.1)
	Pickup.spawn(game, Items.stack(&"scrap", 9), Vector3(0, 0.2, 24))
	game.story.step = 6
	game.story.choices = {&"drop": 1}
	await _wait(0.1)
	var built := get_tree().get_nodes_in_group("structure").size()
	var before := RunState.capture(game)
	await _to_menu(true)
	_check(_text_shown("Day 4"), "the menu shows how far the run is")
	await _click("CONTINUE", _is_game)
	game = _game()
	p = game.player
	p.health.invulnerable = true
	var loaded := get_tree().get_nodes_in_group("structure").any(func(s: Structure) -> bool: return s is TurretStructure and s.gun.rounds == 21)
	await _wait(0.6)
	_check(p.role.level == before.player.role.level and p.role.owned.size() == 1, "character, level and perks are back")
	_check(p.inventory.count(&"wood") == 7 and p.inventory.count(&"rifle") == 1 and p.inventory.count(&"rifle_ammo") == 0, "the backpack is back, without a new kit")
	_check(p.weapons.current != null and p.inventory.slots[p.weapons.active_slot].rounds == 3, "the same weapon is in hand with 3 rounds in it")
	_check(absf(p.needs.food - 41.0) < 1.0 and p.flashlight.on, "hunger and flashlight are back")
	_check(p.global_position.distance_to(Vector3(3, 0, 24)) < 0.6 and absf(p.camera_rig.yaw - 1.2) < 0.01, "standing in the same spot")
	_check(game.clock.day == 4 and absf(game.clock.hour - 15.5) < 0.2 and game.spawner.wave == 3, "same day, hour and night count")
	_check(GameState.kills == 77 and GameState.time_survived > 0.0, "the run's statistics go on")
	var structures := get_tree().get_nodes_in_group("structure")
	_check(structures.size() == built and built >= 2, "all %d structures stand" % built)
	_check(structures.all(func(s: Structure) -> bool: return absf(s.health_ratio() - 0.5) < 0.01), "as damaged as before")
	_check(structures.any(func(s: Structure) -> bool: return s is DoorStructure and s.is_open), "the door is still open")
	_check(loaded, "the turret has its 21 rounds")
	for c: LootContainer in get_tree().get_nodes_in_group("loot_container"):
		if c.place() == place:
			_check(c.searched and c.inventory.count(&"scrap") == 5, "the searched container kept what was in it")
	var loose := get_tree().get_nodes_in_group("pickup")
	_check(loose.size() == 1 and loose[0].stack.count == 9, "what lay on the ground still does, nothing else appeared (%d)" % loose.size())
	_check(game.story.step == 6 and game.story.choices.get(&"drop") == 1, "the campaign goes on where it was")
	await _to_menu()
	# Damaged files are ignored, not loaded or crashed on.
	var file := SaveSystem.folder.path_join("run.save")
	var bytes := FileAccess.get_file_as_bytes(file)
	bytes[bytes.size() / 2] ^= 255
	FileAccess.open(file, FileAccess.WRITE).store_buffer(bytes)
	_check(bytes.size() > 200 and SaveSystem.read("run").is_empty(), "a damaged save is recognised")
	SaveSystem.clear()
	await _to_menu()


func _test_death() -> void:
	await _start_run()
	var game := _game()
	game.clock.set_time(2, 5.98)
	game.spawner.phase = WaveSpawner.Phase.STOPPED
	await _until(func() -> bool: return game.clock.day == 2 and not game.clock.is_night, 10.0)
	await _wait(0.3)
	_check(not SaveSystem.read(SaveSystem.MORNING).is_empty(), "the game saves itself in the morning")
	GameState.kills += 5
	game.player.health.take_damage(DamageInfo.create(99999.0, DamageInfo.Type.MELEE, game.player.global_position, Vector3.FORWARD, null))
	await _wait(3.0)
	_check(SaveSystem.read(SaveSystem.RUN).is_empty(), "dying loses the latest state")
	_check(_find("BACK TO THIS MORNING") != null and _find("NEW RUN") != null, "the morning is offered as a second chance")
	_check(Records.values.deaths == 1, "the death is on record")
	await _click("BACK TO THIS MORNING", _is_game)
	await _wait(0.5)
	_check(GameState.running and not _game().player.health.is_dead() and _game().clock.day == 2 and GameState.kills == 0, "and leads back to it")
	await _to_menu()
	SaveSystem.clear()
	await _to_menu()


func _test_keys() -> void:
	await _click("SETTINGS")
	await _click("CONTROLS")
	var list := _all("KeyList")[0] as KeyList
	_check(list.is_visible_in_tree(), "the controls page opens")
	_check(KeyList.GROUPS.values().all(func(g: Dictionary) -> bool: return g.keys().all(func(a: String) -> bool: return Controls.bindings.has(a))), "every listed action exists")
	var listed := []
	for g: Dictionary in KeyList.GROUPS.values():
		listed.append_array(g.keys())
	_check(Controls.bindings.keys().all(func(a: String) -> bool: return a in listed or a in Controls.FIXED or a == "skip_wait"), "and no action is missing")
	list._wait_for("flashlight")
	_key(KEY_L)
	await _wait(0.1)
	_check(Controls.key_name(&"flashlight") == "L" and _pressed_by("flashlight", KEY_L) and not _pressed_by("flashlight", KEY_T), "the flashlight moves to L")
	list._wait_for("jump")
	_key(KEY_E)
	await _wait(0.1)
	_check(Controls.key_name(&"jump") == "E" and Controls.key_name(&"interact") == "Space", "taking a used key swaps the two")
	list._wait_for("map")
	_key(KEY_ESCAPE)
	await _wait(0.1)
	_check(Controls.key_name(&"map") == "M" and not list.is_waiting() and list.is_visible_in_tree(), "Esc keeps the old key")
	_check(Controls.rebind("dismantle", "key:Y") == "" and Controls.key_name(&"aim_shoulder") == "X", "keys that share don't drag each other along")
	list._wait_for("aim_shoulder")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_MIDDLE
	click.pressed = true
	Input.parse_input_event(click)
	await _wait(0.1)
	_check(Controls.key_name(&"aim_shoulder") == "MMB", "mouse buttons work too")
	Controls.bindings = {}
	Controls.load_file()
	_check(Controls.key_name(&"flashlight") == "L" and Controls.key_name(&"interact") == "Space", "the keys are remembered")
	Controls.reset()
	var old := ConfigFile.new()                     # from before "heal" came along
	old.set_value("controls", "point", ["key:Z"])
	old.save(Controls.path)
	Controls.load_file()
	_check(Controls.key_name(&"point") == "Z" and Controls.key_name(&"heal") == "Y" and Controls.key_name(&"map") == "M", "a new action keeps off a key the player has given away")
	await _click("RESET THIS PAGE")
	_check(Controls.key_name(&"flashlight") == "T" and Controls.bindings == Controls.DEFAULT_BINDINGS, "and can be reset")
	await _click("DISPLAY")
	await _click("BACK")
	_check(_find("NEW GAME") != null, "back in the menu")


## Pictures of every page, with made-up records and save.
func _shots(dir: String) -> void:
	Records.values.merge({"runs": 9, "escapes": 1, "deaths": 7, "best_night": 10, "best_character": "Mechanic", "kills": 1843, "headshots": 512, "jobs": 14, "built": 96, "seconds": 31400.0, "fastest_escape": 5100.0}, true)
	SaveSystem.write(SaveSystem.RUN, {"clock": {"day": 4}, "stats": {"kills": 212}, "player": {"role": {"id": &"gunner", "level": 3}}})
	await _to_menu()
	await _shot(dir, "main", 36)
	for id in ["records", "credits", "settings"]:
		await _click(id.to_upper())
		await _shot(dir, id)
		if id == "settings":
			await _click("GRAPHICS")
			(_all("SettingsPanel").back() as SettingsPanel)._tell("render_scale")
			await _shot(dir, "graphics")
			await _click("CONTROLS")
			await _shot(dir, "keys")
		await _click("BACK")
	await _click("NEW GAME")
	await _shot(dir, "confirm")


# ---------------------------------------------------------------- helpers

func _shot(dir: String, id: String, frames := 6) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("menu_%s.png" % id))
	print("  info ", id)


func _start_run() -> void:
	await _click("NEW GAME", _is_game)
	await _until(func() -> bool: return _all("CharacterCard").size() == 8, 5.0)
	if _all("CharacterCard").size() != 8:
		_check(false, "the choice screen comes up")
		print("SMOKE TEST FAILED")
		get_tree().quit(1)
		await _wait(60.0)
	_all("CharacterCard")[1].grab_focus()
	_game().get_node("CharacterSelect").start()
	await _wait(0.3)
	var cards := _game().get_children().filter(func(n: Node) -> bool: return n is IntroCard)
	if cards.size() == 1:
		var card := cards[0] as IntroCard
		_check(card.reading() and get_tree().paused, "it begins with words on a black screen, and the world waits")
		for i in IntroCard.WAKE.size() * 2:
			var key := InputEventAction.new()
			key.action = &"interact"
			key.pressed = true
			card._input(key)
			await get_tree().process_frame
		_check(not card.reading() and not get_tree().paused and not _game().player.menu_open, "a key goes on, page by page, and then it begins")
	else:
		_check(false, "there is a cutscene")


func _to_menu(save := false) -> void:
	if save:
		_check(SaveSystem.save_run(), "the run is saved")
	App.to_menu(get_tree())
	await _until(_is_menu, 40.0)


func _is_menu() -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu" and not App._changing


func _is_game() -> bool:
	return _game() != null and not App._changing


func _game() -> Game:
	return get_tree().current_scene as Game


func _all(type: String) -> Array:
	return get_tree().root.find_children("*", type, true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


## The visible button with this text.
func _find(text: String) -> Button:
	for b: Button in _all("Button"):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


func _text_shown(part: String) -> bool:
	return _all("Label").any(func(l: Label) -> bool: return part in l.text and l.is_visible_in_tree())


func _click(text: String, then := Callable()) -> void:
	var b := _find(text)
	if b == null:
		_check(false, "there is a button \"%s\"" % text)
		return
	if b.toggle_mode:
		b.button_pressed = true
	b.pressed.emit()
	await _wait(0.1)
	if then.is_valid():
		await _until(then, 40.0)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)


func _pressed_by(action: String, code: Key) -> bool:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	return ev.is_action(action)


func _until(what: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not what.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true, true).timeout


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)
