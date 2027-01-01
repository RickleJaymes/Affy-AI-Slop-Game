## The Yard: the one safe place. Five gates, a fire, a taco truck, and what the scrap has bought so far.
class_name Yard
extends Node3D

const HALF := Vector2(27, 21)
const GATES := [Vector3(-18, 0, -21), Vector3(-9, 0, -21), Vector3(0, 0, -21), Vector3(9, 0, -21), Vector3(18, 0, -21)]
const SPOTS := {"bench": Vector3(-20.5, 0, 6), "locker": Vector3(-23.5, 0, 0), "kitchen": Vector3(13.5, 0, 5.5), "tower": Vector3(20.5, 0, 12.5), "bunks": Vector3(-10.5, 0, 15.5)}
const FOLK := {&"rick": [Vector3(-3.6, 0, 3.8), -0.9], &"affy": [Vector3(3.2, 0, 4.4), 1.0], &"gob": [Vector3(-7.5, 0, -14.8), 0.3], &"moist": [Vector3(11.0, 0, 7.6), 1.9],
	&"bd": [Vector3(-15.5, 0, 9.0), 2.6], &"bunny": [Vector3(-1.2, 0, 1.6), 3.0], &"tdog": [Vector3(8.6, 0, 3.2), 0.5], &"old_man": [Vector3(-17.0, 0, 3.6), -1.2], &"lapper": [Vector3(15.5, 0, 9.6), 0.9]}
const START := Vector3(0, 0, 10)

var world: World
var folk := {}                        ## character -> {body, thing, node, talk}
var _built := {}
var _gates: Array[Dictionary] = []
var _deer: Array[Node3D] = []
var _flame: MeshInstance3D
var _fire: OmniLight3D
var _t := 0.0


func build(w: World) -> void:
	world = w
	var look: Dictionary = Looks.ALL[Looks.YARD]
	Looks.light(self, look)
	Looks.horizon(self, look, Vector3.ZERO, 70.0)
	var ground := MeshInstance3D.new()
	ground.mesh = Looks.ground(Looks.YARD, 200, 180, 11)
	ground.position = Vector3(-100, 0, -90)
	add_child(ground)
	Build.solid(self, Vector3(200, 2, 200), Transform3D(Basis.IDENTITY, Vector3(0, -1, 0)))
	_walls()
	_gate_row()
	_middle()
	_plants()
	for id: StringName in FOLK:
		_person(id)
	refresh()
	Sound.loop("wind", self, -11.0)
	Sound.loop("birds", self, -17.0)


func _walls() -> void:
	var at := []
	for i in 9:
		var x := -24.0 + i * 6.0
		at.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, HALF.y + 0.8)))
		if not GATES.any(func(g: Vector3) -> bool: return absf(g.x - x) < 0.1):
			at.append(Transform3D(Basis.IDENTITY, Vector3(x, 0, -HALF.y - 0.8)))
	for i in 7:
		var z := -18.0 + i * 6.0
		at.append(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(HALF.x + 0.8, 0, z)))
		at.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-HALF.x - 0.8, 0, z)))
	at.append_array([Transform3D(Basis.IDENTITY, Vector3(-13.5, 0, -HALF.y - 1.4)), Transform3D(Basis.IDENTITY, Vector3(-4.5, 0, -HALF.y - 1.4)), Transform3D(Basis.IDENTITY, Vector3(4.5, 0, -HALF.y - 1.4)), Transform3D(Basis.IDENTITY, Vector3(13.5, 0, -HALF.y - 1.4)), Transform3D(Basis.IDENTITY, Vector3(24, 0, -HALF.y - 1.4)), Transform3D(Basis.IDENTITY, Vector3(-24, 0, -HALF.y - 1.4))])
	Build.many(self, Looks.outer(Looks.YARD), at)
	for s: Array in [[Vector3(60, 40, 1.8), Vector3(0, 20, -HALF.y - 0.8)], [Vector3(60, 40, 1.8), Vector3(0, 20, HALF.y + 0.8)], [Vector3(1.8, 40, 50), Vector3(HALF.x + 0.8, 20, 0)], [Vector3(1.8, 40, 50), Vector3(-HALF.x - 0.8, 20, 0)]]:
		Build.solid(self, s[0], Transform3D(Basis.IDENTITY, s[1]))
	var ivy: Array = Looks.ALL[Looks.YARD].ivy
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var hang := [[], []]
	for x: Transform3D in at:
		for i in 3:
			hang[r.randi() % 2].append(x * Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.9, 1.2)), Vector3(r.randf_range(-2.4, 2.4), r.randf_range(7, 21), 0.86)))
	for i in 2:
		Build.many(self, Flora.ivy(i + 1, ivy), hang[i], 0.0, false)


