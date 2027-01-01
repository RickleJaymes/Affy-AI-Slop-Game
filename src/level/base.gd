## The Yard: the one safe place. A fire, a taco truck, people with opinions, somewhere to shoot, and Gob's board by the gate.
class_name Base
extends Level

const HALF := Vector2(27, 21)
const FOLK := {&"rick": [Vector3(-3.6, 0, 3.8), -0.9], &"affy": [Vector3(-9.2, 0, -8.4), 2.4], &"gob": [Vector3(-3.9, 0, -16.6), 2.9], &"moist": [Vector3(-9.6, 0, 9.2), -1.4],
	&"bd": [Vector3(-16.0, 0, 4.0), 2.6], &"bunny": [Vector3(11.0, 0, 9.0), 1.0], &"tdog": [Vector3(-7.4, 0, 10.8), 0.5], &"old_man": [Vector3(3.9, 0, 5.4), 0.95], &"lapper": [Vector3(6.4, 0, -9.0), 0.9], &"doc": [Vector3(-17.4, 0, 1.4), -1.7]}
const TARGETS := [Vector3(15.5, 0, 2.5), Vector3(20.5, 0, 3.5), Vector3(24.5, 0, 0), Vector3(13.8, 0, -4.5), Vector3(18.0, 0, -6), Vector3(23.0, 0, -8), Vector3(15.5, 0, -13), Vector3(20.5, 0, -16.5), Vector3(24.8, 0, -17)]

var picture := false                  ## only behind the title
var folk := {}                        ## who -> {body, thing, node, solid, line, talk}
var _flame: MeshInstance3D
var _fire: OmniLight3D
var _t := 0.0
var _deer: Array[Node3D] = []
var _targets: Array[Dictionary] = []
var _score_sign: Label3D
var _round := 0.0                     ## seconds left of the shooting round
var _points := 0
var _shooter := 0
var _player: Node
var _speaker: Node3D


func make() -> void:
	walks = false
	dark = false
	start = Vector3(-1.2, 0.02, 10)
	start_row = Vector3(0, 0, 1.3)
	route = PackedVector3Array([Vector3(0, 0, 10), Vector3(0, 0, -20)])
	floors = [[AABB(Vector3(-60, -2, -60), Vector3(120, 30, 120)), "dirt"]]
	var l: Dictionary = Looks.ALL[Looks.YARD]
	Looks.light(self, l)
	Looks.horizon(self, l, Vector3.ZERO, 70.0)
	var g := MeshInstance3D.new()
	g.mesh = Looks.ground(Looks.YARD, 200, 180, 11)
	g.position = Vector3(-100, 0, -90)
	add_child(g)
	Build.solid(self, Vector3(200, 2, 200), Transform3D(Basis.IDENTITY, Vector3(0, -1, 0)))
	_walls()
	_gate()
	_board()
	_middle()
	_range()
	_bought()
	_plants()
	for id: StringName in FOLK:
		_person(id)
	_doc_here()
	if picture:
		for id: StringName in {&"rick": 0, &"affy": 0, &"moist": 0, &"bunny": 0, &"tdog": 0, &"old_man": 0, &"lapper": 0, &"bd": 0, &"gob": 0}:
			var s: Array = {&"rick": [Vector3(1.5, 0, 6.6), 0.35], &"affy": [Vector3(2.6, 0, 6.2), 0.5], &"moist": [Vector3(3.8, 0, 7.6), 0.75], &"bunny": [Vector3(0.5, 0, 5.4), 0.2], &"tdog": [Vector3(2.0, 0, 4.7), 0.3],
				&"old_man": [Vector3(3.9, 0, 5.4), 0.95], &"lapper": [Vector3(5.3, 0, 6.4), 0.75], &"bd": [Vector3(-0.8, 0, 3.4), 0.1], &"gob": [Vector3(5.2, 0, 4.0), 0.7]}[id]
			folk[id].node.position = s[0]
			folk[id].node.rotation.y = s[1] + (PI if id != &"old_man" else 0.0)
	Sound.loop("wind", self, -13.0)
	Sound.loop("birds", self, -19.0)


func _walls() -> void:
	var at := []
	for i in 9:
		var x := -24.0 + i * 6.0
		at.append(Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, HALF.y + 0.8)))
		if absf(x) > 0.1:
			at.append(Transform3D(Basis.IDENTITY, Vector3(x, 0, -HALF.y - 0.8)))
	for i in 7:
		var z := -18.0 + i * 6.0
		at.append(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(HALF.x + 0.8, 0, z)))
		at.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-HALF.x - 0.8, 0, z)))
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


