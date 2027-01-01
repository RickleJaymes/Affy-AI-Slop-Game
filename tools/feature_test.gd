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
	for c in range(41, w.plan.size * w.plan.size):              # best: open to the north and the south, nothing in the way
		var at := w.plan.middle(c)
		if w.plan.room_of(c) < 0 and at.distance_to(w.plan.gate) > 20.0 and w.plan.clear(at, at + Vector3(0, 0, 5)) and w.plan.clear(at, at - Vector3(0, 0, 5)):
			return c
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
	for part: String in ["yard", "fight", "sneak", "death", "powers", "zone", "saves", "end", "rows", "rows2", "freight", "freight2", "street", "street2"]:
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
	await _new_fight()
	alone()
	p.hp = p.hp_most
	p._safe = 0.0
	p.items.bandage = 0
	p.cam.yaw = 0.0
	await wait(0.3)
	# It hits back.
	w.horde.frozen = false
	p.hp = p.hp_most
	var e := w.horde.spawn(p.position + Vector3(0, 0, -1.4), 0)
	w.horde.wake(e, 1)
	for i in 50:                                       # until it has got one in; how soon is up to it
		await wait(0.1)
		if p.hp < p.hp_most:
			break
	ok("it bites", p.hp < p.hp_most and p.hp > p.hp_most * 0.2, p.hp)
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
	ok("until it does", n.turned and n.state in [Dead.CHASE, Dead.WINDUP, Dead.STAGGER, Dead.RECOVER, Dead.GRAB, Dead.GRIP], n.state)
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
	w.director.rest = 0.0
	w.director.stress = 0.0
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
	ok("but not from the front", f.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER, Dead.GRAB, Dead.GRIP], f.state)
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
	var t2 := 0.0
	var mark := three[0]
	for d in three:                                    # the one with room behind it; the others would see one coming, and rightly so
		if w.plan.clear(d.position, d.position + d.basis.z * 3.0):
			mark = d
	alone_but(mark)
	three = [mark]
	p.position = mark.position + mark.basis.z * 3.0 + Vector3(0, 0.1, 0)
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


## What the dead can do since 5.5: swing back on the third light blow, block, get up once more, grab and charge.
func _new_fight() -> void:
	alone()
	p.hp = p.hp_most
	p.stamina = 100.0
	p._safe = 0.0
	p.cam.yaw = 0.0
	w.horde.frozen = true
	var kills: int = w.st.count.kills
	var way := Vector3(0, 0, -1)
	var d := w.horde.spawn(p.position + Vector3(0, 0, -1.4), 0)
	d.rotation.y = PI
	d.hp = 500.0
	for i in 2:
		w.horde.hurt(d.id, 10.0, way, "light", 1)
	ok("two light blows stun", d.state == Dead.STAGGER, d.state)
	w.horde.hurt(d.id, 10.0, way, "light", 1)
	ok("the third one swings back", d.state == Dead.WINDUP, d.state)
	w.horde.hurt(d.id, 10.0, way, "heavy", 1)
	d.hp = 5.0
	w.horde.hurt(d.id, 10.0, way, "light", 1)
	ok("light blows only floor it", d.state == Dead.FLOOR and w.st.count.kills == kills, d.state)
	await wait(0.3)
	ok("finish it is offered", p.fallen == d)
	p.finish(d)
	await wait(0.6)
	ok("finished", d.state == Dead.DOWN and w.st.count.kills == kills + 1, [d.state, w.st.count.kills])
	await wait(0.6)
	alone()
	d = w.horde.spawn(p.position + Vector3(0, 0, -1.4), 0)
	d.hp = 5.0
	w.horde.hurt(d.id, 10.0, way, "light", 1)
	w.horde.frozen = false
	await wait(6.5)
	ok("left alone it gets up again", d.is_up(), d.state)
	w.horde.frozen = true
	w.horde.hurt(d.id, 500.0, way, "light", 1)
	ok("but only once", d.state == Dead.DOWN, d.state)
	alone()
	d = w.horde.spawn(p.position + Vector3(0, 0, -1.4), 2)
	d.rotation.y = PI
	d.set_state(Dead.CHASE)
	var hp := d.hp
	w.horde.hurt(d.id, 26.0, way, "light", 1)
	ok("a Pretender blocks light blows", d.hp > hp - 5.0 and d.state != Dead.STAGGER, [d.hp, d.state])
	w.horde.hurt(d.id, 10.0, way, "shove", 1)
	ok("a shove opens it", d.state == Dead.STAGGER, d.state)
	# Grabbed.
	alone()
	p.hp = p.hp_most
	p.bot = false
	d = w.horde.spawn(p.position + Vector3(0, 0, -1.1), 0)
	d.rotation.y = PI
	d.prey = 1
	w.horde.frozen = false
	d.set_state(Dead.GRAB)
	await wait(1.3)
	ok("it gets hold of one", p.held_by == d.id and d.state == Dead.GRIP, [p.held_by, d.state])
	var had := p.hp
	await wait(1.0)
	ok("and bites", p.hp < had - 6.0 and p.hp > had - 16.0, [had, p.hp])
	for i in 9:
		p.tear_loose(0.16)
	await wait(0.1)
	ok("mashing gets one loose", p.held_by == 0 and d.state == Dead.STAGGER, [p.held_by, d.state])
	if p.id == &"rick":
		alone()
		p.hp = p.hp_most
		p._safe = 0.0
		p.wait = 0.0
		d = w.horde.spawn(p.position + Vector3(0, 0, -1.0), 0)
		d.hp = 900.0
		d.prey = 1
		d.set_state(Dead.GRIP)
		w.horde.frozen = false
		p.held_by = d.id
		p._held_time = 0.0
		p.use_ability()
		await wait(0.9)
		ok("Six Shot gets him out of its arms", p.held_by == 0 and d.hp < 800.0, [p.held_by, d.hp])
		await wait(0.6)
	# Its angry swing is quicker, and a friend's computer has to know.
	alone()
	d = w.horde.spawn(p.position + Vector3(0, 0, -3.0), 0)
	d.set_state(Dead.WINDUP)
	d.mad = true
	var sent := w.horde.pack()
	d.mad = false
	w.horde.take(sent)
	ok("an angry swing is told to everybody", d.mad and d.state == Dead.WINDUP, [d.mad, d.state])
	# Rolled away from in time.
	alone()
	p.stamina = 100.0
	p._safe = 0.0
	d = w.horde.spawn(p.position + Vector3(0, 0, -1.2), 0)
	d.rotation.y = PI
	d.prey = 1
	d.set_state(Dead.GRAB)
	w.horde.frozen = false
	await wait(0.6)
	p.dodge()
	await wait(0.6)
	ok("rolling gets one out of its arms", p.held_by == 0)
	# The warm one's charge.
	alone()
	p.hp = p.hp_most
	p._safe = 0.0
	d = w.horde.spawn(p.position + Vector3(0, 0, -3.0), 3)
	d.rotation.y = PI
	d.prey = 1
	d.goal = Vector3(0, 0, 1)
	d.set_state(Dead.CHARGE)
	w.horde.frozen = false
	await wait(1.6)
	ok("a charge hurts", p.hp < p.hp_most - 30.0 and p.hp > 0.0, [p.hp, d.state])
	p.bot = true
	p.hp = p.hp_most
	p.state = Player.UP
	p.position = w.plan.middle(hall())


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
				ok("Six Shot wants somebody in front", p.wait <= 0.0 and p._fan == 0, p.wait)
				alone()
				var ahead := p.flat_way()
				d = w.horde.spawn(p.position + ahead * 3.0, 0)
				var e := w.horde.spawn(p.position + ahead * 4.0, 0)
				d.hp = 1000.0
				e.hp = 1000.0
				await wait(0.1)
				p.use_ability()
				await wait(1.4)
				ok("Six Shot: six, shared out", d.hp == 880.0 and e.hp == 880.0 and d.state == Dead.STAGGER, [d.hp, e.hp, d.state])
				ok("his own gun, and nothing used", p.has_gun and p.loaded == 6 and p.items.ammo == 6, [p.loaded, p.items.ammo])
				alone()
				d = w.horde.spawn(p.position + ahead * 1.4, 0)
				d.rotation.y = atan2(ahead.x, ahead.z)
				d.set_state(Dead.WINDUP)
				p._safe = 0.0
				p.stamina = 100.0
				d.since = d.windup() * 0.6
				p.dodge()
				ok("Smooth Exit", p.stamina == 100.0 and p.hidden() and p.edge > 0.0, [p.stamina, p.unseen])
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
				p.unseen = 5.0                               # it's about what it hears, not what it sees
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


