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
	var a: Array = Game.args()[0].split("|")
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
	if OS.has_environment("COOP_DUO"):
		if zone == 2:
			await _street_host()
		else:
			await _duo_host()
		return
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
			var more := {}
			if Game.world.local:
				for k: String in ["night", "mow", "found", "lies", "pages", "home", "fall", "slips", "surge", "boxes", "rider", "bought", "shut", "dummy", "juke"]:
					if st.has(k):
						more[k] = st[k]
			if Game.world.street:
				more["shops"] = st.open
			if Game.world.rows:
				more["corn"] = Game.world.plan.corn.size() if st.mow != 1 else -1
			_same.rpc(Game.world.serial, {"phase": st.phase, "open": Game.world.plan.open, "solved": st.solved, "riddles": st.riddles, "taken": st.taken.keys(), "read": st.read.keys(), "lanterns": st.lanterns.keys(), "vault": st.vault, "hour": st.hour, "bags": st.bags}.merged(more), h, Game.world.player.position)


@rpc("authority", "reliable")
func _same(serial: int, st: Dictionary, h: Dictionary, host_at: Vector3) -> void:
	var w := Game.world
	if w == null or w.serial != serial or not w.caught_up or w.plan == null or w.maze.shifting():
		return
	checks += 1
	for k: String in st:
		var mine: Variant = w.plan.open if k == "open" else w.st.open if k == "shops" else (w.plan.corn.size() if w.st.mow != 1 else -1) if k == "corn" else w.st[k].keys() if k in ["taken", "read", "lanterns"] else w.st[k]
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
	Game.character = &"lapper" if role == "join" else &"moist"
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
	if OS.has_environment("COOP_DUO"):
		if Game.world.zone == 2:
			await _street_join()
		else:
			await _duo_join()
		return
	var b := Bot.new()
	add_child(b)
	b.attach(Game.world)
	b.tough = true
	var out := await b.play(2 if role == "join" else 0)
	if not out:
		fails.append("the bot didn't get out")
	b.queue_free()
	await until("home and compared", func() -> bool: return _done)


# --- What bots don't do together (COOP_DUO=1): going down, helping up, bags, abilities, blows, leaving ----------------------------

func ok(what: String, fine: bool, more: Variant = "") -> void:
	print("  %s: %s %s %s" % [role, "ok  " if fine else "FAIL", what, "" if fine else str(more)])
	if not fine:
		fails.append(what)


func _duo_host() -> void:
	var w := Game.world
	w.player.bot = true
	for d: Dead in w.horde.all.values():
		d.free()
	w.horde.all.clear()
	w.horde._slots.resize(w.horde.target_count())
	w.horde._slots.fill(9999.0)                  # nobody else comes
	var f: Friend = w.friends.values()[0]
	await until("friend goes down", func() -> bool: return f.state == Player.DOWN, 40.0)
	w.player.position = f.position + Vector3(0.6, 0, 0)
	await real(0.4)
	Net.ask("help", [f.peer])
	await until("friend up again", func() -> bool: return f.state == Player.UP)
	ok("helped up where they lay", f.state == Player.UP)
	await until("friend dies", func() -> bool: return not w.st.bags.is_empty(), 60.0)
	ok("a bag lies there", w.st.bags.size() == 1, w.st.bags)
	await until("bag taken", func() -> bool: return w.st.bags.is_empty(), 60.0)
	await real(1.0)
	var d := w.horde.spawn(f.position + Vector3(0, 0, -1.3), 1)
	var id := d.id
	await until("friend kills it", func() -> bool: return not w.horde.all.has(id) or w.horde.all[id].state == Dead.DOWN, 30.0)
	ok("friend's blows count", w.st.count.kills == 1, w.st.count)
	# Grabbed: the friend's own computer says so, everybody sees it. Then the quick, angry swing.
	var clear := func() -> void:
		for x: Dead in w.horde.all.values():
			x.free()
		w.horde.all.clear()
	clear.call()
	await real(1.0)
	var g := w.horde.spawn(f.position + Vector3(0, 0, -1.1), 0)
	g.rotation.y = PI
	g.prey = f.peer
	g.set_state(Dead.GRAB)
	await until("friend seen grabbed", func() -> bool: return f.is_held() and is_instance_valid(g) and g.state == Dead.GRIP, 15.0)
	await until("friend loose", func() -> bool: return not f.is_held(), 15.0)
	ok("grabbed and loose again", not f.is_held() and is_instance_valid(g) and g.state != Dead.GRIP)
	clear.call()
	await real(0.7)
	g = w.horde.spawn(f.position + Vector3(0, 0, -1.2), 0)
	g.rotation.y = PI
	g.prey = f.peer
	g.set_state(Dead.WINDUP)
	g.mad = true
	await real(1.2)
	clear.call()
	var other := w.horde.spawn(w.plan.middle(w.plan.cell_at(f.position) - 3 * w.plan.size), 2)
	await until("friend's ability", func() -> bool: return w.hud.draw.twice > 0.0, 30.0)
	await real(0.4)
	ok("Look Twice shows it to everybody", w.hud.draw.twice > 0.0 and is_instance_valid(other) and w.horde.is_revealed(other.id))
	Net.tell("warn", [3.0])
	w._shift = 0.0
	await real(3.0)
	Game.travel(Game.YARD)
	await until("home", func() -> bool: return Game.world and Game.world.zone == Game.YARD)
	await real(1.5)
	Game.run.hours = [true, true, true, true, true]
	Game.update()
	Net.ask("ending", ["carry"])
	await real(2.0)
	print("  host: leaves")