## The way out: two leaves of sheet steel, held shut by a bus seat and optimism.
func _gate() -> void:
	section("gate")
	var steel := Color(0.36, 0.39, 0.4)
	var rust := Color(0.42, 0.28, 0.2)
	_s.at = Transform3D(Basis.IDENTITY, Vector3(0, 0, -HALF.y - 0.4))
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_s.box(Vector3(side * (0.37 + i * 0.72), 3.0, 0), Vector3(0.7, 6.0, 0.12), steel.lerp(rust, [0.1, 0.5, 0.0, 0.3][i]))
		for y: float in [0.7, 3.0, 5.3]:
			_s.box(Vector3(side * 1.45, y, 0.1), Vector3(2.8, 0.18, 0.08), steel.darkened(0.3))
		_s.box(Vector3(side * 3.1, 3.3, 0), Vector3(0.5, 6.6, 0.7), Color(0.42, 0.4, 0.38))
	_s.box(Vector3(0, 1.3, 0.28), Vector3(3.4, 0.24, 0.16), Color(0.45, 0.33, 0.2))
	_s.box(Vector3(0, 6.9, 0.1), Vector3(6.7, 0.7, 0.8), Color(0.38, 0.36, 0.34))
	for y in 4:                                                        # the wall goes on over it
		for i in 2:
			_s.box(Vector3(-1.5 + i * 3.0, 9.1 + y * 3.72, -0.4), Vector3(2.96, 3.68, 1.6), Color(0.5, 0.48, 0.45).darkened(0.04 * ((y + i) % 3)))
	_s.at = Transform3D.IDENTITY
	sign_text("THE WAY OUT", Vector3(0, 6.9, -HALF.y + 0.12), 0.0, 0.5, Color(0.93, 0.88, 0.74), false, 0.0)
	# The marks: one for every day somebody was out there looking.
	_s.box(Vector3(6.2, 1.6, -HALF.y + 0.1), Vector3(3.4, 3.2, 0.14), Props.STEEL.darkened(0.35))
	for g in 9:
		for i in 5:
			_s.box(Vector3(4.85 + (g % 5) * 0.62 + (i * 0.09 if i < 4 else 0.13), 2.5 - (g / 5) * 0.7, -HALF.y + 0.18), Vector3(0.025, 0.42 if i < 4 else 0.55, 0.02), Color(0.95, 0.94, 0.88), Vector2.ONE, Vector3(0, 0, 0.0 if i < 4 else 1.0))
	prop("truck", 1, Vector3(4.2, 0, -14.5), 0.25, 1.0, true, true)
	for p: Array in [["cone", -5.4, -19.5], ["cone", 5.0, -18.6], ["barrel", 10.5, -19.3], ["barrel", 11.3, -18.7], ["reel", 9.0, -18.6]]:
		prop(p[0], 0, Vector3(p[1], 0, p[2]), p[1])


