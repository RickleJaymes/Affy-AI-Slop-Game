## Two copies of the game play together on one computer. One hosts and does what it is asked; the
## other one joins, plays, and checks on both sides what became of it. See tools/net_test.sh.
## Run: godot --path . -- --net-test=host:<file for the code>   and   -- --net-test=join:<file>:<part>
extends Node

const IDLE_COST := 8.5          ## milliseconds a frame in an empty street costs the host on a computer the limits below are made for


var argument := ""
var patience := 20.0

var _failures: Array[String] = []
var _answers := {}
var _asked := 0
var _dead := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Events.player_died.connect(func() -> void: _dead = true)
	_run.call_deferred()


## Nobody here sits through the cutscene.
func _process(_delta: float) -> void:
	if _game():
		for c in _game().get_children():
			if c is IntroCard and c.reading():
				c._done()


func _run() -> void:
	var words := argument.split(":")
	SaveSystem.folder = "user://net_test_%d" % OS.get_process_id()
	Records.path = SaveSystem.folder.path_join("records.cfg")
	DirAccess.make_dir_recursive_absolute(SaveSystem.folder)
	Stun.servers.clear()                 # nothing here goes out into the real internet
	MeetingPoint.boards.clear()
	if OS.has_environment("NET_TEST_INTERNET"):      # see tools/shut_test.sh
		for ip in OS.get_environment("NET_TEST_INTERNET").split(","):
			Stun.servers.append(ip + ":3478")
			if OS.get_environment("NET_TEST_MODE") != "open":
				MeetingPoint.boards.append(ip + ":1883")
	if words[0] == "buddy":
		await _tag_along(words[1])
	elif words[0] == "door":
		await _test_door(words[1])
	elif words[0] == "host":
		await _serve(words[1])
	else:
		await _visit(words[1], words[2])
	print("SMOKE TEST PASSED" if _failures.is_empty() else "SMOKE TEST FAILED:\n  - " + "\n  - ".join(_failures))
	App.quit(get_tree(), 0 if _failures.is_empty() else 1)


# ---------------------------------------------------------------- code and router

## The router is a pretend one, see tools/fake_router.py; `log` is where it writes down what it did.
func _test_door(log: String) -> void:
	var good := 0
	for i in 400:
		var ip := "%d.%d.%d.%d" % [randi_range(1, 254), randi() % 256, randi() % 256, randi_range(1, 254)]
		var port := JoinCode.FIRST_PORT + randi() % JoinCode.PORTS
		var back := JoinCode.read(JoinCode.make(ip, port).to_lower().replace("-", " "))
		good += int(back.get("ip") == ip and back.get("port") == port)
	_check(good == 400, "%d of 400 codes come back as the address they were made from" % good)
	var code := JoinCode.make("93.184.216.34", 27800)
	var caught := 0
	for i in code.length():
		for letter in "ABCDEFGHJKMNPQRSTVWXYZ0123456789":
			if code[i] != "-" and letter != code[i]:
				caught += int(JoinCode.read(code.left(i) + letter + code.substr(i + 1)).is_empty())
	_check(caught > 210, "%d of 248 typing mistakes are noticed at once (%s)" % [caught, code])
	good = 0
	for i in 400:
		var ip := "%d.%d.%d.%d" % [randi_range(1, 254), randi() % 256, randi() % 256, randi_range(1, 254)]
		var far := randi_range(1, 65535)
		var back := JoinCode.read(JoinCode.make_relay(ip, far).to_lower().replace("-", " "))
		good += int(back.get("ip") == ip and back.get("port") == far and back.get("relay", false))
	var long := JoinCode.make_relay("147.185.221.19", 41234)
	caught = 0
	for i in long.length():
		for letter in JoinCode.LETTERS:
			if long[i] != "-" and letter != long[i]:
				caught += int(JoinCode.read(long.left(i) + letter + long.substr(i + 1)).is_empty())
	_check(good == 400 and caught > 325, "relay codes like %s: %d of 400 come back, %d of 341 typing mistakes noticed" % [long, good, caught])
	_check(JoinCode.read_relay(" udp://Some-Name.at.ply.gg:12345 ") == {"host": "some-name.at.ply.gg", "port": 12345} and JoinCode.read("some-name.at.ply.gg:12345").get("port") == 12345
			and ["some-name.at.ply.gg", "hello", "1.2.3.400:77", "a.b:99999", ""].all(func(t: String) -> bool: return JoinCode.read_relay(t).is_empty()), "relay addresses, and what isn't one")
	_check(JoinCode.read("10.0.0.7").get("ip") == "10.0.0.7" and JoinCode.read(" 10.0.0.7:27803 ").get("port") == 27803, "an address works, too")
	Stun.servers = ["127.0.0.1:34780"]
	var stun := Stun.new()
	stun.open(0)
	stun.wait()
	stun.close()
	_check(stun.seen == (["93.184.216.34:%d" % stun.local_port] as Array[String]) and not stun.is_shifty(), "asking the internet for the own address %s" % [stun.seen])
	_check(Approach.sound(["1.2.3.4:99999", "me", 7, "[::1]:4000", "9.8.7.6:4000"]) == (["9.8.7.6:4000"] as Array[String]) and Approach.sound({}).is_empty(), "nonsense from the message board is dropped")
	if not Net.host():
		_check(false, "hosting")
		return
	_check(Net.door == Net.Door.CHECKING and Net.code == "", "hosting: %s" % Net.door_text())
	await _until(func() -> bool: return Net.door != Net.Door.CHECKING, "the router")
	print("  info router: ", Net.door_text())
	var mode := FileAccess.get_file_as_string(log + ".mode").strip_edges()
	var said := FileAccess.get_file_as_string(log)
	var want: Net.Door = {"refuse": Net.Door.UNSURE, "private": Net.Door.SHARED}.get(mode, Net.Door.OPEN)
	_check(Net.door == want, "a router that is %s: %s" % [mode if mode != "" else "fine", Net.Door.keys()[Net.door]])
	_check(("open %d UDP to " % Net.port in said) == (want == Net.Door.OPEN), said.strip_edges().replace("\n", ", "))
	if mode != "private":
		_check(JoinCode.read(Net.code).get("ip") == "93.184.216.34", "the code leads to the router: %s" % Net.code)
	var port := Net.port
	Net.leave()
	_check(("close %d UDP" % port in FileAccess.get_file_as_string(log)) == (want == Net.Door.OPEN), "nothing stays open afterwards")


# ---------------------------------------------------------------- the host

func _serve(file: String) -> void:
	Settings.set_value("player_name", "Hosty")
	get_tree().current_scene._name.text = "Hosty"
	if OS.has_environment("NET_TEST_RELAY"):
		get_tree().current_scene._relay.text = OS.get_environment("NET_TEST_RELAY")
		get_tree().current_scene._host_relay(false)
	else:
		get_tree().current_scene._host(false)
	await _until(func() -> bool: return _select() != null, "the choice of character")
	await _pick(&"bd")
	quiet()
	if OS.has_environment("NET_TEST_COST"):
		place(_game().player, Vector3(-1.2, 0.1, 25.5))
		await _wait(2.0)
		var alone := await measure()
		print("  info the host alone: %.0f fps, %.1f ms" % [alone.fps, alone.cpu_ms])
	var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	if OS.has_environment("NET_TEST_INTERNET"):
		var mode := OS.get_environment("NET_TEST_MODE")
		var want: Net.Door = Net.Door.MEET if mode in ["shared", "sloppy"] else Net.Door.UNSURE
		await _until(func() -> bool: return Net.door == want, "the door")
		_check(Net.door == want, "%s: %s" % [Net.Door.keys()[Net.door], Net.door_text()])
		await _wait(3.0)
		f.store_string("%s\n" % Net.code)
	elif OS.has_environment("NET_TEST_RELAY"):
		await _until(func() -> bool: return Net.code != "", "the relay")
		_check(Net.door == Net.Door.RELAY and Net.code.length() == 13, "a relay code: %s, %s" % [Net.code, Net.door_text()])
		f.store_string("%s\n127.0.0.1:%d" % [Net.code, Net.port])
	else:
		f.store_string("%s\n127.0.0.1:%d" % [JoinCode.make("127.0.0.1", Net.port), Net.port])
	f.close()
	DirAccess.rename_absolute(file + ".tmp", file)
	print("  ok   hosting on port %d, code %s" % [Net.port, Net.code])
	while not _answers.has("quit"):
		await get_tree().process_frame


## Nothing happens unless the test makes it happen.
func quiet() -> void:
	var g := _game()
	g.clock.running = false
	g.spawner.stop()
	g.spawner.set_physics_process(false)
	g.get_node("Zombies").despawn_all()
	g.player.input_override = true


@rpc("any_peer", "reliable")
func _question(id: int, code: String) -> void:
	_answer.rpc_id(multiplayer.get_remote_sender_id(), id, var_to_str(_evaluate(code)))


@rpc("any_peer", "reliable")
func _answer(id: int, result: String) -> void:
	_answers[id] = str_to_var(result)


func _evaluate(code: String) -> Variant:
	if code == "quit":
		_answers["quit"] = true
		return true
	var g := _game()
	var names := {"t": self, "g": g, "p": g.player if g else null, "z": g.get_node("Zombies") if g else null, "net": Net, "state": GameState, "items": Items,
			"cars": MotorPool.of(get_tree()).cars if g else [], "mate": Net.crew.mates.values()[0] if not Net.crew.mates.is_empty() else null}
	code = code.replace("&'", "'")            # Expression knows no StringNames, but they compare
	var e := Expression.new()
	if e.parse(code, names.keys()) != OK:
		push_error("cannot parse " + code)
		return null
	var result: Variant = e.execute(names.values(), self)
	return null if result is Object else result


## Something the host works out. A line of GDScript, see _evaluate for the names it knows.
func _ask(code: String) -> Variant:
	_asked += 1
	var id := _asked
	_question.rpc_id(1, id, code)
	if not await _until(func() -> bool: return _answers.has(id), "an answer to " + code):
		return null
	return _answers[id]


func _ask_until(code: String, what: String, seconds := 6.0) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if await _ask(code) == true:
			_check(true, what)
			return
		await _wait(0.1)
	_check(false, what)


# ---------------------------------------------------------------- helpers both sides use

func structures() -> Array:
	return get_tree().get_nodes_in_group("structure")


func pickups(item: StringName) -> int:
	return get_tree().get_nodes_in_group("pickup").filter(func(p: Pickup) -> bool: return p.stack.item.id == item and p.net_id != 0 and not p.is_queued_for_deletion()).size()


func take_pickup(item: StringName) -> void:
	for p: Pickup in get_tree().get_nodes_in_group("pickup"):
		if p.stack.item.id == item and p.net_id != 0:
			p._on_interacted(_game().player)
			return