## What only happens in The Rows.
func _rows() -> void:
	print("The Rows: the dead, the house, the hour")
	Game.run = Game.fresh()
	await level(0)
	var r := w.rows
	var pl := w.plan
	var h := w.horde
	w.director.set_process(false)
	ok("the zone has its own hand-made places", r != null and pl.rooms.size() == 10)
	var asleep := h.all.values().filter(func(d: Dead) -> bool: return d.state == Dead.SLEEP)
	var eating := h.all.values().filter(func(d: Dead) -> bool: return d.state == Dead.FEED)
	ok("some are asleep, some are eating", asleep.size() == pl.beds.size() and eating.size() == pl.meals.size(), [asleep.size(), eating.size()])
	for d: Dead in h.all.values():
		if d not in asleep:
			h.all.erase(d.id)
			d.free()
	# Sneaking past one, then not sneaking.
	p.hp_most = 9999.0
	p.hp = 9999.0
	var one: Dead = asleep.filter(func(d: Dead) -> bool: return not d.penned)[0]
	p.position = one.position + Vector3(1.6, 0, 0)
	p.reset_physics_interpolation()
	p._crouch = true
	await wait(2.0)
	ok("one can creep past a sleeper", one.state == Dead.SLEEP, one.state)
	p._crouch = false
	await wait(1.0)
	ok("walking next to it wakes it", one.state != Dead.SLEEP)
	await wait(2.2)
	ok("and then it comes", one.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER, Dead.GRAB, Dead.GRIP], one.state)
	var two: Dead = asleep.filter(func(d: Dead) -> bool: return not d.penned and d.state == Dead.SLEEP)[0]
	h.noise(two.position + Vector3(3, 0, 0), 9.0, 1)
	await wait(0.2)
	ok("a loud noise wakes one", two.state != Dead.SLEEP)
	var three: Dead = asleep.filter(func(d: Dead) -> bool: return not d.penned and d.state == Dead.SLEEP)[0]
	p.position = three.position + Vector3(0.9, 0, 0)
	ok("a sleeper can be killed quietly", three.open_to_quiet())
	Net.ask("quiet", [three.id, true])
	await wait(1.6)
	ok("and stays dead", not is_instance_valid(three) or not three.is_up())
	# The one behind the fence.
	var caged: Dead = asleep.filter(func(d: Dead) -> bool: return d.penned)[0]
	var was := caged.position
	p.position = pl.origin("field") + Vector3(15.5, 0, 26)
	h.wake(caged, 1)
	await wait(4.0)
	ok("the one behind the fence gets nowhere", caged.position.distance_to(was) < 0.6)
	# The house.
	for d: Dead in h.all.values():
		d.free()
	h.all.clear()
	h.frozen = false
	var o := pl.origin("house")
	var d1 := h.spawn(o + Vector3(12, 0, 17.0), 0)
	p.position = o + Vector3(12, 0.1, 15.0)
	h.wake(d1, 1)
	await wait(0.4)
	p.position = o + Vector3(12, 0.1, 9.0)
	p.reset_physics_interpolation()
	var hp := p.hp
	ok("the house is safe", w.is_safe(p.position))
	await wait(6.0)
	ok("nobody follows inside", not pl.safe.has(pl.tile(d1.position)) and p.hp == hp, d1.position)
	ok("but it knocks", r._bangs > 0, [Dead.keys_state(d1.state), d1.position.distance_to(r.places.door_at), d1.heard.distance_to(r.places.door_at)])
	p.god = true
	for d: Dead in h.all.values():
		d.free()
	h.all.clear()
	h.frozen = true
	for i in 5:
		p.position = o + Vector3(12, 0.1, 9.0)
		await wait(0.2)
		p.position = pl.gate + Vector3(0, 0.1, 0)
		r._away = 15.9
		await wait(0.4)
	ok("the house changes every time", int(w.st.home) == 5, w.st.home)
	# The hour slips.
	h.frozen = false
	r.settle(h)
	var night := pl.place("night")
	var c: int = pl.ends(pl.extra.night).x
	var n: int = pl.ends(pl.extra.night).y
	ok("the hidden room is shut by day", pl.path(c, n).size() != 2)
	w.director.set_process(true)
	w.director.slip(4.0)
	await wait(5.5)
	ok("the hour slips: it's night", w.st.night and w.dark())
	ok("and a wall is open that wasn't", pl.open[pl.extra.night] == 1)
	await wait(6.0)
	var up := h.all.values().filter(func(d: Dead) -> bool: return d.bed and d.state != Dead.SLEEP)
	ok("those asleep got up", up.size() >= 2 or not w.st.night, up.size())
	await wait(3.0)
	ok("and then it's four o'clock again", not w.st.night and pl.open[pl.extra.night] == 0)
	w.director.set_process(false)
	Net.tell("slip", [true])
	p.position = pl.origin("night") + Vector3(6, 0.1, 6)
	await wait(0.4)
	Net.tell("slip", [false])
	ok("found once, it stays open", w.st.found.has("night") and pl.open[pl.extra.night] == 1)
	await wait(1.2)
	Game.run = Game.fresh()


