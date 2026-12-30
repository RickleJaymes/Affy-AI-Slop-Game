## Every single thing one can do, once, and what it should lead to.
extends Node

var bad := 0
var done := 0
var main: Node
var w: World
var p: Player


func ok(what: String, fine: bool, more: Variant = "") -> void:
	print("  ", "ok   " if fine else "FAIL ", what, "" if fine else "  " + str(more))
	bad += int(not fine)
	done += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func level(z: int, heat := 0) -> void:
	await main.call("show_level", {"zone": z, "seed": 11, "heat": heat, "serial": 1 + randi() % 1000})
	w = Game.world
	p = w.player
	p.bot = true


func alone() -> void:
	w.horde.frozen = true
	for d: Dead in w.horde.all.values():
		d.free()
	w.horde.all.clear()


func hall() -> int:
	for c in w.plan.size * w.plan.size:
		if w.plan.room_of(c) < 0 and c > 40:
			var n: Array = w.plan.neighbours(c).filter(func(x: int) -> bool: return w.plan.open[w.plan.edge(c, x)] and w.plan.room_of(x) < 0)
			if n.size() == 2:
				return c
	return 50


func _ready() -> void:
	Game.testing = true
	Game.run = Game.fresh()
	main = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	# Which parts: all of them, or the ones named after "--". They don't need each other.
	var only := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	for part: String in ["yard", "fight", "sneak", "death", "powers", "zone", "saves", "end"]:
		if only.is_empty() or part in only:
			await call("_" + part)
	if done == 0:
		bad += 1                                       # nothing checked is not a pass
	print("FEATURES ", "PASSED" if bad == 0 else "FAILED (%d)" % bad)
	get_tree().quit(bad)


func _yard() -> void:
	print("Yard")
	Game.run.scrap = 1500
	Game.run.nerve = 9
	await level(5)
	ok("everybody else stands there", w.yard.folk[&"affy"].node.visible and not w.yard.folk[Game.character].node.visible)
	for what: String in Data.YARD:
		for k in Data.YARD[what].size() - 1:
			Net.ask("build", [what])
		ok("built " + what, Game.yard(what) == Data.YARD[what].size() - 1)
	var before: int = Game.run.scrap
	Net.ask("build", ["bench"])
	ok("nothing built twice", Game.run.scrap == before and Game.yard("bench") == 3)
	Net.ask("learn", [&"rick", "tough"])
	ok("trait learned", Game.has_trait("tough") and Game.nerve_left(&"rick") == 7)
	Net.ask("learn", [&"rick", "plate"])
	Net.ask("learn", [&"rick", "nose"])
	ok("not somebody else's", Game.traits(&"rick").size() == 1)
	w.become(&"moist")
	p = w.player
	ok("became Moist", p.id == &"moist" and Game.character == &"moist" and p.hp_most == 150.0, p.hp_most)
	w.become(&"rick")
	p = w.player
	Net.ask("talk", [&"gob"])
	await wait(0.3)
	ok("Gob talks", w.hud._line.size() > 0 and w.hud._line[0] == "gob", w.hud._line)
	Net.ask("start", [2])
	ok("gate three is shut", Game.world == w and w.zone == 5)
	for kind: String in ["open_mirror", "notebook"]:
		w.hud.call(kind)
		ok(kind + " opens and closes", w.hud.panel != null)
		w.hud.close()
	Game.run.yard = {"bench": 0, "locker": 1, "kitchen": 0, "tower": 0, "bunks": 0}