## Where to next. Everything on it is paper, wool and somebody's good kitchen knife.
func _board() -> void:
	var b := Transform3D(Basis(Vector3.UP, 0.22), Vector3(-7.2, 0, -17.6))
	_s.at = b
	var wood := Color(0.5, 0.36, 0.22)
	for x: float in [-2.1, 2.1]:
		_s.box(Vector3(x, 1.35, 0), Vector3(0.14, 2.7, 0.14), wood.darkened(0.3))
	_s.box(Vector3(0, 1.65, 0), Vector3(4.3, 1.9, 0.08), wood)
	_s.box(Vector3(0, 2.66, 0.05), Vector3(4.5, 0.12, 0.3), wood.darkened(0.2))
	_s.box(Vector3(-0.5, 1.7, 0.05), Vector3(2.5, 1.5, 0.02), Color(0.84, 0.78, 0.6))             # the county
	for r: Array in [[-1.1, 1.9, 1.2, 0.05, 0.2], [-0.3, 1.5, 1.6, 0.05, -0.5], [-0.6, 1.9, 0.05, 1.1, 0.1]]:
		_s.box(Vector3(r[0], r[1], 0.065), Vector3(r[2], r[3], 0.012), Color(0.62, 0.52, 0.4), Vector2.ONE, Vector3(0, 0, r[4]))
	for h in 16:
		_s.box(Vector3(-1.6 + _s.rand(0, 2.2), 1.05 + _s.rand(0, 1.2), 0.065), Vector3(0.09, 0.07, 0.014), Color(0.5, 0.42, 0.36))
	var pins := [Vector3(-1.4, 2.2, 0.08), Vector3(-0.9, 1.75, 0.08), Vector3(-0.35, 1.9, 0.08), Vector3(0.1, 1.45, 0.08), Vector3(0.5, 1.6, 0.08)]
	for i in pins.size():
		_s.rod(pins[i], pins[i] + Vector3(0, 0, 0.06), 0.022, Color(0.85, 0.15, 0.12), 5)
		if i:
			_s.rod(pins[i - 1] + Vector3(0, 0, 0.05), pins[i] + Vector3(0, 0, 0.05), 0.006, Color(0.8, 0.16, 0.14), 3)
	for p: Array in [[1.25, 2.2, 0.06], [1.75, 2.1, -0.08], [1.3, 1.6, -0.05], [1.8, 1.45, 0.1], [1.45, 1.1, 0.03]]:
		_s.box(Vector3(p[0], p[1], 0.05), Vector3(0.4, 0.44, 0.012), Color(0.92, 0.88, 0.78), Vector2.ONE, Vector3(0, 0, p[2]))
		_s.box(Vector3(p[0], p[1] + 0.05, 0.058), Vector3(0.28, 0.22, 0.01), Color(0.4, 0.4, 0.42).lerp(Color(0.6, 0.4, 0.3), _s.rand(0, 1)), Vector2.ONE, Vector3(0, 0, p[2]))
	_s.at = Transform3D.IDENTITY
	block(b * Vector3(0, 1.35, 0), Vector3(4.4, 2.7, 0.2), 0.22)
	var t := Thing.make(self, b * Vector3(0, 0, 0.5), "Pick a mission", "open", ["board"], 0.0, 3.2)
	t.mark = 1.6
	lamp(b * Vector3(0, 3.1, 1.2), Color(1, 0.84, 0.6), 1.6, 6.0)


func _middle() -> void:
	prop("campfire", 0, Vector3(0, 0, 3), 0.0, 1.2)
	_flame = prop("flame", 0, Vector3(0, 0, 3), 0.0, 1.2, false)
	_fire = Build.lamp_light(self, Vector3(0, 1.3, 3), Color(1.0, 0.55, 0.2), 3.5, 9.0)
	Sound.loop("fire", _flame, -4.0, Sound.EFFECTS, 4.0)
	for a: float in [2.3, 4.2, 5.6]:
		prop("bench_seat", 0, Vector3(sin(a) * 3.4, 0, 3 + cos(a) * 3.4), a + PI)
	prop("trailer", 0, Vector3(-17, 0, 17.6), 0.0, 1.0, true, true)
	prop("trailer", 1, Vector3(-3, 0, 18.4), 0.05, 1.0, true, true)
	prop("car", 0, Vector3(5.5, 0, 17.0), 1.9, 1.0, true, true)
	prop("fire_truck", 0, Vector3(-23, 0, -7), 0.12, 1.0, true, true)
	prop("helicopter", 0, Vector3(-16, 0, -14), 2.4, 1.0, false)
	block(Vector3(-16, 1.5, -14), Vector3(3, 3, 6), 2.4)
	prop("truck", 0, Vector3(-13.5, 0, 9.6), 0.0, 1.0, true, true)                          # TDOG's kitchen
	prop("stall", 1, Vector3(-9.0, 0, 13.6), 0.6)
	prop("platter", 3, Vector3(-9.0, 0.92, 13.6), 0.0, 1.0, false)
	lamp(Vector3(-10.9, 2.7, 9.6), Color(1, 0.75, 0.4), 2.5, 7.0)
	var t := Thing.make(self, Vector3(-11.2, 0, 7.4), "Radio", "open", ["radio"], 0.0, 2.2)
	t.mark = 1.5
	_speaker = t
	prop("power_pole", 0, Vector3(-13.5, 0, -3), 0.3)
	for p: Array in [["barrel", 1, -21, 12], ["barrel", 0, -20.2, 12.4], ["crate", 0, -18, 9], ["pallet", 3, -11, -19], ["crate", 1, -12.5, -19], ["hay", 0, -25, 18], ["trash", 0, -6.5, 14.5], ["boulder", 1, -25, 8], ["lamp", 0, -6, -9], ["lamp", 0, 8, -6.5]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), hash(p) % 6)
	for x: float in [-6.0, 8.0]:
		lamp(Vector3(x, 4.3, -9 if x < 0 else -6.5), Color(1, 0.82, 0.5), 1.6, 9.0)
	var glass := Thing.make(self, Vector3(-3, 0, 16.2), "Change who you are", "open", ["mirror"], 0.0, 2.4)
	glass.sub = "Character, perks, hats"
	glass.mark = 1.2
	glass.model(Props.get_mesh("mirror"), Transform3D(Basis(Vector3.UP, 0.1), Vector3.ZERO))
	# This Old Man: a chair by the fire, a blanket, and everything anybody brought him.
	prop("chair", 1, Vector3(3.9, 0, 5.4), 0.95, 1.0, true)
	prop("lantern", 1, Vector3(5.3, 0, 5.0), 0.4)
	prop("crate", 2, Vector3(4.6, 0, 6.6), 0.3, 0.6)
	prop("pills", 0, Vector3(4.5, 0.62, 6.55), 0.3, 1.0, false)
	prop("medkit", 0, Vector3(4.75, 0.62, 6.75), 1.3, 1.0, false)
	prop("platter", 2, Vector3(4.55, 0.62, 6.85), 0.0, 0.8, false)
	for i in 2:
		var d := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = Critters.deer()
		d.add_child(m)
		d.position = Vector3(-9 - i * 5.0, 0, -3 - i * 3.0)
		d.set_meta("goal", d.position)
		add_child(d)
		_deer.append(d)