func _rows2() -> void:
	print("The Rows: machines, paper, chalk, pacing")
	Game.run = Game.fresh()
	await level(0)
	alone()
	w.director.set_process(false)
	var r := w.rows
	var pl := w.plan
	p.god = true
	# Paper.
	var most := 0
	for i in pl.pages.size():
		if w.st.pages[i] != "":
			most += 1
			p.position = pl.pages[i].at + Vector3(0, 0.1, 0.8)
			Net.ask("page", [i])
			w.hud.close()
	ok("all pages can be picked up", w.st.pages.all(func(s: String) -> bool: return s == "") and Game.run.lore.size() == most and most == 8, [Game.run.lore, most])
	ok("the Pickards' set is whole and pays", Lore.has_all("pickards", Game.run.lore) and Game.run.nerve >= 1)
	w.hud.found()
	await wait(0.2)
	w.hud.close()
	w._ask_yard(1, "wear", ["rick", "straw"])
	w._ask_yard(1, "wear", ["rick", "cap"])
	p.refit()
	ok("the straw hat can be worn, the other not yet", Game.run.wear.get("rick", "") == "straw" and p.body._worn == "straw", Game.run.wear)
	# Chalk.
	Net.ask("lie", [0, true])
	ok("a lie can be rubbed out", w.st.lies.has(0) and w.st.count.get("fooled", 0) == 0)
	Net.ask("lie", [1, false])
	ok("believing one is remembered", w.st.count.get("fooled", 0) == 1)
	await wait(2.6)
	ok("and somebody comes", w.horde.all.size() > 0)
	Net.ask("lie", [2, true])
	ok("the third set is whole", Lore.has_all("polite", Game.run.lore))
	alone()
	# The silo.
	Net.ask("crank", [0])
	ok("one crank isn't enough", not w.st.found.has("silo"))
	await wait(Rows.HOLD_CRANK + 0.6)
	Net.ask("crank", [1])
	ok("nor both, too slowly", not w.st.found.has("silo"))
	await wait(1.0)
	Net.ask("crank", [0])
	ok("both in time open the silo", w.st.found.has("silo") and pl.open[pl.extra.silo] == 1)
	Net.ask("knife", [])
	ok("the corn knife is theirs", p.weapon.model == "corn_knife", p.weapon)
	# The harvester.
	var d := w.horde.spawn(r.places.mow_at(3.0)[0], 0)
	d.state = Dead.STILL
	var corn := pl.corn.size()
	p.position = r.places.mow_at(8.0)[0] + Vector3(0, 0.1, 0)
	p.god = false
	p.hp = p.hp_most
	for i in 3:
		if pl.riddles[i % 3].kind == "scarecrows" and not w.st.solved[i % 3]:
			r.on_solved(i % 3)
	await wait(3.8)
	ok("the harvester starts by itself", int(w.st.mow) == 1)
	await wait(4.2 + 8.3)
	ok("it hurts whoever stands in its way", p.hp < p.hp_most, p.hp)
	p.god = true
	ok("it kills the dead", not is_instance_valid(d) or not d.is_up())
	await wait(r.places.mow_time() - 7.4)
	ok("it goes through the wall and stays there", int(w.st.mow) == 2 and pl.open[pl.extra.mow] == 1)
	ok("the corn it cut is gone", pl.corn.size() < corn - 60, [corn, pl.corn.size()])
	var e := pl.ends(pl.extra.mow)
	ok("one can walk through the hole", not pl.walk(pl.middle(e.x), pl.middle(e.y)).is_empty() and pl.path(e.x, e.y).size() == 2)
	# Leaving and coming back finds it as it was.
	var kept := w.snapshot()
	Game.run.visit = {0: kept}
	await level(0)
	w.director.set_process(false)
	ok("all of it is still so after a break", int(w.st.mow) == 2 and w.st.found.has("silo") and w.plan.open[w.plan.extra.silo] == 1 and w.st.lies.size() == 3)
	Game.run.visit = {}
	# Pacing.
	alone()
	w.horde.frozen = false
	var dir := w.director
	var calm := dir.crowd()
	dir.stress = 0.95
	dir._feel(0.25)
	ok("after a peak it lets them breathe", dir.resting())
	ok("and sends fewer", dir.crowd() < calm)
	dir.rest = 0.0
	p.position = w.plan.origin("field") + Vector3(15, 0.1, 20)
	p.reset_physics_interpolation()
	p.cam.yaw = 0.0
	await wait(0.3)
	ok("somebody stands there and watches", _watch_tries())
	await wait(0.2)
	p.position = w.rows.watcher.position if w.rows.watcher else p.position
	await wait(0.2)
	ok("and is gone when one goes there", w.rows.watcher == null)
	ok("a scream far off", w.rows.happen("scream", RandomNumberGenerator.new()))
	ok("the lights fail", w.rows.happen("dark", RandomNumberGenerator.new()) and w.rows._dark > 0.0)
	p.hp = p.hp_most * 0.3
	await wait(0.1)
	ok("it has mercy on the badly hurt", dir.mercy())
	# The storm cellar.
	p.position = w.rows.places.cellar.position + Vector3(0, 0.1, -1.6)
	Net.ask("cellar", [])
	ok("the storm cellar is barred at first", not w.over)
	Game.run.clears[0] = 1
	Net.ask("cellar", [])
	await wait(3.0)
	ok("later it leads on to The Freight", Game.world.zone == 1 and Game.run.visit.has(0), Game.world.zone)
	Game.run.clears[0] = 0
	Game.run.visit = {}
	# Whoever dies leaves something for the next visit.
	Game.run.falls[0] = "tdog"
	await level(0)
	ok("the next visit finds what the last one left", w.st.fall == "tdog" and w.rows.places.fall_thing.visible)
	Net.ask("fall", [])
	w.hud.close()
	ok("and it's taken along", w.st.fall == "" and not Game.run.falls.has(0))
	Game.run = Game.fresh()