func _fight() -> void:
	print("Fighting")
	await level(0)
	alone()
	p.position = w.plan.middle(hall())
	p.cam.yaw = 0.0
	await wait(0.2)
	var d := w.horde.spawn(p.position + Vector3(0, 0, -1.4), 0)
	d.rotation.y = PI
	var hp := d.hp
	p.strike(false)
	await wait(0.6)
	ok("light blow", d.hp == hp - 26.0, d.hp)
	await wait(0.4)
	p.strike(true)
	await wait(1.0)
	ok("heavy blow staggers", d.hp == hp - 78.0 and d.state == Dead.STAGGER, [d.hp, d.state])
	var tired := p.stamina
	await _blows(d)
	ok("costs stamina", tired < 70.0, tired)
	await wait(2.0)
	d.position = p.position + Vector3(0, 0, -1.3)
	p.shove()
	await wait(0.25)
	ok("shove", d.state == Dead.STAGGER, d.state)
	w.horde.frozen = false
	d.kind = 0
	d.hp = 100.0
	var reeling := 0.0
	while d.state == Dead.STAGGER and reeling < 5.0:
		await get_tree().physics_frame
		reeling += get_physics_process_delta_time()
	ok("a shove leaves it reeling for a good two seconds", reeling > 1.9 and reeling < 2.6, reeling)
	w.horde.frozen = true
	p.stamina = 100.0
	d.position = p.position + Vector3(0, 0, -2.4)
	d.hp = 100.0
	p.strike(false)
	await wait(0.7)
	ok("the board reaches 2.4 m", d.hp < 100.0, d.hp)
	ok("every light blow stops it", d.state == Dead.STAGGER, d.state)
	d.position = p.position + Vector3(0, 0, -2.75)
	d.hp = 100.0
	await wait(0.4)
	p.position = d.position + Vector3(0, 0, 2.75)
	p._step_to = null
	p.stamina = 100.0
	d.position = p.position + Vector3(0, 0, -5)
	p.loaded = 6
	p.has_gun = true
	p.cam.pitch = 0.0
	await wait(1.0)
	d.position = p.position + Vector3(0, 0, -5)
	for i in 12:                                       # the camera moves as one aims
		var head := d.body.head_at()
		var at := p.cam.global_position
		p.cam.yaw = atan2(-(head - at).x, -(head - at).z)
		p.cam.pitch = atan2(head.y - at.y, Vector2(head.x - at.x, head.z - at.z).length())
		await get_tree().process_frame
	p.fire()
	await wait(0.1)
	ok("a shot in the head kills", not d.is_up() and p.loaded == 5, [d.hp, p.loaded, p.cam.target(), d.position, p.position, p.cam.global_position])
	ok("counted", w.st.count.kills == 1 and w.st.count.shots == 1)
	p.loaded = 2
	p.items.ammo = 3
	p.reload()
	await wait(2.1)
	ok("reload", p.loaded == 5 and p.items.ammo == 0, p.loaded)
	p.cam.pitch = 0.0
	p.cam.yaw = 0.0
	var q := w.horde.spawn(p.position + Vector3(0, 0, -1.2), 0)
	q.rotation.y = 0.0
	await wait(0.2)
	ok("quiet kill offered from behind", p.prey == q)
	p.quiet_kill(q)
	await wait(1.6)
	ok("quiet kill", not q.is_up() and w.st.count.quiet == 1)
	# It hits back.
	w.horde.frozen = false
	p.hp = p.hp_most
	var e := w.horde.spawn(p.position + Vector3(0, 0, -1.4), 0)
	w.horde.wake(e, 1)
	await wait(2.0)
	ok("it bites", p.hp < p.hp_most and p.hp > p.hp_most * 0.5, p.hp)
	p.items.bandage = 1
	alone()
	p.hp = 50.0
	await wait(0.6)
	p.heal()
	await wait(2.0)
	ok("bandage", p.hp == 95.0 and p.items.bandage == 0, p.hp)
	p._safe = 0.0
	p.stamina = 100.0
	p.dodge()
	p.hurt(30.0, p.position + Vector3(1, 0, 0))
	ok("rolling away works", p.hp == 95.0, p.hp)
	await wait(1.0)
	# Sleepers: a Don't-Know leaves one alone until it's hit.
	w.horde.frozen = false
	var n := w.horde.spawn(p.position + Vector3(0, 0, -3.0), 1)
	n.rotation.y = PI
	await wait(3.0)
	ok("a Don't-Know doesn't mind one", n.state in [Dead.IDLE, Dead.WANDER], n.state)
	Net.ask("hit", [n.id, 5.0, Vector3.FORWARD, "light"])
	await wait(0.5)
	ok("until it does", n.turned and n.state in [Dead.CHASE, Dead.WINDUP, Dead.STAGGER, Dead.RECOVER], n.state)
	alone()
	w.horde.frozen = false
	var s := w.horde.spawn(p.position + Vector3(0, 0, -5.0), 2)
	p.cam.yaw = 0.0
	await wait(1.5)
	ok("a Pretender stands while one looks", s.position.distance_to(p.position + Vector3(0, 0, -5)) < 0.3, s.position)
	p.cam.yaw = PI
	await wait(1.0)
	ok("and comes when one doesn't", s.position.distance_to(p.position) < 4.0, s.position.distance_to(p.position))
	alone()
	w.horde._slots.clear()
	w.horde.frozen = false
	await wait(0.2)
	ok("they come back over time", w.horde._slots.size() == w.horde.target_count(), w.horde._slots.size())
	for i in w.horde._slots.size():
		w.horde._slots[i] = 0.01
	await wait(0.5)
	var close := w.horde.all.values().filter(func(x: Dead) -> bool: return x.position.distance_to(p.position) < 20.0)
	ok("away from people", w.horde.up_count() > 8 and close.is_empty(), [w.horde.up_count(), close.size()])