# --- What scrap and rescued people have added ------------------------------------------------------------------------------------------------

var _clinic: Node3D                   ## only once Doc Hollis lives here
var _works := {}                      ## gear id -> what of it stands in the Yard

func _bought() -> void:
	_clinic = Node3D.new()
	add_child(_clinic)
	var at := Vector3(-21.6, 0, 1.4)
	for p: Array in [["tent", 0, at, PI / 2, 1.15], ["cot_sick", 0, at + Vector3(-0.6, 0, -1.3), PI / 2, 1.0], ["exam_table", 0, at + Vector3(-0.4, 0, 1.1), PI / 2, 1.0], ["cabinet_file", 0, at + Vector3(-3.6, 0, 0.2), PI / 2, 1.0],
			["monitor", 0, at + Vector3(1.4, 0, -1.6), 0.4, 1.0], ["microscope", 0, Vector3(-18.9, 0.84, 3.7), 0.3, 1.0], ["table", 1, Vector3(-18.7, 0, 3.7), 0.0, 1.0], ["bottle", 2, Vector3(-18.2, 0.84, 3.6), 0.0, 0.6], ["dog_bowl", 0, Vector3(-17.4, 0, -0.6), 0.0, 1.0]]:
		var m := Build.prop(_clinic, p[0], p[1], p[2], p[3], p[4], false)
		m.name = p[0]
	for q: Array in [[at + Vector3(0, 1.1, 2.2), Vector3(6.6, 2.2, 0.15)], [at + Vector3(0, 1.1, -2.2), Vector3(6.6, 2.2, 0.15)], [at + Vector3(-0.5, 0.45, -1.3), Vector3(2.0, 0.9, 0.9)], [at + Vector3(-0.4, 0.45, 1.1), Vector3(2.0, 0.9, 0.8)], [Vector3(-18.7, 0.42, 3.7), Vector3(1.8, 0.84, 0.9)]]:
		Build.solid(_clinic, q[1], Transform3D(Basis.IDENTITY, q[0]), Build.THINGS)
	Build.lamp_light(_clinic, at + Vector3(0, 2.2, 0), Color(0.85, 1.0, 0.95), 1.6, 7.0)
	var s := Shape.new()                                               # a door from somewhere, painted over
	for x: float in [-0.85, 0.85]:
		s.box(Vector3(x, 0.95, -0.06), Vector3(0.09, 1.9, 0.09), Color(0.34, 0.25, 0.17))
	s.box(Vector3(0, 1.5, 0), Vector3(2.0, 0.85, 0.06), Color(0.86, 0.84, 0.76))
	s.box(Vector3(0, 1.1, 0.02), Vector3(2.0, 0.07, 0.05), Color(0.3, 0.5, 0.46))
	var board := MeshInstance3D.new()
	board.mesh = s.commit()
	board.transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-17.3, 0, -2.2))
	_clinic.add_child(board)
	Build.label(_clinic, "DOC IS IN\n(people and cows)", board.transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0.045)), 0.2, Color(0.12, 0.14, 0.14))
	var t := Thing.make(_clinic, at + Vector3(2.2, 0, 0.0), "Better medicine", "open", ["clinic"], 0.0, 2.4)
	t.mark = 1.3
	for p: Array in [[&"press", "ammo_press", Vector3(10.2, 0, 17.6), 2.6, Vector3(1.4, 1.0, 1.4)], [&"stove", "breakfast", Vector3(-5.4, 0, 12.9), 2.9, Vector3(1.0, 1.0, 1.0)], [&"antenna", "antenna", Vector3(9.2, 0, -11.4), 0.3, Vector3(0.7, 4.0, 0.7)]]:
		var n := Node3D.new()
		n.position = p[2]
		n.rotation.y = p[3]
		add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = Props.get_mesh(p[1])
		n.add_child(m)
		_works[p[0]] = [n, Build.solid(n, p[4], Transform3D(Basis.IDENTITY, Vector3(0, p[4].y * 0.5, 0)), Build.THINGS)]
	prop("table", 1, Vector3(-11.6, 0, -6.4), 0.5)
	prop("crate", 0, Vector3(-12.9, 0, -7.4), 0.2)
	var w := Thing.make(self, Vector3(-11.6, 0, -6.4), "Fix up the Yard", "open", ["works"], 0.0, 2.6)
	w.mark = 1.0
	w.sub = "Costs scrap"
	var wall := Thing.make(self, Vector3(6.2, 0, -HALF.y + 0.9), "Look at the wall", "open", ["marks"], 0.0, 3.0)
	wall.mark = 1.5
	wall.sub = "Challenges, secrets, notes"