func put_zombie(kind: String, at: Vector3, hunting := true) -> int:
	var z: Zombie = _game().get_node("Zombies").spawn(load("res://resources/zombies/%s.tres" % kind), at, hunting)
	return z.index


func hurt(p: Player, amount: float) -> void:
	p.health.take_damage(DamageInfo.create(amount, DamageInfo.Type.ZOMBIE, p.global_position + Vector3.UP, Vector3.FORWARD, null))


func strike(index: int, amount: float) -> void:
	Net.horde.zombie(index).health.take_damage(DamageInfo.create(amount, DamageInfo.Type.BULLET, Net.horde.zombie(index).global_position + Vector3.UP, Vector3.FORWARD, _game().player))


func place(p: Player, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()


# ---------------------------------------------------------------- the visitor

func _visit(file: String, part: String) -> void:
	Settings.set_value("player_name", "Visitor")
	Settings.set_value("guest_token", "")
	await _until(func() -> bool: return FileAccess.file_exists(file), "the host")
	var code := FileAccess.get_file_as_string(file).split("\n")
	if OS.has_environment("NET_TEST_VIA"):  # through tools/bad_line.py
		await _until(func() -> bool: return FileAccess.file_exists(OS.get_environment("NET_TEST_VIA")), "the line")
		code[0] = FileAccess.get_file_as_string(OS.get_environment("NET_TEST_VIA"))
		code[1] = code[0]
	if DisplayServer.get_name() != "headless":
		patience = 100.0
	if part == "look":
		patience = 100.0
		get_tree().current_scene.show_page("friends")
		get_tree().current_scene._code.text = code[0]
		await _picture("menu")
	if part == "shut" and OS.get_environment("NET_TEST_MODE") == "shifty":
		await _test_shut_out(code[0])
		return
	if part == "world":
		await _get_in(code[1])            # by address
	elif part == "three":
		await _get_in_as_third(code[0])
	else:
		await _test_wrong_codes()
		await _get_in(code[0])
	if _failures.size() > 0:
		_question.rpc_id(1, -1, "quit")          # no use going on
		await _wait(0.5)
		return
	match part:
		"people":
			await _test_people()
			await _test_skills()
			await _test_down()
			await _test_return(code[0])
		"horde":
			await _test_zombies()
			await _test_specials()
			await _test_crowd()
		"world":
			await _test_buildings()
			await _test_loot()
			await _test_items()
			await _test_music()
			await _test_voices()
			await _test_cars()
		"finds":
			await _test_finds()
		"homes":
			await _test_shared_buildings()
			await _test_shared_chest()
		"three":
			await _test_three()
		"cost":
			await _test_cost()
		"look":
			await _take_pictures()
		"plot":
			await _test_clock()
			await _test_shelter()
			await _test_the_end()
		"story":
			await _test_story()
		"odd":
			await _test_odd()
	if Net.active:
		_question.rpc_id(1, -1, "quit")
		await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu", "the title screen after the host left")
		_check(not Net.active and Net.crew.mates.is_empty(), "when the host quits, everybody is back at the title screen")
		_check("host" in get_tree().current_scene._word.text.to_lower(), "which says why: \"%s\"" % get_tree().current_scene._word.text)


## No way in for these two. The game has to notice, and say something useful.
func _test_shut_out(code: String) -> void:
	var said := []
	Net.join_failed.connect(func(why: String) -> void: said.append(why))
	patience = 40.0
	Net.join(JoinCode.make("11.0.1.2", 27809))
	await _until(func() -> bool: return said.size() == 1, "a word about the wrong code")
	_check("newest" in said[0], "a code nobody has: %s" % said[0])
	Net.join(code)
	await _until(func() -> bool: return said.size() == 2, "a word about the shut doors")
	_check("else host" in said[1] and "answered" in said[1], "no way through: %s" % said[1])


func _test_wrong_codes() -> void:
	var said := []
	var hear := func(why: String) -> void: said.append(why)
	Net.join_failed.connect(hear)
	Net.join("hello")
	_check(said.size() == 1 and not Net.active, "a word isn't a code: \"%s\"" % said[0])
	Net.join_failed.disconnect(hear)


func _get_in(text: String) -> void:
	var menu := get_tree().current_scene
	menu.show_page("friends")
	menu._code.text = text
	menu._name.text = "Visitor"
	menu._join()
	if not await _until(func() -> bool: return _select() != null, "the choice of character after joining"):
		return
	_check(Net.active and Net.guest, "in with \"%s\"" % text)
	await _pick(&"affy")
	_check(_game() != null, "standing in the town")
	await _until(func() -> bool: return Net.crew.mates.size() == 1 and Net.headcount() == 2, "the host's body")
	_game().player.input_override = true
	_check(not get_tree().paused and Net.headcount() == 2, "two are playing, and nothing stands still")
	await _wait(0.5)
	_check(_me().global_position.distance_to(_mate().global_position) < 4.0, "the newcomer starts next to the host (%.1f m; %s and %s, really %s)" % [_me().global_position.distance_to(_mate().global_position), _me().global_position, _mate().global_position, await _ask("p.global_position")])

	_check(_mate().role.data.id == &"bd" and Net.name_of(1) == "Hosty", "who is who (%s, %s)" % [_mate().role.data.id, Net.name_of(1)])
	await _ask_until("mate != null and mate.role.data.id == &'affy' and net.name_of(mate.peer) == 'Visitor'", "the host sees the newcomer as Affy")


## A third one, who is already there when the visitor comes, some way into the campaign.
func _tag_along(file: String) -> void:
	Settings.set_value("guest_token", "")
	await _until(func() -> bool: return FileAccess.file_exists(file), "the host")
	Net.join(FileAccess.get_file_as_string(file).split("\n")[1])
	await _until(func() -> bool: return _select() != null, "the choice of character after joining")
	await _pick(&"tdog")
	_game().player.input_override = true
	_me().health.invulnerable = true
	await _ask("t.skip_to('gate_2')")
	await _ask("t.host_builds(40.0, 18.0, 'chest')")
	await _ask("t.chest().inventory.add(t.stack('scrap', 17))")
	FileAccess.open(file + ".buddy", FileAccess.WRITE).store_string("in")
	patience = 90.0                          # it has yet to start
	await _until(func() -> bool: return Net.crew.mates.size() == 2, "the third one")
	_check(Net.crew.mates.size() == 2, "somebody new comes in while playing")
	await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu", "the end")


func _get_in_as_third(code: String) -> void:
	Net.join(code)
	await _until(func() -> bool: return _select() != null, "the choice of character after joining")
	await _pick(&"affy")
	_game().player.input_override = true
	await _until(func() -> bool: return Net.crew.mates.size() == 2, "both friends")


func buddy() -> Teammate:
	return Net.crew.mates.values().filter(func(m: Teammate) -> bool: return m.role.data.id == &"tdog")[0]


func _test_three() -> void:
	var me := _me()
	_check(Net.headcount() == 3 and Net.crew.mates.size() == 2 and await _ask("net.crew.mates.size()") == 2, "three are playing")
	await _wait(1.0)
	var story := _game().story
	_check(story.current().id == &"gate_2" and story.step == await _ask("g.story.step"), "the newcomer is told how far they are: %s" % story.current().title)
	_check(Sectors.current(get_tree()).open == await _ask("t.open_sectors()") and Sectors.current(get_tree()).open > 1, "and finds the same gates open (%d)" % Sectors.current(get_tree()).open)
	_check(chest() != null and chest().inventory.count(&"scrap") == 17, "and what is in the chest")
	var third := buddy()
	var there: Vector3 = await _ask("t.buddy().global_position")
	_check(third.global_position.distance_to(there) < 0.5, "guests see each other, through the host (off by %.2f m)" % third.global_position.distance_to(there))
	place(me, there + Vector3(1.0, 0.1, 0.0))
	await _ask("t.place(p, p.global_position + Vector3(0, 0, 45))")
	await _wait(0.5)
	me.health.invulnerable = false
	hurt(me, 9999.0)
	await _wait(0.5)
	_check(Net.crew.lifeline.is_down() and not _dead, "down with two friends around")
	await _ask("net.crew.revive(t.buddy())")      # nobody who is standing gets helped up
	_check(await _ask("t.others_down()") == 1, "the host sees the right one lying there")
	await _ask("p.health.set('invulnerable', false)")
	await _ask("t.hurt(p, 9999.0)")
	await _wait(1.0)
	_check(not _dead and GameState.running, "two down, one standing: it goes on")
	var index: int = await _ask("put_zombie('walker', t.buddy().global_position + Vector3(0, 0, 6))")
	await _wait(1.0)
	_check(await _ask("net.horde.zombie(%d).player() == t.buddy()" % index), "the zombie goes for the one who is standing")


func others_down() -> int:
	return Net.crew.mates.values().filter(func(m: Teammate) -> bool: return m.downed).size()


func _test_people() -> void:
	var me := _me()
	var start := Vector3(-60, 0.1, 66)          # the open field
	await _ask("t.place(p, Vector3(-61, 0.1, 64))")
	place(me, start + Vector3(2, 0, 1.5))
	await _wait(0.5)
	var at: Vector3 = await _ask("mate.global_position")
	_check(at.distance_to(me.global_position) < 0.4, "the host sees where they are (off by %.2f m)" % at.distance_to(me.global_position))
	me.camera_rig.yaw = 1.2
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _wait(0.7)
	var running: Array = await _ask("[mate.is_sprinting, mate.get_horizontal_speed(), mate.model.visible]")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	_check(running[0] and running[1] > 3.0 and running[2], "running looks like running (%.1f m/s)" % running[1])
	await _ask("t.place(p, p.global_position + Vector3(0, 0, -3))")
	await _wait(0.6)
	at = await _ask("p.global_position")
	_check(_mate().global_position.distance_to(at) < 0.4, "and the other way round")
	for id: StringName in [&"rifle", &"rifle_ammo", &"machete", &"molotov"]:
		me.inventory.add(Items.stack(id, 60 if id == &"rifle_ammo" else 1))
	me.weapons.equip(me.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"rifle"))
	await _wait(1.2)
	_check(await _ask("mate.weapons.current.resource_path") == Items.get_item(&"rifle").weapon.resource_path, "the friend holds the same rifle")
	var before: int = await _ask("mate.weapons._shots")
	Input.action_press("fire")
	await _wait(0.6)
	Input.action_release("fire")
	await _wait(0.3)
	var fired: int = await _ask("mate.weapons._shots")
	_check(fired > before, "and fires it (%d shots)" % (fired - before))
	me.weapons._begin_reload() if me.weapons.has_method("_begin_reload") else await _press("reload")
	await _wait(0.5)
	_check(await _ask("mate.weapons.clip != &''"), "and reloads it (%s)" % me.weapons.clip)
	me.weapons.equip(me.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"machete"))
	await _wait(0.9)
	await _press("fire")
	await _wait(0.1)
	_check(await _ask("mate.weapons.swing_clip != &'' and mate.weapons.current.is_melee()"), "and swings a machete")
	me.item_use.thrown.emit(&"molotov", me.get_shoulder_position(), Vector3(0, 3, -9))
	await _wait(0.2)
	_check(await _ask("g.find_children('*', 'Throwable', true, false).size() + g.find_children('*', 'ThrownBomb', true, false).size() + g.find_children('*', 'FirePool', true, false).size() > 0"), "a thrown bottle flies on the other screen")
	var health: float = await _ask("p.health.health")
	hurt(_mate(), 30.0)
	await _wait(0.3)
	_check(await _ask("p.health.health") == health, "friends can't hurt each other")


