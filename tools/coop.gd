## Two or three copies of the game play a zone together, each with a bot, and compare what they see.
## -- host:<file>:<zone>[:relay address]   -- join:<file>   -- late:<file>   (see tools/coop.sh)
extends Node

const FAST := 6.0
var fails: Array[String] = []
var role := ""
var checks := 0
var _worst := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()[0].split("|")
	role = a[0]
	Game.testing = true
	Stun.servers.clear()                 # nothing here goes out into the real internet
	MeetingPoint.boards.clear()
	Engine.time_scale = FAST
	Engine.physics_ticks_per_second = int(60 * FAST)
	Engine.max_physics_steps_per_frame = 32
	Engine.max_fps = 60
	var main: Node = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	Net.join_failed.connect(func(why: String) -> void:
		fails.append("couldn't join: " + why)
		_end())
	get_tree().create_timer(float(OS.get_environment("COOP_TIME") if OS.has_environment("COOP_TIME") else "105"), true, false, true).timeout.connect(func() -> void:
		fails.append("took too long")
		_end())
	if role == "host":
		await _host(a[1], int(a[2]), a[3] if a.size() > 3 else "")
	else:
		await _join(a[1])
	_end()


func _end() -> void:
	print("%s: %s   %d comparisons, dead at most %.1f m apart" % [role, "OK" if fails.is_empty() else "FAILED: " + "; ".join(fails), checks, _worst])
	Net.leave()
	get_tree().quit(0 if fails.is_empty() else 1)