## Everybody sees what this computer has paid for, and Doc as soon as the host or oneself has got them out.
func _doc_here() -> void:
	var here := Game.steps() > 0 and not picture
	_clinic.visible = here
	for b in _clinic.find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = Build.THINGS if here else 0
	folk[&"doc"].node.visible = here
	(folk[&"doc"].thing as Thing).enabled = here
	(folk[&"doc"].solid as StaticBody3D).collision_layer = Build.THINGS if here else 0
	for id: StringName in _works:
		var have: bool = id in Game.profile.gear and not picture
		(_works[id][0] as Node3D).visible = have
		(_works[id][1] as StaticBody3D).collision_layer = Build.THINGS if have else 0


## The first evening after Doc moved in.
func _welcome() -> void:
	if Game.steps() < 1 or Game.profile.told.has("doc"):
		return
	Game.profile.told["doc"] = true
	Game.changed()
	for l: Array in [[&"gob", "Everybody, this is Doc Hollis. Be nice. Or be quiet."], [&"doc", "So that's him. Sir, I'm going to look in your mouth. Don't bite."], [&"old_man", "Lady, sir, whoever you are, I ain't a cow."], [&"doc", "No. A cow would hold still."], [&"doc", "He's turning. But slow. What takes them a night is taking him months."], [&"bunny", "So there's time."], [&"doc", "There's some. I need to know how this thing works. Let me set up. Somebody get me a table that isn't a door."]]:
		await get_tree().create_timer(1.2).timeout
		while is_inside_tree() and (world.hud.talking() or world.hud.panel_kind != ""):
			await get_tree().create_timer(0.3).timeout
		if not is_inside_tree():
			return
		if folk.has(l[0]):
			folk[l[0]].talk = 1.2 + String(l[1]).length() * 0.045
		world.hud.say(l[0], l[1])

# --- Where one can shoot ------------------------------------------------------------------------------------------------------------------------

