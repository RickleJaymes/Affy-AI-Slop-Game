## Campaign 1, map 1. A dead highway, down through a bus into a motel court, through a laundromat or over its roof, under the
## road through the water or across it, and out by a checkpoint gate that has no power. The safe room is under a diner.
class_name Detour
extends Level

const LOOK := {"name": "DETOUR",
	"sun": Color(0.5, 0.62, 0.95), "energy": 0.2, "angle": Vector3(-0.72, 1.25, 0), "top": Color(0.025, 0.035, 0.065), "low": Color(0.13, 0.1, 0.12), "cloud": Color(0.085, 0.085, 0.115), "cover": 0.7,
	"ambient": Color(0.42, 0.52, 0.8), "ambient_energy": 0.17, "fog": Color(0.05, 0.055, 0.08), "fog_density": 0.016, "exposure": 1.25}
const ROAD := [Color(0.25, 0.26, 0.28), Color(0.28, 0.28, 0.3), Color(0.22, 0.23, 0.26)]
const LOT := [Color(0.3, 0.3, 0.31), Color(0.33, 0.325, 0.32), Color(0.27, 0.27, 0.29)]
const CONC := Color(0.5, 0.49, 0.47)
const DARK := Color(0.13, 0.13, 0.14)
const STEEL := Color(0.46, 0.48, 0.5)
const WOOD := Color(0.46, 0.33, 0.21)
const PAPER := Color(0.9, 0.87, 0.77)
# The motel
const TEAL := Color(0.38, 0.55, 0.53)
const CREAM := Color(0.82, 0.74, 0.58)
const CORAL := Color(0.78, 0.4, 0.3)
# The laundromat
const BRICK := Color(0.47, 0.26, 0.2)
const MINT := Color(0.62, 0.74, 0.66)
# The diner
const CHROME := Color(0.66, 0.68, 0.7)
const RED := Color(0.66, 0.16, 0.13)
const SODIUM := Color(1.0, 0.66, 0.32)
const PINK := Color(1.0, 0.35, 0.55)
const AQUA := Color(0.35, 0.9, 0.88)
const WARM := Color(1.0, 0.8, 0.55)
const COLD := Color(0.75, 0.88, 1.0)

const CELLAR := AABB(Vector3(-10.6, -3.6, -244.2), Vector3(10.8, 3.2, 10.4))
const GATE := 48.0                                 ## seconds for all three locks

var s := {}                                        ## what has happened here; kept in world.st.level
# What differs from run to run
var stair_open := false                            ## the stair beside the bridge
var alley_open := false                            ## round the laundromat
var roofs_open := false                            ## planks from roof to roof
var left_door := false                             ## which of the two ways out of the shop is blocked
var gen_at := 0
var fuel_at: Array = []

var _fuel: Array[Thing] = []
var _gen: Thing
var _chain: Thing
var _gate: Node3D
var _gate_body: StaticBody3D
var _locks: Array[MeshInstance3D] = []
var _floods: Array[OmniLight3D] = []
var _possums: Array[Node3D] = []
var _fan: Array[Node3D] = []
var _passed := {}
var _engine: Node
var _horn := 0.0
var _high := [Vector3(-7, 4.2, -124), Vector3(-12, 4.2, -140.5), Vector3(-12, 4.6, -153), Vector3(-19, 2.6, -168)]


func make() -> void:
	bounds = AABB(Vector3(-38, -5, -248), Vector3(72, 20, 266))
	bottom = -12.0
	start = Vector3(-1.8, 7.05, 10.2)
	start_step = Vector3(1.15, 0, 0)
	start_row = Vector3(0, 0, -1.3)
	leave_at = 9.5
	route = PackedVector3Array([Vector3(0, 7, 11), Vector3(0, 7, 3), Vector3(-3, 7, -58), Vector3(-3, 2.3, -72.5), Vector3(-3, 0, -75), Vector3(-5.5, 0, -109), Vector3(-5.5, 0, -124),
		Vector3(-6, 0, -142), Vector3(-5, -1.2, -152), Vector3(-5, -1.2, -163), Vector3(-4, 0, -171), Vector3(0, 0, -213), Vector3(-2, 0, -221), Vector3(-5, 0, -231),
		Vector3(-11.9, 0, -235.5), Vector3(-11.9, -3.2, -243), Vector3(-6, -3.2, -240)])
	s = {"fuel": [0, 0], "poured": 0, "stage": 0, "p": 0.0, "possums": []}
	stair_open = rng.randf() < 0.5
	alley_open = rng.randf() < 0.6
	roofs_open = rng.randf() < 0.7
	left_door = rng.randf() < 0.5
	gen_at = rng.randi() % 3
	var f := [0, 1, 2, 3, 4, 5]
	while fuel_at.size() < 2:
		fuel_at.append(f.pop_at(rng.randi() % f.size()))
	Looks.light(self, LOOK)
	_far()
	_bridge()
	_bus()
	_court()
	_west_wing()
	_north_wing()
	_office()
	_laundry()
	_roofs()
	_underpass()
	_checkpoint()
	_gate_line()
	_diner()
	_cellar()
	_eggs()
	rain(1700)
	Sound.loop("rain", self, -15.0)
	Sound.loop("wind", self, -21.0)

# --- Small helpers -------------------------------------------------------------------------------------------------------------------------------

func _door(id: int, a: Vector3, b: Vector3, color: Color, state := 0, glass := false) -> void:
	world.pieces.door(id, a, b, color, state, glass)


## A lamp on a wall or a ceiling that can be seen as well.
func _bulb(at: Vector3, color: Color, energy := 1.6, reach := 7.5, flicker := false, long := 0.0) -> void:
	shine(at, Vector3(maxf(long, 0.22), 0.07, 0.16), color, 1.3)
	lamp(at - Vector3(0, 0.25, 0), color, energy * 0.48, reach, flicker)


## Letters made of light tubes: the sign and the light it throws.
func _neon(text: String, at: Vector3, yaw: float, size: float, color: Color, energy := 1.8, reach := 9.0, flicker := false) -> void:
	sign_text(text, at, yaw, size, color, true, 110.0)
	lamp(at + Basis(Vector3.UP, yaw) * Vector3(0, -0.2, 0.9), color, energy, reach, flicker)


## A picture in a frame, a poster, a notice: what hangs on walls. `yaw`: where it looks (0 = +z).
func _hang(at: Vector3, yaw: float, wide := 0.7, high := 0.5, a := Color(0.5, 0.62, 0.6), b := Color(0.3, 0.4, 0.3), frame := WOOD) -> void:
	_s.at = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _s.rand(-0.05, 0.05)), at)
	_s.box(Vector3(0, 0, 0.02), Vector3(wide + 0.1, high + 0.1, 0.03), frame)
	_s.box(Vector3(0, high * 0.14, 0.04), Vector3(wide, high * 0.72, 0.01), a)
	_s.box(Vector3(0, -high * 0.36, 0.04), Vector3(wide, high * 0.28, 0.01), b)
	_s.box(Vector3(wide * 0.2, high * 0.05, 0.046), Vector3(wide * 0.16, high * 0.24, 0.01), b.lightened(0.25))
	_s.at = Transform3D.IDENTITY


func _clock(at: Vector3, yaw: float) -> void:
	_s.at = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2), at)
	_s.disc(Vector3.ZERO, 0.24, 0.06, DARK, 12)
	_s.at = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2), at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.02))
	_s.disc(Vector3.ZERO, 0.21, 0.05, PAPER, 12)
	_s.at = Transform3D(Basis(Vector3.UP, yaw), at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.05))
	_s.box(Vector3(0, 0.06, 0), Vector3(0.02, 0.13, 0.01), DARK)
	_s.box(Vector3(0.05, -0.03, 0), Vector3(0.1, 0.02, 0.01), DARK)
	_s.at = Transform3D.IDENTITY


func _lines(x: float, z0: float, z1: float, y: float, dashed := true, color := Color(0.72, 0.7, 0.62)) -> void:
	var z := z0
	while z < z1:
		deco(Vector3(x, y + 0.016, z + (1.1 if dashed else 1.45)), Vector3(0.13, 0.012, 2.2 if dashed else 2.9), color.darkened(_s.rand(0, 0.25)))
		z += 5.2 if dashed else 2.95


func _stain(at: Vector3, wide: float) -> void:
	for i in 5:                                                    # one big blot and what dripped around it
		var size := wide * (0.42 if i == 0 else _s.rand(0.06, 0.2))
		var c := at + (Vector3.ZERO if i == 0 else Vector3(_s.rand(-0.7, 0.7) * wide, 0, _s.rand(-0.7, 0.7) * wide)) + Vector3(0, 0.022 + 0.002 * i, 0)
		var rim := PackedVector3Array()
		for k in 11:
			var a := TAU * k / 11.0
			rim.append(c + Vector3(cos(a), 0, sin(a)) * size * _s.rand(0.55, 1.0) * (1.25 if k % 4 == 0 else 1.0))
		for k in 11:
			_s.tri(c, rim[(k + 1) % 11], rim[k], Color(0.2, 0.025, 0.025))

# --- What lies beyond ------------------------------------------------------------------------------------------------------------------------------

func _far() -> void:
	section("far")
	var g := Color(0.15, 0.17, 0.17)
	for r: Array in [[-400, -62.5, 400, 300], [-400, -420, -37, -62.5], [33, -420, 400, -62.5], [-37, -420, 33, -250]]:
		_s.box(Vector3((r[0] + r[2]) * 0.5, -0.9, (r[1] + r[3]) * 0.5), Vector3(r[2] - r[0], 1.0, r[3] - r[1]), g)
	var r := RandomNumberGenerator.new()
	r.seed = 44
	for i in 74:                                                    # the town, with somebody's lights still on
		var side := i % 3
		var p := Vector3(r.randf_range(-130, 130), 0, r.randf_range(-310, -262)) if side == 0 else Vector3(r.randf_range(44, 120) * (1 if side == 1 else -1), 0, r.randf_range(-260, 30))
		var h := r.randf_range(7, 24) * (1.5 if i % 11 == 0 else 1.0)
		var w := Vector3(r.randf_range(9, 20), h, r.randf_range(9, 18))
		var c: Color = [Color(0.2, 0.2, 0.24), Color(0.25, 0.2, 0.2), Color(0.18, 0.21, 0.23)][i % 3]
		deco(p + Vector3(0, h * 0.5 - 0.5, 0), w, c)
		deco(p + Vector3(w.x * 0.2, h + 0.5, 0), Vector3(3, 2.4, 3), c.darkened(0.15))
		for k in int(h * 0.5):
			if r.randf() < 0.3:
				var y := r.randf_range(2, h - 1.5)
				if side == 0:
					shine(p + Vector3(r.randf_range(-0.42, 0.42) * w.x, y, w.z * 0.5), Vector3(1.0, 1.3, 0.1), Color(0.95, 0.66, 0.34), 0.45)
				else:
					shine(p + Vector3(-signf(p.x) * w.x * 0.5, y, r.randf_range(-0.42, 0.42) * w.z), Vector3(0.1, 1.3, 1.0), Color(0.95, 0.66, 0.34), 0.45)
	section("great_wall")
	for i in 30:                                                    # and the wall behind all of it
		var x := -290.0 + i * 20.0
		for y in 5:
			deco(Vector3(x, 10.0 + y * 20.0, -372.0), Vector3(19.7, 19.6, 8), Color(0.25, 0.26, 0.31).darkened(0.05 * ((i * 3 + y) % 4)))
		if i % 3 == 0:
			deco(Vector3(x, 104, -371), Vector3(7, 9, 9), Color(0.2, 0.21, 0.25))
			shine(Vector3(x, 110, -367), Vector3(1.4, 1.4, 1.4), Color(1.0, 0.16, 0.1), 1.6)
	Props.get_mesh("water_tower")
	prop("water_tower", 0, Vector3(58, 0, -150), 0.4, 1.0, false)
	prop("steeple", 0, Vector3(-62, 0, -214), 0.0, 1.0, false)

# --- The highway -----------------------------------------------------------------------------------------------------------------------------------------

func _bridge() -> void:
	section("deck", true)
	ground(-9, -60.1, 9, 13, 7.0, ROAD, 0.02)
	_lines(-4.5, -58, 4, 7.0)
	_lines(4.5, -58, 4, 7.0)
	_lines(-8.3, -58, 12, 7.0, false)
	_lines(8.3, -58, 12, 7.0, false)
	slab(9, -17.5, 12.2, -8.5, 7.0, CONC.darkened(0.15))
	slab(9, -52.5, 12.2, -46, 7.0, CONC.darkened(0.15))
	slab(-12.2, -37.5, -9, -22.5, 7.0, CONC.darkened(0.15))
	slab(9, -62.5, 12.2, -55, 7.0, CONC.darkened(0.15)) if not stair_open else slab(9, -58, 12.2, -55, 7.0, CONC.darkened(0.15))
	section("noise")
	var out := Color(0.36, 0.38, 0.38)
	var inn := Color(0.44, 0.46, 0.43)
	wall_z(9.1, -62, 13, 7.0, 4.2, out, inn, [[-57.9, -56.1, 0, 2.3, CONC], [-50.4, -48.6, 0, 2.3, CONC], [-41, -37, 0, 4.2], [-15, -13.2, 0, 2.3, CONC]])
	wall_z(-9.1, -62, 13, 7.0, 4.2, inn, out, [[-35.8, -34, 0, 2.3, CONC], [-26, -24.2, 0, 2.3, CONC], [-16, -11.5, 0, 4.2]])
	for z in range(-60, 13, 4):
		if (z < -42 or z > -36):
			deco(Vector3(8.93, 9.1, z), Vector3(0.16, 4.2, 0.2), CONC)
		if z < -17 or z > -11:
			deco(Vector3(-8.93, 9.1, z), Vector3(0.16, 4.2, 0.2), CONC)
	# Behind the service doors
	wall_z(12.1, -17.5, -8.5, 7.0, 4.2, out, out)
	wall_x(-17.4, 9.1, 12.1, 7.0, 4.2, out, out)
	wall_x(-8.6, 9.1, 12.1, 7.0, 4.2, out, out)
	lair(Vector3(10.7, 7, -9.9))
	wall_z(12.1, -52.5, -46, 7.0, 4.2, out, out)
	wall_x(-52.4, 9.1, 12.1, 7.0, 4.2, out, out)
	wall_x(-46.1, 9.1, 12.1, 7.0, 4.2, out, out)
	lair(Vector3(10.7, 7, -47.2))
	wall_z(-12.1, -37.5, -22.5, 7.0, 1.1, out, out)
	wall_x(-37.4, -12.1, -9.1, 7.0, 4.2, out, out)
	wall_x(-22.6, -12.1, -9.1, 7.0, 4.2, out, out)
	rail(Vector3(-12.1, 8.1, -37.4), Vector3(-12.1, 8.1, -22.6), STEEL, 0.5, false)
	find(Vector3(-11.2, 7.02, -30), 1.0, ["gadget", "medical"])
	scrawl("they told us to wait here\nso we waited here", Vector3(-9.24, 8.8, -30.5), -PI / 2, 0.26)
	for z: float in [-5.0, -21.5, -45.0, -60.0]:                         # lamps along it; one of them still works
		for x: float in [-8.7, 8.7]:
			_s.rod(Vector3(x, 7, z), Vector3(x, 14.2, z), 0.08, STEEL.darkened(0.3), 6)
			_s.rod(Vector3(x, 14.2, z), Vector3(x * 0.72, 14.6, z), 0.05, STEEL.darkened(0.3), 5)
	shine(Vector3(6.1, 14.55, -45), Vector3(0.7, 0.1, 0.3), SODIUM, 1.5)
	lamp(Vector3(6.1, 12.6, -45), SODIUM, 3.2, 15.0)
	shine(Vector3(-6.1, 14.55, -5), Vector3(0.7, 0.1, 0.3), SODIUM, 1.5)
	lamp(Vector3(-6.1, 12.6, -5), SODIUM, 2.6, 13.0, true)
	_hut()
	_jam()
	# The far end: the deck just stops.
	section("deck_end")
	for i in 9:
		if i == 2 or i == 3:
			continue
		_s.box(Vector3(-8 + i * 2.0, 6.5, -60.5 - _s.rand(0, 0.7)), Vector3(2.1, 0.9, _s.rand(0.8, 2.0)), CONC.darkened(_s.rand(0.05, 0.25)), Vector2(0.9, 0.7), Vector3(_s.rand(-0.1, 0.1), 0, _s.rand(-0.05, 0.05)))
		_s.rod(Vector3(-8 + i * 2.0, 6.7, -60.6), Vector3(-8.4 + i * 2.0 + _s.rand(-0.3, 0.3), 6.2 + _s.rand(-0.5, 0.3), -62.3), 0.02, Color(0.45, 0.26, 0.16), 4)
	prop("jersey", 1, Vector3(3.0, 7, -59.4), 0.1, 1.0, true, true)
	prop("jersey", 2, Vector3(6.4, 7, -59.2), -0.12, 1.0, true, true)
	prop("jersey", 0, Vector3(-7.4, 7, -59.4), 0.05, 1.0, true, true)
	prop("sawhorse", 1, Vector3(0.7, 7, -59.0), 0.3)
	drops.append(AABB(Vector3(-5, 0, -76), Vector3(4.4, 8, 16)))
	# What holds it up, seen from the court
	wall_x(-63.1, -32, 27, 0.0, 6.4, CONC.darkened(0.1), CONC.darkened(0.2), [[-4.6, -1.4, 4.4, 6.4]] + ([[9.1, 12.1, 0, 6.4]] if stair_open else []))
	for i in 15:
		deco(Vector3(-30 + i * 4.0, 3.2, -63.28), Vector3(0.1, 6.4, 0.05), CONC.darkened(0.3))
		if i % 2:
			deco(Vector3(-28.7 + i * 4.0, 4.2 - _s.rand(0, 1), -63.27), Vector3(0.3, 4.0, 0.02), CONC.darkened(0.25))
	deco(Vector3(-18.3, 6.6, -63.2), Vector3(27.4, 0.5, 0.7), CONC.darkened(0.05))
	deco(Vector3(12.8, 6.6, -63.2), Vector3(28.4, 0.5, 0.7), CONC.darkened(0.05))