func _test_skills() -> void:
	var me := _me()
	for who in CharacterData.all():
		me.role.choose(who)
		me.role.add_xp(20000)
		await _wait(0.7)
		var index: int = await _ask("put_zombie('walker', p.global_position + Vector3(0, 0, -9), false)")
		await _wait(0.3)
		var used := 0
		for i in who.skills.size():
			var effect: SkillEffect = who.skills[i].effect.new() if who.skills[i].effect else SkillEffect.new()
			_aim_flat(Net.horde.zombie(index).global_position)
			if effect.start(me, who.skills[i]):
				used += 1
			me.role.skill_used.emit(i, 1.0)
			await _wait(0.15)
			effect.stop(me)
			me.role.skill_ended.emit(i)
		await _wait(0.4)
		_check(await _ask("mate.role.data.id == &'%s'" % who.id), "%s: %d of %d skills shown to the friend" % [who.display_name, used, who.skills.size()])
		me.health.reset()
		await _ask("z.despawn_all()")
	await _test_help()
	me.role.choose(CharacterData.find(&"affy"))
	await _wait(5.0)


## Some skills change things on the host's computer, and for the host.
func _test_help() -> void:
	var me := _me()
	await _ask("z.despawn_all()")
	await _until(func() -> bool: return get_tree().get_nodes_in_group("drone").is_empty(), "his last drone")
	me.role.choose(CharacterData.find(&"lapper"))
	await _ask_until("mate.role.data.id == &'lapper'", "Lapper shows up")
	place(me, (_mate() as Player).global_position + Vector3(1.5, 0.1, 0))
	await _wait(1.2)
	_check(await _ask("p.role.mult(&'noise')") <= 0.86, "a team leader nearby makes the friend quieter")
	var index: int = await _ask("put_zombie('walker', p.global_position + Vector3(0, 0, -9), false)")
	await _ask("put_zombie('walker', p.global_position + Vector3(1.5, 0, -11), false)")
	await _wait(0.6)
	var it := Net.horde.zombie(index)
	_aim_flat(it.global_position)
	await _wait(0.1)
	_check(_use_skill(&"root_access"), "a guest hacks the host's zombies")
	await _wait(0.6)
	_check(await _ask("net.horde.zombie(%d).is_hacked() and net.horde.zombie(%d).hacker == mate.peer" % [index, index]), "the host knows whose side it is on")
	_check(it.is_hacked() and it.find_children("*", "HackMark", true, false).size() == 1, "and it is marked on the guest's screen")
	_use_skill(&"drone")
	await _wait(0.4)
	_check(await _ask("g.get_tree().get_nodes_in_group('drone').size()") == 1, "the friend sees the drone")
	await _ask("z.despawn_all()")
	# Tending a friend
	me.role.choose(CharacterData.find(&"bunny"))
	await _ask_until("mate.role.data.id == &'bunny'", "Big Bunny Bar shows up")
	await _ask("t.make_bleed()")
	var tend := me.role.data.skills.filter(func(s: SkillData) -> bool: return s.effect and s.effect.resource_path.contains("tend_effect"))[0] as SkillData
	_check(_use_skill(tend.id), tend.display_name)
	await _wait(0.4)
	_check(await _ask("p.wounds.infection") < 36.0 and not await _ask("p.wounds.bleeding"), "looks after the friend next to him: %d%% infected, not bleeding" % await _ask("p.wounds.infection"))
	await _ask("p.wounds.set('infection', 0.0)")
	await _ask("p.health.reset()")


func make_bleed() -> void:
	var p := _game().player
	p.wounds.bleed()
	p.wounds.infection = 40.0


func _use_skill(id: StringName) -> bool:
	var role := _me().role
	var at := role.data.skills.find_custom(func(s: SkillData) -> bool: return s.id == id)
	role.equipped[0] = at
	role._cooldown.fill(0.0)
	return role.use(0)


func _test_down() -> void:
	var me := _me()
	var line := Net.crew.lifeline
	place(me, (_mate() as Player).global_position + Vector3(1.0, 0.1, 0))
	await _wait(0.4)
	me.health.invulnerable = false
	hurt(me, 9999.0)
	await _wait(0.5)
	_check(line.is_down() and GameState.running and not _dead, "with a friend around it isn't over: down, %d seconds left" % line.left)
	_check(await _ask("mate.downed and mate._help.collision_layer != 0"), "the friend sees it and can help")
	await _ask("net.crew.revive(mate)")
	await _wait(0.5)
	_check(not line.is_down() and me.health.health > 10.0 and me.has_control(), "back up with %d health" % me.health.health)
	await _ask_until("not mate.downed", "and the friend sees that, too")
	await _ask("t.hurt(p, 9999.0)")
	await _wait(0.4)
	_check((_mate() as Teammate).downed, "the host goes down")
	Net.crew.revive(_mate())
	await _ask_until("not net.crew.lifeline.is_down()", "and is helped up")
	await _wait(Lifeline.SAFE + 0.3)
	line.fall()
	me.health.health = 0.0
	line.left = 0.05
	await _wait(0.6)
	_check(line.is_out() and me.camera_rig._watched == _mate(), "too late: looks over the friend's shoulder")
	await _ask("g.get_node('/root/Events').day_started.emit(2)")
	await _wait(0.8)
	_check(not line.is_down() and me.health.health > 30.0, "and is back in the morning")


## Leaves and comes back: the pockets are as full as before.
func _test_return(code: String) -> void:
	var me := _me()
	me.role.choose(CharacterData.find(&"affy"))
	me.inventory.clear()
	me.inventory.add(Items.stack(&"scrap", 37))
	var had := me.inventory.count(&"scrap")
	App.to_menu(get_tree())
	await _until(func() -> bool: return get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu" and not App.is_changing(), "the title screen")
	_check(not Net.active, "left the game")
	Net.join(code)
	await _until(func() -> bool: return _game() != null and _game().is_node_ready() and not App.is_changing(), "the town again")
	await _wait(1.0)
	_check(_game().player.role.data != null and _me().inventory.count(&"scrap") == had, "coming back: same character, same pockets (%d scrap)" % _me().inventory.count(&"scrap"))
	await _ask_until("net.headcount() == 2 and net.crew.mates.size() == 1", "and the host has one friend, not two")
	_check(Net.crew.mates.size() == 1, "seen from here as well")


func _test_zombies() -> void:
	var me := _me()
	me.health.invulnerable = true
	var here := Vector3(-60, 0.1, 66)          # the open field
	place(me, here)
	await _ask("t.place(p, Vector3(-60, 0.1, 106))")
	await _wait(0.4)
	var index: int = await _ask("put_zombie('walker', Vector3(%f, 0, %f))" % [here.x + 7, here.z])
	await _wait(0.6)
	var z := Net.horde.zombie(index)
	_check(z.active and z.data.id == &"walker", "a zombie of the host's walks here as well")
	var at: Vector3 = await _ask("net.horde.zombie(%d).global_position" % index)
	_check(z.global_position.distance_to(at) < 0.5, "in the same place (%.2f m off)" % z.global_position.distance_to(at))
	_check(await _ask("net.horde.zombie(%d).player() == mate" % index), "it is after whoever is closer")
	await _wait(1.0)
	_check(z.state_id in [&"chase", &"attack"], "and wants something (%s)" % z.state_id)
	me.health.invulnerable = false
	me.health.reset()
	var health := me.health.health
	await _until(func() -> bool: return me.health.health < health, "a bite")
	_check(me.health.health < health and me.health.health > 0.0, "it bites (%d health left)" % me.health.health)
	var catch := Net.horde.zombie(index)
	if not me.struggle.active():
		me.struggle.grab(catch)
	await _ask_until("net.horde.zombie(%d).state_id == 'grapple'" % index, "it holds on to the guest, at the host's as well")
	await _ask("strike(%d, 60.0)" % index)
	await _until(func() -> bool: return not me.struggle.active(), "to be free")
	_check(not me.struggle.active() and me.wounds.infection < 17.0, "a friend's blow makes it let go before it bites")
	me.health.invulnerable = true
	var kills := GameState.kills
	var xp := me.role.level * 100000 + me.role.xp
	strike(index, 30.0)
	_check(z.health.health <= z.health.max_health - 29.0, "a hit shows at once")
	await _ask_until("net.horde.zombie(%d).health.health < 191.0" % index, "and counts at the host's")
	strike(index, 500.0)
	_check(z.state_id == &"dead", "a kill shows at once")
	await _ask_until("not net.horde.zombie(%d).is_alive()" % index, "and is one at the host's")
	await _wait(0.3)
	_check(GameState.kills == kills + 1 and me.role.level * 100000 + me.role.xp > xp, "it counts for whoever made it")
	_check(await _ask("state.kills") == 0, "and only for them")
	index = await _ask("put_zombie('fresh', Vector3(%f, 0, %f), false)" % [here.x + 12, here.z])
	await _wait(0.5)
	xp = me.role.level * 100000 + me.role.xp
	await _ask("strike(%d, 900.0)" % index)
	await _wait(0.5)
	_check(Net.horde.zombie(index).state_id == &"dead" or not Net.horde.zombie(index).active, "what the host kills falls here")
	_check(GameState.kills == kills + 1 and me.role.level * 100000 + me.role.xp > xp, "worth a little experience, but no kill")
	index = await _ask("put_zombie('walker', Vector3(%f, 0, %f), false)" % [here.x + 1.4, here.z])
	await _wait(0.5)
	place(me, here)
	me.takedown.grab(Net.horde.zombie(index))
	await _ask_until("net.horde.zombie(%d).state_id == 'held' and net.horde.zombie(%d).holder == mate and mate.model.holds()" % [index, index], "a friend can drag one off, seen by the host")
	me.camera_rig.yaw = -PI / 2
	me.input_override = true
	Input.action_press("move_back")
	await _wait(3.0)
	Input.action_release("move_back")
	at = await _ask("net.horde.zombie(%d).global_position" % index)
	_check(me.takedown.dragging and me.global_position.distance_to(here) > 2.0 and at.distance_to(me.global_position) < 1.6, "it comes along (%.1f m, %.1f m from the hands)" % [me.global_position.distance_to(here), at.distance_to(me.global_position)])
	me.takedown.dragging = false
	me.takedown.start(Net.horde.zombie(index))
	await _ask_until("not net.horde.zombie(%d).is_alive()" % index, "and dies there")
	index = await _ask("put_zombie('walker', Vector3(%f, 0, %f), false)" % [here.x + 9, here.z])
	await _wait(0.5)
	Net.horde.zombie(index).freeze(4.0)
	await _ask_until("net.horde.zombie(%d).is_frozen()" % index, "freezing one works from here")
	Net.horde.zombie(index).ignite(4.0)
	await _ask_until("net.horde.zombie(%d).is_burning()" % index, "so does setting it on fire")
	await _ask("z.despawn_all()")
	await _wait(1.0)
	_check(_game().get_node("Zombies").alive_count == 0, "taken away there, gone here")


func _test_specials() -> void:
	var me := _me()
	var here := Vector3(0, 0.1, 30)          # the middle of the street
	place(me, here)
	await _ask("t.place(p, Vector3(0, 0.1, 75))")
	for kind in ZombieData.KINDS:
		var trick := ZombieData.by_number(ZombieData.KINDS.find(kind)).special
		var away := clampf(trick.max_range * 0.85, 5.0, 13.0) if trick else 5.0
		var index: int = await _ask("put_zombie('%s', Vector3(%f, 0, %f))" % [kind, here.x + 1, here.z - away])
		await _ask("net.horde.zombie(%d).set('special_wait', 0.2)" % index)
		var z := Net.horde.zombie(index)
		await _until(func() -> bool: return z.is_alive() and z.data.id == kind, "a " + kind)
		_check(z.is_alive() and z.data.id == kind, "a %s" % kind)
		if z.data.special and z.data.special.kind != SpecialData.Kind.BURST:
			var end := Time.get_ticks_msec() + 9000
			me.camera_rig.yaw += 0.01
			while not (z.state_id == &"special" and z.attack_landed) and Time.get_ticks_msec() < end:
				me.health.reset()
				await get_tree().process_frame
			_check(z.state_id == &"special" and z.attack_landed, "does its trick here as well (%s, at the host's %s)" % [z.state_id, await _ask("[net.horde.zombie(%d).state_id, net.horde.zombie(%d).special_wait, net.horde.zombie(%d).distance_to_player(), net.horde.zombie(%d).can_see_player]" % [index, index, index, index])])
			await _wait(0.4)
		strike(index, 100000.0)
		await _ask_until("not net.horde.zombie(%d).is_alive()" % index, "%s dies" % kind)
		await _ask("z.despawn_all()")
		me.health.reset()
		place(me, here)
		await _wait(0.3)


## A night's worth of them: how far off are they, and how much has to be sent?
func _test_crowd() -> void:
	var me := _me()
	me.health.invulnerable = true
	await _ask("t.crowd(110)")
	await _wait(1.5)
	var manager := _game().get_node("Zombies") as ZombieManager
	_check(manager.alive_count >= 108, "%d zombies arrive" % manager.alive_count)
	var host := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	await _wait(3.0)
	var down := host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA) / 3.0 / 1024.0
	var up := host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) / 3.0 / 1024.0
	_check(down < 40.0 and up < 10.0, "they cost %.1f KB/s down and %.1f KB/s up" % [down, up])
	var worst := 0.0
	var gaps: Array[float] = []
	var places: Dictionary = await _ask("t.places()")
	for index: int in places:
		var z := Net.horde.zombie(index)
		gaps.append(z.global_position.distance_to(places[index]))
		if gaps[-1] > 1.2:
			print("  info %s %.2f m off, %s, %s here and %s there" % [z.data.id, gaps[-1], z.state_id, z.global_position, places[index]])
	gaps.sort()
	worst = gaps[-1]
	print("  info half of them within %.2f m, 95%% within %.2f m" % [gaps[gaps.size() / 2], gaps[int(gaps.size() * 0.95)]])
	_check(worst < 1.6, "none is further off than %.2f m" % worst)
	await _ask("z.despawn_all()")