func _range() -> void:
	section("range")
	var wood := Color(0.48, 0.35, 0.22)
	for x: float in [13.5, 19.0, 24.3]:                                       # the counter
		box(Vector3(x, 0.52, 11.5), Vector3(4.6, 1.04, 0.5), wood.darkened(_s.rand(0, 0.15)), Build.THINGS)
		deco(Vector3(x, 1.07, 11.5), Vector3(4.8, 0.07, 0.7), wood.lightened(0.12))
	for i in 8:                                                                 # what stops the bullets that don't hit
		prop("hay", i % 2, Vector3(12.6 + i * 1.95, 0, -19.4 + (i % 3) * 0.3), 0.1 * (i % 3))
		if i % 2:
			prop("hay", 1, Vector3(13.4 + i * 1.95, 1.05, -19.6), 0.05, 1.0, false)
	for z: float in [6.0, -1.0, -8.0, -15.0]:
		prop("fence", 0, Vector3(11.4, 0, z), PI / 2)
	for i in TARGETS.size():
		_target(i)
	_s.box(Vector3(20, 3.0, 12.9), Vector3(4.4, 1.3, 0.1), Color(0.14, 0.13, 0.14))
	for x: float in [18.0, 22.0]:
		_s.box(Vector3(x, 1.8, 12.95), Vector3(0.12, 3.6, 0.12), wood.darkened(0.3))
		block(Vector3(x, 1.8, 12.95), Vector3(0.15, 3.6, 0.15), 0.0, Build.THINGS)
	_score_sign = sign_text("", Vector3(20, 3.0, 12.82), PI, 0.36, Color(0.95, 0.9, 0.75), true, 0.0)
	_board_text()
	var t := Thing.make(self, Vector3(16.2, 0, 12.0), "Start a round", "round", [], 0.0, 2.2)
	t.sub = "30 seconds. Heads count double."
	t.mark = 1.15
	t.model(Props.get_mesh("bell", 2), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.3), Vector3(0, 1.1, -0.5)))
	ammo_pile(Vector3(24.6, 0, 13.0), PI)
	# The bench: everything that can be carried, hanging where one can see it.
	_s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(9.2, 0, 13.6))
	_s.box(Vector3(0, 0.45, 0), Vector3(3.6, 0.9, 0.8), wood.darkened(0.2))
	_s.box(Vector3(0, 0.94, 0), Vector3(3.8, 0.08, 0.95), wood.lightened(0.1))
	_s.box(Vector3(0, 1.9, -0.42), Vector3(3.8, 1.9, 0.07), wood)
	_s.at = Transform3D.IDENTITY
	block(Vector3(9.2, 0.5, 13.6), Vector3(0.9, 1.0, 3.7), 0.0, Build.THINGS)
	block(Vector3(8.78, 1.5, 13.6), Vector3(0.1, 2.9, 3.8))
	var k := 0
	for id: StringName in Arsenal.PRIMARIES:
		var m := MeshInstance3D.new()
		m.mesh = Guns.whole(id)
		m.transform = Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(8.95, 1.35 + (k % 5) * 0.33, 14.5 - (k / 5) * 1.7))
		add_child(m)
		k += 1
	for id: Array in [["medkit", 12.3], ["pills", 12.7], ["noisemaker", 13.2], ["wire", 13.9], ["ammobag", 14.7]]:
		prop(id[0], 0, Vector3(9.4, 0.98, id[1]), id[1], 1.0, false)
	t = Thing.make(self, Vector3(9.9, 0, 13.6), "Choose what to carry", "open", ["bench"], 0.0, 2.4)
	t.sub = "Guns, gun parts, gadgets"
	t.mark = 1.1
	lamp(Vector3(10.2, 2.8, 13.6), Color(1, 0.85, 0.6), 1.5, 5.0)


func _target(i: int) -> void:
	var n := Node3D.new()
	n.position = TARGETS[i]
	n.rotation.y = atan2(20.0 - TARGETS[i].x, 12.0 - TARGETS[i].z) + PI
	add_child(n)
	var s := Shape.new(i)
	var c: Color = [Color(0.5, 0.55, 0.42), Color(0.52, 0.47, 0.42), Color(0.44, 0.5, 0.52)][i % 3]
	s.box(Vector3(0, 0.62, 0), Vector3(0.1, 1.0, 0.05), Color(0.42, 0.32, 0.2))
	s.box(Vector3(0, 1.1, 0.03), Vector3(0.52, 0.85, 0.05), c, Vector2(0.92, 1))
	s.box(Vector3(0, 1.72, 0.03), Vector3(0.28, 0.34, 0.05), Color(0.58, 0.6, 0.46))
	for x: float in [-0.06, 0.06]:
		s.box(Vector3(x, 1.76, -0.005), Vector3(0.05, 0.05, 0.02), Color(0.9, 0.88, 0.8))
	s.box(Vector3(0, 1.63, -0.005), Vector3(0.13, 0.04, 0.02), Color(0.2, 0.08, 0.08))
	s.box(Vector3(0, 1.1, -0.005), Vector3(0.18, 0.18, 0.02), Color(0.8, 0.2, 0.15), Vector2.ONE, Vector3(0, 0, PI / 4))
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	n.add_child(m)
	var body := Build.solid(m, Vector3(0.54, 1.5, 0.08), Transform3D(Basis.IDENTITY, Vector3(0, 0.77, 0.03)), Build.THINGS)
	body.set_meta("shot", "b%d" % i)
	var head := Build.solid(m, Vector3(0.3, 0.36, 0.08), Transform3D(Basis.IDENTITY, Vector3(0, 1.72, 0.03)), Build.THINGS)
	head.set_meta("shot", "h%d" % i)
	_targets.append({"m": m, "up": true, "back": 0.0})