## Where the run begins: the road crew's box. Somebody has left it in good order.
func _hut() -> void:
	section("hut")
	var c := Color(0.68, 0.44, 0.16)
	house(-4, 4, 4, 11.6, 7.0, 2.75, c, Color(0.6, 0.58, 0.5), {"n": [[-0.9, 0.9, 0, 2.2, c.darkened(0.3)]]})
	slab(-4.15, 3.85, 4.15, 11.75, 9.95, c.darkened(0.2), 0.2, Color(0.5, 0.48, 0.42))
	tiles(-3.9, 4.1, 3.9, 11.5, 7.0, Color(0.34, 0.3, 0.26), Color(0.31, 0.28, 0.24), 1.0)
	_door(1, Vector3(-0.9, 7, 4), Vector3(0.9, 7, 4), Color(0.5, 0.52, 0.5))
	_bulb(Vector3(0, 9.68, 7.8), WARM, 2.0, 8.0, false, 1.2)
	ammo_pile(Vector3(3.0, 7, 9.6), 0.5)
	prop("table", 2, Vector3(-3.1, 7, 7.6), PI / 2)
	prop("locker", 0, Vector3(3.5, 7, 6.4), -PI / 2)
	prop("cot", 1, Vector3(-3.2, 7, 10.4), 0.0)
	prop("file_box", 2, Vector3(-3.5, 7, 5.2), PI / 2)
	prop("cooler", 0, Vector3(1.9, 7, 11.0), 0.2)
	prop("cone", 0, Vector3(3.4, 7, 4.7))
	prop("cone", 0, Vector3(3.5, 7.3, 4.72))
	find(Vector3(-2.7, 8.05, 7.0), 0.5, ["medical"], true)
	find(Vector3(-2.8, 8.05, 8.3), 1.9, ["gadget"], true)
	find(Vector3(2.9, 7.02, 7.9), 1.1, ["medical"], true)
	note(Vector3(-2.8, 8.06, 7.6), 1.2, "Crew log, last page", "Closed both lanes at noon like they asked. Nobody said what for.\n\nBy two there were nine hundred cars up here. By four they had quit honking.\n\nI'm taking the boys down through the motel. There's a laundromat behind it and the county checkpoint's past that. If you're reading this, take the ammo. We're not coming back for it.\n\nP.S. Whoever keeps drawing chalk marks on my truck, knock it off.")
	scrawl("IIII IIII IIII II", Vector3(3.86, 8.7, 9.2), -PI / 2, 0.3, Color(0.93, 0.92, 0.86))
	scrawl("clinic's got a vet. vet's got brains.\nbring him a present", Vector3(0.6, 8.75, 11.46), PI, 0.17, Color(0.93, 0.92, 0.86))
	sign_text("COUNTY ROAD CREW 7", Vector3(-2.5, 9.35, 3.86), PI, 0.24, PAPER)
	row("twall", Vector3(-9, 7, 12.5), Vector3(9, 7, 12.5), 2.0, 5.0, 0.6)
	lair(Vector3(7.4, 7, 11.0))
	lair(Vector3(-7.4, 7, 11.0))
	prop("porta", 0, Vector3(8.0, 7, 7.0), PI / 2, 1.0, true, true)
	prop("porta", 1, Vector3(8.0, 7, 8.5), PI / 2, 1.0, true, true)
	prop("boxes", 1, Vector3(-7.6, 7, 6.5), 0.4)


func _jam() -> void:
	section("jam")
	for r: Array in [[-3, -11.5], [-16, -24], [-48.5, -57.5]]:
		row("jersey", Vector3(0, 7, r[0]), Vector3(0, 7, r[1]), 3.0, 0.9, 0.4)
	vault(Vector3(-1.1, 7, -19.5), Vector3(1.1, 7, -19.5))
	vault(Vector3(-1.1, 7, -52.5), Vector3(1.1, 7, -52.5))
	var loud := rng.randi() % 4
	car(0, Vector3(-3.0, 7, -4.2), 0.08)
	car(1, Vector3(-6.6, 7, -8.6), -0.12, loud == 0)
	car(3, Vector3(-3.3, 7, -12.4), 0.3)
	car(2, Vector3(-6.5, 7, -18.6), 0.05)
	car(4, Vector3(-3.1, 7, -21.0), -0.05)
	car(1, Vector3(3.3, 7, -1.4), 0.06)
	car(4, Vector3(6.5, 7, -7.6), -0.2, loud == 1)
	car(3, Vector3(3.2, 7, -10.9), 0.02)
	car(0, Vector3(6.3, 7, -19.4), 0.5)
	car(2, Vector3(3.0, 7, -18.0), -0.05)
	car(0, Vector3(-9.6, 7.1, -13.6), 1.35)                                 # half over the edge
	car(2, Vector3(6.6, 7, -37.5), -0.2)
	car(1, Vector3(-6.4, 7, -41.5), 0.1, loud == 2)
	car(3, Vector3(-3.2, 7, -46.2), -0.2)
	car(4, Vector3(-6.5, 7, -50.5), 0.0)
	car(0, Vector3(4.2, 7, -56.4), 2.6, loud == 3)
	prop("semi", 0, Vector3(6.4, 7, -24.8), 2.55, 1.0, false)
	block(Vector3(6.4, 8.4, -24.8), Vector3(2.2, 2.8, 5.0), 2.55)
	# The trailer across the road, its back open: through it, round it on the service walk, or past the cab.
	var t := Color(0.62, 0.6, 0.55)
	_s.at = Transform3D(Basis(Vector3.UP, 0.1), Vector3(-2.6, 7, -30))
	_s.box(Vector3(0, 0.55, 0), Vector3(11.4, 0.2, 2.6), DARK)
	for i in 6:
		_s.box(Vector3(-4.75 + i * 1.9, 2.0, 1.27), Vector3(1.88, 2.8, 0.06), t.darkened(0.05 * (i % 2)))
		_s.box(Vector3(-4.75 + i * 1.9, 2.0, -1.27), Vector3(1.88, 2.8, 0.06), t.darkened(0.05 * (i % 2)))
	_s.box(Vector3(0, 3.42, 0), Vector3(11.4, 0.08, 2.6), t.darkened(0.2))
	_s.box(Vector3(0, 2.5, 1.31), Vector3(6.4, 0.9, 0.02), RED)
	for z: float in [-1.0, 1.0]:
		for x: float in [-4.6, -3.4]:
			_s.at = Transform3D(Basis(Vector3.UP, 0.1 + PI / 2), Vector3(-2.6, 7, -30) + Basis(Vector3.UP, 0.1) * Vector3(x, 0.48, z))
			_s.disc(Vector3.ZERO, 0.48, 0.34, DARK, 10)
	_s.at = Transform3D.IDENTITY
	block(Vector3(-2.6, 8.9, -30), Vector3(11.4, 3.0, 2.6), 0.1)
	block(Vector3(-2.6, 7.3, -30), Vector3(11.2, 0.6, 2.2), 0.1)
	sign_text("HOLLER & SONS MOVING", Vector3(-2.5, 9.5, -28.64), 0.1, 0.46, PAPER)
	for p: Array in [["suitcase", 0, -5.4, -26.3, 0.4], ["suitcase", 1, -4.9, -27.0, 1.4], ["bag", 0, 2.4, -6.1, 0.2], ["cooler", 1, 5.0, -33.4, 0.4], ["suitcase", 2, 1.9, -35.0, 0.9], ["boxes", 0, -7.3, -25.2, 0.3], ["tires", 1, -7.9, -46.3, 0.0], ["bag", 0, -1.4, -36.3, 1.0]]:
		prop(p[0], p[1], Vector3(p[2], 7, p[3]), p[4], 1.0, false)
	for p: Vector3 in [Vector3(1.5, 7, -33.8), Vector3(-1.4, 7, -43.5), Vector3(5.1, 7, -12.6)]:
		_stain(p, 1.1)
	bang(&"gas", Vector3(4.6, 7, -34.8))
	bang(&"barrel", Vector3(-8.2, 7, -44.5))
	# The sign over the road
	for x: float in [-8.6, 8.6]:
		_s.rod(Vector3(x, 7, -23.2), Vector3(x, 14.0, -23.2), 0.16, STEEL.darkened(0.2), 7)
	for y: float in [12.6, 14.0]:
		_s.rod(Vector3(-8.6, y, -23.2), Vector3(8.6, y, -23.2), 0.07, STEEL.darkened(0.2), 5)
	deco(Vector3(-4.2, 13.2, -23.05), Vector3(6.4, 2.2, 0.08), Color(0.1, 0.34, 0.24))
	deco(Vector3(3.9, 13.2, -23.05), Vector3(6.0, 2.2, 0.08), Color(0.84, 0.46, 0.12))
	sign_text("MAIN STREET\nLAST EXIT  1/4 MI", Vector3(-4.2, 13.2, -23.0), 0.0, 0.55, PAPER, false, 90.0)
	sign_text("DETOUR\nALL LANES", Vector3(3.9, 13.2, -23.0), 0.0, 0.66, DARK, false, 90.0)
	# The medic tent
	section("tent")
	var cloth := Color(0.72, 0.74, 0.7)
	for x: float in [2.6, 8.4]:
		for z: float in [-47.0, -42.2]:
			_s.rod(Vector3(x, 7, z), Vector3(x, 9.3, z), 0.05, STEEL, 5)
	_s.quad(Vector3(2.4, 9.25, -47.3), Vector3(5.5, 10.1, -47.3), Vector3(5.5, 10.1, -41.9), Vector3(2.4, 9.25, -41.9), cloth)
	_s.quad(Vector3(5.5, 10.1, -47.3), Vector3(8.6, 9.25, -47.3), Vector3(8.6, 9.25, -41.9), Vector3(5.5, 10.1, -41.9), cloth)
	_s.quad(Vector3(2.4, 9.24, -41.9), Vector3(5.5, 10.09, -41.9), Vector3(5.5, 10.09, -47.3), Vector3(2.4, 9.24, -47.3), cloth.darkened(0.3))
	_s.quad(Vector3(5.5, 10.09, -41.9), Vector3(8.6, 9.24, -41.9), Vector3(8.6, 9.24, -47.3), Vector3(5.5, 10.09, -47.3), cloth.darkened(0.3))
	deco(Vector3(8.5, 8.2, -44.6), Vector3(0.04, 2.2, 4.8), cloth.darkened(0.1))
	block(Vector3(5.5, 9.7, -44.6), Vector3(6.2, 0.2, 5.4), 0.0, Build.THINGS)
	deco(Vector3(5.5, 9.45, -41.85), Vector3(0.7, 0.2, 0.03), RED)
	deco(Vector3(5.5, 9.45, -41.84), Vector3(0.2, 0.7, 0.03), RED)
	prop("cot", 2, Vector3(7.6, 7, -43.4), 0.05)
	prop("cot", 1, Vector3(7.6, 7, -45.9), -0.03)
	prop("gurney", 1, Vector3(3.4, 7, -46.4), 0.3)
	prop("drip", 0, Vector3(6.9, 7, -44.6), 0.0, 1.0, false)
	prop("bin", 0, Vector3(3.0, 7, -42.6), 0.0)
	find(Vector3(7.3, 7.5, -43.0), 0.4, ["medical"], true)
	find(Vector3(5.2, 7.02, -46.6), 0.4, ["medical", "ammo"])
	lamp(Vector3(5.5, 9.0, -44.6), COLD, 1.7, 7.0, true)
	shine(Vector3(5.5, 9.5, -44.6), Vector3(0.9, 0.06, 0.12), COLD, 1.3)
	note(Vector3(3.3, 7.95, -46.0), 0.8, "Triage card", "Patient: male, 60s, mail carrier\nTemp: 104\nBite: no. NO BITE. I checked twice.\n\nHe was fine at breakfast. He asked me if the water tasted funny to me too.\n\nTell them to stop the trucks. It isn't just the bites.")
	closet(Vector3(7.9, 7, -53.4), -PI / 2 + PI, Color(0.18, 0.36, 0.56))
	find(Vector3(1.4, 7.02, -37.6), 0.4, ["ammo", "gun"])
	find(Vector3(-7.9, 7.02, -56.2), 1.4, ["gun", "small"])
	find(Vector3(7.6, 7.02, -33.3), 2.4, ["ammo", "gadget"])
	find(Vector3(8.0, 7.02, -3.4), 2.4, ["small", "ammo"])
	scrap(Vector3(10.9, 7.0, -50.9), 10)
	scrap(Vector3(-8.3, 7.0, -12.4), 15)                                    # right at the edge
	roam(Vector3(-4.8, 7, -15.4), 2.6, 3)
	roam(Vector3(3.5, 7, -14.3), 2.4, 3)
	roam(Vector3(5.0, 7, -35.5), 2.4, 3, &"feed")
	roam(Vector3(-4.5, 7, -37.5), 3.2, 4)
	roam(Vector3(5.2, 7, -44.4), 2.0, 3, &"lie")
	roam(Vector3(-4.6, 7, -55.0), 3.0, 4)


## The way down. It went over the edge nose first and stayed like that.
func _bus() -> void:
	section("bus")
	var a := Vector3(-3, 7.02, -60.2)
	var b := Vector3(-3, 2.3, -72.6)
	slope(a, b, 2.5, 0.2, Color(0.24, 0.24, 0.25))
	var tilt := atan2(a.y - b.y, a.z - b.z)
	var at := Transform3D(Basis(Vector3.RIGHT, -tilt), (a + b) * 0.5)
	var long := a.distance_to(b)
	var c := Color(0.84, 0.6, 0.14)
	_s.at = at
	for x: float in [-1.0, 1.0]:
		_s.box(Vector3(1.3 * x, 0.42, 0), Vector3(0.1, 1.0, long), c)
		_s.box(Vector3(1.36 * x, 0.5, 0), Vector3(0.03, 0.1, long), DARK)
		_s.box(Vector3(1.3 * x, 2.2, 0), Vector3(0.1, 0.36, long), c)
		for i in 9:
			_s.box(Vector3(1.3 * x, 1.45, -long * 0.5 + 0.1 + i * (long - 0.2) / 8.0), Vector3(0.1, 1.2, 0.12), c)
		for i in 7:                                                  # seats, most of them
			if (i + int(x)) % 4 != 1:
				_s.box(Vector3(0.95 * x, 0.46, -long * 0.5 + 1.9 + i * 1.5), Vector3(0.56, 0.12, 0.5), Color(0.25, 0.32, 0.36))
				_s.box(Vector3(0.95 * x, 0.85, -long * 0.5 + 2.16 + i * 1.5), Vector3(0.56, 0.75, 0.1), Color(0.25, 0.32, 0.36))
		for z: float in [-3.9, 3.6]:
			_s.disc(Vector3(1.2 * x, -0.2, z), 0.5, 0.3, DARK, 10)
		_s.rod(Vector3(0.6 * x, 2.05, -long * 0.5), Vector3(0.6 * x, 2.05, long * 0.5), 0.02, STEEL, 4)
	_s.box(Vector3(0, 2.42, 0), Vector3(2.7, 0.1, long), c.lightened(0.12))
	_s.box(Vector3(0, -0.3, 0), Vector3(2.5, 0.3, long - 0.6), DARK)
	_s.box(Vector3(0, 2.2, -long * 0.5 - 0.1), Vector3(2.7, 0.5, 0.2), c)
	_s.box(Vector3(0, -0.1, -long * 0.5 - 0.15), Vector3(2.7, 0.5, 0.3), DARK)
	_s.at = Transform3D.IDENTITY
	for x: float in [-1.32, 1.32]:
		var col := CollisionShape3D.new()
		var box_ := BoxShape3D.new()
		box_.size = Vector3(0.14, 2.5, long)
		col.shape = box_
		col.transform = at * Transform3D(Basis.IDENTITY, Vector3(x, 1.15, 0))
		_solid.add_child(col)
	sign_text("COUNTY TRANSIT", at * Vector3(1.37, 0.6, 0.5), PI / 2, 0.34, DARK)
	for x: float in [-3.9, -2.1]:
		_s.rod(Vector3(x, 0, -70.5), Vector3(x, 2.7, -70.5), 0.12, CONC, 6)
	prop("rubble", 0, Vector3(-4.6, 0, -69.2), 0.4, 1.1)
	prop("rubble", 0, Vector3(-0.9, 0, -67.9), 2.4, 1.2)
	lamp(at * Vector3(0, 1.9, 1.0), SODIUM, 1.1, 6.0, true)
	climb(Vector3(-3, 0, -75.0), Vector3(-3, 2.3, -72.2))
	deco(at * Vector3(0, 2.1, -5.4), Vector3(0.5, 0.18, 0.03), Color(0.1, 0.5, 0.25))
	lamp(Vector3(-3, 3.4, -74.0), SODIUM, 1.6, 7.0)
	if stair_open:
		stairs(Vector3(10.6, 0, -70.2), Vector3(10.6, 7, -58), 2.6, CONC.darkened(0.08))
		wall_z(12.1, -63.2, -55, 0.0, 11.2, CONC.darkened(0.2), CONC.darkened(0.1))
		wall_z(9.1, -63.2, -55.2, 0.0, 6.9, CONC.darkened(0.1), CONC.darkened(0.2))
		rail(Vector3(12.0, 0.2, -70.0), Vector3(12.0, 4.2, -63.2), STEEL, 1.05)
		rail(Vector3(9.2, 0.2, -70.0), Vector3(9.2, 4.2, -63.2), STEEL, 1.05)
		wall_x(-55.1, 9.1, 12.1, 7.0, 4.2, CONC.darkened(0.2), CONC.darkened(0.2))
		lamp(Vector3(10.6, 9.6, -57), SODIUM, 1.5, 7.0)
		sign_text("STAIR  →", Vector3(8.94, 9.55, -57.0), -PI / 2, 0.3, PAPER)
	else:
		planks(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(9.0, 7, -57)), 1.9, 2.3)
		block(Vector3(9.1, 8.15, -57), Vector3(0.3, 2.3, 1.9))
		sign_text("STAIR  CLOSED", Vector3(8.94, 9.55, -57.0), -PI / 2, 0.3, PAPER)
		scrawl("took the bus", Vector3(8.92, 8.7, -59.3), -PI / 2, 0.24, Color(0.93, 0.92, 0.86))

# --- The Sleepy Possum ------------------------------------------------------------------------------------------------------------------------------------