func _duo_join() -> void:
	var w := Game.world
	var p := w.player
	p.bot = true
	await real(1.0)
	p.position = w.plan.middle(w.plan.cell_at(w.plan.gate) ) + Vector3(0, 0.1, 0)
	p.pocket = 30
	await real(0.5)
	p._safe = 0.0
	p.hurt(999.0, p.position + Vector3(0, 0, 1))
	ok("down", p.state == Player.DOWN, p.state)
	var lay := p.position
	await until("helped", func() -> bool: return p.state == Player.UP, 30.0)
	ok("up, still here, nothing lost", p.position.distance_to(lay) < 1.0 and p.pocket == 30 and p.hp > 20.0, [p.position, lay, p.pocket, p.hp])
	await real(1.0)
	p._safe = 0.0
	p.hurt(999.0, p.position)
	await until("dead", func() -> bool: return p.state == Player.DEAD, 60.0)
	ok("half of it in a bag", p.pocket == 15, p.pocket)
	await until("back", func() -> bool: return p.is_up() and not w.st.bags.is_empty(), 30.0)
	Net.ask("bag", [w.st.bags.keys()[0]])
	await until("bag back", func() -> bool: return p.pocket == 30)
	ok("bag back", p.pocket == 30 and w.st.bags.is_empty())
	await until("somebody dead here", func() -> bool: return w.horde.all.values().any(func(x: Dead) -> bool: return x.is_up() and x.position.distance_to(p.position) < 2.5))
	for i in 40:
		p.hp = p.hp_most
		for x: Dead in w.horde.all.values():
			if x.is_up() and x.position.distance_to(p.position) < 2.5:
				p.stamina = 100.0
				p.cam.yaw = atan2(-(x.position - p.position).x, -(x.position - p.position).z)
				p.strike(false)
		var low := w.horde.on_floor(p.position, p.flat_way())
		if low:                                  # light blows only floor it
			p.finish(low)
		elif not w.horde.all.values().any(func(x: Dead) -> bool: return x.state != Dead.DOWN and x.position.distance_to(p.position) < 3.0):
			break
		await real(0.3)
	ok("killed it", w.horde.all.values().filter(func(x: Dead) -> bool: return x.is_up() and x.position.distance_to(p.position) < 3.0).is_empty())
	p.bot = false
	p._safe = 0.0
	await until("grabbed", func() -> bool: return p.held_by > 0, 20.0)
	p.hp = p.hp_most
	await real(0.25)
	ok("it bites while it holds on", p.held_by > 0 and p.hp < p.hp_most - 5.0, [p.held_by, p.hp])
	for i in 12:
		p.tear_loose(0.16)
	ok("torn loose", p.held_by == 0)
	p._safe = 0.0
	p.hp = p.hp_most
	await until("the angry swing lands", func() -> bool: return p.hp < p.hp_most - 20.0, 10.0)
	p.bot = true
	p.hp = p.hp_most
	await real(1.5)
	p.use_ability()
	await real(0.5)
	ok("ability waits", p.wait > 15.0, p.wait)
	await until("home", func() -> bool: return Game.world and Game.world.zone == Game.YARD, 40.0)
	await until("the ending", func() -> bool: return Game.run.ending == "carry", 20.0)
	ok("ending on both screens", Game.world.hud.panel_kind == "ending", Game.world.hud.panel_kind)
	await until("host gone, title screen", func() -> bool: return not Net.active and Game.world == null or Game.main.menu != null and is_instance_valid(Game.main.menu), 30.0)
	ok("back at the title", Game.main.menu != null)