func crowd(count: int) -> void:
	_game().player.health.invulnerable = true
	for i in count:
		put_zombie("fresh" if i % 4 == 0 else "walker", NavigationServer3D.map_get_closest_point(_game().get_node("Zombies").nav_map, _game().player.global_position + Vector3.FORWARD.rotated(Vector3.UP, i) * (14.0 + i * 0.2)))


func places() -> Dictionary:
	var all := {}
	for z: Zombie in _game().get_node("Zombies").alive_zombies():
		all[z.index] = z.global_position
	return all


func _test_buildings() -> void:
	var me := _me()
	var spot := _clear_spot()
	Net.town.build(&"wood_wall", Transform3D(Basis(), spot))
	await _until(func() -> bool: return structures().size() == 1, "the wall")
	_check(await _ask("t.structures().size()") == 1 and structures().size() == 1, "a wall built here stands on both sides")
	var wall: Structure = structures()[0]
	await _ask("t.structures()[0].health.take_damage(t.blow(120.0))")
	await _wait(0.5)
	var there: float = await _ask("t.structures()[0].health_ratio()")
	_check(wall.health_ratio() < 1.0 and absf(wall.health_ratio() - there) < 0.02, "damage shows (%d%%)" % roundi(wall.health_ratio() * 100.0))
	me.inventory.add(Items.stack(&"wood", 40))
	me.inventory.add(Items.stack(&"scrap", 40))
	wall.repair(me)
	await _ask_until("t.structures()[0].health_ratio() > %f + 0.05" % there, "repairing works from here")
	await _ask("t.structures()[0].health.take_damage(t.blow(99999.0))")
	await _until(func() -> bool: return structures().is_empty(), "the ruins")
	_check(structures().is_empty(), "broken there, gone here")
	me.inventory.clear()
	Net.town.build(&"door", Transform3D(Basis(), spot))
	await _until(func() -> bool: return structures().size() == 1, "the door")
	var door: DoorStructure = structures()[0]
	door.toggle()
	await _until(func() -> bool: return door.is_open, "the door to open")
	_check(await _ask("t.structures()[0].is_open") and door.is_open, "a door opens for everybody")
	var kits := me.inventory.count(&"door")
	door.dismantle(me)
	await _ask_until("t.structures().is_empty()", "taken down here, gone there")
	_check(me.inventory.count(&"door") == kits + 1, "with the kit back in the pocket")
	for id: StringName in [&"generator", &"floodlight", &"turret", &"spikes", &"wire_fence"]:
		var standing := structures().size()
		Net.town.build(id, Transform3D(Basis(), spot + Vector3(standing * 2.5, 0, 0)))
		await _until(func() -> bool: return structures().size() > standing, "the " + id)
	_check(structures().size() == 5 and await _ask("t.structures().size()") == 5, "generator, floodlight, turret, spikes and fence")
	var generator: GeneratorStructure = structures().filter(func(s: Structure) -> bool: return s is GeneratorStructure)[0]
	generator._toggle(me)
	await _wait(1.3)
	var lamp: PoweredStructure = structures().filter(func(s: Structure) -> bool: return s.data.id == &"floodlight")[0]
	_check(generator.running and lamp.live, "the generator lights the lamp on both sides")
	me.inventory.add(Items.stack(&"gas_can"))
	generator._pour(me)
	await _ask_until("t.structures()[0].fuel > 30.0", "gas poured in here arrives there")
	me.inventory.add(Items.stack(&"rifle_ammo", 60))
	var turret: TurretStructure = structures().filter(func(s: Structure) -> bool: return s is TurretStructure)[0]
	await _ask("t.empty_turret()")
	await _wait(0.6)
	_check(turret.gun.rounds == 0, "an empty turret is empty here, too")
	turret.reload(me)
	await _ask_until("t.turret_rounds() > 0", "and can be loaded from here")


## With the keys, on what the other one built: neither side owns anything alone.
func _test_shared_buildings() -> void:
	var me := _me()
	me.health.invulnerable = true
	await _ask("p.health.set('invulnerable', true)")
	await _ask("z.despawn_all()")
	await _ask("t.clear_structures()")
	await _until(func() -> bool: return structures().is_empty(), "an empty lot")
	var spot := Vector3(40, 0, 18)
	me.inventory.clear()
	for theirs: bool in [true, false]:
		var whose := "the host's" if theirs else "the guest's"
		var hands: String = "guest" if theirs else "host"
		for id: StringName in ([&"wood_wall", &"barricade", &"turret", &"generator", &"wood_stairs"] if theirs else [&"wood_wall", &"turret", &"wood_floor"]):
			me.inventory.clear()
			if theirs:
				await _ask("t.host_builds(%s, '%s')" % ["%f, %f" % [spot.x, spot.z], id])
			else:
				Net.town.build(id, Transform3D(Basis(), spot))
			await _until(func() -> bool: return structures().size() == 1 and structures()[0].net_id != 0, "the " + id)
			await _ask_until("t.structures().size() == 1", "%s %s, %s takes it" % [whose, id, hands])
			if theirs:
				place(me, spot + Vector3(0, 0.1, structures()[0].data.size.z * 0.5 + 1.3))
				await use_key(&"dismantle", 1.4)
			else:
				await _ask("t.host_takes_down(%f, %f)" % [spot.x, spot.z])
			await _until(func() -> bool: return structures().is_empty(), "the %s to be gone" % id)
			var kit: int = me.inventory.count(id) if theirs else int(await _ask("p.inventory.count('%s')" % id))
			_check(structures().is_empty() and await _ask("t.structures().is_empty()") and kit > 0, "%s %s taken down by the %s: gone on both sides, kit in the pocket" % [whose, id, hands])
			if not structures().is_empty():
				structures()[0].dismantle(me)
				await _wait(0.4)
	# a turret somebody else built, filled up with the key
	await _ask("t.host_builds(%f, %f, 'turret')" % [spot.x, spot.z])
	await _until(func() -> bool: return structures().size() == 1, "a turret")
	await _ask("t.empty_turret()")
	await _wait(0.5)
	me.inventory.clear()
	me.inventory.add(Items.stack(&"rifle_ammo", 90))
	place(me, spot + Vector3(0, 0.1, 1.7))
	await use_key(&"interact", 1.2)
	await _ask_until("t.turret_rounds() > 0", "the host's turret is loaded by the guest, with the key")
	await _ask("t.clear_structures()")
	await _until(func() -> bool: return structures().is_empty(), "an empty lot")
	await _ask("t.host_builds(%f, %f, 'wood_wall')" % [spot.x, spot.z])
	await _until(func() -> bool: return structures().size() == 1, "a wall")
	await _ask("t.structures()[0].health.take_damage(t.blow(200.0))")
	await _until(func() -> bool: return structures()[0].health_ratio() < 0.9, "the damage")
	me.inventory.clear()
	place(me, spot + Vector3(0, 0.1, 1.5))
	await use_key(&"dismantle", 1.4)
	await _until(func() -> bool: return structures().is_empty(), "the damaged wall to be gone")
	_check(structures().is_empty() and me.inventory.count(&"wood") > 0, "a damaged one is torn down for its wood")
	await _ask("t.clear_structures()")
	await _until(func() -> bool: return structures().is_empty(), "an empty lot")
	# upwards, from here
	spot = Vector3(-9, 0, 53)
	Net.town.build(&"wood_wall", Transform3D(Basis(), spot))
	Net.town.build(&"wood_floor", Transform3D(Basis(), spot + Vector3(0, 2.4, -1)))
	Net.town.build(&"wood_stairs", Transform3D(Basis(), spot + Vector3(0, 0, 1.6)))
	await _until(func() -> bool: return structures().size() == 3, "stairs and a floor")
	_check(structures().size() == 3 and await _ask("t.structures().size()") == 3, "stairs and a floor stand on both sides")
	place(me, spot + Vector3(0, 0.1, 4.2))
	me.camera_rig.yaw = 0.0
	Input.action_press("move_forward")
	await _until(func() -> bool: return me.global_position.y > 2.4, "the top")
	Input.action_release("move_forward")
	await _wait(0.3)
	_check(me.global_position.y > 2.3 and await _ask("mate.global_position.y > 2.3"), "the guest walks up, and the host sees it")
	for s: Structure in structures():
		if not Platforms.is_floor(s):
			s.dismantle(me)
	await _until(func() -> bool: return structures().is_empty(), "the floor to fall")
	_check(structures().is_empty() and await _ask("t.structures().is_empty()"), "nothing holds the floor: down on both sides")