func _court() -> void:
	section("lot", true)
	var px0 := -10.0
	var px1 := 2.0
	var pz0 := -98.0
	var pz1 := -84.0
	ground(-30, pz1, 25, -62.8, 0.0, LOT, 0.03)
	ground(-30, -118.5, 25, pz0, 0.0, LOT, 0.03)
	ground(-30, pz0, px0, pz1, 0.0, LOT, 0.03)
	ground(px1, pz0, 25, pz1, 0.0, LOT, 0.03)
	for i in 6:                                                      # parking along the east side
		deco(Vector3(20.4, 0.02, -86.5 - i * 3.2), Vector3(5.2, 0.012, 0.12), Color(0.72, 0.7, 0.62))
	section("pool")
	# Drained. The deep end keeps what falls in.
	var tile := Color(0.42, 0.68, 0.7)
	slab(px0, pz0, px1, pz1, -1.6, tile.darkened(0.25), 0.3)
	tiles(px0, pz0, px1, pz1, -1.6, tile.darkened(0.15), tile.darkened(0.3), 1.0)
	wall_x(pz0, px0, px1, -1.6, 1.6, tile, tile)
	wall_x(pz1, px0, px1, -1.6, 1.6, tile, tile)
	wall_z(px0, pz0, pz1, -1.6, 1.6, tile, tile)
	wall_z(px1, pz0, pz1, -1.6, 1.6, tile, tile)
	for e: Array in [[(px0 + px1) * 0.5, pz0 - 0.5, px1 - px0 + 2, 1.0], [(px0 + px1) * 0.5, pz1 + 0.5, px1 - px0 + 2, 1.0], [px0 - 0.5, (pz0 + pz1) * 0.5, 1.0, pz1 - pz0], [px1 + 0.5, (pz0 + pz1) * 0.5, 1.0, pz1 - pz0]]:
		deco(Vector3(e[0], 0.03, e[1]), Vector3(e[2], 0.06, e[3]), Color(0.78, 0.74, 0.64))
	stairs(Vector3(0.6, -1.6, -88.2), Vector3(0.6, 0.0, -84.1), 2.4, tile)
	rail(Vector3(1.9, 0, -87.8), Vector3(1.9, 0, -84.0), STEEL)
	rail(Vector3(-0.7, 0, -84.0), Vector3(-0.7, -1.6, -88.0), STEEL)
	for x: float in [-7.0, -3.0]:
		climb(Vector3(x, -1.6, pz0 + 1.0), Vector3(x, 0, pz0 - 1.0))
	climb(Vector3(px0 + 1.0, -1.6, -91), Vector3(px0 - 1.0, 0, -91))
	climb(Vector3(px1 - 1.0, -1.6, -94), Vector3(px1 + 1.0, 0, -94))
	drops.append(AABB(Vector3(px0, -2, pz0), Vector3(px1 - px0, 3, pz1 - pz0)))
	sign_text("NO DIVING", Vector3(-4, 0.07, -83.45), 0.0, 0.34, RED).rotation = Vector3(-PI / 2, 0, 0)
	prop("lounger", 0, Vector3(-7.6, -1.6, -95.2), 0.5)
	prop("scarecrow", 2, Vector3(-4.5, -1.6, -95.8), 0.2, 0.9)
	prop("parasol", 1, Vector3(-6.3, -1.6, -95.9), 0.0)
	prop("cooler", 1, Vector3(-5.4, -1.6, -94.6), 0.7)
	prop("trash", 0, Vector3(-1.5, -1.6, -96.5), 0.7)
	_stain(Vector3(-3, -1.58, -90), 1.6)
	scrap(Vector3(-8.9, -1.6, -96.9), 20)
	find(Vector3(-6.9, -1.58, -93.6), 0.4, ["gun", "gadget"])
	scrawl("best tan I ever had", Vector3(-5.5, -0.7, -97.85), 0.0, 0.26, Color(0.1, 0.1, 0.12))
	for p: Array in [["lounger", 0, -12.2, -87.5, 1.4], ["lounger", 1, -12.4, -90.2, 1.7], ["lounger", 1, 3.9, -95.5, -1.6], ["parasol", 0, -12.6, -93.0, 0.0], ["parasol", 1, 4.4, -91.4, 0.0], ["news_box", 0, 12.4, -76.6, PI / 2], ["news_box", 1, 12.4, -77.3, PI / 2],
			["bench_seat", 0, 12.0, -79.9, PI / 2], ["trash", 0, 11.9, -81.4, 0.3], ["bin", 1, -20.3, -86.0, 0.0], ["hydrant", 0, 8.4, -69.8, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	var loud := rng.randi() % 5
	car(3, Vector3(20.6, 0, -88.2), PI / 2, loud == 0)
	car(0, Vector3(20.3, 0, -94.6), PI / 2 + 0.06, loud == 1)
	car(2, Vector3(20.7, 0, -97.6), PI / 2, loud == 2)
	car(4, Vector3(11.3, 0, -93.3), 0.7, loud == 3)
	car(1, Vector3(-14.8, 0, -79.0), 1.9, loud == 4)
	prop("truck", 1, Vector3(8.4, 0, -102.6), 1.2, 1.0, true, true)
	prop("dumpster", 0, Vector3(21.5, 0, -109.8), 0.0, 1.0, true, true)
	prop("dumpster", 1, Vector3(23.4, 0, -103.0), PI / 2, 1.0, true, true)
	bang(&"barrel", Vector3(14.6, 0, -98.4))
	bang(&"gas", Vector3(-19.4, 0, -77.4))
	bang(&"gas", Vector3(7.0, 0, -108.6))
	_stain(Vector3(9, 0, -88), 1.5)
	# The sign: what one sees from the bus
	section("possum_sign")
	for x: float in [6.6, 9.0]:
		_s.rod(Vector3(x, 0, -73.4), Vector3(x, 10.6, -73.4), 0.14, STEEL.darkened(0.3), 6)
		block(Vector3(x, 1.5, -73.4), Vector3(0.3, 3.0, 0.3))
	deco(Vector3(7.8, 9.0, -73.4), Vector3(6.4, 3.0, 0.4), Color(0.13, 0.25, 0.28))
	deco(Vector3(7.8, 6.7, -73.4), Vector3(4.4, 1.0, 0.34), Color(0.24, 0.12, 0.12))
	for z: float in [0.0, PI]:
		var o := 0.24 if z == 0.0 else -0.24
		_neon("THE SLEEPY POSSUM", Vector3(7.8, 9.9, -73.4 + o), z, 0.62, PINK, 2.0, 12.0, z == 0.0)
		sign_text("MOTOR COURT", Vector3(7.8, 9.1, -73.4 + o), z, 0.5, AQUA, true, 110.0)
		sign_text("COLOR TV   ICE   NO REFUNDS", Vector3(7.8, 8.3, -73.4 + o), z, 0.32, PAPER, false, 60.0)
		sign_text("NO VACANCY", Vector3(7.8, 6.7, -73.4 + o * 0.9), z, 0.56, Color(1.0, 0.3, 0.2), true, 80.0)
	# East side: what was meant to keep people in
	row("twall", Vector3(25, 0, -84.5), Vector3(25, 0, -105), 2.0, 5.0, 0.6)
	row("twall", Vector3(25, 0, -109.5), Vector3(25, 0, -122.5), 2.0, 5.0, 0.6)
	mesh_fence(Vector3(25, 0, -105), Vector3(25, 0, -109.5), 2.8)
	over(Vector3(26.3, 0, -107.2), Vector3(23.7, 0, -107.2))
	ground(25, -112, 34, -102, 0.0, LOT)
	wall_x(-102.2, 25, 34, 0, 5, BRICK, BRICK)
	wall_x(-111.9, 25, 34, 0, 5, BRICK, BRICK)
	wall_z(33.8, -112, -102, 0, 5, BRICK, BRICK)
	block(Vector3(30.2, 2.5, -109.5), Vector3(0.3, 5, 4.6))
	deco(Vector3(30.2, 2.5, -109.5), Vector3(0.3, 5, 4.6), BRICK.darkened(0.1))
	lair(Vector3(32.0, 0, -109.9))
	sign_text("ROAD CLOSED\nGO HOME", Vector3(24.85, 2.0, -107.2), -PI / 2, 0.36, RED)
	lair(Vector3(20.5, 0, -66.0))
	lair(Vector3(-27.5, 0, -66.5))
	wall_x(-69.4, -30, -24.2, 0.0, 2.9, CORAL, CORAL)
	wall_x(-69.0, 16.0, 25, 0.0, 2.9, CORAL, CORAL)
	wall_z(25, -84.5, -62.8, 0.0, 5.0, CONC, CONC)
	wall_z(-30, -74, -62.8, 0.0, 6.4, CONC, CONC)
	deco(Vector3(-27.2, 1.2, -69.25), Vector3(1.6, 0.9, 0.05), PAPER)
	sign_text("POOL CLOSED\nON ACCOUNT OF TEETH", Vector3(-27.2, 1.25, -69.56), PI, 0.19, DARK)
	roam(Vector3(-16, 0, -82), 4.0, 4)
	roam(Vector3(-4, -1.6, -92), 3.2, 5)
	roam(Vector3(8, 0, -86), 4.0, 4)
	roam(Vector3(16.5, 0, -101), 3.4, 4)
	roam(Vector3(-15, 0, -104), 3.6, 4)
	boss(Vector3(15.5, 0, -105.5), 0.8)
	find(Vector3(18.6, 0.02, -91.3), 0.4, ["ammo", "small"])
	find(Vector3(23.6, 0.02, -99.8), 2.4, ["gadget", "gun"])


## local x runs along the front of a room, local z into it
func _rooms(front: Transform3D, wide: float, theme: int) -> void:
	var yaw := front.basis.get_euler().y
	var things: Array = [
		[["motel_bed", 1, wide - 1.1, 2.6, PI / 2], ["nightstand", 1, wide - 0.4, 4.0, PI / 2], ["tv", 1, 0.5, 2.7, -PI / 2], ["suitcase", 0, 1.3, 3.9, 0.5]],
		[["motel_bed", 0, wide - 1.1, 1.6, PI / 2 + 0.3], ["nightstand", 0, 1.2, 3.5, 2.0], ["bag", 0, 3.0, 3.6, 0.0], ["boxes", 1, 0.9, 1.0, 0.4]],
		[["boxes", 2, wide - 0.8, 0.9, 0.0], ["boxes", 1, wide - 0.8, 2.2, 1.2], ["shelf_soap", 0, wide - 1.3, 4.6, 0.0], ["boxes", 0, 0.8, 4.2, 0.5], ["vending", 2, 0.6, 2.9, -PI / 2], ["cart", 1, 2.9, 3.0, 0.4]],
		[["table", 0, wide * 0.5, 2.6, 0.0], ["chair", 0, wide * 0.5 - 1.5, 2.4, -PI / 2], ["chair", 0, wide * 0.5 + 1.5, 2.8, PI / 2], ["cooler", 0, 0.8, 4.2, 0.2], ["motel_bed", 2, 1.3, 1.1, 0.1]],
		[["motel_bed", 3, 1.2, 1.3, -PI / 2], ["motel_bed", 4, wide - 1.2, 3.9, PI / 2], ["drip", 0, wide - 2.3, 4.3, 0.0], ["bin", 0, 0.5, 4.5, 0.0]],
		[["motel_bed", 5, wide * 0.5, 3.6, 0.0], ["nightstand", 1, wide * 0.5 - 1.1, 4.5, 0.0], ["nightstand", 1, wide * 0.5 + 1.1, 4.5, 0.0], ["tv", 0, 0.6, 0.9, -PI / 2 - 0.5]],
	][theme]
	for t: Array in things:
		prop(t[0], t[1], front * Vector3(t[2], 0, t[3]), yaw + t[4], 1.0, t[0] not in ["bag", "drip", "suitcase", "tv"])
	_hang(front * Vector3(wide * 0.62, 1.75, 4.85), yaw + PI, 0.9, 0.6, Color(0.62, 0.5, 0.42), Color(0.28, 0.36, 0.3))
	_s.at = front
	_s.box(Vector3(wide * 0.5, 0.03, 2.2), Vector3(2.6, 0.03, 1.7), [Color(0.55, 0.42, 0.25), Color(0.3, 0.42, 0.44), Color(0.45, 0.22, 0.2)][theme % 3])
	_s.at = Transform3D.IDENTITY
	# The bathroom at the back
	prop("toilet", 0, front * Vector3(0.8, 0, 6.35), yaw)
	prop("sink", 0, front * Vector3(2.1, 0, 6.55), yaw)


func _west_wing() -> void:
	section("west")
	var x := -23.0
	var back := -30.0
	var carpet := [Color(0.36, 0.22, 0.2), Color(0.24, 0.3, 0.3), Color(0.38, 0.31, 0.2)]
	# What one can get into: ground and upper floor, from the south end
	var open := [[false, true, true, false, true, false], [true, false, true, true, false, true]]
	var theme := [[0, 0, 1, 0, 2, 0], [3, 0, 4, 5, 0, 1]]
	for f in 2:
		var y := 3.2 * f
		var holes := []
		for i in 6:
			var z := -74.0 - 6.0 * i
			if open[f][i]:
				holes.append([z - 2.3, z - 0.8, 0, 2.2, CREAM])
				holes.append([z - 5.2, z - 3.2, 0.75, 2.7, CREAM])
		wall_z(x, -110, -74, y, 3.0, TEAL if f else CREAM, Color(0.66, 0.6, 0.48), holes)
		wall_z(back, -118.5, -74, y, 3.0 if f == 0 else 3.2, Color(0.6, 0.55, 0.46), CREAM.darkened(0.2))
		for i in 7:
			var z := -74.0 - 6.0 * i
			var gap := []
			if f == 0 and i == 2 or f == 1 and i == 3:                    # somebody came through the wall here
				gap = [[-27.2, -25.2, 0, 2.3]]
			wall_x(z, back, x, y, 3.0, Color(0.66, 0.6, 0.48), CREAM if i == 0 else Color(0.66, 0.6, 0.48), gap)
		for i in 6:
			var z := -74.0 - 6.0 * i
			var number := "%d" % [(i + 1 if f == 0 else [8, 9, 10, 11, 12, 14][i])]
			if open[f][i]:
				slab(back, z - 6, x, z, y + 0.03, carpet[(i + f) % 3], 0.2 if f == 0 else 0.26, CREAM.darkened(0.3))
				wall_z(-28.0, z - 6, z, y, 3.0, Color(0.66, 0.6, 0.48), MINT, [[z - 2.6, z - 1.0, 0, 2.2, CREAM]])
				_rooms(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x, y + 0.03, z - 6)), 6.0, theme[f][i])
				_door(10 + f * 10 + i, Vector3(x, y, z - 2.3), Vector3(x, y, z - 0.8), CORAL, 0 if (i + f) % 3 else 1)
				opening(Vector3(x, y, z - 2.3), Vector3(x, y, z - 0.8))
				vault(Vector3(x + 1.0, y, z - 4.2), Vector3(x - 1.0, y, z - 4.2))
				_s.box(Vector3(x - 0.3, y + 1.9, z - 5.3), Vector3(0.05, 1.5, 0.5), Color(0.5, 0.3, 0.24))             # what is left of the curtain
				lair(Vector3(-29.2, y, z - 4.6))
				lamp(Vector3(-25.5, y + 2.5, z - 3.0), WARM if (i + f) % 2 else COLD, 1.25, 6.0, (i + f) % 3 == 0)
			else:
				slab(back, z - 6, x, z, y + 0.03, carpet[0], 0.26) if f else null
				_s.box(Vector3(x + 0.13, y + 1.1, z - 1.55), Vector3(0.05, 2.2, 1.5), CORAL.darkened(0.15))
				_s.box(Vector3(x + 0.13, y + 1.7, z - 4.2), Vector3(0.05, 1.5, 2.0), CREAM)
				if (i + f) % 2:
					planks(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x + 0.14, y, z - 1.55)), 1.5, 2.2)
					shine(Vector3(x + 0.14, y + 1.7, z - 4.2), Vector3(0.06, 1.3, 1.8), Color(0.85, 0.55, 0.3), 0.55)          # somebody was in there not long ago
				else:
					_s.box(Vector3(x + 0.14, y + 1.7, z - 4.2), Vector3(0.06, 1.3, 1.8), Color(0.16, 0.18, 0.2))
			sign_text(number, Vector3(x + 0.18, y + 2.42, z - 1.55), PI / 2, 0.24, PAPER, false, 30.0)
			prop("ac", 0, Vector3(x + 0.1, y + 0.45, z - 4.2), -PI / 2, 1.0, false)
	slab(back - 0.3, -110, x + 2.3, -73.7, 6.5, Color(0.34, 0.32, 0.3), 0.25, CREAM.darkened(0.25))
	slab(x, -111, x + 2.0, -74, 3.23, CONC, 0.24, CREAM.darkened(0.2))
	for i in 7:
		_s.rod(Vector3(-21.1, 0, -74 - i * 6.0), Vector3(-21.1, 6.3, -74 - i * 6.0), 0.07, CREAM, 6)
	rail(Vector3(-21.1, 3.23, -74), Vector3(-21.1, 3.23, -109), CORAL.darkened(0.2))
	stairs(Vector3(-22, 0, -67.6), Vector3(-22, 3.23, -74), 1.9, CONC.darkened(0.05), true)
	rail(Vector3(-21.0, 3.23, -74), Vector3(-21.0, 0.0, -67.6), CORAL.darkened(0.2), 1.05, false)
	for z: float in [-80.0, -98.0]:
		climb(Vector3(-19.9, 0, z), Vector3(-22.0, 3.23, z))
	for z: float in [-77.5, -89.5, -101.5]:
		_bulb(Vector3(-22.0, 6.2, z), SODIUM, 1.5, 7.0, z == -89.5)
		_bulb(Vector3(-22.0, 2.95, z - 4.0), SODIUM, 1.4, 7.0)
	# 2 and 3
	_stain(Vector3(-26, 0.05, -86.2), 1.4)
	scrawl("IT'S IN THE WATER", Vector3(-27.86, 1.9, -90.4), PI / 2, 0.3)
	find(Vector3(-25.2, 0.05, -84.9), 0.4, ["medical", "small"])
	find(Vector3(-28.9, 0.05, -90.6), 0.4, ["ammo", "medical"])
	# 5: whoever lived here was getting ready for something
	find(Vector3(-24.4, 0.05, -101.0), 0.4, ["gadget"], true)
	scrap(Vector3(-28.7, 0.05, -102.9), 15)
	scrawl("41 bars of soap. they laughed.", Vector3(-26.6, 2.3, -98.16), PI, 0.17, DARK)
	# 8: a card game nobody finished
	note(Vector3(-26.0, 4.1, -77.2), 0.3, "House rules", "1. No bitin.\n2. No showin your hand.\n3. If Carl turns, his pot gets split.\n4. Carl has turned.\n5. Nobody wants to go get the pot off Carl.")
	find(Vector3(-29.0, 3.25, -76.0), 0.4, ["medical", "ammo"])
	# 10 and 11: the last ones to hold out
	find(Vector3(-25.3, 3.25, -90.9), 0.4, ["medical"], true)
	find(Vector3(-24.6, 3.25, -95.6), 0.4, ["gun"], true)
	scrawl("we can hear them in 12\nthey say they're fine", Vector3(-25.6, 5.1, -97.86), 0.0, 0.2, DARK)
	ammo_pile(Vector3(-24.5, 3.23, -87.2), 0.4)
	# 14: there is no 13
	scrawl("there's no 13. count em.\nthen where's the noise coming from", Vector3(-26.4, 5.1, -109.84), 0.0, 0.19, Color(0.93, 0.92, 0.86))
	scrap(Vector3(-29.3, 3.25, -108.8), 10)
	roam(Vector3(-26, 0.03, -83), 1.6, 2)
	roam(Vector3(-25.6, 3.23, -93), 1.8, 3)
	roam(Vector3(-25.6, 3.23, -107), 1.6, 2, &"sit")
	floors.append([AABB(Vector3(-30, 0, -110), Vector3(7, 6.4, 36)), "wood"])