# --- Main Street with two (COOP_DUO=1, zone 2): buying, a real group photo, every shop at once, the bar ------------------------------------------

func _street_host() -> void:
	var w := Game.world
	var m := w.street
	w.player.bot = true
	w.director.set_process(false)
	for d: Dead in w.horde.all.values():
		if not d.penned:
			w.horde.all.erase(d.id)
			d.free()
	w.horde._slots.resize(w.horde.target_count())
	w.horde._slots.fill(9999.0)
	w.player.position = m.street.photo_at + m.street.photo_turn * Vector3(1.2, 0.1, 0)
	await until("friend pays", func() -> bool: return w.st.bought.has(0), 30.0)
	ok("the friend's receipt is everybody's", "gum-0" in Game.run.lore)
	await until("a real group photo", func() -> bool: return w.st.found.has("store"), 40.0)
	w.player.position = w.plan.gate + Vector3(0, 0.1, 0)
	w.player.god = true
	m.on_solved(w.plan.riddles.map(func(r: Dictionary) -> String: return r.kind).find("clocks"))
	await until("all open", func() -> bool: return int(w.st.open) == 2, 40.0)
	await until("friend in the bar", func() -> bool: return int(w.st.juke) == 2, 30.0)
	await real(1.0)
	_final.rpc(Game.run)
	await real(1.5)


func _street_join() -> void:
	var w := Game.world
	var m := w.street
	var p := w.player
	p.bot = true
	p.god = true
	await real(1.5)
	var t := m.street.clerk_things[0]
	p.position = t.position + Basis(Vector3.UP, w.plan.clerks[0].yaw) * Vector3(0, 0.1, -1.0)
	p.pocket = 30
	p.items.bottle = 0
	await real(1.0)
	Net.ask("buy", t.args)
	await until("gum from a dead man", func() -> bool: return p.items.bottle == 1)
	ok("paid once", p.pocket == 22 and w.st.bought.has(0), p.pocket)
	w.hud.close()
	p.position = m.street.photo_at + m.street.photo_turn * Vector3(-1.2, 0.1, 0)
	await real(1.0)
	Net.ask("photo", [])
	await until("the store opens", func() -> bool: return w.st.found.has("store"), 15.0)
	ok("two people, three in the picture", m.street.photo.text.begins_with("3") and w.plan.open[w.plan.extra.store] == 1, m.street.photo.text)
	p.position = w.plan.origin("square") + Vector3(15, 0.1, 15)
	await until("the bell", func() -> bool: return int(w.st.open) == 1, 15.0)
	await until("four behind the shutters", func() -> bool: return w.horde.all.values().filter(func(d: Dead) -> bool: return not d.penned).size() >= 4, 20.0)
	await until("open here too", func() -> bool: return int(w.st.open) == 2, 30.0)
	ok("every shop is open, and the way through", m.street.shutters.all(func(s: MeshInstance3D) -> bool: return s.position.y > 2.4) and w.plan.open[w.plan.extra.arcade] == 1)
	p.position = m.street.juke.position + Vector3(1.0, 0.1, 0.4)
	await real(1.0)
	Net.ask("juke", [])
	await real(0.6)
	Net.ask("juke", [])
	await until("the jukebox", func() -> bool: return int(w.st.juke) == 2, 10.0)
	ok("it plays here", is_instance_valid(m._song))
	await until("home and compared", func() -> bool: return _done, 20.0)