## A straight piece of corridor: [start, direction]
func straight() -> Array:
	for c in w.plan.size * w.plan.size:
		var at := w.plan.middle(c)
		for way: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
			var fine := true
			for i in 13:
				fine = fine and not w.plan.tiles.is_point_solid(w.plan.tile(at + way * i))
			if fine and w.plan.clear(at, at + way * 12.0) and at.distance_to(w.plan.gate) > 14.0:
				return [at, way]
	return []


## Nothing is held still here: they live, one walks up to them from behind like a player would.
func _sneak() -> void:
	print("Sneaking")
	await level(0)
	alone()
	var s := straight()
	var way: Vector3 = s[1]
	var yaw := atan2(-way.x, -way.z)
	w.horde.frozen = false
	for kind in 4:
		var got := 0
		for i in 8:
			alone()
			w.horde.frozen = false
			p._quiet = -1.0
			p.position = s[0] + way * 1.0
			p.hp = p.hp_most
			p.cam.yaw = yaw
			p._yaw = yaw
			p._crouch = true
			var d := w.horde.spawn(s[0] + way * (5.5 + i % 3), kind)
			d.rotation.y = yaw
			d.since = i * 0.9                           # some of them about to stroll off
			var t := 0.0
			while t < 9.0 and p.prey != d and d.state not in [Dead.CHASE, Dead.WINDUP]:
				p.bot_move = ((d.position - p.position) * Vector3(1, 0, 1)).normalized()
				p.cam.yaw = atan2(-p.bot_move.x, -p.bot_move.z)
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
			p.bot_move = Vector3.ZERO
			if p.prey == d:
				p.quiet_kill(d)
				await wait(1.5)
				got += int(not d.is_up())
		ok("walked up behind kind %d and put it down" % kind, got == 8, "%d of 8" % got)
	# Seen from the front it's another matter.
	alone()
	w.horde.frozen = false
	p._crouch = false
	p.position = s[0] + way * 1.0
	var f := w.horde.spawn(s[0] + way * 6.0, 0)
	f.rotation.y = yaw + PI
	await wait(3.0)
	ok("but not from the front", f.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER], f.state)
	# A bottle: they go there, and then they stand and look at it.
	alone()
	w.horde.frozen = false
	p._crouch = true
	p.position = s[0]
	var three: Array[Dead] = []
	for i in 3:
		var d := w.horde.spawn(s[0] + way * (5.0 + i * 1.5), 0)
		d.rotation.y = yaw + PI * 0.5
		three.append(d)
	w.horde.noise(s[0] + way * 11.0, 19.0)
	await wait(1.0)
	ok("they go and look", three.all(func(d: Dead) -> bool: return d.state == Dead.LOOK))
	var spent := 0.0
	while spent < 14.0 and three.any(func(d: Dead) -> bool: return d.stood < 1.5):
		await get_tree().physics_frame
		spent += get_physics_process_delta_time()
	ok("they get there", spent < 14.0, spent)
	for d in three:                                    # the first may have come long before the last: count from here
		d.stood = 2.0
	var turned := 0.0
	var last := three.map(func(d: Dead) -> float: return d.rotation.y)
	for i in 300:
		await get_tree().physics_frame
		if i % 60 == 0:
			w.horde.noise(p.position, 3.0)
		for k in 3:
			turned += absf(angle_difference(last[k], three[k].rotation.y))
			last[k] = three[k].rotation.y
	ok("and then stand still and stare", turned < 0.6, turned)
	p.position = s[0] + way * 6.0
	var t2 := 0.0
	var mark := three[0]
	while t2 < 9.0 and p.prey == null and three.all(func(d: Dead) -> bool: return d.state == Dead.LOOK):
		mark = three.reduce(func(a: Dead, b: Dead) -> Dead: return a if a.position.distance_to(p.position) < b.position.distance_to(p.position) else b)
		p.bot_move = ((mark.position - p.position) * Vector3(1, 0, 1)).normalized()
		p.cam.yaw = atan2(-p.bot_move.x, -p.bot_move.z)
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
	p.bot_move = Vector3.ZERO
	ok("and can be taken from behind there", p.prey != null, three.map(func(d: Dead) -> int: return d.state))
	p._crouch = false