func _watch_tries() -> bool:
	for i in 30:
		if w.rows.happen("watch", RandomNumberGenerator.new()):
			return true
	return false


## What only happens in The Freight.
func _freight() -> void:
	print("The Freight: steel, boxes, the scale, the house")
	Game.run = Game.fresh()
	await level(1)
	var f := w.freight
	var pl := w.plan
	var h := w.horde
	var d := f.depot
	w.director.set_process(false)
	ok("the zone has its own hand-made places", f != null and pl.rooms.size() == 10 and pl.tunnels.size() >= 3 and pl.boxes.size() >= 3, [pl.rooms.size(), pl.tunnels.size(), pl.boxes.size()])
	var asleep := h.all.values().filter(func(x: Dead) -> bool: return x.state == Dead.SLEEP)
	ok("some are asleep, the caged one is up", asleep.size() == pl.beds.size() - 1 and h.all.values().any(func(x: Dead) -> bool: return x.penned and x.state != Dead.SLEEP), asleep.size())
	p.god = true
	# Steel rings, unless one goes on one's knees or has the shoes for it.
	var caged: Dead = h.all.values().filter(func(x: Dead) -> bool: return x.penned)[0]
	var was := caged.position
	alone_but(caged)
	h.frozen = false
	var steel := Vector3.ZERO
	for q in pl.plates:
		var m := Vector3(q.get_center().x, 0, q.get_center().y)
		if steel == Vector3.ZERO or m.distance_to(was) < steel.distance_to(was):
			steel = m
	ok("there is steel by the cage", steel.distance_to(was) < 9.0, steel.distance_to(was))
	p.position = steel + Vector3(0, 0.1, 0)
	ok("it sounds like steel", w.step_sound() == "metal")
	p.god = false
	p.hp_most = 9999.0
	p.hp = 9999.0
	Net.ask("noise", [steel, 9.0])
	await wait(0.3)
	ok("a step on it is heard", caged.state in [Dead.LOOK, Dead.CHASE] and w.st.count.get("rang", 0) == 1, [caged.state, w.st.count.get("rang", 0)])
	await wait(4.0)
	ok("the one in the cage gets nowhere", caged.position.distance_to(was) < 1.3, caged.position.distance_to(was))
	p.god = true
	alone()
	# Sealed boxes.
	var kinds := pl.boxes.map(func(b: Dictionary) -> String: return b.kind)
	Net.ask("box", [0, true])
	ok("listening opens nothing", w.st.boxes.is_empty())
	var scrap: int = w.st.bags.get(1, {}).get("scrap", 0) if w.st.bags is Dictionary else 0
	for i in kinds.size():
		var there := h.all.size()
		p.position = pl.boxes[i].at + Basis(Vector3.UP, pl.boxes[i].yaw) * Vector3(0, 0.1, -3.0)
		Net.ask("box", [i, false])
		w.hud.close()
		if kinds[i] in ["loot", "page"]:
			ok("a box with something in it (%s)" % kinds[i], h.all.size() == there and w.st.boxes.has(i))
		else:
			ok("a box with somebody in it (%s)" % kinds[i], h.all.size() == there + 1 and w.st.boxes.has(i))
	ok("the page in there is learned", "page" not in kinds or Game.run.lore.any(func(k: String) -> bool: return k.begins_with("riders")), Game.run.lore)
	ok("and it counts for the dare", w.st.count.get("opened", 0) == kinds.size() and scrap >= 0)
	alone()
	# The scale takes two. It doesn't ask who.
	p.position = d.scale_at + Vector3(0, 0.1, 0)
	await wait(1.8)
	ok("one man isn't enough", not w.st.found.has("bay") and f._weight == 1, f._weight)
	var dead := h.spawn(d.scale_at + Vector3(0.8, 0, 0.4), 0)
	await wait(1.6)
	ok("a dead one counts as the second", w.st.found.has("bay") and pl.open[pl.extra.bay] == 1, f._weight)
	dead.free()
	h.all.clear()
	p.position = d.gear_thing.position + Vector3(0, 0.1, 1.0)
	Net.ask("galoshes", [])
	ok("the galoshes are theirs", "galoshes" in Game.run.gear and not d.gear_thing.visible)
	# Paper.
	var most := 0
	for i in pl.pages.size():
		if w.st.pages[i] != "":
			most += 1
			p.position = pl.pages[i].at + Vector3(0, 0.1, 0.8)
			Net.ask("page", [i])
			w.hud.close()
	ok("all pages can be picked up", w.st.pages.all(func(x: String) -> bool: return x == "") and most >= 7, [most, Game.run.lore])
	ok("the night shift's set is whole", Lore.has_all("shift", Game.run.lore), Game.run.lore)
	w._ask_yard(1, "wear", ["rick", "hardhat"])
	w._ask_yard(1, "wear", ["rick", "engineer"])
	p.refit()
	ok("the hard hat can be worn, the cap not yet", Game.run.wear.get("rick", "") == "hardhat" and p.body._worn == "hardhat", Game.run.wear)
	w.hud.found()
	await wait(0.2)
	w.hud.close()
	# Dispatch.
	var o := pl.origin("office")
	h.frozen = false
	var d1 := h.spawn(o + Vector3(12, 0, 17.0), 0)
	p.god = false
	p.hp = p.hp_most
	p.position = o + Vector3(12, 0.1, 15.0)
	h.wake(d1, 1)
	await wait(0.4)
	p.position = o + Vector3(12, 0.1, 9.0)
	p.reset_physics_interpolation()
	var hp := p.hp
	ok("dispatch is safe", w.is_safe(p.position) and w.step_sound() == "wood")
	await wait(6.0)
	ok("nobody follows inside", not pl.safe.has(pl.tile(d1.position)) and p.hp == hp, d1.position)
	ok("but it knocks", f._bangs > 0, d1.position)
	p.god = true
	alone()
	for i in 5:
		p.position = o + Vector3(12, 0.1, 9.0)
		await wait(0.2)
		p.position = pl.gate + Vector3(0, 0.1, 0)
		f._away = 15.9
		await wait(0.4)
		if i == 0:
			ok("the board has their name on it", "RICK" in d.board.text, d.board.text)
	ok("the board changes every time", int(w.st.home) == 5 and "YOU" in d.board.text, w.st.home)