func _north_wing() -> void:
	section("north")
	var inn := Color(0.66, 0.6, 0.48)
	# Ground floor: laundry store, the ice room, the walkway through, the good suite
	wall_x(-111, -23, 6, 0.0, 3.0, inn, CREAM, [[-21.3, -19.7, 0, 2.2, CREAM], [-18.4, -16.4, 0.75, 2.7, CREAM], [-10.4, -7.6, 0, 2.6, CORAL], [-7.1, -3.9, 0, 2.8, CORAL], [-1.9, -0.3, 0, 2.2, CREAM], [1.4, 3.6, 0.75, 2.7, CREAM]])
	wall_x(-118.1, -30, 6, 0.0, 3.0, CREAM.darkened(0.25), inn, [[-7.1, -3.9, 0, 2.8, CORAL], [-15.2, -13.6, 0, 2.2, CREAM]])
	for w: Array in [[-23.0, []], [-11.0, []], [-7.2, [[-116.6, -115.0, 0, 2.2, CREAM]]], [-3.8, []], [6.0, []]]:
		wall_z(w[0], -118.1, -111, 0.0, 3.0, TEAL if w[0] == 6.0 else inn, inn, w[1])
	slab(-23, -118.1, -11, -111, 0.03, Color(0.45, 0.44, 0.42), 0.1)
	slab(-3.8, -118.1, 6, -111, 0.03, Color(0.42, 0.18, 0.2), 0.1)
	_door(30, Vector3(-21.3, 0, -111), Vector3(-19.7, 0, -111), CORAL)
	_door(31, Vector3(-15.2, 0, -118.1), Vector3(-13.6, 0, -118.1), STEEL)
	_door(32, Vector3(-1.9, 0, -111), Vector3(-0.3, 0, -111), CORAL)
	opening(Vector3(-7.1, 0, -111), Vector3(-3.9, 0, -111))
	vault(Vector3(-17.4, 0, -110), Vector3(-17.4, 0, -112))
	vault(Vector3(2.5, 0, -110), Vector3(2.5, 0, -112))
	for p: Array in [["cart", 0, -21.8, -113.0, 0.4], ["cart", 1, -19.0, -116.6, 1.3], ["shelf_soap", 0, -17.4, -117.7, PI], ["shelf_soap", 1, -19.4, -117.7, PI], ["washer", 0, -11.6, -113.0, -PI / 2], ["washer", 2, -11.6, -114.0, -PI / 2], ["boxes", 2, -22.2, -117.2, 0.2], ["cart", 0, -12.6, -116.9, 2.0],
			["ice_box", 0, -10.4, -117.4, PI], ["vending", 0, -8.0, -111.9 - 5.4, PI], ["vending", 1, -9.1, -117.3, PI], ["motel_bed", 6, 1.2, -116.8, 0.0], ["nightstand", 1, 2.6, -117.6, PI], ["nightstand", 1, -0.3, -117.6, PI], ["tv", 1, -3.2, -113.4, -PI / 2], ["sink", 0, 5.4, -116.4, PI / 2], ["lounger", 0, 4.6, -113.2, 0.8]]:
		prop(p[0], p[1], Vector3(p[2], 0.03, p[3]), p[4])
	_bulb(Vector3(-9.1, 2.9, -114.5), COLD, 1.6, 6.0, true, 0.9)
	_bulb(Vector3(-17, 2.9, -114.5), WARM, 1.5, 7.0)
	_bulb(Vector3(-5.5, 2.9, -113.0), SODIUM, 2.0, 7.5)
	_bulb(Vector3(-5.5, 2.9, -117.0), SODIUM, 1.4, 6.0, true)
	lamp(Vector3(1.0, 2.2, -115.5), PINK, 1.8, 7.0)
	shine(Vector3(1.2, 2.3, -117.95), Vector3(1.0, 0.12, 0.05), PINK, 1.3)
	sign_text("HONEYMOON SUITE", Vector3(-1.1, 2.55, -110.84), 0.0, 0.2, CORAL)
	deco(Vector3(-5.5, 3.5, -108.98), Vector3(3.2, 0.5, 0.06), CORAL.darkened(0.25))
	sign_text("LAUNDRY", Vector3(-5.5, 3.5, -108.94), 0.0, 0.36, PAPER)
	sign_text("ICE", Vector3(-9.0, 2.8, -110.84), 0.0, 0.3, AQUA, true)
	scrawl("just divorced", Vector3(3.9, 1.7, -117.96), 0.0, 0.34)
	note(Vector3(2.6, 0.62, -117.3), 0.5, "Motel postcard", "Dear Denise,\n\nYou were right about the motel. You were right about the weather. You were right about your cousin, who bit a man at the ice machine.\n\nI'd say wish you were here, but I've only got the one shotgun.\n\nYours, or I was,\nDwight")
	find(Vector3(-18.9, 0.05, -112.2), 0.4, ["gadget", "ammo"])
	find(Vector3(3.8, 0.05, -116.9), 0.9, ["gun", "small"], rng.randf() < 0.5)
	find(Vector3(-9.9, 0.02, -112.2), 0.9, ["medical", "ammo"])
	scrap(Vector3(5.3, 0.05, -117.5), 15)
	closet(Vector3(-10.3, 0.0, -115.2), -PI / 2, Color(0.5, 0.56, 0.56))
	lair(Vector3(-22.0, 0.03, -115.0))
	lair(Vector3(5.2, 0.03, -111.9))
	roam(Vector3(1.0, 0.03, -114), 1.8, 2)
	roam(Vector3(-16.4, 0.03, -114.4), 2.2, 3)
	# Upper floor: the corridor to the roofs, and what is where 13 should be
	var y := 3.2
	slab(-23, -118.1, 6, -111, y + 0.03, Color(0.36, 0.22, 0.2), 0.24, CREAM.darkened(0.3))
	slab(-21, -111, 8, -109, y + 0.03, CONC, 0.24, CREAM.darkened(0.2))
	wall_x(-111, -23, 6, y, 3.0, inn, TEAL, [[-20.8, -19.2, 0, 2.2, CREAM], [-18, -16, 0.75, 2.7, CREAM], [-8.3, -6.3, 0, 2.3, CREAM], [0.6, 2.2, 0, 2.2, CREAM], [-3.2, -1.0, 0.75, 2.7, CREAM]])
	wall_x(-118.1, -30, 6, y, 3.2, CREAM.darkened(0.25), inn, [[-8.1, -6.3, 0, 2.3, CREAM]])
	for w: Array in [[-23.0, []], [-13.6, [[-115.4, -113.8, 0, 2.2, CREAM]]], [-9.6, [[-113.6, -112.0, 0, 2.2, CREAM]]], [-4.9, []], [6.0, []]]:
		wall_z(w[0], -118.1, -111, y, 3.2, TEAL if w[0] == 6.0 else inn, inn, w[1])
	wall_x(-110.95, -30, -23, y, 3.2, inn, inn)
	_door(33, Vector3(-20.8, y, -111), Vector3(-19.2, y, -111), CORAL)
	_door(34, Vector3(0.6, y, -111), Vector3(2.2, y, -111), CORAL)
	slab(-23.2, -118.4, 8.2, -108.8, 6.5, Color(0.34, 0.32, 0.3), 0.25, CREAM.darkened(0.25))
	rail(Vector3(-21.1, y, -109.05), Vector3(7.9, y, -109.05), CORAL.darkened(0.2))
	for i in 6:
		_s.rod(Vector3(-19.0 + i * 5.3, 0, -109.1), Vector3(-19.0 + i * 5.3, 6.3, -109.1), 0.07, CREAM, 6)
	stairs(Vector3(13.6, 0, -110), Vector3(7.9, y + 0.03, -110), 1.9, CONC.darkened(0.05), true)
	climb(Vector3(-12, 0, -107.9), Vector3(-12, y + 0.03, -110))
	climb(Vector3(4, 0, -107.9), Vector3(4, y + 0.03, -110))
	vault(Vector3(-17, y, -110), Vector3(-17, y, -112))
	vault(Vector3(-2.1, y, -110), Vector3(-2.1, y, -112))
	for p: Array in [["motel_bed", 7, -21.6, -116.6, PI], ["nightstand", 0, -18.6, -117.6, PI], ["tv", 0, -15.0, -112.1, 0.0], ["boxes", 1, -14.5, -117.2, 0.5], ["file_box", 0, -12.9, -117.5, PI], ["cart", 1, -10.5, -116.9, 0.7], ["cot", 2, 3.9, -116.6, 0.3], ["desk", 0, -1.4, -116.9, PI], ["sat_dish", 0, 5.1, -112.3, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], y + 0.03, p[3]), p[4])
	_bulb(Vector3(-7.2, 6.2, -113.5), SODIUM, 1.7, 7.0)
	_bulb(Vector3(-18, 6.2, -114.5), COLD, 1.3, 6.5, true)
	_bulb(Vector3(0.8, 6.2, -114.5), Color(0.6, 1.0, 0.7), 1.3, 6.5)
	_bulb(Vector3(4.5, 6.2, -110), SODIUM, 1.5, 7.0)
	_bulb(Vector3(-14, 6.2, -110), SODIUM, 1.5, 7.0)
	sign_text("ROOF  ↑", Vector3(-7.3, 5.72, -110.84), 0.0, 0.26, PAPER)
	scrawl("up top if you can stand heights\ndown through the wash if you can't", Vector3(-9.45, 4.9, -115.6), PI / 2, 0.17, Color(0.93, 0.92, 0.86))
	scrawl("13", Vector3(1.4, 5.6, -110.84), 0.0, 0.4)
	scrawl("HE DIDN'T BREATHE ALL NIGHT\nHE SNORED THOUGH", Vector3(1.0, 5.2, -117.94), 0.0, 0.26)
	find(Vector3(-19.5, y + 0.05, -112.4), 0.4, ["ammo", "medical"])
	find(Vector3(-11.6, y + 0.05, -112.2), 0.4, ["gadget", "small"])
	find(Vector3(-1.7, y + 1.15, -116.9), 0.4, ["gun"], rng.randf() < 0.6)
	scrap(Vector3(3.1, y + 0.03, -117.4), 20)
	lair(Vector3(-22.0, y + 0.03, -112.1))
	lair(Vector3(-3.9, y + 0.03, -117.0))
	roam(Vector3(1.6, y, -114), 2.0, 3)
	roam(Vector3(-17.6, y, -114.5), 2.4, 3)
	floors.append([AABB(Vector3(-23, 3, -118), Vector3(29, 3.2, 7)), "wood"])