func _death() -> void:
	print("Dying")
	await level(0)
	alone()
	p.position = w.plan.middle(hall())
	await wait(0.2)
	p.pocket = 21
	p._safe = 0.0
	Net.ask("lantern", [1])
	p.hurt(999.0, p.position + Vector3(0, 0, 1))
	ok("down", p.state == Player.DOWN)
	await wait(2.0)
	ok("dead, half the scrap in a bag", p.state == Player.DEAD and p.pocket == 10 and w.st.bags.size() == 1, [p.state, p.pocket, w.st.bags])
	await wait(4.5)
	ok("up at the lantern", p.is_up() and p.position.distance_to(w.maze.lanterns[1].at) < 3.2, [p.state, p.position, w.maze.lanterns[1].at])
	Net.ask("bag", [w.st.bags.keys()[0]])
	await wait(0.1)
	ok("bag back", p.pocket == 21 and w.st.bags.is_empty())
	p.second_wind = true
	p._safe = 0.0
	p.hurt(999.0, p.position)
	await wait(2.8)
	ok("second wind", p.is_up() and not p.second_wind)


func _click(down: bool) -> void:
	var e := InputEventAction.new()
	e.action = "attack"
	e.pressed = down
	p._unhandled_input(e)


## Seconds until this one has lost health; -1 = it never does.
func _until_hurt(d: Dead, most := 1.2) -> float:
	var hp := d.hp
	var t := 0.0
	while t < most:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if d.hp < hp:
			return t
	return -1.0


## With the mouse, the way it is really done.
func _blows(d: Dead) -> void:
	var fresh := func(at: Vector3) -> void:
		d.hp = 100.0
		d.position = p.position + at
		p.stamina = 100.0
		p._press = -1.0
	p.bot = false
	await wait(0.6)
	fresh.call(Vector3(0, 0, -1.4))
	_click(true)
	await wait(0.05)
	_click(false)
	var t := await _until_hurt(d)
	ok("a click hits within a fifth of a second", t > 0.0 and t + 0.05 <= 0.215, t + 0.05)
	ok("as a light blow", d.hp == 74.0, d.hp)
	await wait(0.8)
	fresh.call(Vector3(0, 0, -1.4))
	_click(true)
	t = await _until_hurt(d)
	ok("kept down it becomes a heavy one", d.hp == 48.0 and t < 0.5, [d.hp, t])
	_click(false)
	await wait(1.0)
	fresh.call(Vector3(0, 0, -1.4))
	d.hp = 1000.0
	for i in 5:                                        # one after the other: none is lost
		_click(true)
		await wait(0.06)
		_click(false)
		await wait(0.3)
	await wait(0.4)
	ok("quick clicks all count", d.hp <= 1000.0 - 4 * 26.0, d.hp)
	# Beside each other: the one in the middle of the picture gets it.
	var other := w.horde.spawn(p.position + Vector3(-0.75, 0, -1.4), 0)
	for side: float in [-1.0, 1.0]:
		fresh.call(Vector3(0.8, 0, -1.5))
		other.position = p.position + Vector3(-0.8, 0, -1.5)
		other.hp = 100.0
		var meant := d if side > 0.0 else other
		var from := p.cam.global_position
		for i in 8:
			from = p.cam.global_position
			var to := meant.position - from
			p.cam.yaw = atan2(-to.x, -to.z)
			await wait(0.05)
		p.strike(false)
		await wait(0.7)
		ok("the blow goes where one looks (%s)" % ("right" if side > 0.0 else "left"), meant.hp < 100.0 and (other if side > 0.0 else d).hp == 100.0, [d.hp, other.hp])
	p.cam.yaw = 0.0
	other.position = Vector3(0, 0, -50)
	w.horde.all.erase(other.id)
	other.queue_free()
	await wait(0.5)
	p.bot = true
	p.stamina = 40.0