func alone_but(one: Dead) -> void:
	for x: Dead in w.horde.all.values():
		if x != one:
			w.horde.all.erase(x.id)
			x.free()


func _freight2() -> void:
	print("The Freight: power, crane, train, steam")
	Game.run = Game.fresh()
	await level(1)
	alone()
	w.director.set_process(false)
	var f := w.freight
	var pl := w.plan
	var d := f.depot
	p.god = true
	# Steam.
	await wait(0.2)
	var seen := false
	var gone := false
	var blind := false
	for i in 24:
		await wait(0.5)
		seen = seen or pl.steam.has(pl.tile(d.vents[0].at))
		gone = gone or not pl.steam.has(pl.tile(d.vents[0].at))
		for v in d.vents:
			if pl.steam.has(pl.tile(v.at)):
				blind = blind or not pl.sight(v.at + Vector3(3.4, 0, 0), v.at - Vector3(3.4, 0, 0)) or not pl.sight(v.at + Vector3(0, 0, 3.4), v.at - Vector3(0, 0, 3.4))
	ok("the vents blow, and stop", seen and gone)
	ok("nobody sees through steam", blind)
	# The train.
	w.horde.frozen = false
	var x := w.horde.spawn(pl.origin("yard") + Vector3(15, 0, 20), 0)
	p.position = pl.gate + Vector3(0, 0.1, 0)
	await wait(0.3)
	ok("the train comes", f.happen("train", RandomNumberGenerator.new()))
	await wait(3.0)
	Net.ask("noise", [x.position + Vector3(3, 0, 0), 9.0])
	await wait(0.2)
	ok("nobody hears a thing meanwhile", f.drowned() and x.state in [Dead.IDLE, Dead.WANDER], x.state)
	await wait(12.0)
	x.state = Dead.IDLE
	Net.ask("noise", [x.position + Vector3(3, 0, 0), 9.0])
	await wait(0.2)
	ok("afterwards they do", not f.drowned() and x.state not in [Dead.IDLE, Dead.WANDER], x.state)
	alone()
	# The power fails by itself.
	var a := pl.ends(pl.extra.siding)
	ok("the siding is shut", pl.open[pl.extra.siding] == 0)
	Net.tell("slip", [true])
	await wait(0.3)
	ok("the power goes, every lamp is out", w.st.night and d.lamps.all(func(l: Dictionary) -> bool: return not l.on))
	ok("and the siding is there", pl.open[pl.extra.siding] == 1 and pl.path(a.x, a.y).size() == 2)
	p.position = pl.origin("siding") + Vector3(6, 0.1, 9)
	await wait(0.4)
	Net.tell("slip", [false])
	await wait(1.0)
	var on := d.lamps.filter(func(l: Dictionary) -> bool: return l.on).size()
	ok("the lamps come back one at a time", on > 0 and on < d.lamps.size(), [on, d.lamps.size()])
	await wait(0.42 * d.lamps.size() + 1.0)
	ok("until they're all lit", d.lamps.all(func(l: Dictionary) -> bool: return l.on))
	ok("found once, the siding stays", w.st.found.has("siding") and pl.open[pl.extra.siding] == 1)
	# All breakers green.
	p.position = pl.origin("yard") + Vector3(15, 0.1, 22)
	var y := pl.riddles.map(func(r: Dictionary) -> String: return r.kind).find("breakers")
	ok("the wall is there", pl.open[pl.extra.lift] == 0)
	w.st.solved[y] = true
	f.on_solved(y)
	await wait(5.0)
	ok("the breakers bring it all down", int(w.st.surge) == 1 and d.lamps.all(func(l: Dictionary) -> bool: return not l.on))
	var counts := []
	var men := 0
	for i in 6:
		await wait(Freight.EACH)
		counts.append(d.flood_at.size() - range(d.flood_at.size()).filter(func(k: int) -> bool: return not d.lamps[k + d.lamps.size() - d.flood_at.size() - w.maze.street_lamps.size()].on).size())
		men += int(f.watcher != null)
	ok("one lamp after another", counts[0] < counts[2] and counts[2] < counts[4], counts)
	ok("somebody stands under them", men >= 3, men)
	ok("the director keeps out of it", not f.ready_to_slip())
	await wait(10.0)
	ok("nobody's left there", f.watcher == null)
	await wait(8.0)
	ok("the crane has taken the wall", int(w.st.surge) == 2 and pl.open[pl.extra.lift] == 1 and d.load_ != null, w.st.surge)
	var e := pl.ends(pl.extra.lift)
	ok("one can walk through there", pl.path(e.x, e.y).size() == 2 and not pl.walk(pl.middle(e.x), pl.middle(e.y)).is_empty())
	alone()
	# Leaving and coming back finds it as it was.
	Net.tell("found", ["bay"])
	Net.tell("box", [1, "loot", 1])
	Game.run.visit = {1: w.snapshot()}
	await level(1)
	w.director.set_process(false)
	f = w.freight
	ok("all of it is still so after a break", int(w.st.surge) == 2 and f.depot.load_ != null and w.plan.open[w.plan.extra.lift] == 1 and w.plan.open[w.plan.extra.bay] == 1 and w.st.boxes.has(1) and not f.depot.box_things[1].enabled)
	Game.run.visit = {}
	# Night for good.
	alone()
	p.god = true
	p.position = w.plan.gate + Vector3(0, 0.1, 0)
	w.st.hour = true
	f.on_hour()
	await wait(0.5)
	ok("with the hour the power's gone for good", w.st.night)
	p.position = f.depot.flood_at[2] + Vector3(0, 0.1, 0)
	await wait(0.5)
	ok("lamps come on for whoever walks by", f.depot.lamps.any(func(l: Dictionary) -> bool: return l.on) and f.depot.lamps.any(func(l: Dictionary) -> bool: return not l.on))
	w.st.hour = false
	# On to Main Street.
	p.position = f.depot.way_out.position + Vector3(0, 0.1, -0.8)
	Net.ask("culvert", [])
	ok("the culvert is shut at first", not w.over)
	Game.run.clears[1] = 1
	Net.ask("culvert", [])
	await wait(3.0)
	ok("later it leads on to Main Street", Game.world.zone == 2 and Game.run.visit.has(1), Game.world.zone)
	Game.run = Game.fresh()