func _office() -> void:
	section("office")
	var inn := Color(0.6, 0.5, 0.36)
	house(13, -84, 24.9, -72, 0.0, 3.3, CREAM, inn, {"w": [[-79.2, -77.4, 0, 2.3, CORAL], [-83.0, -80.4, 0.75, 2.7, CORAL]], "s": [[21.4, 23.0, 0, 2.2, CORAL]], "n": [[16.0, 18.4, 0.75, 2.7, CORAL]]})
	slab(12.6, -84.3, 25, -71.7, 3.5, CORAL.darkened(0.25), 0.25, CREAM)
	tiles(13.1, -83.9, 24.8, -72.1, 0.0, Color(0.56, 0.5, 0.38), Color(0.42, 0.3, 0.22), 0.9)
	wall_z(20.2, -84, -72, 0.0, 3.2, inn, inn, [[-76.0, -74.4, 0, 2.2, CREAM]])
	_door(40, Vector3(13, 0, -79.2), Vector3(13, 0, -77.4), CHROME, 1, true)
	_door(41, Vector3(21.4, 0, -72), Vector3(23.0, 0, -72), CORAL)
	opening(Vector3(13, 0, -79.2), Vector3(13, 0, -77.4))
	vault(Vector3(12.0, 0, -81.7), Vector3(14.0, 0, -81.7))
	vault(Vector3(17.2, 0, -85), Vector3(17.2, 0, -83))
	prop("desk", 0, Vector3(18.3, 0, -79.4), -PI / 2, 1.0, true, true)
	for p: Array in [["bench_seat", 0, 14.0, -73.0, 0.0], ["fan", 0, 19.6, -82.8, 0.6], ["news_box", 2, 13.7, -74.6, PI / 2], ["file_box", 1, 24.3, -83.2, PI / 2], ["file_box", 3, 24.3, -82.5, PI / 2], ["motel_bed", 8, 23.5, -78.4, PI / 2], ["tv", 1, 20.7, -79.8, -PI / 2], ["fridge", 0, 21.0, -83.4, PI], ["boxes", 1, 21.3, -81.6, 0.4], ["bin", 1, 15.5, -83.4, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	# Keys on the wall, a deer that has seen things, and the merchandise
	deco(Vector3(20.05, 1.7, -79.4), Vector3(0.06, 1.1, 1.8), WOOD)
	for i in 14:
		if i != 12:
			deco(Vector3(20.0, 2.05 - (i / 7) * 0.45, -80.0 + (i % 7) * 0.2), Vector3(0.04, 0.16, 0.05), Color(0.8, 0.66, 0.3))
	deco(Vector3(20.02, 1.28, -79.4), Vector3(0.3, 0.05, 1.8), WOOD.darkened(0.2))
	for i in 5:
		prop("possum", 0, Vector3(19.95, 1.31, -80.1 + i * 0.35), PI / 2, 0.8, false)
	sign_text("PLASTIC POSSUMS  $4", Vector3(19.95, 1.12, -79.4), -PI / 2, 0.11, PAPER, false, 14.0)
	_neon("OFFICE", Vector3(12.8, 2.9, -78.3), -PI / 2, 0.5, AQUA, 1.6, 8.0)
	_bulb(Vector3(16.5, 3.15, -78), WARM, 1.9, 8.0)
	_bulb(Vector3(22.6, 3.15, -78), WARM, 1.3, 6.5, true)
	_hang(Vector3(16.4, 1.9, -83.86), 0.0, 1.2, 0.7, Color(0.7, 0.55, 0.42), Color(0.25, 0.38, 0.4))
	_hang(Vector3(14.6, 1.7, -72.14), PI, 0.5, 0.7, Color(0.75, 0.7, 0.5), RED)
	_clock(Vector3(20.05, 2.6, -81.6), -PI / 2)
	_s.box(Vector3(15.4, 0.02, -78.3), Vector3(2.6, 0.03, 1.8), TEAL.darkened(0.3))
	scrawl("check-out was at 11\nnobody checked out", Vector3(16.6, 2.3, -72.14), PI, 0.2, DARK)
	find(Vector3(18.3, 1.14, -78.5), 0.2, ["small", "gun"], true)
	find(Vector3(23.3, 0.02, -80.9), 0.2, ["medical", "gadget"])
	find(Vector3(14.1, 0.5, -73.1), 0.2, ["ammo", "medical"])
	scrap(Vector3(24.2, 0.0, -73.2), 10)
	lair(Vector3(24.0, 0, -76.0))
	roam(Vector3(16.0, 0, -76.5), 1.8, 2)
	floors.append([AABB(Vector3(13, 0, -84), Vector3(12, 3.3, 12)), "wood"])

# --- Spin City --------------------------------------------------------------------------------------------------------------------------------------------------

func _laundry() -> void:
	section("alley", true)
	ground(-30, -142.5, 14, -118.5, 0.0, ROAD, 0.02)
	section("laundry")
	# The alley behind the motel
	wall_z(-30, -142.5, -118, 0.0, 6.0, BRICK, BRICK)
	wall_z(14, -122.5, -118.2, 0.0, 5.0, BRICK, BRICK)
	wall_x(-118.2, 6, 10, 0.0, 3.0, CREAM, CREAM) if not alley_open else null
	wall_x(-118.2, 10, 14, 0.0, 5.0, BRICK, BRICK)
	prop("dumpster", 0, Vector3(-17.5, 0, -119.6), 0.05, 1.0, true, true)
	prop("dumpster", 1, Vector3(11.5, 0, -119.6), 0.0, 1.0, true, true)
	prop("pallet", 1, Vector3(-11, 0, -119.1), 0.2)
	prop("tires", 2, Vector3(1.8, 0, -119.1))
	lair(Vector3(13.0, 0, -121.2))
	lair(Vector3(-28.6, 0, -120.2))
	_bulb(Vector3(-12.5, 3.4, -121.8), SODIUM, 1.6, 8.0)
	var walls := Color(0.74, 0.76, 0.68)
	# The building
	house(-24, -142, 2, -122, 0.0, 4.0, BRICK, walls, {"s": [[-20.5, -17.5, 0.7, 2.9, CHROME], [-16.5, -13.5, 0.7, 2.9, CHROME], [-12.5, -9.5, 0.7, 2.9, CHROME], [-6.4, -4.2, 0, 2.5, CHROME]],
		"n": [[-21.9, -20.0, 0, 2.4, STEEL], [-3.2, -1.4, 0, 2.3, STEEL]], "e": [[-132.0, -130.2, 0, 2.3, STEEL]] if alley_open else []})
	slab(-24, -142, 2, -122, 0.02, Color(0.5, 0.5, 0.47), 0.1)
	tiles(-23.8, -133.9, 1.9, -122.1, 0.02, Color(0.8, 0.79, 0.72), Color(0.3, 0.48, 0.46), 0.9)
	tiles(-23.8, -141.9, 1.9, -134.1, 0.02, Color(0.46, 0.44, 0.4), Color(0.42, 0.4, 0.37), 1.1)
	pane(Vector3(-19, 1.8, -122), Vector2(3.0, 2.2), 0.0)
	pane(Vector3(-11, 1.8, -122), Vector2(3.0, 2.2), 0.0)
	vault(Vector3(-15, 0, -121), Vector3(-15, 0, -123))
	_door(50, Vector3(-6.4, 0, -122), Vector3(-4.2, 0, -122), CHROME, 1, true)
	opening(Vector3(-6.4, 0, -122), Vector3(-4.2, 0, -122))
	deco(Vector3(-11, 4.9, -121.9), Vector3(13, 1.5, 0.25), Color(0.16, 0.2, 0.26))
	_neon("SPIN CITY", Vector3(-11, 5.05, -121.74), 0.0, 1.1, AQUA, 2.6, 13.0)
	sign_text("COIN LAUNDRY   OPEN 24 HRS", Vector3(-11, 4.38, -121.74), 0.0, 0.34, PINK, true, 60.0)
	# The shop
	for g: Array in [[-21.2, 5], [-14.2, 6]]:
		for i: int in g[1]:
			var x: float = g[0] + i * 0.8
			prop("washer", i, Vector3(x, 0.02, -126.0), 0.0, 1.0, false)
			prop("washer", (i * 2 + 1) % 5, Vector3(x, 0.02, -126.8), PI, 1.0, false)
		var mid: float = g[0] + (g[1] - 1) * 0.4
		block(Vector3(mid, 0.57, -126.4), Vector3(g[1] * 0.8, 1.14, 1.5))
		vault(Vector3(mid, 0, -124.8), Vector3(mid, 0, -128.0))
		box(Vector3(mid, 1.25, -126.4), Vector3(g[1] * 0.8, 0.06, 1.5), STEEL, 0)
	for i in 9:
		prop("dryer", i, Vector3(-16.0 + i * 0.86, 0.02, -133.4), 0.0, 1.0, false)
	block(Vector3(-12.56, 1.1, -133.4), Vector3(7.8, 2.2, 0.9))
	for i in 5:
		prop("dryer", i + 3, Vector3(-23.4, 0.02, -124.2 - i * 0.86), -PI / 2, 1.0, false)
	block(Vector3(-23.4, 1.1, -125.9), Vector3(0.9, 2.2, 4.4))
	for p: Array in [["cart", 0, -18.0, -129.9, 0.3], ["cart", 1, -8.3, -130.6, 1.9], ["cart", 0, -4.3, -125.5, 0.9], ["vending", 0, 1.3, -123.4, PI / 2], ["vending", 2, 1.3, -124.6, PI / 2], ["bench_seat", 0, -2.0, -122.9, PI], ["boxes", 0, 0.9, -128.5, 0.4], ["shelf_soap", 1, -2.2, -133.6, 0.0], ["news_box", 1, -7.6, -122.7, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4])
	box(Vector3(-5.9, 0.45, -129.0), Vector3(1.1, 0.9, 3.2), Color(0.78, 0.76, 0.68))                     # where one folds
	box(Vector3(-5.9, 0.93, -129.0), Vector3(1.2, 0.06, 3.3), Color(0.55, 0.62, 0.58), 0)
	for i in 4:
		_s.box(Vector3(-5.9 + _s.rand(-0.2, 0.2), 1.03, -130.2 + i * 0.8), Vector3(0.5, 0.15, 0.4), _s.pick([Color(0.6, 0.25, 0.25), Color(0.35, 0.42, 0.6), PAPER]), Vector2(0.85, 0.85), Vector3(0, _s.rand(-0.4, 0.4), 0))
	for l: Array in [[-19, -125, false], [-12, -125, true], [-5, -126, false], [-17, -130.5, true], [-9, -130.5, false], [-1, -130.5, false]]:
		_bulb(Vector3(l[0], 3.9, l[1]), COLD, 1.7, 7.5, l[2], 1.6)
	_clock(Vector3(-6.9, 3.1, -133.86), 0.0)
	_hang(Vector3(1.86, 2.2, -127.0), -PI / 2, 0.9, 1.2, AQUA.darkened(0.35), PINK.darkened(0.2), STEEL)
	_hang(Vector3(-23.86, 2.2, -131.6), PI / 2, 0.9, 1.2, Color(0.8, 0.7, 0.4), BRICK, STEEL)
	for z: float in [-133.84, -122.16]:
		deco(Vector3(-11, 3.5, z), Vector3(25.6, 0.22, 0.03), Color(0.3, 0.48, 0.46))
	sign_text("NO DYEING", Vector3(-11, 2.9, -133.86), 0.0, 0.34, RED)
	scrawl("(too late)", Vector3(-9.2, 2.72, -133.85), 0.05, 0.24, DARK)
	scrawl("back door. left. LEFT.\nyour other left" if left_door else "back door. right.\nnot that one, dummy", Vector3(-5.6, 2.7, -133.85), 0.0, 0.2, Color(0.15, 0.16, 0.5))
	# Two ways out of it, one of them full of dryer
	wall_x(-134, -24, 2, 0.02, 3.98, walls, walls, [[-20.4, -18.6, 0, 2.3, CREAM], [-0.4, 1.4, 0, 2.3, CREAM]])
	var jam := Vector3(0.5, 0, -134.0) if left_door else Vector3(-19.5, 0, -134.0)
	_s.at = Transform3D(Basis.from_euler(Vector3(0, 0, 1.15)), jam + Vector3(0.75, 0.3, 0.3))
	_s.box(Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.8), Color(0.84, 0.83, 0.78))
	_s.at = Transform3D.IDENTITY
	block(jam + Vector3(0, 1.1, 0), Vector3(1.8, 2.2, 0.8))
	planks(Transform3D(Basis.IDENTITY, jam + Vector3(0, 0, 0.2)), 1.7, 2.3)
	# Behind it
	wall_z(-15, -142, -134, 0.02, 3.98, walls, walls, [[-138.9, -137.2, 0, 2.3, CREAM]])
	wall_z(-6, -142, -134, 0.02, 3.98, walls, walls, [[-137.0, -135.3, 0, 2.3, CREAM]])
	opening(Vector3(-15, 0, -138.9), Vector3(-15, 0, -137.2))
	opening(Vector3(-6, 0, -137.0), Vector3(-6, 0, -135.3))
	prop("breaker", 0, Vector3(-23.75, 1.6, -137), -PI / 2, 1.0, false)
	prop("breaker", 1, Vector3(-23.75, 1.6, -138.4), -PI / 2, 1.0, false)
	prop("generator", 0, Vector3(-17.0, 0.02, -141.0), 0.1)
	for p: Array in [["boxes", 2, -16.0, -135.0, 0.3], ["file_box", 1, -22.9, -134.7, PI], ["desk", 1, -11.2, -135.2, 0.0], ["file_box", 0, -14.5, -134.8, PI], ["chair", 0, -11.0, -136.4, 0.2], ["shelf_soap", 0, -7.1, -138.9, PI / 2], ["cart", 0, -3.0, -135.0, 0.4], ["boxes", 1, -5.2, -141.2, 0.1], ["sink", 1, 1.5, -139.4, PI / 2], ["bin", 1, 1.4, -141.3, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4])
	_bulb(Vector3(-19.5, 3.8, -138), Color(1.0, 0.55, 0.35), 1.6, 7.5, true)
	_bulb(Vector3(-10.5, 3.8, -136.2), WARM, 1.5, 6.5)
	_bulb(Vector3(-2.0, 3.8, -138), COLD, 1.4, 7.0)
	# Somebody's own room, behind the shelf
	wall_x(-138, -15, -7.9, 0.02, 3.98, walls, walls, [[-13.6, -12.0, 0, 2.2]])
	wall_z(-7.9, -142, -138, 0.02, 3.98, walls, walls)
	_secret_door()
	prop("bedroll", 1, Vector3(-8.9, 0.02, -140.6), 0.2)
	prop("lantern", 1, Vector3(-9.3, 0.02, -141.5), 0.0, 0.45, false)
	prop("suitcase", 2, Vector3(-10.5, 0.02, -141.4), 0.5, 1.0, false)
	lamp(Vector3(-10.5, 1.9, -140.4), WARM, 1.5, 5.5)
	scrawl("IIII   IIII   IIII   III\n\nthey went over the wall looking for me.\nI was in the dryer.\n\nsmells like fresh towels in there.\n                                       -S.", Vector3(-11.6, 1.95, -141.86), 0.0, 0.17, Color(0.95, 0.94, 0.88))
	scrap(Vector3(-13.9, 0.02, -141.2), 30)
	find(Vector3(-12.9, 0.05, -140.9), 0.4, ["medical"], true)
	find(Vector3(-11.9, 0.05, -139.5), 0.4, ["gadget", "gun"], true)
	find(Vector3(-16.6, 0.05, -136.8), 0.4, ["ammo"], true)
	find(Vector3(-11.4, 1.14, -135.1), 0.4, ["small", "medical"])
	find(Vector3(-3.9, 0.05, -130.8), 0.4, ["ammo", "medical"])
	find(Vector3(-21.0, 0.05, -131.8), 0.4, ["gadget", "gun"])
	scrap(Vector3(-22.9, 0.02, -132.9), 10)
	closet(Vector3(0.9, 0.02, -136.0), PI / 2, MINT)
	for p: Vector3 in [Vector3(-22.8, 0, -140.9), Vector3(-7.0, 0, -140.8), Vector3(-14.1, 0, -136.9), Vector3(0.9, 0, -133.0)]:
		lair(p)
	roam(Vector3(-18, 0, -129.5), 2.6, 4)
	roam(Vector3(-8, 0, -125), 2.6, 3)
	roam(Vector3(-20, 0, -138), 2.4, 3)
	roam(Vector3(-3, 0, -138.5), 2.0, 2)
	floors.append([AABB(Vector3(-24, 0, -142), Vector3(26, 4, 20)), "concrete"])
	# Round the outside
	section("side")
	wall_z(8, -150, -122.4, 0.0, 5.0, BRICK, BRICK)
	wall_x(-122.3, 8, 14, 0.0, 5.0, BRICK, BRICK)
	if alley_open:
		_bulb(Vector3(2.3, 3.2, -128), SODIUM, 1.5, 8.0, true)
	else:
		mesh_fence(Vector3(2, 0, -122.6), Vector3(8, 0, -122.6), 3.0)
		over(Vector3(5, 0, -123.7), Vector3(5, 0, -121.5))
		sign_text("KEEP OUT\nNO CHANGE GIVEN", Vector3(5, 1.9, -122.5), 0.0, 0.3, RED)
	prop("boxes", 2, Vector3(6.9, 0, -126.5), 0.3)
	prop("dumpster", 0, Vector3(6.8, 0, -134.5), PI / 2, 1.0, true, true)
	bang(&"barrel", Vector3(3.2, 0, -139.5))
	find(Vector3(6.9, 0.02, -131.6), 0.4, ["gun", "ammo"])
	scrap(Vector3(7.2, 0.0, -138.0), 15)
	lair(Vector3(7.0, 0, -136.8))
	scrawl("don't trust anybody who's warm\nand doesn't blink", Vector3(7.86, 1.9, -129.0), -PI / 2, 0.24)


## Looks like a shelf of soap and is a door.
func _secret_door() -> void:
	_door(55, Vector3(-13.6, 0.02, -138), Vector3(-12.0, 0.02, -138), MINT)
	var d: Dictionary = world.pieces.doors[55]
	var m: MeshInstance3D = d.leaf
	m.mesh = Shape.new(1).commit()
	var c := MeshInstance3D.new()
	c.mesh = Props.get_mesh("shelf_soap", 0)
	c.position = Vector3(0.8, 0, 0.16)
	c.scale = Vector3(1.0, 1.18, 1.0)
	m.add_child(c)
	var b := MeshInstance3D.new()
	var s_ := Shape.new(2)
	s_.box(Vector3(0.8, 1.1, 0), Vector3(1.6, 2.2, 0.06), Color(0.74, 0.76, 0.68))
	b.mesh = s_.commit()
	m.add_child(b)
	(d.thing as Thing).sub = "That shelf has hinges."


func _roofs() -> void:
	section("roof", true)
	var tar := Color(0.27, 0.27, 0.29)
	# With a hole in it, over the folding table
	slab(-24, -142, -4.4, -122, 4.25, tar, 0.25, Color(0.6, 0.6, 0.56))
	slab(-1.6, -142, 2, -122, 4.25, tar, 0.25, Color(0.6, 0.6, 0.56))
	slab(-4.4, -142, -1.6, -131.6, 4.25, tar, 0.25, Color(0.6, 0.6, 0.56))
	slab(-4.4, -127.6, -1.6, -122, 4.25, tar, 0.25, Color(0.6, 0.6, 0.56))
	section("roof_top")
	for i in 10:
		_s.box(Vector3(_s.pick([-4.5, -1.5]) + _s.rand(-0.1, 0.1), 4.1, -131.4 + i * 0.42), Vector3(_s.rand(0.3, 0.7), 0.3, 0.4), tar.darkened(_s.rand(0, 0.3)), Vector2(0.7, 0.7), Vector3(0, _s.rand(-0.5, 0.5), _s.rand(-0.3, 0.3)))
	prop("rubble", 0, Vector3(-3.0, 0.02, -128.6), 1.0, 0.8, false)
	drops.append(AABB(Vector3(-4.6, 0, -131.8), Vector3(3.2, 5.5, 4.4)))
	drop_link(Vector3(-5.1, 4.25, -129.6), Vector3(-3.2, 0.02, -130.0))
	for w: Array in [[-24.0, -142.0, -24.0, -122.0], [2.0, -142.0, 2.0, -122.0]]:
		box(Vector3(w[0], 4.5, -132), Vector3(0.3, 0.55, 20), BRICK.darkened(0.15), Build.THINGS)
	box(Vector3(-16, 4.5, -122), Vector3(16, 0.55, 0.3), BRICK.darkened(0.15), Build.THINGS)
	box(Vector3(-2.1, 4.5, -122), Vector3(8.2, 0.55, 0.3), BRICK.darkened(0.15), Build.THINGS)
	# From the motel
	slope(Vector3(-7.2, 3.23, -117.9), Vector3(-7.2, 4.27, -122.4), 1.7, 0.1, WOOD)
	for x: float in [-7.9, -6.5]:
		_s.rod(Vector3(x, 3.1, -117.9), Vector3(x, 4.15, -122.4), 0.05, WOOD.darkened(0.3), 4)
	for p: Array in [[-17, -126.5, 0.0], [-12.0, -131.5, 1.57], [-19.5, -136.0, 0.0]]:
		box(Vector3(p[0], 4.95, p[1]), Vector3(2.6, 1.4, 2.0), STEEL, Build.WALLS, p[2])
		deco(Vector3(p[0], 5.68, p[1]), Vector3(1.4, 0.08, 1.4), DARK, p[2])
		for i in 5:
			deco(Vector3(p[0], 4.6 + i * 0.16, p[1]), Vector3(2.64, 0.05, 1.5), DARK, p[2])
	prop("sat_dish", 0, Vector3(-22.6, 4.25, -124), 0.5)
	prop("lounger", 1, Vector3(-21.0, 4.25, -127.5), 2.4)
	prop("cooler", 0, Vector3(-20.0, 4.25, -128.6), 0.4)
	scrawl("good view. bad company.", Vector3(-15.68, 4.95, -126.4), PI / 2, 0.2, DARK)
	lair(Vector3(-20.6, 4.25, -138.4))
	lair(Vector3(0.6, 4.25, -140.6))
	roam(Vector3(-9, 4.25, -136), 3.0, 3)
	find(Vector3(-22.2, 4.27, -130.2), 0.4, ["gun", "gadget"])
	find(Vector3(0.4, 4.27, -124.2), 0.4, ["ammo", "medical"])
	scrap(Vector3(-0.3, 4.25, -138.2), 15)
	lamp(Vector3(-10, 6.0, -129), AQUA, 1.0, 9.0)
	# On to the road over the underpass, if somebody has put the planks there
	if roofs_open:
		for x: float in [-12.45, -11.95, -11.45]:
			_s.box(Vector3(x, 4.42 + _s.rand(-0.02, 0.02), -145.7), Vector3(0.44, 0.07, 9.0), WOOD.darkened(_s.rand(0, 0.25)), Vector2.ONE, Vector3(0.045, _s.rand(-0.02, 0.02), 0))
		slope(Vector3(-11.95, 4.27, -141.6), Vector3(-11.95, 4.62, -150.3), 1.6, 0.1)
	else:
		for i in 3:
			_s.box(Vector3(-11.5 + i * 0.7, 0.06, -145 - i * 0.5), Vector3(0.44, 0.07, 8.6), WOOD.darkened(0.1 * i), Vector2.ONE, Vector3(0, 0.3 + i * 0.3, 0))
	# Or down by the truck
	prop("truck", 1, Vector3(-17.5, 0, -145.0), PI / 2, 1.0, true, true)
	drops.append(AABB(Vector3(-22, 0, -149), Vector3(9, 6, 7.2)))
	drop_link(Vector3(-17.5, 4.25, -141.4), Vector3(-17.0, 0.0, -147.6))

# --- Under the road, and over it ----------------------------------------------------------------------------------------------------------------------------------------

func _underpass() -> void:
	section("ramp", true)
	ground(-30, -150, -14, -142.5, 0.0, ROAD, 0.02)
	ground(6, -150, 8.2, -142.5, 0.0, ROAD, 0.02)
	slope(Vector3(-4, -1.2, -151), Vector3(-4, 0, -142.5), 20, 0.5, ROAD[0])
	slab(-14, -163, 6, -151, -1.2, ROAD[2], 0.5)
	slope(Vector3(-4, -1.2, -163), Vector3(-4, 0, -170), 20, 0.5, ROAD[0])
	section("under")
	var c := CONC.darkened(0.2)
	wall_z(-30, -165, -142.5, 0.0, 9.0, BRICK, BRICK)
	wall_z(8.1, -150, -142.5, 0.0, 5.0, BRICK, BRICK)
	wall_z(-14, -150, -142.5, -1.4, 1.4, c, c)
	wall_z(6, -150, -142.5, -1.4, 1.4, c, c)
	rail(Vector3(-14, 0, -150), Vector3(-14, 0, -144.5), STEEL)
	rail(Vector3(6, 0, -150), Vector3(6, 0, -143.5), STEEL)
	wall_x(-150, -30, -14, 0.0, 4.2, c, CONC)
	wall_x(-150, 6, 8.2, 0.0, 4.2, c, CONC)
	wall_z(-14, -165, -150, -1.2, 5.4, CONC, c)
	wall_z(6, -165, -150, -1.2, 5.4, c, CONC, [[-159.4, -157.6, 0, 2.3, STEEL]])
	wall_z(-14, -170, -165, -1.4, 1.4, c, c)
	wall_z(6, -170, -165, -1.4, 1.4, c, c)
	rail(Vector3(-14, 0, -169), Vector3(-14, 0, -165), STEEL)
	rail(Vector3(6, 0, -169), Vector3(6, 0, -165), STEEL)
	for z: float in [-154.5, -160.5]:
		box(Vector3(-4, 1.4, z), Vector3(0.9, 5.2, 0.9), CONC)
		for y in 3:
			deco(Vector3(-4, 0.2 + y * 0.35, z), Vector3(0.93, 0.16, 0.93), Color(0.8, 0.6, 0.12) if y % 2 == 0 else DARK)
	# The curb along the west side is dry, and narrow
	box(Vector3(-12.9, -0.6, -157.2), Vector3(2.2, 1.3, 13.0), CONC)
	rail(Vector3(-11.85, 0.05, -152.4), Vector3(-11.85, 0.05, -163.6), STEEL)
	slope(Vector3(-12.9, -0.62, -148.6), Vector3(-12.9, 0.05, -150.9), 2.2, 0.2, CONC)
	slope(Vector3(-12.9, -0.55, -166.4), Vector3(-12.9, 0.05, -163.6), 2.2, 0.2, CONC)
	waters.append(AABB(Vector3(-14, -1.4, -166.6), Vector3(20, 1.08, 20.2)))
	waters.append(AABB(Vector3(6, -1.4, -163), Vector3(7, 1.08, 10)))
	_water()
	for p: Array in [[2, -8.6, -155.8, 0.4], [4, 2.1, -158.6, 2.2], [0, -7.0, -163.9, -0.3]]:
		var m := car(p[0], Vector3(p[1], -1.35, p[2]), p[3])
		m.rotation.x = 0.05
	prop("trash", 0, Vector3(4.9, -1.2, -152.5), 0.4)
	_bulb(Vector3(-4, 3.95, -157.4), Color(0.6, 0.95, 0.8), 1.7, 9.0, true, 1.4)
	_bulb(Vector3(-12.9, 3.95, -153), SODIUM, 1.3, 7.0)
	_bulb(Vector3(3, 3.95, -162.5), SODIUM, 1.5, 8.0)
	sign_text("CLEARANCE 12 FT 6", Vector3(-4, 4.3, -149.84), 0.0, 0.5, DARK)
	deco(Vector3(-4, 4.3, -149.9), Vector3(5.6, 0.7, 0.04), Color(0.85, 0.66, 0.14))
	scrawl("the water's warm. why's the water warm", Vector3(-13.86, 1.9, -158), PI / 2, 0.3, Color(0.93, 0.92, 0.86))
	# The pump room
	wall_x(-163, 6, 13, -1.2, 5.4, c, c)
	wall_x(-153, 6, 13, -1.2, 5.4, c, c)
	wall_z(13, -163, -153, -1.2, 5.4, c, c)
	slab(6, -163, 13, -153, -1.2, CONC.darkened(0.3), 0.4)
	box(Vector3(11.6, 0.0, -161.4), Vector3(2.4, 2.4, 2.6), Color(0.3, 0.42, 0.4))
	for i in 3:
		_s.rod(Vector3(7.5 + i * 1.6, 3.6, -162.8), Vector3(7.5 + i * 1.6, 3.6, -153.2), 0.13, STEEL.darkened(0.1 * i), 7)
		_s.rod(Vector3(11.0 + i * 0.5, 1.1, -161.2), Vector3(11.0 + i * 0.5, 3.6, -161.2), 0.1, STEEL, 7)
	prop("valve", 2, Vector3(10.3, 0.4, -161.4), PI / 2, 1.0, false)
	box(Vector3(11.5, -0.75, -154.6), Vector3(2.6, 0.9, 2.6), Color(0.42, 0.42, 0.4))
	_bulb(Vector3(9.3, 3.3, -157.5), Color(1.0, 0.35, 0.25), 1.6, 7.0, true)
	scrap(Vector3(12.0, -0.3, -155.0), 25)
	find(Vector3(11.0, -0.28, -154.2), 0.4, ["gun", "medical"], true)
	closet(Vector3(8.0, -1.2, -162.2), PI, Color(0.44, 0.4, 0.3))
	lair(Vector3(12.0, -1.2, -159.2))
	lair(Vector3(-28.3, 0, -148.4))
	prop("boxes", 1, Vector3(-25, 0, -148.6), 0.4)
	prop("pallet", 2, Vector3(-27.5, 0, -144.5), 0.3)
	wall_z(-24, -150, -145.5, 0.0, 3.0, BRICK, BRICK)
	roam(Vector3(-7, -1.2, -159), 3.2, 4)
	roam(Vector3(1, -1.2, -155), 3.0, 4)
	roam(Vector3(-21, 0, -147), 2.5, 2)
	find(Vector3(-12.9, 0.07, -161.0), 0.4, ["ammo", "small"])
	# The road above
	section("over", true)
	slab(-30, -165, 25, -150, 4.65, ROAD[0], 0.55, CONC.darkened(0.1))
	section("over_top")
	for x in range(-28, 24, 5):
		deco(Vector3(x, 4.666, -157.5), Vector3(2.4, 0.012, 0.13), Color(0.72, 0.62, 0.25))
	row("jersey", Vector3(-10.4, 4.65, -150.5), Vector3(24, 4.65, -150.5), 3.0, 0.9, 0.5)
	row("jersey", Vector3(-29.5, 4.65, -150.5), Vector3(-13.6, 4.65, -150.5), 3.0, 0.9, 0.5)
	row("jersey", Vector3(-15, 4.65, -164.5), Vector3(24, 4.65, -164.5), 3.0, 0.9, 0.5)
	row("jersey", Vector3(-29.5, 4.65, -164.5), Vector3(-22.6, 4.65, -164.5), 3.0, 0.9, 0.5)
	row("twall", Vector3(-29.6, 4.65, -165), Vector3(-29.6, 4.65, -150), 2.0, 5.0, 0.6)
	row("twall", Vector3(24.6, 4.65, -165), Vector3(24.6, 4.65, -150), 2.0, 5.0, 0.6)
	car(1, Vector3(-4.6, 4.65, -155.2), 1.5)
	car(3, Vector3(4.5, 4.65, -159.6), 1.7, rng.randf() < 0.5)
	car(0, Vector3(-22.6, 4.65, -154.0), 1.3)
	prop("truck", 0, Vector3(12.5, 4.65, -156.5), PI / 2 + 0.3, 1.0, true, true)
	prop("dumpster", 1, Vector3(-26.8, 4.65, -160), 0.2, 1.0, true, true)
	lair(Vector3(-28.2, 4.65, -162.4))
	lair(Vector3(21.5, 4.65, -153.2))
	lair(Vector3(18.5, 4.65, -162.2))
	roam(Vector3(-15, 4.65, -158), 3.4, 4)
	roam(Vector3(3, 4.65, -154), 2.6, 3)
	find(Vector3(8.0, 4.67, -152.4), 0.4, ["medical", "ammo"])
	find(Vector3(20.5, 4.67, -157.5), 0.4, ["gun"], true)
	scrap(Vector3(22.4, 4.65, -159.4), 20)
	lamp(Vector3(-16, 8.2, -157.5), SODIUM, 2.2, 13.0)
	_s.rod(Vector3(-16, 4.65, -151.2), Vector3(-16, 8.8, -151.2), 0.07, STEEL.darkened(0.3), 6)
	_s.rod(Vector3(-16, 8.8, -151.2), Vector3(-16, 9.0, -153.4), 0.05, STEEL.darkened(0.3), 5)
	shine(Vector3(-16, 8.9, -153.4), Vector3(0.3, 0.1, 0.7), SODIUM, 1.5)
	# Down again over a box
	box(Vector3(-19, 1.3, -167.6), Vector3(6.1, 2.6, 2.5), Color(0.6, 0.3, 0.18))
	for i in 14:
		deco(Vector3(-21.8 + i * 0.43, 1.3, -168.88), Vector3(0.14, 2.3, 0.05), Color(0.52, 0.25, 0.15))
	drops.append(AABB(Vector3(-24, 0, -172), Vector3(10.5, 6.5, 7.6)))
	drop_link(Vector3(-19, 4.65, -164.0), Vector3(-19, 2.6, -167.4))
	climb(Vector3(-19, 0, -170.2), Vector3(-19, 2.6, -167.8))
	climb(Vector3(-19, 2.6, -166.9), Vector3(-19, 4.65, -163.8))


func _water() -> void:
	var m := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Array in [[-14.0, -166.6, 6.0, -146.4], [6.0, -163.0, 13.0, -153.0]]:
		for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(lerpf(r[0], r[2], v.x), -0.34, lerpf(r[1], r[3], v.y)))
	m.mesh = st.commit()
	var sh := ShaderMaterial.new()
	sh.shader = load("res://src/art/flood.gdshader")
	m.material_override = sh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