func _gate_row() -> void:
	for z in 5:
		var g: Vector3 = GATES[z]
		var m := MeshInstance3D.new()
		m.mesh = Maze.gate_mesh(z)
		m.transform = Transform3D(Basis(Vector3.UP, PI), g + Vector3(0, 0, -0.8))
		if z == 3:
			m.scale = Vector3(1, 1, 1)
		add_child(m)
		var sign := MeshInstance3D.new()
		var s := Shape.new(z)
		s.box(Vector3(0, 0, 0), Vector3(4.6, 1.0, 0.16), Props.WOOD)
		s.box(Vector3(0, 0, 0.04), Vector3(4.4, 0.84, 0.14), Props.WOOD.lightened(0.1))
		sign.mesh = s.commit()
		sign.position = g + Vector3(0, 6.75, 0.5)
		add_child(sign)
		var name := Build.label(self, "", Transform3D(Basis.IDENTITY, g + Vector3(0, 6.88, 0.65)), 0.42)
		var sub := Build.label(self, "", Transform3D(Basis.IDENTITY, g + Vector3(0, 6.5, 0.65)), 0.24, Color(0.85, 0.75, 0.55))
		name.visibility_range_end = 0.0
		sub.visibility_range_end = 0.0
		var t := Thing.make(self, g + Vector3(0, 0, 0.6), "", "start", [z], 0.6, 3.0)
		var l := Build.lamp_light(self, g + Vector3(0, 5.2, 2.0), Color(1, 0.8, 0.5), 2.4, 9.0)
		_gates.append({"name": name, "sub": sub, "thing": t, "light": l})
	# The door with the marks.
	var s2 := Shape.new(48)
	s2.box(Vector3(0, 1.6, 0), Vector3(3.4, 3.2, 0.2), Props.STEEL.darkened(0.35))
	for g in 9:
		for i in 5:
			s2.box(Vector3(-1.35 + (g % 5) * 0.62 + (i * 0.09 if i < 4 else 0.13), 2.5 - (g / 5) * 0.7, 0.11), Vector3(0.025, 0.42 if i < 4 else 0.55, 0.02), Color(0.95, 0.94, 0.88), Vector2.ONE, Vector3(0, 0, 0.0 if i < 4 else 1.0))
	for i in 3:
		s2.box(Vector3(-1.35 + i * 0.09, 1.1, 0.11), Vector3(0.025, 0.42, 0.02), Color(0.95, 0.94, 0.88))
	var door := MeshInstance3D.new()
	door.mesh = s2.commit()
	door.position = Vector3(-4.5, 0, -HALF.y + 0.15)
	add_child(door)