func _street() -> void:
	print("Main Street: the window, the cashiers, the photo, the bar")
	Game.run = Game.fresh()
	await level(2)
	var m := w.street
	var pl := w.plan
	var h := w.horde
	var s := m.street
	w.director.set_process(false)
	ok("the zone has its own hand-made places", m != null and pl.rooms.size() == 10 and pl.shops.size() >= 16 and s.shutters.size() == pl.shops.size(), [pl.rooms.size(), pl.shops.size()])
	ok("four shops have somebody in them", pl.shops.filter(func(x: Dictionary) -> bool: return x.what == "dead").size() == 4)
	ok("what lies in the shops waits", range(pl.loot.size()).filter(func(i: int) -> bool: return pl.loot[i].has("shop")).all(func(i: int) -> bool: return not w.maze.pickups[i].enabled))
	p.god = true
	# The one in the window only moves while nobody looks.
	var caged: Dead = m._caged
	h.frozen = false
	p.position = s.glass_at + Vector3(0, 0.1, 6.0)
	p.reset_physics_interpolation()
	p.cam.reset(p.position, 0.0)
	await wait(0.4)
	var was := caged.position
	await wait(1.5)
	ok("looked at, it stands still", caged.position.distance_to(was) < 0.02, caged.position.distance_to(was))
	p.cam.reset(p.position, PI)
	await wait(1.6)
	ok("looked away from, it has come to the glass", caged.position.distance_to(was) > 0.5 and caged.position.z > s.glass_at.z + 0.6, [was, caged.position])
	var inside := caged.position
	p.position = s.glass_at + Vector3(4.0, 0.1, 0.5)
	await wait(1.6)
	ok("it can't get out", absf(caged.position.x - s.glass_at.x) < 1.3 and absf(caged.position.z - s.glass_at.z) < 1.3 and caged.state == Dead.STILL, [inside, caged.position, caged.state])
	# Buying from the dead.
	var clerk: Dead = m._clerks[0]
	h.all.values().filter(func(x: Dead) -> bool: return not x.penned).all(func(x: Dead) -> bool:
		h.all.erase(x.id)
		x.free()
		return true)
	p.position = s.clerk_things[0].position + Basis(Vector3.UP, pl.clerks[0].yaw) * Vector3(0, 0.1, -1.0)
	p.pocket = 3
	p.items.bottle = 0
	await wait(0.2)
	ok("the stand says what it has", "bottle" in s.clerk_things[0].prompt and "8" in s.clerk_things[0].prompt and "3" in s.clerk_things[0].sub, [s.clerk_things[0].prompt, s.clerk_things[0].sub])
	Net.ask("buy", s.clerk_things[0].args)
	ok("no money, no gum", p.items.bottle == 0 and p.pocket == 3)
	p.pocket = 60
	await wait(0.1)
	Net.ask("buy", s.clerk_things[0].args)
	w.hud.close()
	ok("a bottle for eight", p.items.bottle == 1 and p.pocket == 52, [p.items.bottle, p.pocket])
	ok("with a receipt", "gum-0" in Game.run.lore and w.st.count.get("bought", 0) == 1)
	await wait(1.5)
	ok("he doesn't mind them", clerk.is_up() and not clerk.turned and clerk.state not in [Dead.CHASE, Dead.WINDUP], clerk.state)
	p.hp = p.hp_most * 0.3
	var hp := p.hp
	Net.ask("buy", [2, p.pocket])
	w.hud.close()
	ok("a taco heals at once", p.hp > hp + 20.0 and p.pocket == 40, [hp, p.hp, p.pocket])
	Net.ask("buy", [1, p.pocket])
	w.hud.close()
	ok("all three receipts make a set", Lore.has_all("gum", Game.run.lore) and w.st.count.bought == 3, Game.run.lore)
	h.hurt(clerk.id, 5.0, Vector3(0, 0, 1), "light", 1)
	await wait(0.3)
	ok("hit one, and his stand is shut", w.st.shut.has(0) and not s.clerk_things[0].enabled and not clerk.penned and w.st.count.get("cashier", 0) == 1, [clerk.turned, w.st.shut])
	# A group photo, alone.
	alone()
	m._clerks.clear()
	h.frozen = false
	ok("the store is shut", pl.open[pl.extra.store] == 0)
	p.position = s.photo_at + Vector3(0, 0.1, 0)
	Net.ask("photo", [])
	await wait(5.6)
	ok("one isn't a group", not w.st.found.has("store") and "NEED 2" in s.photo.text, s.photo.text)
	for i in 3:
		p.position = s.dummy.position + s.photo_turn * Vector3(0.9, 0.1, 0.4)
		Net.ask("dummy", [])
		await wait(0.6)
	ok("the mannequin stands on the marks", int(w.st.dummy) == 3 and m.in_picture(s.dummy.position) and not s.dummy_thing.enabled, s.dummy.position)
	p.position = s.photo_at + Vector3(0, 0.1, 0)
	Net.ask("photo", [])
	await wait(5.6)
	ok("two are, and there's a third in the picture", w.st.found.has("store") and pl.open[pl.extra.store] == 1 and s.photo.text.begins_with("3"), s.photo.text)
	p.position = s.gear_thing.position + Vector3(0, 0.1, 1.0)
	Net.ask("flour", [])
	ok("the flour is theirs", "flour" in Game.run.gear and not s.gear_thing.visible)
	# Paper.
	var most := 0
	for i in pl.pages.size():
		if w.st.pages[i] != "":
			most += 1
			p.position = pl.pages[i].at + Vector3(0, 0.1, 0.8)
			Net.ask("page", [i])
			w.hud.close()
	ok("all pages can be picked up", w.st.pages.all(func(x: String) -> bool: return x == "") and most >= 7, [most, Game.run.lore])
	ok("the mayor's set is whole", Lore.has_all("mayor", Game.run.lore), Game.run.lore)
	w._ask_yard(1, "wear", ["rick", "tophat"])
	p.refit()
	ok("his hat can be worn", Game.run.wear.get("rick", "") == "tophat" and p.body._worn == "tophat", Game.run.wear)
	# The bar.
	var o := pl.origin("bar")
	var d1 := h.spawn(o + Vector3(12, 0, 17.0), 0)
	p.god = false
	p.hp = p.hp_most
	p.position = o + Vector3(12, 0.1, 15.0)
	h.wake(d1, 1)
	await wait(0.4)
	p.position = o + Vector3(12, 0.1, 9.6)
	p.reset_physics_interpolation()
	hp = p.hp
	ok("the bar is safe", w.is_safe(p.position) and w.step_sound() == "wood")
	await wait(6.0)
	ok("nobody follows inside", not pl.safe.has(pl.tile(d1.position)) and p.hp == hp, d1.position)
	ok("but it knocks", m._bangs > 0, d1.position)
	Net.ask("juke", [])
	ok("the jukebox plays", int(w.st.juke) == 1 and is_instance_valid(m._song))
	for i in Yard.SONGS.size():
		Net.ask("juke", [])
	ok("and stops", int(w.st.juke) == 0 and m._song == null)
	p.god = true
	alone()
	for i in 5:
		p.position = o + Vector3(12, 0.1, 9.6)
		await wait(0.2)
		p.position = pl.gate + Vector3(0, 0.1, 0)
		m._away = 15.9
		await wait(0.4)
		if i == 1:
			ok("they owe her money", "RICK" in s.tab.text, s.tab.text)
	ok("the bar changes every time", int(w.st.home) == 5 and s.tab.text == "LAST CALL" and s.regulars.size() >= 2, [w.st.home, s.tab.text])