# --- The checkpoint -------------------------------------------------------------------------------------------------------------------------------------------------

const GENS := [[Vector3(-25.5, 0, -177.5), 0.6], [Vector3(20.5, 0, -181.5), -0.7], [Vector3(-2.0, 0, -191.0), 1.6]]
const CANS := [Vector3(9.2, -1.2, -155.2), Vector3(-26.5, 0, -207.5), Vector3(20.6, 0.02, -201.6), Vector3(8.6, 0, -176.0), Vector3(-9.4, 0, -184.6), Vector3(22.8, 0, -170.8)]

func _checkpoint() -> void:
	section("arena", true)
	ground(-30, -217, 25, -170, 0.0, ROAD, 0.03)
	ground(-30, -170, -14, -165, 0.0, ROAD, 0.02)
	ground(6, -170, 25, -165, 0.0, ROAD, 0.02)
	_lines(-4, -214, -172, 0.0)
	_lines(4, -214, -172, 0.0)
	section("arena_walls")
	var c := CONC.darkened(0.1)
	wall_x(-165, -30, -14, 0.0, 4.2, CONC.darkened(0.15), c)
	wall_x(-165, 6, 25, 0.0, 4.2, CONC.darkened(0.15), c)
	# West: shops with their shutters down, and an alley between them
	wall_z(-30, -189, -165, 0.0, 7.0, BRICK, BRICK)
	wall_z(-30, -217, -193, 0.0, 7.0, Color(0.42, 0.4, 0.44), BRICK)
	for p: Array in [[-173.0, "MABEL'S BAIT & BRIDAL", CORAL], [-182.0, "KNIVES SHARPENED\nKEYS CUT\nTAXES DONE", TEAL], [-200.0, "HOT TUBS  (USED)", Color(0.5, 0.35, 0.6)], [-209.5, "PAWN  GUNS  SNOW CONES", RED]]:
		prop("shutter", 1, Vector3(-29.8, 0, p[0]), PI / 2, 1.0, false)
		deco(Vector3(-29.8, 3.7, p[0]), Vector3(0.2, 1.3, 5.4), (p[2] as Color).darkened(0.35))
		sign_text(p[1], Vector3(-29.66, 3.7, p[0]), PI / 2, 0.44 if not "\n" in p[1] else 0.32, PAPER)
		deco(Vector3(-29.3, 3.0, p[0]), Vector3(1.1, 0.07, 5.0), (p[2] as Color).darkened(0.1))
	ground(-37.5, -194, -30, -188, 0.0, ROAD)
	wall_x(-194, -37.5, -30, 0, 7, BRICK, BRICK)
	wall_x(-188, -37.5, -30, 0, 7, BRICK, BRICK)
	wall_z(-37.5, -194, -188, 0, 7, BRICK, BRICK)
	box(Vector3(-33.6, 1.2, -189.4), Vector3(2.4, 2.4, 2.4), Color(0.25, 0.36, 0.3))
	lair(Vector3(-36.2, 0, -189.4))
	lair(Vector3(-36.0, 0, -192.6))
	opening(Vector3(-30, 0, -193), Vector3(-30, 0, -189))
	_bulb(Vector3(-31.0, 4.6, -191), SODIUM, 1.6, 8.0, true)
	# East: the wall they put up in a day, and a bus where they ran out of wall
	row("twall", Vector3(25, 0, -174.5), Vector3(25, 0, -195.5), 2.0, 5.0, 0.6)
	row("twall", Vector3(25, 0, -200.5), Vector3(25, 0, -217), 2.0, 5.0, 0.6)
	mesh_fence(Vector3(25, 0, -195.5), Vector3(25, 0, -200.5), 2.8)
	over(Vector3(26.3, 0, -198), Vector3(23.7, 0, -198))
	ground(25, -206, 33, -194, 0.0, ROAD)
	wall_x(-194.2, 25, 33, 0, 5, BRICK, BRICK)
	wall_x(-206, 25, 33, 0, 5, BRICK, BRICK)
	wall_z(33, -206, -194, 0, 5, BRICK, BRICK)
	lair(Vector3(29.5, 0, -203.8))
	lair(Vector3(31.0, 0, -204.6))
	ground(25, -174.5, 33, -165, 0.0, ROAD)
	wall_x(-174.4, 25, 33, 0, 5, BRICK, BRICK)
	wall_x(-165, 25, 33, 0, 5, BRICK, BRICK)
	wall_z(33, -174.5, -165, 0, 5, BRICK, BRICK)
	box(Vector3(28.4, 1.2, -171.0), Vector3(2.2, 2.4, 3.2), RED.darkened(0.3))
	lair(Vector3(31.5, 0, -172.6))
	lair(Vector3(31.5, 0, -167.0))
	opening(Vector3(25, 0, -174.5), Vector3(25, 0, -170))
	wall_z(25, -170, -165, 0.0, 5.0, BRICK, BRICK)
	lair(Vector3(-28.5, 0, -166.8))
	# One place to hold: sandbags and a gun, with the shops behind it
	section("nest")
	row("sandbags", Vector3(-21.6, 0, -202.6), Vector3(-16.6, 0, -201.2), 2.0, 0.95, 0.6)
	row("sandbags", Vector3(-14.8, 0, -201.4), Vector3(-11.6, 0, -203.6), 2.0, 0.95, 0.6)
	row("sandbags", Vector3(-11.3, 0, -204.2), Vector3(-11.1, 0, -208.2), 2.0, 0.95, 0.6)
	vault(Vector3(-19.0, 0, -200.6), Vector3(-19.4, 0, -203.1))
	vault(Vector3(-9.9, 0, -206.2), Vector3(-12.4, 0, -206.2))
	mounted_gun(Vector3(-16.0, 0, -204.0), PI + 0.15, 1.15)
	ammo_pile(Vector3(-20.6, 0, -206.6), 0.4)
	prop("cot", 1, Vector3(-23.6, 0, -210.4), 1.4)
	prop("crate", 0, Vector3(-18.0, 0, -208.8), 0.3)
	prop("crate", 1, Vector3(-16.8, 0, -209.1), 0.9)
	prop("flood", 0, Vector3(-13.0, 0, -211.6), PI + 0.2, 1.0, false)
	find(Vector3(-17.9, 1.02, -208.7), 0.3, ["medical"], true)
	find(Vector3(-22.6, 0.02, -204.8), 0.3, ["gadget"], true)
	scrawl("held this 9 days\nnobody came to hold it after", Vector3(-29.84, 1.9, -205.2), PI / 2, 0.28)
	# The other: the roof of the guard house, two stairs, and a bad drop
	section("guard")
	var g := Color(0.46, 0.5, 0.42)
	house(13, -204, 23, -194, 0.0, 3.0, g, Color(0.56, 0.56, 0.48), {"w": [[-200.0, -198.2, 0, 2.2, DARK], [-203.2, -201.0, 0.75, 2.6, DARK]], "s": [[19.6, 21.2, 0, 2.2, DARK], [14.6, 17.2, 0.75, 2.6, DARK]]})
	slab(12.7, -204.3, 23.3, -193.7, 3.25, g.darkened(0.25), 0.25, Color(0.5, 0.5, 0.44))
	tiles(13.1, -203.9, 22.9, -194.1, 0.0, Color(0.36, 0.36, 0.34), Color(0.33, 0.33, 0.31), 1.1)
	stairs(Vector3(11.6, 0, -187.6), Vector3(11.6, 3.25, -193.6), 1.9, STEEL.darkened(0.15), true)
	slab(10.6, -204.3, 12.8, -193.6, 3.25, STEEL.darkened(0.2), 0.12)
	for z: float in [-194.0, -199.0, -204.0]:
		_s.rod(Vector3(10.8, 0, z), Vector3(10.8, 3.2, z), 0.06, STEEL.darkened(0.3), 5)
	rail(Vector3(10.65, 3.25, -204.2), Vector3(10.65, 3.25, -193.8), STEEL)
	row("sandbags", Vector3(13.4, 3.25, -194.3), Vector3(21.8, 3.25, -194.3), 2.0, 0.95, 0.6)
	row("sandbags", Vector3(22.8, 3.25, -196.5), Vector3(22.8, 3.25, -203.6), 2.0, 0.95, 0.6)
	climb(Vector3(17.6, 0, -192.4), Vector3(17.6, 3.25, -195.4))
	climb(Vector3(24.1, 0, -195.3), Vector3(21.9, 3.25, -195.5))
	climb(Vector3(17.0, 0, -205.6), Vector3(17.0, 3.25, -203.0))
	drop_link(Vector3(15.0, 3.25, -203.6), Vector3(15.0, 0, -205.8))
	_door(60, Vector3(13, 0, -200.0), Vector3(13, 0, -198.2), STEEL, 1)
	opening(Vector3(13, 0, -200.0), Vector3(13, 0, -198.2))
	opening(Vector3(19.6, 0, -194), Vector3(21.2, 0, -194))
	vault(Vector3(12.0, 0, -202.1), Vector3(14.0, 0, -202.1))
	vault(Vector3(15.9, 0, -193), Vector3(15.9, 0, -195))
	for p: Array in [["desk", 1, 18.0, -199.4, 0.3], ["file_box", 2, 22.4, -203.3, PI / 2], ["file_box", 0, 22.4, -202.6, PI / 2], ["locker", 0, 14.4, -203.5, PI], ["locker", 0, 15.5, -203.5, PI], ["tv", 1, 18.5, -199.5, 0.3], ["boxes", 2, 22.1, -195.2, 0.5], ["chair", 0, 17.8, -200.7, 0.1]]:
		prop(p[0], p[1], Vector3(p[2], 1.1 if p[0] == "tv" else 0.0, p[3]), p[4], 1.0, p[0] != "tv")
	_bulb(Vector3(18, 2.9, -199), COLD, 1.8, 7.5, true, 1.2)
	ammo_pile(Vector3(20.4, 3.25, -202.6), 1.0)
	prop("parasol", 0, Vector3(15.0, 3.25, -201.6), 0.0)
	prop("lounger", 1, Vector3(16.2, 3.25, -200.8), 0.4)
	find(Vector3(21.9, 3.27, -199.4), 0.3, ["medical"], true)
	find(Vector3(14.0, 3.27, -197.2), 0.3, ["gadget", "gun"], true)
	find(Vector3(17.5, 1.14, -199.1), 0.3, ["medical", "small"])
	note(Vector3(18.6, 1.13, -199.0), 0.3, "Order 14", "Nobody goes north of this line until they've been looked at.\n\nAmended: nobody goes north of this line.\n\nAmended: nobody at the line goes north of this line.\n\nAmended, in pencil: the gate needs two cans of gas, and it screams like hell. If you run it, run it LAST.")
	# The way through the middle
	section("lanes")
	var cloth := Color(0.74, 0.72, 0.6)
	for t: Array in [[-7.5, -186.5], [5.5, -183.0]]:
		for x: float in [-2.6, 2.6]:
			for z: float in [-3.2, 3.2]:
				_s.rod(Vector3(t[0] + x, 0, t[1] + z), Vector3(t[0] + x, 2.5, t[1] + z), 0.05, STEEL, 5)
			deco(Vector3(t[0] + x, 1.3, t[1] - 1.2), Vector3(0.04, 2.3, 3.8), cloth.darkened(0.1))
			block(Vector3(t[0] + x, 1.3, t[1] - 1.2), Vector3(0.1, 2.6, 3.8), 0.0, Build.THINGS)
		_s.quad(Vector3(t[0] - 2.8, 2.5, t[1] - 3.4), Vector3(t[0], 3.3, t[1] - 3.4), Vector3(t[0], 3.3, t[1] + 3.4), Vector3(t[0] - 2.8, 2.5, t[1] + 3.4), cloth)
		_s.quad(Vector3(t[0], 3.3, t[1] - 3.4), Vector3(t[0] + 2.8, 2.5, t[1] - 3.4), Vector3(t[0] + 2.8, 2.5, t[1] + 3.4), Vector3(t[0], 3.3, t[1] + 3.4), cloth)
		_s.quad(Vector3(t[0] - 2.8, 2.48, t[1] + 3.4), Vector3(t[0], 3.28, t[1] + 3.4), Vector3(t[0], 3.28, t[1] - 3.4), Vector3(t[0] - 2.8, 2.48, t[1] - 3.4), cloth.darkened(0.3))
		_s.quad(Vector3(t[0], 3.28, t[1] + 3.4), Vector3(t[0] + 2.8, 2.48, t[1] + 3.4), Vector3(t[0] + 2.8, 2.48, t[1] - 3.4), Vector3(t[0], 3.28, t[1] - 3.4), cloth.darkened(0.3))
		lamp(Vector3(t[0], 2.3, t[1]), COLD, 1.3, 6.5, true)
		shine(Vector3(t[0], 2.9, t[1]), Vector3(0.9, 0.06, 0.12), COLD, 1.2)
	sign_text("LINE UP HERE", Vector3(5.5, 2.75, -179.5), 0.0, 0.3, RED)
	sign_text("RESULTS", Vector3(-7.5, 2.75, -183.0), 0.0, 0.3, RED)
	for p: Array in [["gurney", 1, -8.9, -188.0, 0.1], ["gurney", 0, -6.3, -187.6, -0.2], ["drip", 0, -7.6, -188.9, 0.0], ["bin", 0, -5.6, -184.6, 0.0], ["cot", 2, 4.0, -184.8, 0.0], ["cot", 1, 6.9, -184.4, 0.1], ["bin", 0, 7.4, -181.0, 0.0], ["desk", 1, 5.5, -181.2, 0.05]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4], 1.0, p[0] != "drip")
	for r: Array in [[Vector3(-3.4, 0, -174.6), Vector3(-3.4, 0, -180.6)], [Vector3(2.2, 0, -174.6), Vector3(2.2, 0, -180.6)], [Vector3(1.6, 0, -198.0), Vector3(7.4, 0, -198.0)], [Vector3(-8.4, 0, -196.4), Vector3(-2.6, 0, -196.4)]]:
		row("jersey", r[0], r[1], 3.0, 0.9, 0.5)
	vault(Vector3(-4.6, 0, -177.6), Vector3(-2.2, 0, -177.6))
	vault(Vector3(1.0, 0, -177.6), Vector3(3.4, 0, -177.6))
	vault(Vector3(4.5, 0, -196.8), Vector3(4.5, 0, -199.2))
	vault(Vector3(-5.5, 0, -195.2), Vector3(-5.5, 0, -197.6))
	for i in 9:                                                        # they were told one bag each
		prop("suitcase", i % 4, Vector3(-2.7 + (i % 3) * 0.3 + _s.rand(-0.1, 0.1), 0, -181.8 - i * 0.62), _s.rand(0, 3), 1.0, false)
	for p: Array in [["sawhorse", 1, -1.2, -173.4, 0.1], ["sawhorse", 1, 4.6, -173.0, -0.15], ["sawhorse", 0, 8.6, -199.8, 1.2], ["cone", 0, 0.6, -196.0, 0.0], ["cone", 0, 1.4, -193.2, 0.4], ["tires", 1, -25.0, -196.6, 0.0], ["crate", 2, 17.0, -189.4, 0.3], ["crate", 0, 21.8, -189.0, 0.6], ["reel", 0, -27.6, -184.4, 0.0], ["pallet", 1, -20.8, -174.4, 0.3], ["pallet", 2, 22.8, -177.8, 0.3], ["trash", 0, -12.6, -193.6, 0.3], ["trash", 0, 9.4, -207.4, 0.9]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	prop("truck", 1, Vector3(-17.6, 0, -183.6), 0.5, 1.0, true, true)
	car(2, Vector3(14.6, 0, -176.6), 1.2, rng.randf() < 0.6)
	car(4, Vector3(-21.0, 0, -192.0), 2.4)
	prop("flood", 0, Vector3(9.2, 0, -210.6), PI - 0.3, 1.0, false)
	prop("flood", 0, Vector3(-11.6, 0, -174.4), 0.5, 1.0, false)
	prop("flood", 0, Vector3(17.6, 0, -185.0), 0.1, 1.0, false)
	for f: Vector3 in [Vector3(8.4, 5.4, -208.0), Vector3(-12.4, 5.4, -209.0), Vector3(-11.8, 5.4, -177.0), Vector3(17.5, 5.4, -187.5)]:
		var l := lamp(f, COLD, 0.0, 17.0)
		_floods.append(l)
	bang(&"barrel", Vector3(-10.0, 0, -193.0))
	bang(&"barrel", Vector3(9.8, 0, -184.2))
	bang(&"gas", Vector3(-22.6, 0, -186.0))
	bang(&"gas", Vector3(8.2, 0, -203.4))
	bang(&"barrel", Vector3(-24.8, 0, -170.6))
	lamp(Vector3(0, 4.5, -193), SODIUM, 1.7, 13.0)
	lamp(Vector3(-22, 4.5, -178), SODIUM, 1.5, 12.0)
	lamp(Vector3(17, 4.5, -172), SODIUM, 1.5, 12.0)
	_stain(Vector3(0.2, 0, -187.5), 2.0)
	_stain(Vector3(-15, 0, -199), 1.5)
	closet(Vector3(23.2, 0, -208.6), PI / 2, Color(0.42, 0.45, 0.42))
	closet(Vector3(-26.6, 0, -170.2), -PI / 2, Color(0.18, 0.36, 0.56))
	find(Vector3(-9.0, 0.02, -170.8) + Vector3(-7, 0, 0), 0.3, ["ammo", "gun"])
	find(Vector3(4.1, 0.55, -184.4), 0.3, ["medical"])
	find(Vector3(-19.2, 0.02, -196.6), 0.3, ["gun", "small"])
	find(Vector3(21.5, 0.02, -186.0), 0.3, ["ammo", "gadget"])
	scrap(Vector3(-28.9, 0, -176.0), 10)
	scrap(Vector3(-36.6, 0, -191.0), 25)                                   # down the alley they come out of
	scrap(Vector3(22.3, 0, -198.0), 10)
	roam(Vector3(0, 0, -184), 4.0, 5)
	roam(Vector3(-18, 0, -177), 4.0, 4)
	roam(Vector3(14, 0, -182), 4.0, 4)
	roam(Vector3(-4, 0, -203), 4.5, 5)
	roam(Vector3(18, 0, -198), 2.4, 2)
	boss(Vector3(1.0, 0, -205.5), PI)
	# What the gate runs on
	var at: Vector3 = GENS[gen_at][0]
	prop("generator", 0, at, GENS[gen_at][1], 1.15, true, true)
	_gen = Thing.make(self, at + Basis(Vector3.UP, GENS[gen_at][1]) * Vector3(0, 0, -1.2), "Pour the gas in", "pour", [], 2.2, 2.6)
	_gen.mark = 1.1
	_gen.enabled = false
	lamp(at + Vector3(0, 2.6, 0), Color(1.0, 0.75, 0.3), 1.6, 6.5)
	sign_text("GATE POWER", at + Vector3(0, 1.72, 0), 0.0, 0.3, Color(1.0, 0.8, 0.35), true).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	for i in 2:
		var t := Thing.make(self, CANS[fuel_at[i]], "Take the gas can", "fuel", [i], 0.3, 2.3)
		t.sub = "For the gate."
		t.mark = 0.5
		t.rotation.y = i * 2.0 + 0.4
		t.model(Props.get_mesh("fuel_can"))
		_fuel.append(t)
		lamp(CANS[fuel_at[i]] + Vector3(0, 1.3, 0), Color(1.0, 0.4, 0.25), 1.1, 3.6)


func _gate_line() -> void:
	section("gate")
	row("twall", Vector3(-30, 0, -215.4), Vector3(-5, 0, -215.4), 2.0, 5.0, 0.7)
	row("twall", Vector3(5, 0, -215.4), Vector3(25, 0, -215.4), 2.0, 5.0, 0.7)
	for x: float in [-4.6, 4.6]:
		box(Vector3(x, 3.4, -215.4), Vector3(1.0, 6.8, 1.6), CONC.darkened(0.15))
		for i in 6:
			deco(Vector3(x, 0.5 + i * 0.5, -214.58), Vector3(1.0, 0.25, 0.03), Color(0.85, 0.62, 0.1) if i % 2 == 0 else DARK)
	box(Vector3(0, 6.2, -215.4), Vector3(10.2, 1.2, 1.4), CONC.darkened(0.2))
	sign_text("QUARANTINE LINE", Vector3(0, 6.35, -214.66), 0.0, 0.66, PAPER, false, 90.0)
	sign_text("NO ENTRY  NO EXIT  NO EXCEPTIONS", Vector3(0, 5.84, -214.66), 0.0, 0.3, Color(0.85, 0.62, 0.1), false, 60.0)
	scrawl("one exception", Vector3(2.9, 6.0, -214.64), -0.06, 0.3, Color(0.95, 0.94, 0.88))
	for i in 3:
		deco(Vector3(-2.4 + i * 2.4, 7.2, -215.0), Vector3(0.9, 0.9, 0.4), DARK)
		var m := MeshInstance3D.new()
		m.position = Vector3(-2.4 + i * 2.4, 7.2, -214.76)
		add_child(m)
		_locks.append(m)
	_gate = Node3D.new()
	_gate.position = Vector3(0, 0, -215.5)
	add_child(_gate)
	var g := Shape.new(77)
	for i in 8:
		g.box(Vector3(-3.6 + i * 1.03, 2.75, 0), Vector3(1.0, 5.4, 0.14), STEEL.darkened(0.1 + 0.06 * (i % 3)))
	for y: float in [0.5, 2.0, 3.5, 5.0]:
		g.box(Vector3(0, y, 0.12), Vector3(8.2, 0.2, 0.14), STEEL.darkened(0.35))
	for i in 9:
		g.box(Vector3(-3.7 + i * 0.93, 1.25, 0.1), Vector3(0.5, 0.35, 0.04), Color(0.85, 0.62, 0.1) if i % 2 else DARK, Vector2.ONE, Vector3(0, 0, 0.5))
	var gm := MeshInstance3D.new()
	gm.mesh = g.commit()
	_gate.add_child(gm)
	# Not in the way of the bake: the dead know a way through once it is open
	_gate_body = Build.solid(world.pieces, Vector3(8.4, 5.6, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 2.8, -215.5)))
	_chain = Thing.make(self, Vector3(3.5, 0, -213.9), "Knock lock 2 loose", "chain", [], 1.6, 2.4)
	_chain.mark = 1.4
	_chain.enabled = false
	box(Vector3(3.6, 0.7, -214.4), Vector3(0.7, 1.4, 0.5), Color(0.75, 0.55, 0.12))
	_s.rod(Vector3(3.6, 1.4, -214.3), Vector3(3.9, 1.95, -214.0), 0.035, RED, 6)
	_show_locks()