func _powers() -> void:
	print("Abilities")
	for id: StringName in Data.ORDER:
		Game.character = id
		await level(0)
		alone()
		var c := hall()
		p.position = w.plan.middle(c)
		for n in w.plan.neighbours(c):
			if w.plan.open[w.plan.edge(c, n)]:
				var to := w.plan.middle(n) - p.position
				p.cam.yaw = atan2(-to.x, -to.z)
		await wait(0.2)
		var d := w.horde.spawn(p.position + Vector3(0.5, 0, 4), 0)
		p.use_ability()
		await wait(0.4)
		match id:
			&"moist":
				ok("Game's Over", p.show_time > 7.0 and d.prey == 1 and d.state == Dead.CHASE, [p.show_time, d.state])
			&"rick":
				await wait(0.7)
				var gone := p.position.distance_to(w.plan.middle(c))
				ok("Smooth Exit", gone > 3.5 and p.unseen > 6.0 and p.hidden(), [gone, p.unseen])
			&"bd":
				w.horde.frozen = false
				d.position = p.position + Vector3(0, 0, 2.0)
				d.rotation.y = 0.0
				await wait(2.0)
				ok("One of Them", p.hidden() and d.state in [Dead.IDLE, Dead.WANDER, Dead.LOOK], [p.unseen, d.state])
				p.strike(false)
				ok("until he hits", not p.hidden())
			&"bunny":
				ok("Last Call", d.state == Dead.STAGGER, d.state)
				w.horde.frozen = false
				await wait(2.0)
				ok("they stand there", d.state == Dead.STAGGER, d.state)
			&"affy":
				w.horde.frozen = false
				await wait(2.5)
				ok("Noisemaker calls them", d.state in [Dead.LOOK, Dead.WANDER], d.state)
			&"old_man":
				ok("Shore It Up", w.plates.size() == 1)
				if w.plates.size() == 1:
					var e: int = w.plates[0].edge
					ok("shuts the way", w.plan.tiles.is_point_solid(w.plan.tile(w.plan.edge_at(e))))
					await wait(20.5)
					ok("and falls", w.plates.is_empty() and not w.plan.tiles.is_point_solid(w.plan.tile(w.plan.edge_at(e))))
			&"lapper":
				ok("Ping", w.hud.draw.twice > 7.0 and w.horde.is_revealed(d.id))
			&"tdog":
				ok("Order Up", w.platters.size() == 1)
				p.hp = 40.0
				for i in 3:
					Net.ask("eat", [w.platters.keys()[0]] if not w.platters.is_empty() else [0])
				ok("three plates", p.hp == p.hp_most and w.platters.is_empty(), p.hp)
		ok("waits", p.wait > 15.0)
	Game.character = &"rick"