func _middle() -> void:
	Build.prop(self, "campfire", 0, Vector3(0, 0, 3), 0.0, 1.2)
	_flame = Build.prop(self, "flame", 0, Vector3(0, 0, 3), 0.0, 1.2, false)
	_fire = Build.lamp_light(self, Vector3(0, 1.3, 3), Color(1.0, 0.55, 0.2), 3.5, 9.0)
	Sound.loop("fire", _flame, -4.0, Sound.EFFECTS, 4.0)
	for a: float in [0.6, 2.3, 4.2]:
		Build.prop(self, "bench_seat", 0, Vector3(sin(a) * 3.4, 0, 3 + cos(a) * 3.4), a + PI)
	Build.prop(self, "trailer", 0, Vector3(-17, 0, 17.6), 0.0, 1.0, true, true)
	Build.prop(self, "trailer", 1, Vector3(-3, 0, 18.4), 0.05, 1.0, true, true)
	Build.prop(self, "car", 0, Vector3(6.5, 0, 16.0), 1.9, 1.0, true, true)
	Build.prop(self, "car", 2, Vector3(24, 0, -3), 0.2, 1.0, true, true)
	Build.prop(self, "helicopter", 0, Vector3(21, 0, 3), 2.4, 1.0, false)
	Build.solid(self, Vector3(3, 3, 6), Transform3D(Basis(Vector3.UP, 2.4), Vector3(21, 1.5, 3)))
	Build.prop(self, "fire_truck", 0, Vector3(-23, 0, -11), 0.15, 1.0, true, true)
	Build.prop(self, "power_pole", 0, Vector3(-13.5, 0, -8), 0.3, 1.0, true)
	Build.prop(self, "power_pole", 0, Vector3(15, 0, -9), 0.1, 1.0, true)
	for i in 3:
		for x: float in [-0.95, 0.95]:
			pass
	for p: Array in [["barrel", 1, -21, 12], ["barrel", 0, -20.2, 12.4], ["crate", 0, -18, 9], ["pallet", 3, 16, -15], ["crate", 1, 17.5, -15.4], ["reel", 0, 23, -14], ["hay", 0, 24, 18], ["hay", 1, 22, 18.6], ["trash", 0, 9.5, 14], ["cone", 0, -14, -17.5], ["cone", 0, 14, -17.5], ["boulder", 1, -25, 19], ["rubble", 0, 25, -18], ["lamp", 0, -6, -12], ["lamp", 0, 6, -12]]:
		Build.prop(self, p[0], p[1], Vector3(p[2], 0, p[3]), hash(p) % 6)
	for x: float in [-6.0, 6.0]:
		Build.lamp_light(self, Vector3(x, 4.3, -12), Color(1, 0.82, 0.5), 1.6, 9.0)
	var glass := Thing.make(self, Vector3(-3, 0, 16.2), "Character and skills", "mirror", [], 0.0, 2.4)
	glass.model(Props.get_mesh("mirror"), Transform3D(Basis(Vector3.UP, 0.1), Vector3.ZERO))
	for i in 2:
		var d := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = Critters.deer()
		d.add_child(m)
		d.position = Vector3(12 - i * 4.0, 0, -4 - i * 3.0)
		d.set_meta("goal", d.position)
		add_child(d)
		_deer.append(d)


func _plants() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for i in 11:
		var side := i % 2 * 2.0 - 1.0
		var at := Vector3(side * r.randf_range(20, 25.5), 0, r.randf_range(-16, 19))
		if i < 3:
			at = Vector3(r.randf_range(-22, 22), 0, 19.6)
		if SPOTS.values().any(func(s: Vector3) -> bool: return s.distance_to(at) < 5.0) or at.distance_to(Vector3(21, 0, 3)) < 5.0 or at.distance_to(Vector3(-23, 0, -11)) < 5.5 or at.distance_to(Vector3(24, 0, -3)) < 4.0:
			continue
		var t := MeshInstance3D.new()
		t.mesh = Maze._pine(r.randi() % 5)
		t.transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.9, 1.3)), at)
		add_child(t)
		Build.solid(self, Vector3(0.6, 6, 0.6), Transform3D(Basis.IDENTITY, at + Vector3(0, 3, 0)), Build.THINGS)
	var out := []                                          # the woods beyond, over the wall's edge
	for i in 60:
		var a := r.randf() * TAU
		out.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(2.6, 4.0)), Vector3(cos(a) * r.randf_range(52, 80), -4, sin(a) * r.randf_range(48, 76))))
	for k in 3:
		Build.many(self, Flora.pine(k + 1, k == 2), out.slice(k * 20, k * 20 + 20), 0.0, false)
	var lists := [[], [], []]
	var tones: Array = Looks.ALL[Looks.YARD].grass
	for i in int(3800 * Display.grass()):
		var p := Vector3(r.randf_range(-HALF.x, HALF.x), -0.02, r.randf_range(-HALF.y, HALF.y))
		var worn := Vector2(p.x, p.z - 3).length() < 6.5 or absf(p.x) < 2.5 and p.z < 12 or p.z < -15 and r.randf() < 0.8
		if worn and r.randf() < 0.93:
			continue
		lists[r.randi() % 3].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.4)), p))
	for k in 3:
		Build.many(self, Flora.grass(k + 1, tones, [0.35, 0.5, 0.75][k]), lists[k], 0.0, false)