func _show_locks() -> void:
	for i in 3:
		var ok: bool = s.p * 3.0 >= i + 1 - 0.001
		var stuck: bool = s.stage == 3 and i == 1
		var c := Color(0.25, 1.0, 0.4) if ok else Color(1.0, 0.75, 0.15) if stuck else Color(1.0, 0.14, 0.08)
		var k := Shape.new(1)
		k.glow = 1.5 if s.stage >= 2 else 0.25
		k.box(Vector3.ZERO, Vector3(0.62, 0.62, 0.08), c)
		_locks[i].mesh = k.commit()

# --- Dot's ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

func _diner() -> void:
	section("street", true)
	ground(-20, -224, 18, -217, 0.0, ROAD, 0.02)
	_lines(0, -223.5, -217.5, 0.0)
	section("diner")
	row("twall", Vector3(-20, 0, -217), Vector3(-20, 0, -224), 2.0, 5.0, 0.6)
	row("twall", Vector3(18, 0, -224), Vector3(18, 0, -217), 2.0, 5.0, 0.6)
	wall_x(-223.9, -20, -14, 0.0, 5.0, BRICK, BRICK)
	wall_x(-223.9, 10, 18, 0.0, 5.0, BRICK, BRICK)
	var inn := Color(0.66, 0.74, 0.7)
	# The floor, with a hole for the cellar stairs
	for r: Array in [[-10.8, -246, 10, -224], [-14, -235.8, -10.8, -224], [-14, -246, -10.8, -243.6], [-14, -243.6, -13, -235.8]]:
		slab(r[0], r[1], r[2], r[3], 0.02, CONC.darkened(0.2), 0.4, Color(0.4, 0.38, 0.35))
	house(-14, -245, 10, -224, 0.0, 3.7, CHROME, inn, {"s": [[-3.2, -1.2, 0, 2.4, CHROME], [-12.6, -9.4, 0.75, 2.7, CHROME], [-8.4, -5.2, 0.75, 2.7, CHROME], [1.0, 4.2, 0.75, 2.7, CHROME], [5.2, 8.4, 0.75, 2.7, CHROME]]})
	for x: float in [-11, -6.8, 2.6, 6.8]:
		if x != 2.6:
			pane(Vector3(x, 1.72, -224), Vector2(3.2, 1.95), 0.0)
	vault(Vector3(2.6, 0, -223), Vector3(2.6, 0, -225))
	slab(-14.5, -245.3, 10.5, -223.3, 3.95, CHROME.darkened(0.25), 0.28, Color(0.72, 0.7, 0.62))
	for y: float in [0.5, 3.1]:
		deco(Vector3(-8.7, y, -223.86), Vector3(10.6, 0.14, 0.05), RED)
		deco(Vector3(4.5, y, -223.86), Vector3(11.0, 0.14, 0.05), RED)
	tiles(-13.9, -232.3, 9.9, -224.1, 0.02, Color(0.84, 0.82, 0.76), Color(0.2, 0.2, 0.22), 0.8)
	tiles(-10.7, -244.9, 9.9, -232.3, 0.02, Color(0.5, 0.42, 0.36), Color(0.46, 0.39, 0.33), 0.8)
	_door(70, Vector3(-3.2, 0, -224), Vector3(-1.2, 0, -224), CHROME, 1, true)
	deco(Vector3(-2, 5.3, -223.6), Vector3(9.4, 2.3, 0.3), RED.darkened(0.45))
	_neon("DOT'S", Vector3(-2, 5.65, -223.4), 0.0, 1.3, PINK, 2.6, 13.0)
	sign_text("ALL-NITE DINER", Vector3(-2, 4.6, -223.4), 0.0, 0.55, AQUA, true, 80.0)
	for i in 5:
		prop("booth", i, Vector3([-12.4, -9.6, -6.6, 5.2, 8.2][i], 0.02, -224.85), -PI / 2)
	# The counter, and everybody's stool
	box(Vector3(-3.2, 0.54, -230.2), Vector3(12.0, 1.06, 0.7), Color(0.3, 0.5, 0.48))
	box(Vector3(-3.2, 1.1, -230.1), Vector3(12.2, 0.07, 0.95), Color(0.86, 0.84, 0.78), 0)
	deco(Vector3(-3.2, 1.1, -229.6), Vector3(12.2, 0.08, 0.03), CHROME)
	for i in 8:
		prop("dstool", 0, Vector3(-8.4 + i * 1.45, 0.02, -228.9), 0.0)
	vault(Vector3(-3.2, 0, -228.2), Vector3(-3.2, 0, -231.6))
	wall_x(-232.4, -14, 10, 0.02, 3.68, inn, inn, [[-12.6, -10.8, 0, 2.3, CHROME], [-7.6, -2.0, 1.2, 2.3, CHROME], [5.8, 7.6, 0, 2.3, CHROME]])
	prop("menu", 0, Vector3(-5.0, 2.95, -232.2), PI, 1.0, false)
	prop("jukebox", 0, Vector3(9.3, 0.02, -229.0), PI / 2)
	prop("fridge", 1, Vector3(4.4, 0.02, -231.8), PI)
	prop("stove", 0, Vector3(1.6, 0.02, -231.8), PI)
	for p: Array in [["platter", 2, -6.5, 1.14, -230.0], ["platter", 1, 0.3, 1.14, -230.1], ["bottle", 0, -2.2, 1.14, -230.2], ["bottle", 0, -8.2, 1.14, -230.0]]:
		prop(p[0], p[1], Vector3(p[2], p[3], p[4]), 0.4, 0.8, false)
	for l: Array in [[-10, -227.5], [-2, -227.5], [6, -227.5]]:
		_bulb(Vector3(l[0], 3.6, l[1]), WARM, 1.8, 8.0, l[0] == 6, 1.2)
	_clock(Vector3(3.4, 2.9, -232.24), 0.0)
	for i in 4:
		_hang(Vector3(-13.84, 1.9, -225.2 - i * 1.8), PI / 2, 0.5, 0.4, Color(0.62, 0.56, 0.44).darkened(0.1 * (i % 2)), Color(0.35, 0.3, 0.26))
	sign_text("OUR REGULARS", Vector3(-13.84, 2.45, -227.9), PI / 2, 0.2, RED)
	_hang(Vector3(9.84, 1.95, -226.0), -PI / 2, 1.2, 0.8, PINK.darkened(0.3), AQUA.darkened(0.4), CHROME)
	for x: float in [-13.84, 9.84]:
		deco(Vector3(x, 1.15, -228.1), Vector3(0.04, 0.12, 8.0), RED)
	# The kitchen
	prop("grill", 0, Vector3(-4.6, 0.02, -244.3), PI, 1.0)
	prop("grill", 0, Vector3(-2.7, 0.02, -244.3), PI, 1.0)
	for p: Array in [["fridge", 1, 9.4, -236.0, PI / 2], ["sink", 1, 1.0, -244.4, PI], ["sink", 1, 2.0, -244.4, PI], ["boxes", 2, 9.1, -240.0, 0.3], ["flour_sack", 0, 2.9, -233.1, 0.4], ["flour_sack", 0, 3.5, -233.0, 1.4], ["bin", 1, -0.6, -233.2, 0.0], ["bin", 0, 3.4, -244.3, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4])
	box(Vector3(-2.5, 0.47, -238.6), Vector3(5.0, 0.94, 1.3), CHROME.darkened(0.1))
	deco(Vector3(-2.5, 0.96, -238.6), Vector3(5.1, 0.05, 1.4), CHROME)
	_bulb(Vector3(-3, 3.6, -236), COLD, 1.7, 8.0, false, 1.3)
	_bulb(Vector3(5, 3.6, -240), COLD, 1.4, 7.5, true, 1.3)
	_bulb(Vector3(-12, 3.6, -234.2), Color(0.5, 1.0, 0.6), 1.6, 6.5)
	# The walk-in, and what Dot kept in it
	var cold := Color(0.6, 0.66, 0.7)
	wall_x(-239.0, 4.2, 9.9, 0.02, 3.66, cold, cold)
	wall_z(4.2, -244.9, -239.0, 0.02, 3.66, cold, cold, [[-242.4, -240.8, 0, 2.2, STEEL]])
	_bulb(Vector3(7.2, 3.6, -242), Color(0.55, 0.8, 1.0), 1.8, 6.0, true)
	for i in 5:
		_s.rod(Vector3(5.4 + i * 0.9, 3.6, -243.8), Vector3(5.4 + i * 0.9, 2.7, -243.8), 0.015, STEEL, 4)
		_s.box(Vector3(5.4 + i * 0.9, 2.05, -243.8), Vector3(0.34, 1.3, 0.3), Color(0.55, 0.2, 0.18).darkened(0.08 * (i % 3)), Vector2(0.7, 0.7), Vector3(0, i * 0.7, 0.04))
	scrawl("NOT HAM", Vector3(7.2, 1.0, -244.72), 0.0, 0.34)
	sign_text("WALK-IN", Vector3(4.04, 2.5, -241.6), -PI / 2, 0.24, RED)
	# Hood, pots, pass
	_s.box(Vector3(-3.6, 2.6, -244.2), Vector3(4.6, 0.7, 1.2), CHROME.darkened(0.15), Vector2(0.8, 0.8))
	box(Vector3(-4.8, 0.47, -233.3), Vector3(5.6, 0.94, 0.8), CHROME.darkened(0.1))
	_s.rod(Vector3(-5.0, 2.5, -238.6), Vector3(0.0, 2.5, -238.6), 0.03, STEEL.darkened(0.2), 5)
	for i in 7:
		_s.rod(Vector3(-4.8 + i * 0.76, 2.5, -238.6), Vector3(-4.8 + i * 0.76, 2.25, -238.6), 0.012, STEEL, 4)
		_s.at = Transform3D(Basis(Vector3.UP, i), Vector3(-4.8 + i * 0.76, 2.08, -238.6))
		_s.disc(Vector3.ZERO, 0.13 + 0.03 * (i % 3), 0.16, [DARK, CHROME, Color(0.6, 0.35, 0.2)][i % 3], 8)
	_s.at = Transform3D.IDENTITY
	box(Vector3(-2.5, 0.47, -241.4), Vector3(3.4, 0.94, 0.9), WOOD)
	for p: Array in [["platter", 0, -3.4, -241.4], ["platter", 2, -1.8, -238.5], ["platter", 1, -6.2, -233.3]]:
		prop(p[0], p[1], Vector3(p[2], 0.95, p[3]), 0.5, 0.8, false)
	prop("cart", 1, Vector3(1.9, 0.02, -235.4), 0.6)
	prop("boxes", 1, Vector3(8.9, 0.02, -233.2), 0.2)
	prop("shelf_soap", 1, Vector3(9.5, 0.02, -235.0), PI / 2)
	prop("trash", 0, Vector3(3.3, 0.02, -238.0), 0.8)
	_stain(Vector3(1.5, 0.03, -240.0), 1.4)
	sign_text("CELLAR  ←", Vector3(-9.2, 2.5, -232.55), PI, 0.26, PAPER)
	sign_text("CELLAR", Vector3(-11.7, 2.56, -232.25), 0.0, 0.26, Color(0.5, 1.0, 0.6), true)
	scrawl("gravy was fine. leave her alone.", Vector3(9.84, 1.9, -241), -PI / 2, 0.22, DARK)
	find(Vector3(-2.0, 1.0, -238.6), 0.3, ["medical", "ammo"])
	find(Vector3(8.6, 0.05, -241.6), 0.3, ["gadget", "gun"])
	scrap(Vector3(9.2, 0.02, -234.0), 15)
	lair(Vector3(8.6, 0, -242.6))
	lair(Vector3(-13.0, 0, -229.0))
	roam(Vector3(2, 0, -235.5), 2.5, 2)
	roam(Vector3(4, 0, -227.5), 2.2, 2, &"sit")
	floors.append([AABB(Vector3(-14, -0.5, -245), Vector3(24, 4, 21)), "concrete"])