func _street2() -> void:
	print("Main Street: six strokes, mannequins, a minute before six")
	Game.run = Game.fresh()
	await level(2)
	alone()
	w.director.set_process(false)
	var m := w.street
	var pl := w.plan
	var s := m.street
	var h := w.horde
	p.god = true
	# Those nobody looks at turn round.
	p.position = pl.origin("square") + Vector3(18, 0.1, 9.0)
	p.cam.reset(p.position, 0.0)
	await wait(0.3)
	ok("the mannequins turn", m.happen("stare", RandomNumberGenerator.new()) and m._stare > 0.0)
	await wait(1.0)
	ok("some have, where they weren't seen", m._turned.size() > 0, m._turned.size())
	# A minute before six.
	ok("the lost and found isn't there", pl.open[pl.extra.lost] == 0)
	Net.tell("slip", [true])
	await wait(0.3)
	var a := pl.ends(pl.extra.lost)
	ok("in the dark it is", w.st.night and pl.open[pl.extra.lost] == 1 and pl.path(a.x, a.y).size() == 2)
	Net.tell("slip", [false])
	await wait(0.5)
	ok("and then it's gone again", pl.open[pl.extra.lost] == 0)
	Net.tell("slip", [true])
	p.position = pl.origin("lost") + Vector3(6, 0.1, 7)
	await wait(0.5)
	Net.tell("slip", [false])
	await wait(0.5)
	ok("found once, it stays", w.st.found.has("lost") and pl.open[pl.extra.lost] == 1)
	# The clocks are right.
	p.position = pl.origin("square") + Vector3(15, 0.1, 15)
	var y := pl.riddles.map(func(r: Dictionary) -> String: return r.kind).find("clocks")
	ok("no shop is open, and no way through", pl.open[pl.extra.arcade] == 0 and s.shutters[0].position.y < 0.05)
	w.st.solved[y] = true
	m.on_solved(y)
	await wait(3.2)
	ok("the bell starts", int(w.st.open) == 1 and not m.ready_to_slip() and not m.happen("stare", RandomNumberGenerator.new()))
	await wait(MainStreet.ALL_UP - 2.0)
	var up := s.shutters.map(func(x: MeshInstance3D) -> float: return x.position.y)
	ok("before the last one they're all up a hand's width", up.min() > 0.1 and up.max() < 0.7, [up.min(), up.max()])
	ok("four wait behind them", m._out.size() == 4 and m._out.all(func(x: Dead) -> bool: return x.state == Dead.STAGGER), m._out.size())
	h.frozen = false
	var from: Array = m._out.map(func(x: Dead) -> Vector3: return x.position)
	p.position = pl.gate + Vector3(0, 0.1, 0)
	await wait(5.0)
	ok("all open at once", s.shutters.all(func(x: MeshInstance3D) -> bool: return x.position.y > 2.4) and s.arcade.all(func(x: MeshInstance3D) -> bool: return x.position.y > 2.4))
	await wait(4.5)
	var out := 0
	for i in 4:
		out += int(is_instance_valid(m._out[i]) and m._out[i].position.distance_to(from[i]) > 1.0)
	ok("they come out", out >= 3, out)
	ok("one shop goes right through", int(w.st.open) == 2 and pl.open[pl.extra.arcade] == 1)
	var e := pl.ends(pl.extra.arcade)
	ok("one can walk through there", pl.path(e.x, e.y).size() == 2 and not pl.walk(pl.middle(e.x), pl.middle(e.y)).is_empty())
	ok("now one can take what's in them", range(pl.loot.size()).filter(func(i: int) -> bool: return pl.loot[i].has("shop")).all(func(i: int) -> bool: return w.maze.pickups[i].enabled and w.maze.pickups[i].visible))
	alone()
	# Through the shop on foot.
	p.position = pl.middle(e.y) + Vector3(0, 0.1, 0)
	p.reset_physics_interpolation()
	var space := p.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(pl.middle(e.x) + Vector3(0, 1, 0), pl.middle(e.y) + Vector3(0, 1, 0), Build.WALLS | Build.THINGS)
	ok("nothing is left in the doorway", space.intersect_ray(ray).is_empty(), space.intersect_ray(ray))
	# Leaving and coming back finds it as it was.
	Net.tell("found", ["store"])
	Net.tell("shut", [1, false])
	Net.tell("dummy", [2])
	Game.run.visit = {2: w.snapshot()}
	await level(2)
	w.director.set_process(false)
	m = w.street
	s = m.street
	ok("all of it is still so after a break", int(w.st.open) == 2 and s.shutters[0].position.y > 2.4 and w.plan.open[w.plan.extra.arcade] == 1 and w.plan.open[w.plan.extra.store] == 1 and w.plan.open[w.plan.extra.lost] == 1 and s.clerk_signs[1].text == "CLOSED" and int(w.st.dummy) == 2)
	Game.run.visit = {}
	# On to The Drains.
	p.god = true
	p.position = s.way_out.position + Vector3(0, 0.1, -0.8)
	Net.ask("manhole", [])
	ok("the manhole is shut at first", not w.over)
	Game.run.clears[2] = 1
	Net.ask("manhole", [])
	await wait(3.0)
	ok("later it leads on to The Drains", Game.world.zone == 3 and Game.run.visit.has(2), Game.world.zone)
	Game.run = Game.fresh()