func real(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func until(what: String, f: Callable, most := 20.0) -> bool:
	while not f.call():
		await real(0.1)
		most -= 0.1
		if most <= 0.0:
			fails.append("never: " + what)
			return false
	return true


func _host(file: String, zone: int, relay: String) -> void:
	Game.character = &"rick"
	if not Net.host(JoinCode.read_relay(relay) if relay != "" else {}):
		fails.append("no port")
		return
	Game.start(0)
	await until("code", func() -> bool: return Net.code != "")
	var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	f.store_string("%s\n127.0.0.1:%d" % [Net.code, Net.port])
	f.close()
	DirAccess.rename_absolute(file + ".tmp", file)
	print("host: code ", Net.code, " door ", Net.door)
	if not await until("friend in the Yard", func() -> bool: return Net.headcount() == 2 and not Game.world.friends.is_empty() and Game.world.friends.values()[0].heard):
		return
	Game.run.scrap = 60
	for z in zone:
		Game.run.hours[z] = true
	Game.update()
	Net.ask("build", ["bench"])
	await real(0.5)
	Net.ask("start", [zone])
	await real(0.5)
	if Game.world.zone != Game.YARD:
		fails.append("went in without the friend at the gate")
	Game.world.player.position = Yard.GATES[zone] + Vector3(0, 0.1, 3)
	await real(1.0)
	Net.ask("start", [zone])
	await until("into the zone", func() -> bool: return Game.world and Game.world.zone == zone and Net.headcount() == 2)
	var b := Bot.new()
	add_child(b)
	b.attach(Game.world)
	b.tough = true
	var w := Game.world
	_compare_often()
	_late_when_solved(file)
	var out := await b.play(1)
	if not out or not w.st.hour:
		fails.append("host's bot didn't get out")
	print("host: zone over in %d s, %d deaths, %d kills, friends %d, stuck %d" % [w.st.clock, w.st.count.deaths, w.st.count.kills, w.friends.size(), b.stats.stuck])
	b.queue_free()
	await real(1.0)
	Game.travel(Game.YARD)
	await until("all home", func() -> bool: return Game.world and Game.world.zone == Game.YARD and Net.headcount() == Net.roster.size())
	await real(1.0)
	_final.rpc(Game.run)
	await real(1.0)


func _late_when_solved(file: String) -> void:
	await until("first puzzle", func() -> bool: return Game.world and Game.world.plan and Game.world.st.solved.count(true) > 0, 80.0)
	FileAccess.open(file + ".late", FileAccess.WRITE).store_string("now")


func _compare_often() -> void:
	while is_inside_tree() and Game.world and Game.world.plan and not Game.world.over:
		await real(1.5)
		if Game.world and Game.world.plan and not Game.world.maze.shifting() and not Game.world.over:
			var h := {}
			for d: Dead in Game.world.horde.all.values():
				if d.is_up():
					h[d.id] = d.position
			var st := Game.world.st
			_same.rpc(Game.world.serial, {"phase": st.phase, "open": Game.world.plan.open, "solved": st.solved, "riddles": st.riddles, "taken": st.taken.keys(), "read": st.read.keys(), "lanterns": st.lanterns.keys(), "vault": st.vault, "hour": st.hour, "bags": st.bags}, h, Game.world.player.position)


@rpc("authority", "reliable")
func _same(serial: int, st: Dictionary, h: Dictionary, host_at: Vector3) -> void:
	var w := Game.world
	if w == null or w.serial != serial or not w.caught_up or w.plan == null or w.maze.shifting():
		return
	checks += 1
	for k: String in st:
		var mine: Variant = w.plan.open if k == "open" else w.st[k].keys() if k in ["taken", "read", "lanterns"] else w.st[k]
		var his: Variant = st[k]
		if mine is Array and k in ["taken", "read", "lanterns"]:
			mine.sort()
			his.sort()
		if str(mine) != str(his):
			fails.append("%s differs: %s here, %s at the host" % [k, str(mine).left(90), str(his).left(90)])
	var missing := 0
	for id: int in h:
		var d: Dead = w.horde.all.get(id)
		if d == null:
			missing += 1
		else:
			_worst = maxf(_worst, d.position.distance_to(h[id]))
	if missing > 2:
		fails.append("%d of %d dead aren't here" % [missing, h.size()])
	if w.friends.has(1) and w.friends[1].heard and w.friends[1].position.distance_to(host_at) > 4.0 and w.friends[1].state == Player.UP:
		_far += 1
		if _far > 3:
			fails.append("the host stands %.1f m from where they are" % w.friends[1].position.distance_to(host_at))
	else:
		_far = 0
var _far := 0
var _done := false


@rpc("authority", "reliable")
func _final(run: Dictionary) -> void:
	if str(run) != str(Game.run):
		for k: String in run:
			if str(run[k]) != str(Game.run.get(k)):
				fails.append("the run differs: %s %s / %s" % [k, str(run[k]).left(80), str(Game.run.get(k)).left(80)])
	_done = true


func _join(file: String) -> void:
	Game.character = &"gob" if role == "join" else &"moist"
	await until("the code", func() -> bool: return FileAccess.file_exists(file + (".late" if role == "late" else "")), 90.0)
	var words := FileAccess.get_file_as_string(file).split("\n")
	var via := OS.get_environment("COOP_VIA")
	Net.join(FileAccess.get_file_as_string(via) if via != "" else words[0] if OS.has_environment("COOP_CODE") else words[1])
	if not await until("in", func() -> bool: return Game.world != null and Net.active and not Net.is_joining()):
		return
	print("%s: in, zone %d, %d players" % [role, Game.world.zone, Net.roster.size()])
	if role == "join":
		await until("bench built", func() -> bool: return Game.yard("bench") == 1)
		await real(1.0)
		Game.world.player.position = Yard.GATES[0] + Vector3(2, 0.1, 3) if Game.world.yard else Game.world.player.position
		for z in 5:
			if Game.reached() == z and Game.world.yard:
				Game.world.player.position = Yard.GATES[z] + Vector3(2, 0.1, 3)
		await until("into the zone", func() -> bool: return Game.world and Game.world.zone != Game.YARD)
	await until("caught up", func() -> bool: return Game.world and Game.world.caught_up)
	var b := Bot.new()
	add_child(b)
	b.attach(Game.world)
	b.tough = true
	var out := await b.play(2 if role == "join" else 0)
	if not out:
		fails.append("the bot didn't get out")
	b.queue_free()
	await until("home and compared", func() -> bool: return _done)