func _cellar() -> void:
	section("cellar")
	var st := Color(0.42, 0.4, 0.38)
	stairs(Vector3(-11.9, -3.2, -242.0), Vector3(-11.9, 0.02, -235.8), 2.0, st.lightened(0.05))
	slab(-13.2, -246, 1, -233.5, -3.2, st, 0.3)
	wall_z(-13.05, -246, -235.8, -3.2, 3.2, st, st)
	wall_z(-10.75, -245, -233.5, -3.2, 2.82, st.lightened(0.06), st, [[-244.4, -242.7, 0, 2.3, STEEL]])
	wall_x(-244.9, -13.2, 1, -3.2, 2.82, st, st)
	wall_x(-235.7, -13.2, -10.75, -3.2, 2.8, st, st)
	wall_x(-233.6, -10.75, 1, -3.2, 2.82, st, st)
	wall_z(0.9, -245, -233.5, -3.2, 2.82, st, st)
	rail(Vector3(-10.75, 0.02, -243.4), Vector3(-10.75, 0.02, -236.0), STEEL)
	rail(Vector3(-13.0, 0.02, -243.6), Vector3(-10.8, 0.02, -243.6), STEEL)
	_door(90, Vector3(-10.75, -3.2, -244.4), Vector3(-10.75, -3.2, -242.7), Color(0.34, 0.4, 0.42), 1)
	_bulb(Vector3(-11.9, -0.75, -243.5), Color(0.5, 1.0, 0.6), 1.6, 5.5)
	_bulb(Vector3(-7.5, -0.5, -241), WARM, 1.9, 7.5)
	_bulb(Vector3(-2.5, -0.5, -236.5), WARM, 1.7, 7.0)
	ammo_pile(Vector3(-3.0, -3.2, -243.4), 0.5)
	for p: Array in [["shelf", 0, -1.0, -234.1, 0.0], ["shelf", 1, -3.2, -234.1, 0.0], ["cot", 1, 0.0, -241.6, 0.0], ["cot", 0, -1.4, -241.6, 0.05], ["table", 1, -9.7, -237.0, -PI / 2], ["locker", 0, -6.4, -234.2, 0.0], ["flour_sack", 0, -5.0, -234.4, 0.3], ["lantern", 1, -9.9, -234.5, 0.0], ["boxes", 1, 0.0, -238.0, 0.3], ["bedroll", 0, -5.4, -243.9, 1.57]]:
		prop(p[0], p[1], Vector3(p[2], -3.2, p[3]), p[4], 0.45 if p[0] == "lantern" else 1.0, p[0] != "lantern")
	for i in 4:
		find(Vector3(-9.5, -2.15, -238.0 + i * 0.6), 0.3 + i, [["medical"], ["medical"], ["gadget"], ["medical"]][i], true)
	scrawl("IIII IIII IIII IIII IIII\n\nsix of us ate beans down here\nfor twenty four days.\nfive of us are still friends.", Vector3(-5.5, -1.75, -244.74), 0.0, 0.2, Color(0.95, 0.94, 0.88))
	scrawl("main street's worse", Vector3(-8.8, -1.6, -233.76), PI, 0.22)
	note(Vector3(-9.6, -2.13, -236.0), 1.0, "To whoever takes my cellar", "Help yourself to the peaches. Not the ones on the left.\n\nThe vet's still up at the clinic on Main. I heard the radio last night. Calls itself Doc Hollis, sounds tired, says it has seen this before. In cows.\n\nI don't know about cows. But that's more than anybody else has seen.\n\nLock the door behind you.\n\nDot")

# --- Small things somebody will find ------------------------------------------------------------------------------------------------------------------------------------------------

const POSSUMS := [Vector3(-8.94, 11.3, -2.0), Vector3(-9.6, -1.6, -84.4), Vector3(23.4, 3.62, -74.0), Vector3(-21.4, 2.14, -133.4), Vector3(-22.4, 4.95, -140.0), Vector3(12.5, 1.24, -162.4), Vector3(-26.8, 5.9, -160.0), Vector3(-29.1, 3.06, -182.0), Vector3(9.3, 1.62, -229.0)]

func _eggs() -> void:
	var left := range(POSSUMS.size())
	for i in 5:
		var at: Vector3 = POSSUMS[left.pop_at(rng.randi() % left.size())]
		var n := Node3D.new()
		n.position = at
		n.rotation.y = rng.randf() * TAU
		add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = Props.get_mesh("possum")
		n.add_child(m)
		var b := Build.solid(n, Vector3(0.3, 0.36, 0.34), Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0)), Build.THINGS)
		b.set_meta("shot", "possum%d" % i)
		_possums.append(n)


func _pop(i: int) -> void:
	_possums[i].visible = false
	for b in _possums[i].find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = 0


func on_shot(id: Variant, pid: int) -> void:
	var i := int(String(id).trim_prefix("possum"))
	if String(id).begins_with("possum") and i < 5 and i not in s.possums:
		Net.tell("possum", [i, pid])

# --- How it goes ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

func begin() -> void:
	world.st.level = s


func bottom_at(at: Vector3) -> float:
	return 2.0 if at.z > -58.0 else bottom


func left_room() -> void:
	if Net.guest:
		return
	_say.call_deferred("detour_bridge", 7.0)


func _say(key: String, after := 0.0) -> void:
	if _passed.has(key):
		return
	_passed[key] = true
	await get_tree().create_timer(after).timeout
	for i in 20:                                                        # not in the middle of a fight
		if not is_inside_tree() or world.over:
			return
		if world.director.engaged() < 3 and world.director.phase != Director.PEAK:
			break
		await get_tree().create_timer(1.5).timeout
	world.banter(key, 0)


func tick(delta: float) -> void:
	if s.stage == 2 or s.stage == 4:
		var was := int(s.p * 3.0)
		s.p = minf(s.p + delta / GATE, 1.0 if s.stage == 4 else 0.5)
		if int(s.p * 3.0) != was:
			_show_locks()
			Sound.at("gate_open", Vector3(0, 5, -214), 2.0, 16.0)
			if s.p < 1.0:
				world.hud.note("Lock %d of 3 is open" % int(s.p * 3.0 + 0.001))
		_horn -= delta
		if _horn <= 0.0:
			_horn = 2.6
			Sound.at("klaxon", Vector3(0, 6.5, -213), -9.0, 20.0, 1.0, 0.0)
	if Net.guest or world.over:
		return
	var d := world.director
	for k: Array in [["detour_motel", 92.0], ["detour_laundry", 133.0], ["detour_water", 152.0], ["detour_gate", 178.0]]:
		if d.lead > k[1] and not _passed.has(k[0]):
			_say(k[0], 1.0)
	match int(s.stage):
		0:
			if d.lead > 176.0:
				Net.tell("stage", [1, 0])
		2:
			if s.p >= 0.5:
				Net.tell("stage", [3, 0])
		4:
			if s.p >= 1.0:
				Net.tell("stage", [5, 0])
		5:
			_all_in()


func _all_in() -> void:
	if Engine.get_physics_frames() % 10 != 0:
		return
	var n := 0
	for p: Survivor in world.people.values():
		if not p.in_play():
			continue
		if not CELLAR.has_point(p.at + Vector3(0, 0.3, 0)):
			return
		n += 1
	if n > 0 and world.st.doors.get(90, 1) == 0:
		s.stage = 6
		world.finish(true)


func on_ask(p: Survivor, what: String, a: Array) -> void:
	if not p.able():
		return
	match what:
		"fuel":
			if a[1] is int and a[1] >= 0 and a[1] < 2 and s.fuel[a[1]] == 0:
				Net.tell("fuel", [a[1], p.pid])
		"pour":
			if s.stage == 1 and s.poured < s.fuel.count(1):
				Net.tell("poured", [s.poured + 1, p.pid])
			elif s.stage == 1 and s.poured == 2:
				Net.tell("stage", [2, p.pid])
		"chain":
			if s.stage == 3:
				Net.tell("stage", [4, p.pid])


func on_tell(what: String, a: Array) -> void:
	match what:
		"fuel":
			s.fuel[a[0]] = 1
			_update()
			Sound.at("item_pickup", _fuel[a[0]].position, -2.0, 6.0)
			world.hud.note("%s has gas for the gate (%d of 2)" % [world.name_of(a[1]), s.fuel.count(1)])
		"poured":
			s.poured = a[0]
			_update()
			Sound.at("fuel", _gen.position, 0.0, 7.0)
			if s.poured == 2:
				world.hud.note("The tank is full. Start it when everybody is ready.")
		"possum":
			if a[0] in s.possums:
				return
			s.possums.append(a[0])
			Fx.burst(self, _possums[a[0]].position + Vector3(0, 0.2, 0), Color(0.7, 0.68, 0.66), 14, 3.0, 0.06, 0.6)
			Sound.at("lamp_out", _possums[a[0]].position, -4.0, 7.0, 1.5)
			_pop(a[0])
			if s.possums.size() == 5:
				var n := int(60 * Data.PAY[world.level_no])
				Game.bank(n)
				world.hud.banner("POSSUM SEASON", "All 5 plastic possums. The motel pays up.")
				world.hud.gain(n, a[1])
				Sound.ui("reward", -10.0)
			else:
				world.hud.note("Plastic possum  %d of 5" % s.possums.size())
		"stage":
			_stage(a[0], a[1])


func _stage(n: int, by: int) -> void:
	s.stage = n
	_update()
	match n:
		2:
			world.hud.banner("HOLD OUT", "The gate has three locks. Each one takes a while.")
			Sound.at("power_dies", _gen.position, 0.0, 12.0, 1.5)
			Sound.at("gate_roll", Vector3(0, 4, -214), -2.0, 16.0)
			if not Net.guest:
				_say_now("detour_loud")
				world.director.begin_event({"name": "gate", "waves": 0, "size": 13, "special": 0.55})
		3:
			world.hud.banner("LOCK 2 IS STUCK", "Somebody has to go to the gate and knock it loose.")
			Sound.at("crane_groan", Vector3(0, 5, -214), 0.0, 18.0)
		4:
			world.hud.note("%s got it loose" % world.name_of(by))
			Sound.at("structure_hit_metal", Vector3(3.6, 1.5, -214), 4.0, 14.0)
		5:
			world.hud.banner("THE GATE IS OPEN", "Diner. Cellar. Go.")
			Sound.at("gate_roll", Vector3(0, 3, -214), 3.0, 20.0)
			rumble_gate()
			if not Net.guest:
				world.director.end_event()
				_say("detour_diner", 4.0)


func _say_now(key: String) -> void:
	_passed[key] = true
	world.banter(key, 0)


func rumble_gate() -> void:
	world.rumble(Vector3(0, 0, -214), 0.35, 30.0)


## Shows what `s` says.
func _update(quick := false) -> void:
	for i in 2:
		_fuel[i].visible = s.fuel[i] == 0
		_fuel[i].enabled = s.fuel[i] == 0
	var have: int = s.fuel.count(1) - s.poured
	_gen.enabled = s.stage == 1 and (have > 0 or s.poured == 2)
	_gen.prompt = "Start the gate" if s.poured == 2 else "Pour the gas in"
	_gen.sub = "Loud. They will all come." if s.poured == 2 else "%d of 2 cans" % s.poured
	_gen.hold = 1.2 if s.poured == 2 else 2.2
	_chain.enabled = s.stage == 3
	_show_locks()
	var on: bool = s.stage >= 2
	for l in _floods:
		l.light_energy = 2.6 if on else 0.0
	if on and _engine == null:
		var n := Node3D.new()
		n.position = _gen.position + Vector3(0, 0.6, 0)
		add_child(n)
		_engine = Sound.loop("place_hum", n, -2.0, Sound.EFFECTS, 6.0)
	if s.stage >= 5 and _gate_body:
		_gate_body.queue_free()
		_gate_body = null
		if quick:
			_gate.position.x = 8.6
		else:
			create_tween().tween_property(_gate, "position:x", 8.6, 3.2).set_trans(Tween.TRANS_SINE)


func catch_up() -> void:
	s = world.st.level
	for i: int in s.possums:
		_pop(i)
	_update(true)


func objective() -> Array:
	match int(s.stage):
		0:
			var z := world.player.position.z if world.player else 0.0
			if world.director.on == false and not Net.guest and z > 3.0:
				return ["Get ready", "Open the door when everybody is."]
			if z > -62.0:
				return ["Get off the bridge", "Down through the bus at the far end."]
			if z > -118.0:
				return ["Get to the laundromat", "Through the walkway under the motel, or over the roof."]
			if z > -142.0:
				return ["Get out the back", ""]
			return ["Get to the checkpoint", "It's past the road bridge."]
		1:
			if s.poured == 2:
				return ["Start the generator", "It's loud. Get ready first."]
			if s.fuel.count(1) < 2:
				return ["Find gas for the gate", "%d of 2 cans" % s.fuel.count(1)]
			return ["Fill up the generator", "%d of 2 cans" % s.poured]
		2, 4:
			return ["Hold out", "Gate: %d%%" % int(s.p * 100.0)]
		3:
			return ["Knock lock 2 loose", "At the gate, the yellow box."]
	var in_ := 0
	var all := 0
	for p: Survivor in world.people.values():
		if p.in_play():
			all += 1
			in_ += 1 if CELLAR.has_point(p.at + Vector3(0, 0.3, 0)) else 0
	if in_ == all and all > 0:
		return ["Shut the door", ""]
	return ["Get to the cellar under the diner", "%d of %d inside" % [in_, all]]


func gather() -> Dictionary:
	return {"at": Vector3(-5.5, -3.2, -239.5), "in": CELLAR} if s.stage >= 5 else {}


func goal() -> Dictionary:
	match int(s.stage):
		1:
			for i in 2:
				if s.fuel[i] == 0:
					return {"thing": _fuel[i], "at": _fuel[i].position}
			return {"thing": _gen, "at": _gen.position}
		2, 4:
			return {"at": Vector3(-16.5, 0, -205.5), "near": 2.0, "rush": true}
		3:
			return {"thing": _chain, "at": _chain.position}
		5:
			var out := 0
			for p: Survivor in world.people.values():
				if p.in_play() and not CELLAR.has_point(p.at + Vector3(0, 0.3, 0)):
					out += 1
			if out == 0:
				return {"thing": world.pieces.doors[90].thing, "at": Vector3(-9.6, -3.2, -243.5)}
			return {"at": Vector3(-6.0, -3.2, -240.0), "near": 1.5, "rush": true}
	return {"at": Vector3(0, 0, -176), "near": 2.0}