func _person(id: StringName) -> void:
	var n := Node3D.new()
	n.position = FOLK[id][0]
	n.rotation.y = FOLK[id][1]
	add_child(n)
	var b := Body.new()
	b.setup(People.survivor(id), false, 0.11 * FOLK.keys().find(id))
	n.add_child(b)
	var t := Thing.make(n, Vector3.ZERO, "Talk to " + (str(Data.CAST[id].name) if Data.CAST.has(id) else "Gob"), "talk", [id], 0.0, 2.6)
	t.mark = 1.6
	var solid := Build.solid(n, Vector3(0.5, 1.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 0)), Build.THINGS)
	folk[id] = {"node": n, "body": b, "thing": t, "solid": solid, "line": 0}


## What is built, which gates are open, who is played by somebody.
func refresh() -> void:
	if Game.run.is_empty():
		return
	var reach := Game.reached()
	for z in 5:
		var g := _gates[z]
		var opened: bool = z <= reach
		var done: bool = Game.run.hours[z]
		g.name.text = (Data.ZONES[z] as String).to_upper()
		g.sub.text = "DONE. Next run is harder (%d)" % (Game.run.clears[z] + 1) if done else "OPEN" if opened else "LOCKED"
		g.thing.prompt = "Enter %s" % Data.ZONES[z] if opened else "Locked"
		g.thing.enabled = true
		g.thing.hold = 0.6 if opened else 0.0
		(g.light as Light3D).visible = opened
	for what: String in SPOTS:
		_place(what, Game.yard(what))
	var played := world.played()
	for id: StringName in folk:
		var here: bool = id not in played
		folk[id].node.visible = here
		folk[id].thing.enabled = here
		(folk[id].solid as StaticBody3D).collision_layer = Build.THINGS if here else 0


func _place(what: String, level: int) -> void:
	if _built.has(what):
		if _built[what].level == level:
			return
		(_built[what].node as Node).queue_free()
	var n := Node3D.new()
	n.position = SPOTS[what]
	add_child(n)
	_built[what] = {"node": n, "level": level}
	var info: Array = Data.YARD[what]
	var t := Thing.make(n, Vector3.ZERO, "", "", [], 0.0, 3.2)
	t.mark = 1.2
	if level < info.size() - 1:
		t.what = "build"
		t.args = [what]
		t.prompt = "%s %s  (%d scrap)" % ["Build" if level == 0 else "Upgrade", (info[0] as String).to_lower(), info[level + 1][0]]
		t.sub = info[level + 1][1]
		t.hold = 0.9
	else:
		t.prompt = info[0]
		t.sub = "Fully upgraded"
	match what:
		"bench":
			n.rotation.y = PI / 2
			t.position = Vector3(0, 0, -0.9)
			Build.prop(n, "table", level, Vector3.ZERO)
			for i in level:
				Build.prop(n, Data.WEAPONS[i + 1].model, 0, Vector3(-0.7 + i * 0.55, 1.75, 0.3), PI / 2, 0.9, false)
		"locker":
			n.rotation.y = -PI / 2
			t.position = Vector3(0, 0, -0.9)
			Build.prop(n, "locker" if level > 0 else "crate", level, Vector3.ZERO)
			if level > 0:
				Build.prop(n, "revolver", 0, Vector3(0, 1.4, -0.35), PI / 2, 1.3, false)
		"kitchen":
			t.position = Vector3(-2.2, 0, 0.9)
			var truck := Build.prop(n, "truck", 0, Vector3.ZERO, PI, 1.0, true, true)
			truck.set_instance_shader_parameter("tint", Color.WHITE if level > 0 else Color(0.5, 0.47, 0.45))
			if level > 0:
				Build.lamp_light(n, Vector3(-2.2, 2.6, -1), Color(1, 0.75, 0.4), 2.5, 7.0)
				Build.prop(n, "stall", 1, Vector3(-4.5, 0, -3.4), 0.6)
			_radio(n, level > 0)
			if level > 1:
				Build.prop(n, "platter", 3, Vector3(-4.4, 0.92, -3.4), 0.0, 1.0, false)
		"tower":
			t.position = Vector3(-1.4, 0, -1.6)
			Build.prop(n, "tower", mini(level, 1), Vector3.ZERO, 0.0, 1.0, false)
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				Build.solid(n, Vector3(0.3, 5, 0.3), Transform3D(Basis.IDENTITY, Vector3(q.x * 1.25, 2.5, q.y * 1.25)), Build.THINGS)
			if level > 1:
				Build.lamp_light(n, Vector3(0, 6.4, 0), Color(1, 0.85, 0.55), 3.0, 14.0)
				Build.prop(n, "mast", 0, Vector3(3.0, 0, 1.0), 0.0, 0.45, false)
		"bunks":
			t.position = Vector3(0, 0, -1.6)
			for i in 1 + level:
				Build.prop(n, "bed", i, Vector3(-1.6 + i * 1.5, 0, 0), 0.05 * i)
			if level > 1:
				Build.prop(n, "stall", 2, Vector3(0.2, 0, 1.6), 0.0, 1.3, false)