func on_shot(id: Variant, pid: int) -> void:
	var s := String(id)
	var i := int(s.substr(1))
	if i >= _targets.size() or not _targets[i].up:
		return
	var head := s.begins_with("h")
	if _round > 0.0:
		_points += 2 if head else 1
	_targets[i].back = 2.4 if _round <= 0.0 else 99.0
	Net.tell("target", [i, false, head, pid, _points])
	if _round > 0.0:
		_next_target(i)


func _next_target(but := -1) -> void:
	var can := []
	for i in _targets.size():
		if not _targets[i].up and i != but:
			can.append(i)
	if not can.is_empty():
		Net.tell("target", [can[randi() % can.size()], true, false, 0, _points])


func on_ask(p: Survivor, what: String, a: Array) -> void:
	match what:
		"radio":
			Net.tell("radio", [clampi(a[1], 0, 3)])
		"round":
			if _round <= 0.0:
				_round = 30.0
				_points = 0
				_shooter = p.pid
				Net.tell("round", [true, 0, p.pid])
				for i in _targets.size():
					_targets[i].back = 99.0
				for i in 3:
					_next_target()


func on_tell(what: String, a: Array) -> void:
	match what:
		"radio":
			world.st.level.song = a[0]
			tune(a[0])
		"target":
			_flip(a[0], a[1])
			if not a[1]:
				Sound.at("structure_hit_wood", TARGETS[a[0]] + Vector3.UP, -6.0, 9.0, 1.5 if a[2] else 1.1)
				if a[3] == Net.my_id():
					world.hud.hit(1 if a[2] else 0)
			_points = a[4]
			_board_text()
		"round":
			if a[0]:
				for i in _targets.size():
					_flip(i, false)
				_round = maxf(_round, 30.0)
				_shooter = a[2]
				Sound.at("bell", Vector3(16.2, 1.2, 12), -6.0, 9.0, 1.4)
			else:
				_round = 0.0
				Sound.at("bell", Vector3(16.2, 1.2, 12), -6.0, 9.0, 1.0)
				for i in _targets.size():
					_flip(i, true)
				if a[2] == Net.my_id() and a[1] > int(Game.profile.get("range", 0)):
					Game.profile.range = a[1]
					Game.changed()
					world.hud.note("Your best round so far: %d" % a[1])
			_points = a[1]
			_board_text()


func _flip(i: int, up: bool) -> void:
	var t := _targets[i]
	if t.up == up:
		return
	t.up = up
	for c in (t.m as Node).get_children():
		(c as StaticBody3D).collision_layer = Build.THINGS if up else 0
	create_tween().tween_property(t.m, "rotation:x", 0.0 if up else 1.5, 0.16 if not up else 0.22).set_trans(Tween.TRANS_BACK if up else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _board_text() -> void:
	_score_sign.text = "%d      0:%02d" % [_points, ceili(_round)] if _round > 0.0 else "LAST  %d\nYOUR BEST  %d" % [_points, int(Game.profile.get("range", 0))]


func tick(delta: float) -> void:
	if _round > 0.0:
		var before := ceili(_round)
		_round -= delta
		if ceili(_round) != before:
			_board_text()
		if _round <= 0.0:
			_round = 0.01
			if not Net.guest:
				for t in _targets:
					t.back = 0.0
				Net.tell("round", [false, _points, _shooter])
			return
	if Net.guest:
		return
	for i in _targets.size():
		if not _targets[i].up and _round <= 0.0:
			_targets[i].back -= delta
			if _targets[i].back <= 0.0:
				Net.tell("target", [i, true, false, 0, _points])


func catch_up() -> void:
	tune(world.st.level.get("song", 0))


const SONGS := ["bbb", "affa", "wher_tf_is_my_bbb"]

## The truck's radio: heard at the truck and nowhere else.
func tune(which: int) -> void:
	if is_instance_valid(_player):
		_player.queue_free()
	_player = null
	if which > 0:
		_player = Sound.loop(SONGS[which - 1], _speaker, -6.0, Sound.MUSIC, 5.0)

# --- Plants and people --------------------------------------------------------------------------------------------------------------------------------

func _plants() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for p: Array in [[-25, 14], [-22, 19.6], [-9, 19.8], [3.5, 19.5], [12.5, 18], [-25, -1], [-20, -19], [11.5, -14], [25.5, 18]]:
		var t := MeshInstance3D.new()
		t.mesh = Flora.pine(r.randi() % 5)
		var at := Vector3(p[0], 0, p[1])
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
		var worn := Vector2(p.x, p.z - 3).length() < 6.5 or absf(p.x) < 2.5 and p.z < 12 or p.z < -15 and p.x < 10 and r.randf() < 0.8 or p.x > 11 and p.z > 8 or Vector2(p.x + 9, p.z - 10).length() < 4.0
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
	if id == &"old_man":
		b.sit = 1.0
	var t := Thing.make(n, Vector3.ZERO, "Talk to " + name_of(id), "talk", [id], 0.0, 2.6)
	t.mark = 1.6 if id != &"old_man" else 1.1
	var s := Build.solid(n, Vector3(0.5, 1.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 0)), Build.THINGS)
	folk[id] = {"node": n, "body": b, "thing": t, "solid": s, "line": randi() % 3, "talk": 0.0}