## One chest for everybody, whoever built it.
func _test_shared_chest() -> void:
	var me := _me()
	var screen: InventoryScreen = _game().get_node("InventoryScreen")
	var spot := Vector3(40, 0, 18)
	Net.town.build(&"chest", Transform3D(Basis(), spot))
	await _until(func() -> bool: return structures().size() == 1 and structures()[0].net_id != 0, "a chest")
	var chest: ChestStructure = structures()[0]
	me.inventory.clear()
	me.inventory.add(Items.stack(&"scrap", 30))
	chest.box.open_for(me)
	await _until(func() -> bool: return screen.container == chest.box, "the lid to open")
	me.inventory.transfer(me.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null), chest.box.inventory)
	await _until(func() -> bool: return chest.box.inventory.count(&"scrap") == 30, "the scrap in the chest")
	_check(me.inventory.count(&"scrap") == 0 and await _ask("t.chest().inventory.count('scrap')") == 30, "what the guest puts in is in there for the host")
	screen.close()
	await _ask("t.chest().inventory.add(t.stack('medkit', 2))")
	await _ask("g.get_node('Loot').restock()")
	await _until(func() -> bool: return chest.box.inventory.count(&"medkit") == 2, "the host's medkits")
	_check(chest.box.inventory.count(&"medkit") == 2 and chest.box.inventory.count(&"scrap") == 30, "and the other way round, a morning later too")
	chest.dismantle(me)
	await _wait(0.5)
	_check(structures().size() == 1, "nobody takes a full chest apart")
	var lying := pickup_count()
	await _ask("t.structures()[0].health.take_damage(t.blow(99999.0))")
	await _until(func() -> bool: return structures().is_empty() and pickup_count() == lying + 2, "the contents on the ground")
	_check(structures().is_empty() and pickup_count() == lying + 2 and await _ask("t.pickup_count()") == lying + 2, "smashed: everything lies there for both")


func chest() -> LootContainer:
	return (get_tree().get_first_node_in_group("chest_box") as LootContainer)


func stack(id: StringName, count: int) -> ItemStack:
	return Items.stack(id, count)


func clear_structures() -> void:
	for s: Structure in structures():
		Net.town.broke(s)
		s.take_away()


func host_builds(x: float, z: float, id: StringName) -> void:
	var s := Structure.spawn(get_tree().get_first_node_in_group("structure_root"), Items.get_item(id).structure, Transform3D(Basis(), Vector3(x, 0, z)))
	s.strengthen(_game().player.role)
	Events.structure_built.emit(s)


func host_takes_down(x: float, z: float) -> void:
	var p := _game().player
	p.input_override = true
	place(p, Vector3(x, 0.1, z + structures()[0].data.size.z * 0.5 + 1.3))
	use_key(&"dismantle", 1.4)


## Looks at what stands there and holds a key, like somebody playing.
func use_key(action: StringName, seconds: float) -> void:
	if not structures().is_empty() and action != &"fire":
		await aim_at(structures()[0].global_position + Vector3.UP * minf(structures()[0].data.size.y * 0.5, 1.0))
	await _wait(0.3)
	if not structures().is_empty() and action != &"fire":        # the camera has arrived now
		await aim_at(structures()[0].global_position + Vector3.UP * minf(structures()[0].data.size.y * 0.5, 1.0))
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)
	await _wait(0.1)


func aim_at(target: Vector3) -> void:
	var rig := _game().player.camera_rig
	for i in 14:
		var dir := target - rig.camera.global_position
		rig.yaw = atan2(-dir.x, -dir.z)
		rig.pitch = asin(dir.normalized().y)
		await get_tree().process_frame


func blow(amount: float) -> DamageInfo:
	return DamageInfo.create(amount, DamageInfo.Type.ZOMBIE, _game().player.global_position, Vector3.FORWARD, null)


func empty_turret() -> void:
	for s in structures():
		if s is TurretStructure:
			s.gun.rounds = 0


func turret_rounds() -> int:
	for s in structures():
		if s is TurretStructure:
			return s.gun.rounds
	return -1


func clear_ground() -> void:
	for p in get_tree().get_nodes_in_group("pickup"):
		p.queue_free()


func boxes(there: Vector3i) -> LootContainer:
	for b: LootContainer in get_tree().get_nodes_in_group("loot_container"):
		if b.place() == there:
			return b
	return null


## [searched, item id, how many of it, slots in use]
func box_state(x: int, y: int, z: int, id: StringName) -> Array:
	var b := boxes(Vector3i(x, y, z))
	return [b.searched, id, b.inventory.count(id), b.inventory.slots.filter(func(s: ItemStack) -> bool: return s != null).size()]


func fill_box(x: int, y: int, z: int) -> void:
	var b := boxes(Vector3i(x, y, z))
	b.searched = true
	b.inventory.clear()
	b.inventory.add(Items.stack(&"scrap", 9))
	b.inventory.add(Items.stack(&"medkit", 1))


func grab(x: int, y: int, z: int, id: StringName) -> void:
	var b := boxes(Vector3i(x, y, z))
	b.open_for(_game().player)
	(_game().get_node("InventoryScreen") as InventoryScreen)._take(b.inventory, b.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == id))


## One lot of loot for everybody.
func _test_loot() -> void:
	var me := _me()
	var screen: InventoryScreen = (_game().get_node("InventoryScreen") as InventoryScreen)
	me.inventory.clear()
	await _wait(0.5)
	var lying := get_tree().get_nodes_in_group("pickup").size()
	_check(lying > 5 and await _ask("t.pickup_count()") == lying, "%d things lie around in town, the same for both" % lying)
	var box: LootContainer = get_tree().get_nodes_in_group("loot_container").filter(func(c: LootContainer) -> bool: return not c.searched and not c.has_meta(&"in_car"))[0]
	var at := box.place()
	var where := "%d, %d, %d" % [at.x, at.y, at.z]
	box.open_for(me)
	await _until(func() -> bool: return screen.container == box and box.searched, "the box to open")
	var there: Array = await _ask("t.box_state(%s, 'scrap')" % where)
	var used := box.inventory.slots.filter(func(s: ItemStack) -> bool: return s != null).size()
	_check(there[0] and there[3] == used and there[2] == box.inventory.count(&"scrap"), "a box opened here holds the same there (%d kinds)" % used)
	await _ask("t.fill_box(%s)" % where)
	await _until(func() -> bool: return box.inventory.count(&"scrap") == 9 and box.inventory.count(&"medkit") == 1, "the new contents")
	_check(box.inventory.count(&"medkit") == 1, "what changes there shows while the lid is open here")
	screen._take(box.inventory, box.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"medkit"))
	await _until(func() -> bool: return me.inventory.count(&"medkit") == 1 and box.inventory.count(&"medkit") == 0, "the medkit to change hands")
	_check(box.inventory.count(&"medkit") == 0 and (await _ask("t.box_state(%s, 'medkit')" % where))[2] == 0, "taken here: gone for everybody")
	screen._take(box.inventory, 0)
	await _ask("t.grab(%s, 'scrap')" % where)          # both reach for it at once
	await _wait(0.5)
	_check(me.inventory.count(&"scrap") in [0, 9] and box.inventory.is_empty(), "two hands on the same scrap: one of them has it (%d of 9 here)" % me.inventory.count(&"scrap"))
	var had := me.inventory.count(&"medkit")
	me.inventory.transfer(me.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"medkit"), box.inventory)
	await _until(func() -> bool: return box.inventory.count(&"medkit") == had, "the medkit in the box")
	_check(me.inventory.count(&"medkit") == 0 and (await _ask("t.box_state(%s, 'medkit')" % where))[2] == had, "stored here for the friend")
	screen.close()
	await _wait(0.3)
	await _ask("t.grab(%s, 'medkit')" % where)
	await _until(func() -> bool: return box.inventory.is_empty(), "the empty box")
	_check(box.inventory.is_empty(), "who takes it out: empty here, too")
	await _ask("t.close_inventory()")
	await _ask("t.fill_box(%s)" % where)
	await _until(func() -> bool: return box.inventory.count(&"scrap") == 9, "a full box")
	me.inventory.clear()
	me.inventory.add(Items.stack(&"scrap", 6))
	me.inventory.add(Items.stack(&"wood", 3))
	box.open_for(me)
	await _until(func() -> bool: return screen.container == box, "the box once more")
	screen.store_button.pressed.emit()
	await _until(func() -> bool: return box.inventory.count(&"scrap") == 15, "the scrap in the box")
	_check(me.inventory.count(&"scrap") == 0 and me.inventory.count(&"wood") == 3 and (await _ask("t.box_state(%s, 'scrap')" % where))[2] == 15, "storing what matches works in a shared box")
	screen.take_all()
	await _until(func() -> bool: return not screen.is_open(), "the empty box to close")
	_check(not screen.is_open() and me.inventory.count(&"scrap") == 15 and me.inventory.count(&"medkit") == 1, "taking everything closes it, as when playing alone")
	var car := MotorPool.of(get_tree()).cars[0]
	car.trunk.open_for(me)
	await _until(func() -> bool: return screen.container == car.trunk, "the trunk")
	_check(await _ask("cars[0].trunk.searched and cars[0].trunk.inventory.slots.size() == %d" % car.trunk.inventory.slots.size()), "the trunk of a car as well")
	screen.close()
	var before := get_tree().get_nodes_in_group("pickup").size()
	await _ask("t.zombie_drop()")
	await _until(func() -> bool: return get_tree().get_nodes_in_group("pickup").size() > before, "what a zombie drops")
	_check(get_tree().get_nodes_in_group("pickup").size() > before, "what the dead drop lies there for both")
	await _ask("t.clear_ground()")
	await _until(func() -> bool: return pickup_count() == 0, "an empty street")
	_check(pickup_count() == 0, "and what disappears is gone for both")