const SONGS := ["bbb", "affa", "wher_tf_is_my_bbb"]
var song := 0                         ## 0 = off
var _player: Node
var _speaker: Node3D


## The truck's radio: heard at the truck and nowhere else.
func _radio(at: Node3D, works: bool) -> void:
	if not works:
		return
	var t := Thing.make(at, Vector3(1.6, 0, 1.6), "Radio", "radio", [], 0.0, 2.0)
	t.mark = 1.5
	_speaker = t
	tune(song)


func tune(which: int) -> void:
	song = which
	if is_instance_valid(_player):
		_player.queue_free()
	_player = null
	if song > 0 and is_instance_valid(_speaker):
		_player = Sound.loop(SONGS[song - 1], _speaker, -6.0, Sound.MUSIC, 5.0)


func _process(delta: float) -> void:
	_t += delta
	_flame.scale = Vector3.ONE * 1.2 * Vector3(1.0, 1.0 + sin(_t * 9.0) * 0.12 + sin(_t * 23.0) * 0.06, 1.0)
	_fire.light_energy = 3.4 + sin(_t * 11.0) * 0.4 + sin(_t * 17.3) * 0.3
	var eye := world.eye()
	for id: StringName in folk:
		var f: Dictionary = folk[id]
		if not f.node.visible:
			continue
		var b: Body = f.body
		var to: Vector3 = world.nearest_person(f.node.position) - f.node.position
		if to.length() < 5.0:
			f.node.rotation.y = lerp_angle(f.node.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-4.0 * delta))
		else:
			f.node.rotation.y = lerp_angle(f.node.rotation.y, FOLK[id][1], 1.0 - exp(-2.0 * delta))
		b.talk = Body._damp(b.talk, 1.0 if world.speaking() == String(id) else 0.0, 8.0, delta)
		if f.node.position.distance_to(eye) < 40.0:
			b.animate(delta)
	for d in _deer:
		var goal: Vector3 = d.get_meta("goal")
		var scare := world.nearest_person(d.position)
		var fear := d.position.distance_to(scare) < 5.0
		if fear and d.position.distance_to(goal) < 1.0 or d.position.distance_to(goal) < 0.5 and randf() < delta * 0.12:
			for i in 8:
				goal = Vector3(randf_range(-12, 17), 0, randf_range(-14, 1))
				if goal.distance_to(scare) > 9.0:
					break
			d.set_meta("goal", goal)
		var to := goal - d.position
		var speed := 5.5 if fear else 0.9
		if to.length() > 0.4:
			d.position += to.normalized() * speed * delta
			d.rotation.y = lerp_angle(d.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-4.0 * delta))
			(d.get_child(0) as Node3D).position.y = absf(sin(_t * speed * 2.2)) * 0.05 * speed * 0.5