static func name_of(id: StringName) -> String:
	return Data.name_of(id)


func people_changed() -> void:
	var played := world.people.values().map(func(p: Survivor) -> StringName: return p.who)
	for id: StringName in folk:
		var here: bool = id not in played
		folk[id].node.visible = here
		folk[id].thing.enabled = here
		(folk[id].solid as StaticBody3D).collision_layer = Build.THINGS if here else 0
	_doc_here()


func begin() -> void:
	_doc_here()
	_welcome()


func open(what: String, a: Array) -> void:
	if what == "open":
		world.hud.open(a[0])
		return
	var f: Dictionary = folk[a[0]]
	var text := Talk.pick(a[0], f.line)
	f.line += 1
	f.talk = 1.2 + text.length() * 0.045
	world.hud.say_now(a[0], text)


func objective() -> Array:
	if Game.profile.played == 0:
		return ["Go to Gob's board", "By the gate."]
	var n := Game.unpicked(Game.character)
	return ["Pick a perk", "At the mirror, %d to pick." % n] if n > 0 else ["", ""]


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_flame.scale = Vector3.ONE * 1.2 * Vector3(1.0, 1.0 + sin(_t * 9.0) * 0.12 + sin(_t * 23.0) * 0.06, 1.0)
	_fire.light_energy = 3.4 + sin(_t * 11.0) * 0.4 + sin(_t * 17.3) * 0.3
	var eye := world.eye()
	for id: StringName in folk:
		var f: Dictionary = folk[id]
		if not f.node.visible:
			continue
		f.talk -= delta
		var b: Body = f.body
		if id != &"old_man" and not picture:
			var to := _nearest(f.node.position) - (f.node.position as Vector3)
			var want: float = atan2(-to.x, -to.z) if to.length() < 5.0 else FOLK[id][1]
			f.node.rotation.y = lerp_angle(f.node.rotation.y, want, 1.0 - exp(-3.5 * delta))
		b.talk = Body._damp(b.talk, 1.0 if f.talk > 0.0 else 0.0, 8.0, delta)
		if f.node.position.distance_to(eye) < 40.0:
			b.animate(delta)
	for d in _deer:
		var goal: Vector3 = d.get_meta("goal")
		var scare := _nearest(d.position)
		var fear := d.position.distance_to(scare) < 5.0
		if fear and d.position.distance_to(goal) < 1.0 or d.position.distance_to(goal) < 0.5 and randf() < delta * 0.12:
			for i in 8:
				goal = Vector3(randf_range(-15, -4), 0, randf_range(-8, -2))
				if goal.distance_to(scare) > 9.0:
					break
			d.set_meta("goal", goal)
		var to := goal - d.position
		var speed := 5.5 if fear else 0.9
		if to.length() > 0.4:
			d.position += to.normalized() * speed * delta
			d.rotation.y = lerp_angle(d.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-4.0 * delta))
			(d.get_child(0) as Node3D).position.y = absf(sin(_t * speed * 2.2)) * 0.05 * speed * 0.5


func _nearest(at: Vector3) -> Vector3:
	var best := Vector3(0, 0, 99)
	for p: Survivor in world.people.values():
		if p.at.distance_to(at) < best.distance_to(at):
			best = p.at
	return best