func pickup_count() -> int:
	return get_tree().get_nodes_in_group("pickup").filter(func(p: Pickup) -> bool: return not p.is_queued_for_deletion()).size()


func close_inventory() -> void:
	(_game().get_node("InventoryScreen") as InventoryScreen).close()


func zombie_drop() -> void:
	var loot := _game().get_node("Loot") as LootDirector
	for i in 60:
		loot._on_zombie_killed(load("res://resources/zombies/walker.tres"), false, _game().player.global_position + Vector3(3, 0, 3))


## A song put on by one plays for everybody, from the same place.
func _test_music() -> void:
	var there: Jukebox = get_tree().get_nodes_in_group(Jukebox.GROUP)[0]
	there._on_pressed(_me())
	await _until(func() -> bool: return there.is_playing(), "the music")
	await _wait(2.5)
	var host: Array = await _ask("t.songs()")
	var apart := absf(host[2] - there.net_state()[2])
	_check(host[0] == there.title and host[1] and apart < 1.5, "\"%s\" plays for both, %.2f s apart" % [there.title, apart])
	var other: Jukebox = get_tree().get_nodes_in_group(Jukebox.GROUP)[1]
	await _ask("t.press_other()")
	await _until(func() -> bool: return other.queued, "the next song")
	_check(other.queued and there.is_playing(), "the friend's choice comes next, on both sides")


func songs() -> Array:
	return get_tree().get_nodes_in_group(Jukebox.GROUP)[0].net_state()


func press_other() -> void:
	get_tree().get_nodes_in_group(Jukebox.GROUP)[1]._on_pressed(_game().player)


## What friends say can be heard.
func _test_voices() -> void:
	var heard := []
	var hear := func(who: String, line: String, _long: float) -> void: heard.append([who, line])
	Events.spoken.connect(hear)
	place(_me(), _mate().global_position + Vector3(2, 0, 0))
	await _wait(0.4)
	await _ask("net.crew.said('Behind you, idiot.')")
	await _until(func() -> bool: return heard.any(func(h: Array) -> bool: return h[1] == "Behind you, idiot."), "the friend's voice")
	_check(heard.any(func(h: Array) -> bool: return "Hosty" in h[0]), "a friend's line is heard, with the name")
	Events.spoken.disconnect(hear)


## After some steps of the campaign everybody picks one of three, each for themselves.
func _test_finds() -> void:
	var me := _me()
	var screen := _finds_screen()
	screen.automatic = false
	await _ask("t._finds_screen().set('automatic', false)")
	await _ask("t.skip_to('strip')")
	await _until(func() -> bool: return _game().story.current().id == &"strip", "the strip")
	_check(me.boons.hand.is_empty(), "nothing to take from the first steps")
	await _ask("g.story.finish()")
	await _until(func() -> bool: return screen.is_open(), "the lessons after the yard")
	_check(screen.is_open() and me.boons.hand.size() == 3, "the yard is done: three lessons here")
	await _ask_until("t._finds_screen().is_open() and p.boons.hand.size() == 3", "and three at the host's")
	_check(not get_tree().paused, "the town goes on meanwhile")
	var first := me.boons.hand.duplicate()
	_tap(KEY_R)
	await _wait(0.2)
	_check(me.boons.rerolled and me.boons.hand != first and screen.is_open(), "R shows three others")
	first = me.boons.hand.duplicate()
	_tap(KEY_R)
	await _wait(0.2)
	_check(me.boons.hand == first, "once")
	_click(screen._cards.get_child(1))
	await _wait(0.3)
	_check(not screen.is_open() and me.boons.owned.get(first[1].id, 0) == 1 and me.has_control(), "a click takes the second one")
	_check(await _ask("t._finds_screen().is_open()"), "the host still has all the time in the world")
	await _ask("t._tap(%d)" % KEY_1)
	await _ask_until("not t._finds_screen().is_open() and p.boons.owned.size() == 1", "and takes the first one")
	await _ask_until("mate.boons.owned.get('%s', 0) == 1" % first[1].id, "who sees what the friend learned")
	# Down when it is done. One of the lessons is worth a life, and gone afterwards.
	var spare := int(first[1].id == &"not_today")
	if spare:
		hurt(me, 9999.0)
		_check(not me.health.is_dead() and not me.boons.owned.has(&"not_today"), "that lesson is worth one life")
	hurt(me, 9999.0)
	await _until(func() -> bool: return Net.crew.lifeline.is_down(), "going down")
	await _ask("t.dawn(3)")
	await _until(func() -> bool: return not Net.crew.lifeline.is_down(), "getting up")
	teach(2)
	await _until(func() -> bool: return screen.is_open(), "the second lesson")
	_check(screen.is_open(), "down at dawn: back up, and three lessons as well")
	# Hurt while choosing
	me.health.invulnerable = false
	Net.crew.lifeline._safe = 0.0
	hurt(me, 9999.0)
	await _wait(0.3)
	_check(Net.crew.lifeline.is_down() and not screen.is_open(), "down while choosing: the choice waits")
	await _ask("net.crew.revive(mate)")
	await _until(func() -> bool: return screen.is_open(), "the choice again")
	_check(screen.is_open() and me.boons.hand.size() == 3, "helped up: there it is again")
	_tap(KEY_2)
	await _wait(0.2)
	_check(not screen.is_open(), "2 takes the second one")
	# Two with the backpack open
	_game().get_node("InventoryScreen").open()
	await _ask("t._finds_screen().close_and_take()")
	teach(3)
	teach(4)
	await _wait(4.0)
	_check(not screen.is_open(), "it waits until the backpack is shut")
	_game().get_node("InventoryScreen").close()
	await _until(func() -> bool: return screen.is_open(), "the third choice")
	screen.pick(0)
	await _until(func() -> bool: return screen.is_open(), "the fourth choice")
	screen.pick(0)
	await _wait(0.2)
	var count := 0
	for id: StringName in me.boons.owned:
		count += me.boons.owned[id]
	_check(count == 4 - spare and me.boons.pending.is_empty(), "four lessons, four picks (%d)" % count)


func _finds_screen() -> BoonScreen:
	return _game().get_node("BoonScreen") as BoonScreen


## A lesson that comes with a step of the campaign.
func teach(number: int) -> void:
	_game().player.boons.learn(number)


func dawn(day: int) -> void:
	_game().clock.day = day
	Events.day_started.emit(day)
	_game().spawner.stop()


func _click(on: Control) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = on.get_global_rect().get_center() * get_viewport().get_final_transform().get_scale()
		event.global_position = event.position
		Input.parse_input_event(event)


func _tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)


func _test_items() -> void:
	var me := _me()
	await _ask("t.clear_ground()")
	await _until(func() -> bool: return pickup_count() == 0, "an empty street")
	me.inventory.clear()
	me.inventory.add(Items.stack(&"medkit", 2))
	me.drop_slot(me.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null))
	_check(pickups(&"medkit") == 1, "dropped two medkits")
	await _ask_until("t.pickups(&'medkit') == 1", "the friend sees them on the ground")
	var had: int = await _ask("p.inventory.count(&'medkit')")
	await _ask("take_pickup(&'medkit')")
	await _wait(0.4)
	_check(await _ask("p.inventory.count(&'medkit')") == had + 2 and pickups(&"medkit") == 0, "and takes them: gone here")
	await _ask("p.inventory.add(items.stack(&'bandage', 3))")
	await _ask("t.drop_item(&'bandage')")
	await _until(func() -> bool: return pickups(&"bandage") == 1, "a gift")
	take_pickup(&"bandage")
	await _wait(0.4)
	_check(me.inventory.count(&"bandage") > 0 and await _ask("t.pickups(&'bandage')") == 0, "a gift from the friend")
	me.inventory.clear()
	me.inventory.add(Items.stack(&"revolver"))
	await _ask("t.leave_ammo('%s')" % me.inventory.slots[0].item.weapon.ammo_type)
	await _wait(0.4)
	place(me, (Net.crew.mates.values()[0] as Teammate).global_position + Vector3(0, 0, 0.9))
	await _until(func() -> bool: return me.inventory.count(me.inventory.slots[0].item.weapon.ammo_type) == 8, "the cartridges")
	_check(me.inventory.count(me.inventory.slots[0].item.weapon.ammo_type) == 8 and await _ask("t.pickup_count()") == 0, "ammunition put down for a friend is theirs by walking over it, once")
	me.pointer.show_mark(me, 0, me.global_position + Vector3(4, 0, 0), "")
	me.pointer.pointed.emit(me.global_position + Vector3(4, 0, 0), "Crate")
	await _ask_until("t.marks_of_friends() == 1", "the friend sees what is pointed at")


func leave_ammo(id: String) -> void:
	var p := _game().player
	p.inventory.clear()
	p.inventory.add(Items.stack(StringName(id), 8))
	p.drop_slot(p.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null))


func marks_of_friends() -> int:
	return Waypoint.all(get_tree()).filter(func(w: Waypoint) -> bool: return w.label.ends_with(": Crate")).size()


func drop_item(id: StringName) -> void:
	var p := _game().player
	p.drop_slot(p.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == id))


