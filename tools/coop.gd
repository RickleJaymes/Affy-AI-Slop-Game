## Two or three copies of the game go through a map together and compare what they see.
## -- host|<file>|<play|duo>|[relay address]   -- join|<file>   -- late|<file>   (see tools/coop.sh)
extends Node

const FAST := 3.0
var fails: Array[String] = []
var role := ""
var mode := "play"
var checks := 0
var _worst := 0.0
var _far := 0
var _done := false
var _step := 0
var _map := StringName(OS.get_environment("COOP_MAP") if OS.has_environment("COOP_MAP") else "detour")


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
	get_tree().create_timer(float(OS.get_environment("COOP_TIME") if OS.has_environment("COOP_TIME") else "100"), true, false, true).timeout.connect(func() -> void:
		fails.append("took too long")
		_end())
	if role == "host":
		await _host(a[1], a[2], a[3] if a.size() > 3 else "")
	else:
		await _join(a[1])
	_end()


func _end() -> void:
	print("%s: %s   %d comparisons, dead at most %.1f m apart" % [role, "OK" if fails.is_empty() else "FAILED: " + "; ".join(fails.slice(0, 8)), checks, _worst])
	Net.leave()
	get_tree().quit(0 if fails.is_empty() else 1)


func real(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func until(what: String, f: Callable, most := 20.0) -> bool:
	while not f.call():
		await real(0.05)
		most -= 0.05
		if most <= 0.0:
			fails.append("never: " + what)
			print("  %s: never: %s" % [role, what])
			return false
	return true


func ok(what: String, fine: bool, more: Variant = "") -> void:
	print("  %s: %s %s %s" % [role, "ok  " if fine else "FAIL", what, "" if fine else str(more)])
	if not fine:
		fails.append(what)


func brain(lead: bool) -> void:
	var p := Game.world.player
	p.brain = Bot.new()
	p.brain.setup(p)
	p.brain.lead = lead
	p.brain.skill = 0.9
	p.god = true


func _host(file: String, p_mode: String, relay: String) -> void:
	mode = p_mode
	Game.character = &"rick"
	Game.profile.bots = 3 if mode == "play" else 0
	if not Net.host(JoinCode.read_relay(relay) if relay != "" else {}):
		fails.append("no port")
		return
	Game.start()
	await until("code", func() -> bool: return Net.code != "")
	var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	f.store_string("%s\n127.0.0.1:%d" % [Net.code, Net.port])
	f.close()
	DirAccess.rename_absolute(file + ".tmp", file)
	if not await until("friend in the Yard", func() -> bool: return Net.headcount() == 2 and Game.world and not Game.world.friends.is_empty() and Game.world.friends.values()[0].heard):
		return
	Game.run.hard = 1
	Game.travel(_map)
	await until("into the map", func() -> bool: return Game.world and Game.world.map == _map and Net.headcount() == 2 and not Game.world.friends.is_empty())
	_mode.rpc(mode)
	if mode == "duo":
		await _duo_host()
		return
	var w := Game.world
	ok("two computer teammates", w.people.size() == 4, w.people.keys())
	await real(0.5)
	brain(true)
	_compare_often()
	_call_late(file)
	await until("the end", func() -> bool: return w.over, 95.0)
	ok("they got through", w.level.s.get("stage", 0) == 6, [w.level.s, w.player.position])
	print("host: %d s in the game, %d hordes, %d spawned, %d in view" % [w.clock, w.director.hordes, w.director.spawned, w.director.in_view])
	await until("results", func() -> bool: return w.hud.panel_kind == "results")
	await real(1.2)
	var had: Dictionary = w.player.kit.duplicate()
	var scraps: int = w.st.scrap.values().count(true)
	if Game.next_map(_map) != &"":
		Net.ask("next", [1])                                                  # all together to the next map
		await until("on to the next map", func() -> bool: return Game.world and Game.world.map == Game.next_map(_map) and Net.headcount() == Net.roster.size() and Game.world.friends.size() == Net.roster.size() - 1)
		ok("with what one had", Game.world.player.kit == had, [Game.world.player.kit, had])
		ok("four people again, all standing", Game.world.people.size() == 4 and Game.world.people.values().all(func(q: Survivor) -> bool: return q.state == Survivor.UP), Game.world.people.keys())
		brain(true)
		_compare_often()
		await real(7.0)
	Game.travel(&"base")
	await until("all home", func() -> bool: return Game.world and Game.world.map == &"base" and Net.headcount() == Net.roster.size())
	await real(0.6)
	_final.rpc(scraps)
	await real(1.0)


@rpc("authority", "reliable")
func _mode(m: String) -> void:
	mode = m
	_step = -1


func _call_late(file: String) -> void:
	await until("half way", func() -> bool: return Game.world and Game.world.director.lead > 110.0, 60.0)
	FileAccess.open(file + ".late", FileAccess.WRITE).store_string("now")


static func state_of(w: World) -> Dictionary:
	var st := w.st
	var out := {"level": st.level, "start": st.start, "doors": st.doors, "scrap": st.scrap, "shut": st.shut, "spent": st.spent.keys(), "notes": st.notes, "secrets": st.secrets}
	var items := {}
	for i: int in st.items:
		items[i] = st.items[i][0] if st.items[i] is Array else str(st.items[i]).left(20)
	out.items = items
	out.gadgets = w.pieces.gadgets.keys()
	out.people = {}
	for pid: int in w.people:
		out.people[pid] = [w.people[pid].who, w.people[pid].held_by]
	var boards := {}
	for id: int in w.nav.barriers:
		boards[id] = true
	out.barriers = boards
	return out


static func tidy(v: Variant) -> Variant:
	if v is Dictionary:
		var k: Array = v.keys()
		k.sort()
		return k.map(func(x: Variant) -> Array: return [x, tidy(v[x])])
	if v is Array:
		return v.map(func(x: Variant) -> Variant: return tidy(x))
	if v is float:
		return 0                                 # how far something has got: differs by the time a message takes
	return v


func _compare_often() -> void:
	while is_inside_tree() and Game.world and Game.world.fight() and not Game.world.over:
		await real(0.8)
		var w := Game.world
		if w and w.fight() and not w.over:
			var h := {}
			for z: Zed in w.horde.all.values():
				h[z.id] = [z.at, z.kind]
			_same.rpc(w.serial, state_of(w), h, w.player.position)


var _bad := {}

@rpc("authority", "reliable")
func _same(serial: int, st: Dictionary, h: Dictionary, host_at: Vector3) -> void:
	var w := Game.world
	if w == null or w.serial != serial or not w.caught_up:
		return
	checks += 1
	var here := state_of(w)
	for k: String in st:
		var mine := str(tidy(here[k]))
		var his := str(tidy(st[k]))
		_bad[k] = _bad.get(k, 0) + 1 if mine != his else 0
		if _bad[k] == 3:                          # once can be a message under way
			fails.append("%s differs: %s here, %s at the host" % [k, mine.left(200), his.left(200)])
	var missing := 0
	for id: int in h:
		var z: Zed = w.horde.all.get(id)
		if z == null or z.kind != h[id][1]:
			missing += 1
		elif z.at.distance_to(w.player.position) < 40.0:
			_worst = maxf(_worst, z.at.distance_to(h[id][0]))
	_bad["dead"] = _bad.get("dead", 0) + 1 if missing > 4 else 0
	if _bad["dead"] == 3:
		fails.append("%d of %d dead aren't here" % [missing, h.size()])
	if w.friends.has(1) and w.friends[1].heard and w.friends[1].position.distance_to(host_at) > 4.0:
		_far += 1
		if _far == 4:
			fails.append("the host stands %.1f m from where they are" % w.friends[1].position.distance_to(host_at))
	else:
		_far = 0


@rpc("authority", "reliable")
func _final(scraps: int) -> void:
	if scraps >= 0 and role == "join":
		ok("the same scrap for everybody", Game.profile.earned > 0 or scraps == 0, [scraps, Game.profile.earned])
	_done = true


func _join(file: String) -> void:
	Game.character = &"lapper" if role == "join" else &"moist"
	await until("the code", func() -> bool: return FileAccess.file_exists(file + (".late" if role == "late" else "")), 90.0)
	var words := FileAccess.get_file_as_string(file).split("\n")
	var via := OS.get_environment("COOP_VIA")
	Net.join(FileAccess.get_file_as_string(via) if via != "" else words[0] if OS.has_environment("COOP_CODE") else words[1])
	if not await until("in", func() -> bool: return Game.world != null and Net.active and not Net.is_joining()):
		return
	await until("into the map", func() -> bool: return Game.world and Game.world.map == _map and Game.world.caught_up)
	var w := Game.world
	print("%s: in %s, %d people, lead %.0f" % [role, w.map, w.people.size(), w.level.along(w.player.position, 0.0)])
	if role == "late":
		await real(0.3)
		var near := INF
		for p: Survivor in w.people.values():
			if p.pid != Net.my_id():
				near = minf(near, p.at.distance_to(w.player.position))
		ok("came in next to the team", near < 8.0, near)
		ok("took the place of a computer teammate", w.people.size() == 4, w.people.keys())
	else:
		await until("what to do", func() -> bool: return _step == -1)
	if mode == "duo":
		await _duo_join()
		return
	brain(false)
	await until("the end", func() -> bool: return w.over, 95.0)
	await real(0.9)
	if Game.next_map(_map) != &"":
		var had: Dictionary = w.player.kit.duplicate()
		await until("on to the next map", func() -> bool: return Game.world and Game.world.map == Game.next_map(_map) and Game.world.caught_up, 30.0)
		ok("with what one had", Game.world.player.kit == had, [Game.world.player.kit, had])
		_bad.clear()
		brain(false)
	await until("home and compared", func() -> bool: return _done, 95.0)
	ok("results came", Game.world.map == &"base")


# --- What bots don't do on purpose: going down, helping up, dying, being let out, items, ledges, grabs, leaving ---------------------------------

@rpc("any_peer", "reliable")
func _go(n: int) -> void:
	_step = n


func next(n: int) -> void:
	_go.rpc(n)


func step(n: int, most := 25.0) -> void:
	await until("step %d" % n, func() -> bool: return _step >= n, most)


func _duo_host() -> void:
	var w := Game.world
	w.director.scripted = true
	w.horde.clear()
	w.player.god = true
	var f: Friend = w.friends.values()[0]
	var him: Survivor = f.me
	w.st.start = 1
	await step(1)                                                        # the friend lies on the ground
	ok("seen on the ground", him.state == Survivor.DOWN, him.state)
	w.player.position = him.at + Vector3(0.7, 0, 0)
	await real(0.3)
	Net.ask("help", [1, him.pid, "up"])
	await until("friend up again", func() -> bool: return him.state == Survivor.UP)
	await step(2)                                                        # dead now
	ok("seen dead", him.state == Survivor.DEAD, him.state)
	him.dead_for = 30.0
	w.director.lead = 20.0
	await until("shut in somewhere", func() -> bool: return him.state == Survivor.WAITING and him.shut_in >= 0)
	await real(0.5)
	Net.ask("let_out", [1, him.shut_in])
	await until("let out", func() -> bool: return him.state == Survivor.UP)
	await step(3)
	w.player.position = him.at + Vector3(1.0, 0.05, 0)                     # a present, and the same item asked for twice
	w.player.kit.medical = &"pills"
	await real(0.4)
	w.player.share()
	await real(0.6)
	w.drop_item(&"shot", him.at, 0.0, 1)
	var thing: int = w._next
	_go.rpc(thing + 1000)
	await until("item gone", func() -> bool: return not w.st.items.has(thing))
	await step(4)
	# A Pretender has the friend, the host gets them loose.
	var z := w.horde.spawn(Zed.PRETENDER, him.at + Vector3(0, 0, 1.6), 0.0)
	z.mem.way = Vector3.FORWARD                                            # in the middle of its jump
	z.phase = 2
	z.since = 0.0
	await real(0.8)
	ok("held here", him.held_by == z.id, him.held_by)
	next(5)
	await real(0.8)
	w.horde.wound(z, 99999.0, Zed.HEAD, Vector3.FORWARD, 1.0, 1, &"lever")
	await until("loose", func() -> bool: return him.held_by == 0)
	# The friend shoots one.
	w.horde.clear()
	await real(0.3)
	z = w.horde.spawn(Zed.COMMON, him.at + Vector3(0, 0, -4.0), 0.0)
	z.asleep = true
	next(6)
	await until("friend's shots count", func() -> bool: return not z.alive() or not w.horde.all.has(z.id), 20.0)
	ok("and are counted", w.st.score.get(him.pid, {}).get("kills", 0.0) >= 1.0, w.st.score)
	next(7)
	await step(8)                                                        # the friend took some scrap, opened the door and put something down
	ok("scrap for both", w.st.scrap.values().count(true) == 1 and Game.profile.earned > 0, [w.st.scrap.values().count(true), Game.profile.earned])
	ok("a gadget stands here too", w.pieces.gadgets.size() == 1, w.pieces.gadgets.size())
	ok("pinged", w.hud.draw.get("marks") == null or not w.hud.draw.marks.is_empty())
	# Gone without a word. Then back again.
	Game.profile.bots = 3
	next(9)
	await until("friend gone", func() -> bool: return Net.roster.size() == 1, 30.0)
	await real(0.5)
	ok("the computer stands in", w.people.size() == 2 and w.people.keys().min() < 0, w.people.keys())
	ok("and stands next to the host", w.people.values().all(func(p: Survivor) -> bool: return p.at.distance_to(w.player.position) < 6.0), w.people.values().map(func(p: Survivor) -> Vector3: return p.at))
	await until("friend back", func() -> bool: return Net.headcount() == 2 and not w.friends.is_empty(), 30.0)
	await step(10)
	_same.rpc(w.serial, state_of(w), {}, w.player.position)
	await real(0.5)
	# Everybody down: lost, once, for both.
	w.player.god = false
	next(11)
	for p: Player in w.mine.values():
		p.god = false
		p.downs = 9
		p.die()
	await until("lost", func() -> bool: return w.over, 15.0)
	await real(1.5)
	ok("results here", w.hud.panel_kind != "", w.hud.panel_kind)
	next(12)
	await real(1.0)
	Net.leave()
	await real(1.0)


func _duo_join() -> void:
	var w := Game.world
	var p := w.player
	await real(0.8)
	p.hurt(999.0, p.position + Vector3(0, 0, 1), -1)
	ok("down", p.state == Survivor.DOWN, p.state)
	await real(0.4)
	next(1)
	await until("helped up", func() -> bool: return p.state == Survivor.UP)
	ok("with a little health", p.hp > 20.0 and p.hp < 60.0, p.hp)
	await real(0.5)
	p._safe = 0.0
	p.die()
	await real(0.4)
	next(2)
	await until("waiting", func() -> bool: return p.state == Survivor.WAITING)
	await until("let out", func() -> bool: return p.state == Survivor.UP)
	ok("half of the health", p.hp > 40.0, p.hp)
	p.kit.medical = &""
	p.god = true
	await real(0.3)
	next(3)
	await until("a present", func() -> bool: return p.kit.medical == &"pills")
	await until("an item", func() -> bool: return _step > 1000)
	var id := _step - 1000
	_step = 3
	await until("it lies here", func() -> bool: return w.st.items.has(id))
	for i in 3:                                                           # three times, and only one comes
		Net.ask("take", [p.pid, id, &"pills", 1])
	await until("taken", func() -> bool: return p.kit.medical == &"shot")
	await real(0.4)
	ok("one left behind, not three", w.st.items.values().filter(func(i: Variant) -> bool: return &"pills" in (i as Array)).size() == 1, w.st.items)
	next(4)
	await step(5)
	ok("held", p.held_by > 0, p.held_by)
	await until("loose", func() -> bool: return p.held_by == 0)
	await step(6)
	await until("one to shoot at", func() -> bool: return w.horde.all.size() > 0)
	brain(false)
	p.brain.skill = 1.0
	await step(7)
	p.brain = null
	Net.ask("scrap", [p.pid, 0])
	p.use_gadget()
	Net.ask("point", [p.pid, p.position, "place", ""])
	await real(0.8)
	next(8)
	await step(9)
	var words: String = Net.code if Net.code != "" else ""
	multiplayer.multiplayer_peer.close()                                  # the plug is pulled
	await until("title", func() -> bool: return Game.world == null or Game.world.map == &"base" and not Net.active, 30.0)
	await real(0.5)
	_step = 0
	Net.join(_way_in())
	await until("in again", func() -> bool: return Game.world and Game.world.map == _map and Game.world.caught_up, 30.0)
	w = Game.world
	await real(0.8)
	ok("the same map as it was", w.st.scrap.values().count(true) == 1 and w.pieces.gadgets.size() == 1, [w.st.scrap.values().count(true), w.pieces.gadgets.size(), words])
	next(10)
	await step(11)
	w.player.downs = 9
	w.player.die()
	await until("lost here too", func() -> bool: return w.over and w.hud.panel_kind != "", 15.0)
	ok("results here", true)
	await step(12)
	await until("host gone, title", func() -> bool: return not Net.active, 30.0)


func _way_in() -> String:
	var file: String = Game.args()[0].split("|")[1]
	var words := FileAccess.get_file_as_string(file).split("\n")
	var via := OS.get_environment("COOP_VIA")
	return FileAccess.get_file_as_string(via) if via != "" else words[0] if OS.has_environment("COOP_CODE") else words[1]