func _zone() -> void:
	print("Zone")
	await level(0)
	alone()
	for i in w.plan.loot.size():
		var kind: String = w.plan.loot[i].kind
		var had := [p.pocket, p.items.duplicate(), Game.run.marks.size()]
		p.items = {"bandage": 0, "bottle": 0, "ammo": 0}
		Net.ask("take", [i])
		if w.plan.loot.slice(0, i).any(func(l: Dictionary) -> bool: return l.kind == kind):
			continue
		ok("take " + kind, p.pocket > had[0] or p.items.values().max() > 0 or Game.run.marks.size() > had[2])
	ok("five marks, one nerve", Game.run.marks.size() == 5 and w.marks_here() == 5, Game.run.marks)
	for i in w.plan.notes.size():
		Net.ask("read", [i])
		ok("note opens", w.hud.panel_kind == "note")
		w.hud.close()
	w.hud.notebook()
	w.hud.close()
	Net.ask("vault")
	ok("vault stays shut without pieces", not w.st.vault)
	var before := w.plan.open.duplicate()
	w._shift = 0.0
	await wait(0.2)
	ok("walls move", w.plan.phase == 1 and w.plan.open != before and w.maze.shifting())
	await wait(8.0)
	ok("and stop", not w.maze.shifting())
	Net.ask("part", [0, 0])
	for i in 3:
		for part in Riddles.solution(w.plan.riddles[i], w.st.riddles[i]):
			if not w.st.solved[i]:
				Net.ask("part", [i, part])
		ok("solved " + str(w.plan.riddles[i].title), w.st.solved[i])
	Net.ask("vault")
	ok("vault opens", w.st.vault)
	Net.ask("hour")
	ok("the hour", w.st.hour and w.horde.all.size() > 0)
	p.position = w.plan.gate
	var nerve: int = Game.run.nerve
	p.pocket = 33
	var scrap: int = Game.run.scrap
	Net.ask("gate")
	await wait(0.2)
	ok("out", w.over and Game.run.hours[0] and Game.run.clears[0] == 1 and Game.run.nerve > nerve, [w.over, Game.run.hours])
	ok("pocket emptied at home", p.pocket == 0 and Game.run.scrap >= scrap + 33 + 40, Game.run.scrap - scrap)
	ok("results shown", w.hud.panel_kind == "results")


func _saves() -> void:
	print("Saves")
	Game.testing = false
	Game.slot = 2
	Game.mine = true
	var keep := FileAccess.get_file_as_bytes(Game.path_of(2)) if FileAccess.file_exists(Game.path_of(2)) else PackedByteArray()
	await level(1)
	alone()
	for part in Riddles.solution(w.plan.riddles[0], w.st.riddles[0]):
		if not w.st.solved[0]:
			Net.ask("part", [0, part])
	Net.ask("take", [0])
	Net.ask("lantern", [0])
	Net.tell("shift", [1])
	Game.save()
	var got := Game.saved(2)
	ok("written", got.get("hours", [false])[0] and got.visit.has(1))
	Game.run = got
	await level(1)
	ok("as one left it", w.st.solved[0] and w.st.taken.has(0) and w.st.lanterns.has(0) and w.plan.phase == 1 and w.maze.puzzles[0].state.done, w.st)
	ok("wakes at the lantern", range(40).all(func(_i: int) -> bool: return w.wake_up_at().distance_to(w.maze.lanterns[0].at) < 3.2))
	if keep.is_empty():
		Game.erase(2)
	else:
		FileAccess.open(Game.path_of(2), FileAccess.WRITE).store_buffer(keep)
	Game.testing = true


func _end() -> void:
	print("The end")
	Game.run.hours = [true, true, true, true, true]
	Game.run.ending = ""
	for z in 5:
		Game.run.told["back%d" % z] = true
	await level(5)
	await wait(2.0)
	ok("everybody talks at the door", w.hud._line.size() > 0)
	for i in 14:
		w.hud.skip()
		await wait(0.05)
	ok("the choice", w.hud.panel_kind == "choice", w.hud.panel_kind)
	Net.ask("ending", ["carry"])
	ok("the ending", Game.run.ending == "carry" and w.hud.panel_kind == "ending", w.hud.panel_kind)
	await level(0, 2)
	ok("again and harder", w.heat == 2 and w.horde.target_count() > 18, w.horde.target_count())
	await main.call("show_menu")
	await wait(0.3)
	for pg: String in ["main", "slots", "who", "friends", "invite", "settings", "keys"]:
		main.menu.show_page(pg)
		ok("page " + pg, main.menu._box.get_child_count() > 1)