func _test_cars() -> void:
	var me := _me()
	var pool := MotorPool.of(get_tree())
	var index := pool.cars.find_custom(func(c: Vehicle) -> bool: return c.data.id != &"police")
	var car := pool.cars[index]
	place(me, car.global_position + car.global_basis.x * 2.5)
	await _wait(0.4)
	car.do_for_friend(&"fuel", 0.0)
	car._do(&"fuel", 30.0)
	await _wait(0.4)
	car.enter(me)
	await _until(func() -> bool: return me.vehicle == car, "a seat")
	_check(me.vehicle == car and car.driver == me and await _ask("cars[%d].driver == mate" % index), "behind the wheel, on both sides")
	var from := car.global_position
	Input.action_press("move_forward")
	await _wait(1.6)
	Input.action_release("move_forward")
	await _wait(0.3)
	var there: Vector3 = await _ask("cars[%d].global_position" % index)
	_check(car.global_position.distance_to(from) > 3.0 and there.distance_to(from) > 3.0, "it drives: %.1f m here, %.1f m there" % [car.global_position.distance_to(from), there.distance_to(from)])
	Input.action_press("jump")
	await _wait(1.6)
	Input.action_release("jump")
	await _ask("cars[%d].enter(p)" % index)
	await _wait(0.5)
	_check(car.riders.size() == 1 and car.riders[0] == _mate() and await _ask("p.vehicle == cars[%d]" % index), "the friend rides along")
	var hull := car.hull
	await _ask("cars[%d].hurt(20.0)" % index)
	await _wait(0.4)
	_check(car.hull < hull and absf(float(await _ask("cars[%d].hull" % index)) - car.hull) < 0.5, "a dent on one side is one on the other")
	_check(car.leave(true), "getting out")
	await _wait(0.4)
	_check(me.vehicle == null and car.driver == null and await _ask("cars[%d].driver == null and p.vehicle == cars[%d]" % [index, index]), "the friend is still in it")
	await _ask("cars[%d].leave(true)" % index)
	await _wait(0.4)
	_check(car.inside().is_empty() and await _ask("p.vehicle == null and p.has_control()"), "and gets out, too")
	await _ask("cars[%d].enter(p)" % index)
	await _until(func() -> bool: return car.driver == _mate(), "the friend at the wheel")
	place(me, car.global_position + car.global_basis.x * 2.5)
	car.enter(me)
	await _wait(0.5)
	_check(car.riders.has(me) and me.vehicle == car, "now the other way round")
	await _ask("cars[%d].hurt(99999.0)" % index)
	await _wait(0.5)
	_check(car.burning(), "it burns here as well")
	me.health.reset()
	await _wait(Vehicle.FUSE + 0.6)
	_check(car.wrecked and me.vehicle == null and me.health.health < me.health.max_health and await _ask("cars[%d].wrecked and p.vehicle == null" % index), "and blows up with everybody in it (%d health left)" % me.health.health)


func _test_clock() -> void:
	var clock := _game().clock
	var heard := []
	Events.night_started.connect(func(day: int) -> void: heard.append("night %d" % day))
	Events.day_started.connect(func(day: int) -> void: heard.append("day %d" % day))
	await _ask("t.set_clock(1, 14.0)")
	await _wait(1.2)
	_check(absf(clock.hour - 14.0) < 0.2 and not clock.is_night, "the host's clock (%s)" % clock.clock_text())
	await _ask("t.set_clock(1, 19.97)")
	await _ask("t.let_run(true)")
	await _until(func() -> bool: return clock.is_night, "night")
	await _wait(1.0)
	_check("night 1" in heard and clock.is_night, "night falls for everybody")
	_check(await _ask("g.spawner.residents.most(1) > g.spawner.config.residents[1]"), "more of them walk about, with two to hunt")
	await _ask("t.set_clock(2, 5.99)")
	await _until(func() -> bool: return not clock.is_night, "dawn")
	_check("day 2" in heard, "and the sun comes up")
	await _wait(0.8)
	_check(GameState.wave == 1 and await _ask("state.wave") == 1, "one night survived, for both")
	await _ask("t.let_run(false)")
	await _ask("t.quiet()")


func set_clock(day: int, hour: float) -> void:
	_game().clock.set_time(day, hour)


func let_run(on: bool) -> void:
	_game().clock.running = on
	_game().spawner.set_physics_process(on)
	_game().spawner.phase = WaveSpawner.Phase.RESTING if on else WaveSpawner.Phase.STOPPED


## The whole campaign, with the guest doing every step that a guest can do.
func _test_story() -> void:
	var game := _game()
	var story := game.story
	var me := _me()
	await _wait(0.5)
	_check(story.step == await _ask("g.story.step") and story.current() != null, "same chapter: %s" % story.current().id)
	var tape: NoteData = NoteData.all().filter(func(n: NoteData) -> bool: return n.id == &"tape_1")[0]
	story._open_note(tape)
	close_journal()
	await _ask_until("g.story.found.has(&'%s')" % tape.id, "a page found here is in the host's journal")
	var xp := me.role.level * 100000 + me.role.xp
	for i in story.chapters.size():
		var c := story.current()
		if c.kind == ChapterData.Kind.LEAVE:
			break
		match c.kind:
			ChapterData.Kind.READ:
				story._open_note(c.note)
				close_journal()
			ChapterData.Kind.LOOK:
				await _ask("t.hold_on()")
			ChapterData.Kind.MAKE:
				Events.item_crafted.emit(c.items[0])
			ChapterData.Kind.QUIET:
				for n in c.count:
					await _stab()
			ChapterData.Kind.REST:
				await _ask("t.sleep_well()")
			ChapterData.Kind.BUILD:
				place(me, story._way.global_position)
				me.inventory.clear()
				for id: StringName in c.needs:
					me.inventory.add(Items.stack(id, c.needs[id]))
				story._spots[0].interacted.emit(me)
				await _until(func() -> bool: return story.held() >= 0.0, "the hammering to start for " + c.id)
				_check(await _ask("g.story.given.wood") == c.needs[&"wood"] and me.inventory.count(&"wood") == 0, "%s: what the guest brings counts" % c.id)
				await _ask("t.hold_on()")
			ChapterData.Kind.HOLD:
				place(me, story._way.global_position)
				story._spots[0].interacted.emit(me)
				await _until(func() -> bool: return story.held() >= 0.0, "the host to start " + c.id)
				await _ask_until("g.story.held() > 0.0", "%s: started from here, and it counts" % c.id)
				await _ask("t.hold_on()")
			ChapterData.Kind.CHOICE:
				story._spots[0].interacted.emit(me)
			_:
				story._spots[0].interacted.emit(me)
		await _until(func() -> bool: return story.step == i + 1, "the end of " + c.id)
		if story.step != i + 1:
			break
		close_journal()
		if c.stage > 0:
			await _wait(0.6)
			_check(Tower.current(get_tree()).built == c.stage and await _ask("t.tower()") == c.stage, "%s: the tower is as high for both" % c.id)
		if c.opens > 0:
			await _wait(0.2)
			_check(Sectors.current(get_tree()).open == c.opens and await _ask("t.open_sectors()") == c.opens, "%s: sector %d is open for both" % [c.id, c.opens])
	_check(story.current().kind == ChapterData.Kind.LEAVE and await _ask("g.story.step") == story.step, "the whole campaign together, %d steps" % story.step)
	_check(story.choices.size() == 2 and await _ask("g.story.choices.size()") == 2, "what the guest chose counts for both")
	await _wait(1.6)
	_check(me.role.legends.size() >= 6 and await _ask("p.role.legends.size()") == me.role.legends.size(), "%d legends for each" % me.role.legends.size())
	_check(me.role.level * 100000 + me.role.xp > xp, "with experience for everybody")
	await _ask("z.despawn_all()")
	story._spots[0].interacted.emit(me)
	await _until(func() -> bool: return not GameState.running, "the end")
	_check(not GameState.running and not await _ask("state.running"), "one is at the top, everybody is over")
	await _until(func() -> bool: return game.get_node("GameOver").root_control.visible, "the ending")
	_check(game.get_node("GameOver").root_control.visible, "the ending shows here, too")


## What the town does by itself has to look the same for everybody.
func _test_odd() -> void:
	var odd := _game().story.odd
	var me := _me()
	await _ask("t.skip_to(&'strip')")
	await _until(func() -> bool: return _game().story.current().id == &"strip", "the strip")
	await _ask("g.story.odd._seal_one()")
	await _until(func() -> bool: return odd.seals.size() == 1, "a door to be gone")
	_check(odd.seals.size() == 1 and await _ask("g.story.odd.seals[0].global_position.distance_to(Vector3%s) < 0.1" % odd.seals[0].global_position), "the same door is bricked up for both")
	await _ask("g.story.odd._send_crate()")
	var crates := func() -> Array: return get_tree().get_nodes_in_group("loot_container").filter(func(b: LootContainer) -> bool: return b.has_meta(&"crate"))
	await _until(func() -> bool: return crates.call().size() == 1, "a crate")
	_check(crates.call().size() == 1, "a crate falls for both")
	await _ask("g.story.odd.make(&'ask', [1])")
	await _until(func() -> bool: return not odd.demand.is_empty(), "the shelf")
	me.inventory.add(Items.stack(&"water", 2))
	var water := me.inventory.count(&"water")
	odd._pay(me)
	await _until(func() -> bool: return odd.demand.is_empty(), "thanks")
	_check(odd.demand.is_empty() and me.inventory.count(&"water") == water - 2 and await _ask("g.story.odd._gift"), "the guest pays, and the host knows")
	await _ask("g.story.odd.make(&'marked', [true])")
	await _until(func() -> bool: return odd.marked, "the day to be marked")
	_check(_game().spawner.manager.marked, "they know, here as well")
	await _ask("g.story.odd.make(&'marked', [false])")


## A quiet kill, made here.
func _stab() -> void:
	var before: float = await _ask("g.story.held()")
	Events.quiet_kill.emit()
	await _until(func() -> bool: return _game().story.held() != before, "a quiet kill to count")


func sleep_well() -> void:
	Events.slept.emit()


func hold_on() -> void:
	var story := _game().story
	story._held = story.current().hold_seconds
	story._physics_process(0.01)


func tower() -> int:
	return Tower.current(get_tree()).built


func open_sectors() -> int:
	return Sectors.current(get_tree()).open


func skip_to(id: StringName) -> void:
	var story := _game().story
	while story.current() and story.current().id != id:
		story.finish()


func close_journal() -> void:
	if _game().get_node("Journal").is_open():
		_game().get_node("Journal").close()


## The door of a shelter, sleeping, and a chair that is broken up.
func _test_shelter() -> void:
	var me := _me()
	var home: Shelter = get_tree().get_first_node_in_group(Shelter.GROUP)
	var was := home.is_open
	home._use.interacted.emit(me)
	await _until(func() -> bool: return home.is_open != was, "the door")
	await _wait(0.3)
	_check(await _ask("t.shelter_open(%d)" % home.index) == home.is_open, "a shelter's door moves for both")
	if home.is_open:
		Net.town.shelter_door(home.index, false)
		await _until(func() -> bool: return not home.is_open, "the door to shut")
	place(me, home.global_position + Vector3.UP * 0.1)
	await _ask("t.place(p, Vector3(%f, 0.1, %f))" % [home.global_position.x + 0.6, home.global_position.z])
	await _ask("t.set_clock(2, 19.97)")
	await _ask("t.let_run(true)")
	await _until(func() -> bool: return _game().clock.is_night, "night")
	await _ask("z.despawn_all()")
	await _wait(0.8)
	_check(Shelter.trouble(get_tree()) == "", "both inside, the door is shut: they can sleep (%s)" % Shelter.trouble(get_tree()))
	home.lie_down()
	await _ask_until("g.clock.hurrying", "the guest lies down, and time races for the host")
	await _until(func() -> bool: return not _game().clock.is_night, "the morning")
	_check(not _game().clock.is_night, "they wake up in the morning")
	await _ask("t.let_run(false)")
	await _ask("t.quiet()")
	var chair := Breakables.of(get_tree()).all[0]
	Net.town.taken(chair.index)
	await _ask_until("t.is_taken(%d)" % chair.index, "furniture broken up here is gone there")


func shelter_open(index: int) -> bool:
	return get_tree().get_nodes_in_group(Shelter.GROUP).filter(func(s: Shelter) -> bool: return s.index == index)[0].is_open


func is_taken(index: int) -> bool:
	return Breakables.of(get_tree()).all[index].gone


## Everybody down: over for both. Then the host starts again and takes the visitor along.
func _test_the_end() -> void:
	await _ask("t.quiet()")
	_dead = false
	_me().health.invulnerable = false
	await _ask("p.health.set('invulnerable', false)")
	_me().role._cheated = 9                      # nothing saves them a second time
	await _ask("p.role.set('_cheated', 9)")
	hurt(_me(), 9999.0)
	await _wait(0.4)
	_check(not _dead, "one down: it goes on")
	await _ask("t.hurt(p, 9999.0)")
	await _until(func() -> bool: return _dead, "the end")
	_check(_dead and not GameState.running and not await _ask("state.running"), "nobody left standing: over for both")
	await _wait(2.4)
	_check(_game().get_node("GameOver").root_control.visible, "and the screen says so")
	var old := _game()
	await _ask("t.again()")
	await _until(func() -> bool: return _select() != null and is_instance_valid(_game()), "the new run")
	_check(not is_instance_valid(old) and _select() != null and Net.guest, "the host starts over and everybody comes along")
	await _pick(&"rick")
	await _until(func() -> bool: return Net.crew.mates.size() == 1, "the host again")
	_check(Net.headcount() == 2 and _me().global_position.distance_to(_mate().global_position) < 6.0, "together again")


func again() -> void:
	App.new_run(get_tree())
	await _until(func() -> bool: return _select() != null, "the choice of character")
	await _pick(&"tdog")
	quiet()


## What does a friend cost? Processor time per frame at 60 fps, on both computers, alone and together.
func _test_cost() -> void:
	var me := _me()
	if DisplayServer.get_name() != "headless":
		await _test_picture_cost()
		return
	var t := Time.get_ticks_usec()
	Net.keep_character()
	print("  info handing the character to the host: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	print("  info the host packs the world for a newcomer: %.1f ms" % await _ask("t.time_packing()"))
	place(me, Vector3(0, 0.1, 30))
	await _ask("t.place(p, Vector3(-1.2, 0.1, 25.5))")
	me.health.invulnerable = true
	await _ask("p.health.set('invulnerable', true)")
	var most := 22.0                          # milliseconds a frame may take, and
	var least := 54.0                         # how many a second there have to be
	for horde in [0, 45, 46]:               # 46: the same crowd, but both fight
		if horde == 46:
			await _ask("t.fight()")
			fight()
		elif horde > 0:
			await _ask("t.crowd(%d)" % horde)
			await _wait(1.0)
		_question.rpc_id(1, 9000 + horde, "t.start_measuring()")
		var here := await measure()
		await _ask_until("not t.measured.is_empty()", "the host's numbers", 25.0)
		var there: Dictionary = await _ask("t.measured")
		var what: String = {0: "standing around", 45: "45 zombies", 46: "45 zombies, both shooting"}[horde]
		if horde == 0 and there.cpu_ms > IDLE_COST:
			most = 150.0
			least = 7.0
			print("  info this computer is too slow to judge the frame rate (%.1f ms doing nothing, the limits are for %.1f): only looking for something badly wrong" % [there.cpu_ms, IDLE_COST])
		_check(here.fps > least and here.cpu_ms < most, "%s, guest: %.0f fps, %.1f ms of processor time a frame, longest %.0f ms" % [what, here.fps, here.cpu_ms, here.worst_ms])
		_check(there.fps > least and there.cpu_ms < most, "%s, host: %.0f fps, %.1f ms of processor time a frame, longest %.0f ms" % [what, there.fps, there.cpu_ms, there.worst_ms])


func fight() -> void:
	var p := _game().player
	p.health.invulnerable = true
	p.inventory.add(Items.stack(&"rifle", 1))
	p.inventory.add(Items.stack(&"rifle_ammo", 400))
	p.weapons.equip(p.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"rifle"))
	Input.action_press("move_forward")
	Input.action_press("fire")


func time_packing() -> float:
	var t := Time.get_ticks_usec()
	var _packed := var_to_bytes(RunState.capture_world(_game())).compress(FileAccess.COMPRESSION_DEFLATE)
	return (Time.get_ticks_usec() - t) / 1000.0


## The same view with and without the friend in it.
func _test_picture_cost() -> void:
	var me := _me()
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	me.health.invulnerable = true
	await _ask("p.health.set('invulnerable', true)")
	place(me, Vector3(0, 0.1, 30))
	await _ask("t.place(p, Vector3(1.0, 0.1, 25.5))")
	me.camera_rig.yaw = 0.0
	for hour: float in [14.0, 23.0]:
		await _ask("t.set_clock(1, %f)" % hour)
		await _ask("p.flashlight.set_on(%s)" % (hour > 20.0))
		await _wait(3.0)
		for there: bool in [true, false, true, false]:
			_mate().position.y = 0.0
			_mate().process_mode = PROCESS_MODE_INHERIT if there else PROCESS_MODE_DISABLED
			_mate().visible = there
			_mate().flashlight.visible = there and hour > 20.0
			var gpu := 0.0
			for i in 6:
				await RenderingServer.frame_post_draw
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(view) if i > 1 else 0.0
			print("  info %d h, friend %s: %.0f ms, %d draws, %d triangles, quality %s x%.2f" % [hour, "there" if there else "gone", gpu / 4.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Graphics.NAMES[Graphics.level()], get_viewport().scaling_3d_scale])


var measured := {}


func start_measuring() -> void:
	measured = {}                     # not the ones from before
	measured = await measure()


func measure() -> Dictionary:
	Engine.max_fps = 60
	await _wait(0.5)
	var worst := 0.0
	var ticks := _cpu()
	var frames := Engine.get_process_frames()
	var last := Time.get_ticks_usec()
	var began := last
	for i in 300:
		await get_tree().process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
	frames = Engine.get_process_frames() - frames
	return {"fps": frames * 1000000.0 / (last - began), "worst_ms": worst, "cpu_ms": (_cpu() - ticks) * 10.0 / frames}


## Hundredths of a second this process has kept processors busy.
func _cpu() -> int:
	var words := FileAccess.open("/proc/self/stat", FileAccess.READ).get_line().get_slice(") ", 1).split(" ")
	return words[11].to_int() + words[12].to_int()


## Not a test: pictures of what playing together looks like. Needs a window.
func _take_pictures() -> void:
	var me := _me()
	var here := Vector3(0, 0.1, 30)
	place(me, here)
	me.role.choose(CharacterData.find(&"rick"))
	me.health.invulnerable = true
	await _ask("p.health.set('invulnerable', true)")
	await _ask("t.set_clock(1, 15.0)")
	await _ask("z.despawn_all()")
	await _ask("t.place(p, Vector3(-1.2, 0.1, 25.5))")
	me.camera_rig.yaw = 0.0
	me.camera_rig.pitch = -0.05
	await _picture("friend")
	await _ask("t.show_off()")
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://skill.png")
	_game().get_node("HUD").find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.has_method("toggle"))[0].toggle()
	await _picture("map")
	_game().get_node("HUD").find_children("*", "Control", true, false).filter(func(c: Control) -> bool: return c.has_method("toggle"))[0].toggle()
	await _ask("p.health.set('invulnerable', false)")
	await _ask("t.hurt(p, 9999.0)")
	place(me, Vector3(-0.6, 0.1, 27.0))
	await _wait(1.5)
	await _picture("friend_down")
	Net.crew.revive(_mate())
	await _wait(2.0)
	me.health.invulnerable = false
	hurt(me, 9999.0)
	await _wait(1.0)
	await _picture("me_down")


## The host: a skill that lasts and a bottle in the air.
func show_off() -> void:
	var p := _game().player
	var lasting := p.role.data.skills.find_custom(func(s: SkillData) -> bool: return s.duration > 3.0)
	p.role.skill_used.emit(lasting, 30.0)
	await _wait(1.0)
	p.item_use.thrown.emit(&"molotov", p.get_shoulder_position(), Vector3(4, 5, -3))


func _picture(called: String) -> void:
	await _wait(2.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % called)
	print("  info saved ", ProjectSettings.globalize_path("user://%s.png" % called))


# ---------------------------------------------------------------- small things

func _clear_spot() -> Vector3:
	return _me().global_position + Vector3(3, 0, 3)


func _aim_flat(at: Vector3) -> void:
	var dir := at - _me().global_position
	_me().camera_rig.yaw = atan2(-dir.x, -dir.z)


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _wait(0.06)


func _pick(who: StringName) -> void:
	var select := _select()
	await _wait(0.3)
	select._chosen = select._cards.filter(func(c: CharacterCard) -> bool: return c.data.id == who)[0]
	select.start()
	await _wait(0.3)


func _select() -> CanvasLayer:
	var g := _game()
	var s := g.get_node_or_null("CharacterSelect") as CanvasLayer if g and g.is_node_ready() and not App.is_changing() else null
	return s if s and s.visible else null


func _game() -> Game:
	return get_tree().current_scene as Game


func _me() -> Player:
	return _game().player


func _mate() -> Teammate:
	return Net.crew.mates.get(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _until(done: Callable, what: String) -> bool:
	var end := Time.get_ticks_msec() + patience * 1000.0
	while not done.call():
		if Time.get_ticks_msec() > end:
			_check(false, "waited for %s in vain" % what)
			return false
		await get_tree().process_frame
	return true
