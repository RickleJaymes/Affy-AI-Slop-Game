## Campaign 1, map 2. Up out of Dot's cellar, through the shops on to Main Street, past a scanner nobody switched off (or through
## the cinema, or over the roofs), to a square that was getting ready for a parade. The only way on is the parade.
class_name MainStreet
extends Street

const LOOK := {"name": "MAIN STREET",
	"sun": Color(0.48, 0.58, 0.95), "energy": 0.17, "angle": Vector3(-0.8, -0.9, 0), "top": Color(0.02, 0.028, 0.06), "low": Color(0.14, 0.09, 0.13), "cloud": Color(0.085, 0.08, 0.115), "cover": 0.75,
	"ambient": Color(0.42, 0.5, 0.82), "ambient_energy": 0.16, "fog": Color(0.055, 0.05, 0.08), "fog_density": 0.017, "exposure": 1.25}
const CELLAR_Y := -3.2
const ROOM := AABB(Vector3(-19.8, -0.5, -249.8), Vector3(11.6, 3.4, 11.6))          ## the jeweler's: the safe room at the end
const FROM := -152.0                               ## where the float stands, and where it stops
const TO := -221.5
const PACE := 0.92                                 ## metres a second
const NAVY := Color(0.2, 0.26, 0.36)
const PLUM := Color(0.36, 0.22, 0.34)
const GREEN := Color(0.3, 0.42, 0.36)
const SAND := Color(0.66, 0.58, 0.44)
const GOLD := Color(0.9, 0.68, 0.25)
const MARSHAL := [[Vector3(10.0, 0.82, -136.0), 2.6], [Vector3(-41.0, 0.0, -147.0), -1.57], [Vector3(41.5, 0.0, -147.5), 1.57], [Vector3(-19.5, 0.0, -126.5), 0.4]]

# What differs from run to run
var alley_open := false
var roofs_open := false
var left_exit := false                             ## which door out of the cinema isn't blocked
var marshal_at := 0

var _float: Node3D
var _float_light: OmniLight3D
var _start: Thing
var _keys: Thing
var _cut: Thing
var _cage: Thing
var _cage_gate: Node3D
var _scan_lights: Array[OmniLight3D] = []
var _wall: Node3D                                  ## what the float is for
var _wall_body: StaticBody3D
var _hat: Node3D
var _hat_on: Zed
var _jingle := 0.0
var _horn := 4.0
var _tell := 0.0
var _rolling := false
var _engine: Node
var _square := 0.0                                 ## how far along the square begins


func make() -> void:
	bounds = AABB(Vector3(-48, -5, -258), Vector3(96, 20, 268))
	bottom = -12.0
	start = Vector3(-6.2, CELLAR_Y + 0.05, 1.6)
	start_step = Vector3(1.15, 0, 0)
	start_row = Vector3(0, 0, 1.3)
	leave_at = 9.0
	route = PackedVector3Array([Vector3(-4.5, CELLAR_Y, 2.5), Vector3(-1.75, CELLAR_Y, -4.5), Vector3(-1.75, 0, -13), Vector3(-10, 0, -28), Vector3(-10, 0, -48), Vector3(0, 0, -56), Vector3(0, 0, -116),
		Vector3(0, 0, -150), Vector3(0, 0, -172), Vector3(0, 0, -228), Vector3(-2, 0, -240), Vector3(-9, 0, -244), Vector3(-14, 0, -244)])
	s = {"stage": 0, "p": 0.0, "marshal": 0, "key": Vector3.ZERO, "scan": 0, "cage": 0}
	alley_open = rng.randf() < 0.55
	roofs_open = rng.randf() < 0.65
	left_exit = rng.randf() < 0.5
	marshal_at = rng.randi() % MARSHAL.size()
	Looks.light(self, LOOK)
	_beyond()
	_cellar()
	_back_lots()
	_barber()
	_pawn()
	_depot()
	_cinema()
	_tooth_and_tan()
	_street()
	_checkpoint()
	_east_roofs()
	_plaza()
	_courthouse()
	_bank()
	_parade_route()
	_hardware()
	_jeweler()
	eggs("hat_duck", "duck", DUCKS, 6, "Rubber duck", "ALL YOUR DUCKS", "All 6 from the Founders' Day duck race.", 1.2)
	rain(1700)
	Sound.loop("rain", self, -15.0)
	Sound.loop("wind", self, -22.0)


const DUCKS := [Vector3(-9.6, -2.1, -3.0), Vector3(-25.3, 1.45, -24.0), Vector3(-16.9, 1.15, -44.2), Vector3(3.1, 4.25, -44.6), Vector3(-10.4, 1.1, -73.6), Vector3(-34.6, 0.05, -98.6), Vector3(19.8, 1.0, -74.6), Vector3(24.6, 5.05, -115.4),
	Vector3(-8.0, 2.0, -135.1), Vector3(-44.8, 1.0, -158.6), Vector3(44.9, 1.15, -136.0), Vector3(20.7, 4.25, -202.8), Vector3(7.2, 1.0, -236.2), Vector3(10.0, 4.3, -136.0)]


func after() -> void:
	_square = along(Vector3(0, 0, -120), -1.0)
	# What moves isn't part of what was baked.
	_float = Node3D.new()
	_float.position = Vector3(0, 0, FROM)
	world.pieces.add_child(_float)
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("parade_float")
	_float.add_child(m)
	Build.label(_float, "MISS COUNTY HAM", Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.5, -2.85)), 0.3, RED).font = Ui.font("title")
	Build.label(_float, "MISS COUNTY HAM", Transform3D(Basis.IDENTITY, Vector3(0, 1.5, -2.75)), 0.3, RED).font = Ui.font("title")
	var body := AnimatableBody3D.new()
	body.collision_layer = Build.WALLS
	body.collision_mask = 0
	body.sync_to_physics = false
	_float.add_child(body)
	for b: Array in [[Vector3(0, 0.47, 0.3), Vector3(3.2, 0.95, 7.4)], [Vector3(0, 0.75, -4.1), Vector3(1.9, 1.5, 1.6)], [Vector3(0, 0.5, -5.0), Vector3(3.0, 1.0, 0.5)], [Vector3(0, 2.2, 1.6), Vector3(1.9, 2.6, 1.6)]]:
		var c := CollisionShape3D.new()
		var q := BoxShape3D.new()
		q.size = b[1]
		c.shape = q
		c.position = b[0]
		body.add_child(c)
	_float_light = Build.lamp_light(_float, Vector3(0, 3.4, -1.2), Color(1.0, 0.72, 0.5), 0.9, 9.0)
	_start = Thing.make(_float, Vector3(0, 0.9, 4.5), "Start the float", "start", [], 1.2, 2.6)
	_start.sub = "Loud. Stay close to it, or it stops."
	_start.mark = 0.6
	_start.enabled = false
	_keys = Thing.make(self, Vector3.ZERO, "Take the keys to the float", "keys", [], 0.0, 2.4)
	_keys.mark = 0.4
	_keys.enabled = false
	_keys.visible = false
	var k := Shape.new(3)
	k.glow = 0.5
	k.box(Vector3(0, 0.12, 0), Vector3(0.22, 0.1, 0.04), GOLD)
	k.box(Vector3(0.16, 0.12, 0), Vector3(0.16, 0.04, 0.03), GOLD)
	k.box(Vector3(-0.12, 0.05, 0.06), Vector3(0.05, 0.16, 0.03), STEEL)
	_keys.model(k.commit())
	_barricade()

# --- What lies beyond -----------------------------------------------------------------------------------------------------------------------------

func _beyond() -> void:
	town_beyond([[-400, 14, 400, 300], [-400, -470, -48, 14], [48, -470, 400, 14], [-48, -470, 48, -258]], -258.0, 51)
	prop("clock_tower", 0, Vector3(-62, 0, -176), 0.3, 1.0, false)
	prop("water_tower", 0, Vector3(66, 0, -96), 0.4, 1.0, false)
	# Where all of this is going: one can see it from the square on
	deco(Vector3(4, 11.0, -292), Vector3(54, 22, 20), Color(0.2, 0.2, 0.22))
	deco(Vector3(4, 17.0, -281.4), Vector3(36, 7, 1.0), RED.darkened(0.5))
	sign_text("BIG DEAL FOODS", Vector3(4, 17.2, -280.7), 0.0, 4.4, Color(1.0, 0.72, 0.3), true, 260.0)
	sign_text("OPEN 24 HOURS   (WE MEAN IT)", Vector3(4, 13.2, -280.7), 0.0, 1.5, Color(1.0, 0.4, 0.3), true, 200.0)

# --- Dot's cellar, and up --------------------------------------------------------------------------------------------------------------------------

func _cellar() -> void:
	section("cellar")
	var st := Color(0.42, 0.4, 0.38)
	slab(-13.2, -6, 1.2, 6.2, CELLAR_Y, st, 0.3)
	slab(-13.2, -5.6, 1.2, 6.2, 0.0, CONC.darkened(0.2), 0.36, Color(0.4, 0.38, 0.35))
	wall_z(-10.75, -5.5, 5.8, CELLAR_Y, 2.9, st.lightened(0.06), st, [[-5.0, -3.3, 0, 2.3, STEEL]])
	wall_x(-5.5, -10.75, 0.9, CELLAR_Y, 2.9, st, st, [[-2.6, -0.9, 0, 2.3, STEEL]])
	wall_x(5.8, -10.75, 0.9, CELLAR_Y, 2.9, st, st)
	wall_z(0.9, -5.5, 5.8, CELLAR_Y, 2.9, st, st)
	deco(Vector3(-10.75, CELLAR_Y + 1.1, -4.15), Vector3(0.1, 2.2, 1.7), Color(0.34, 0.4, 0.42))
	block(Vector3(-10.75, CELLAR_Y + 1.1, -4.15), Vector3(0.2, 2.2, 1.7))
	planks(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-10.66, CELLAR_Y, -4.15)), 1.7, 2.2)
	scrawl("we came in this way.\nso did everybody else.", Vector3(-10.6, CELLAR_Y + 2.35, -1.9), PI / 2, 0.18, Color(0.95, 0.94, 0.88))
	_door(1, Vector3(-2.6, CELLAR_Y, -5.5), Vector3(-0.9, CELLAR_Y, -5.5), Color(0.34, 0.4, 0.42))
	_bulb(Vector3(-7.5, -0.5, -1.6), WARM, 1.9, 7.5)
	_bulb(Vector3(-2.5, -0.5, 2.8), WARM, 1.7, 7.0)
	ammo_pile(Vector3(-3.6, CELLAR_Y, -4.1), 0.5)
	for p: Array in [["shelf", 0, -1.0, 5.3, 0.0], ["shelf", 1, -3.2, 5.3, 0.0], ["cot", 1, 0.0, -2.2, 0.0], ["cot", 0, 0.0, 1.0, 0.05], ["table", 1, -9.7, 2.4, -PI / 2], ["locker", 0, -6.4, 5.2, 0.0], ["boxes", 2, -9.9, 5.0, 0.2], ["lantern", 1, -9.7, 1.4, 0.0], ["crate", 1, -6.9, -4.7, 0.2]]:
		prop(p[0], p[1], Vector3(p[2], CELLAR_Y + (1.03 if p[0] == "lantern" else 0.0), p[3]), p[4], 0.45 if p[0] == "lantern" else 1.0, p[0] != "lantern")
	for i in 4:
		find(Vector3(-9.5, CELLAR_Y + 1.05, 2.0 + i * 0.45), 0.3 + i, [["medical"], ["medical"], ["gadget"], ["medical"]][i], true)
	scrawl("IIII IIII IIII IIII IIII\n\nsix of us ate beans down here\nfor twenty four days.\nfive of us are still friends.", Vector3(-6.6, CELLAR_Y + 1.5, 5.66), PI, 0.2, Color(0.95, 0.94, 0.88))
	scrawl("main street's worse", Vector3(-4.6, CELLAR_Y + 2.1, -5.36), 0.0, 0.22)
	# The stairs to the yard
	slab(-2.9, -7.2, -0.6, -5.8, CELLAR_Y, st, 0.3)
	stairs(Vector3(-1.75, CELLAR_Y, -6.6), Vector3(-1.75, 0.0, -12.4), 2.0, st.lightened(0.05))
	wall_z(-2.8, -12.5, -5.5, CELLAR_Y, 6.0, st, st)
	wall_z(-0.7, -12.5, -5.5, CELLAR_Y, 6.0, st, st)
	slab(-2.9, -12.4, -0.6, -5.5, 2.75, st, 0.2)
	_bulb(Vector3(-1.75, 2.45, -11.2), Color(0.5, 1.0, 0.6), 1.5, 5.5)


func _back_lots() -> void:
	section("lots", true)
	ground(-26, -46, 14, -12.4, 0.0, LOT, 0.03)
	section("lot_walls")
	wall_x(-12.4, -26, 14, 0.0, 5.2, CHROME, CREAM, [[-2.7, -0.8, 0, 2.5, STEEL]])
	wall_z(-26, -46, -12.4, 0.0, 6.5, BRICK, BRICK)
	wall_z(14, -46, -12.4, 0.0, 6.5, BRICK, BRICK)
	wall_x(-30, -26, -20, 0.0, 6.0, BRICK, BRICK)
	for y: float in [0.5, 4.5]:
		deco(Vector3(-6, y, -12.56), Vector3(39, 0.14, 0.05), RED)
	sign_text("DELIVERIES\nNO SALESMEN. NO EXCEPTIONS.", Vector3(-5.2, 2.6, -12.58), PI, 0.24, DARK)
	_bulb(Vector3(-1.75, 3.1, -12.75), SODIUM, 2.0, 9.0)
	_bulb(Vector3(-17.5, 3.1, -29.6), COLD, 1.6, 7.0, true)
	prop("truck", 1, Vector3(8.6, 0, -19.0), 0.15, 1.0, true, true)
	scrawl("DOT'S GRAVY\non the move", Vector3(7.35, 2.4, -19.6), PI / 2 + 3.3, 0.34, RED)
	prop("dumpster", 0, Vector3(-8.2, 0, -13.7), PI, 1.0, true, true)
	prop("dumpster", 1, Vector3(-24.4, 0, -33.0 + 12), PI / 2, 1.0, true, true)
	prop("dumpster", 0, Vector3(12.4, 0, -40.0), PI / 2, 1.0, true, true)
	var loud := rng.randi() % 3
	car(2, Vector3(-17.0, 0, -19.5), 0.4, loud == 0)
	car(4, Vector3(-9.3, 0, -23.6), 1.75, loud == 1)
	car(0, Vector3(2.2, 0, -24.0), -0.3, loud == 2)
	for p: Array in [["crate", 0, -12.6, -14.0, 0.3], ["crate", 1, -13.7, -13.9, 0.1], ["pallet", 0, -21.0, -28.9, 0.1], ["tires", 1, 12.8, -14.0, 0.0], ["bin", 0, 0.9, -13.3, 0.0], ["boxes", 1, 2.1, -13.4, 0.4], ["cooler", 1, -5.9, -13.5, 0.2],
			["chair", 0, -4.6, -13.6, 2.6], ["trash", 0, -13.0, -28.9, 0.5], ["gas_bottle", 0, 10.9, -29.0, 0.0], ["wet_sign", 0, -14.4, -25.6, 0.9]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	# Somebody's washing
	for i in 2:
		var a := Vector3(-25.8, 3.0, -17.0 - i * 5.0)
		var b := Vector3(-12.0 + i * 3.0, 3.3, -14.0 - i * 15.4)
		_s.rod(a, b, 0.012, DARK, 3)
		for k in 6:
			var at := a.lerp(b, 0.14 + k * 0.14)
			_s.box(at - Vector3(0, 0.45, 0), Vector3(0.62, 0.84, 0.03), _s.pick([PAPER, RED, TEAL, NAVY, CORAL]), Vector2(1, 1), Vector3(0, atan2(-(b - a).z, (b - a).x), _s.rand(-0.1, 0.1)))
	bang(&"barrel", Vector3(-3.6, 0, -27.6))
	_stain(Vector3(-6.0, 0, -17.0), 1.3)
	lair(Vector3(-24.9, 0, -28.7))
	lair(Vector3(12.9, 0, -44.0))
	lair(Vector3(12.6, 0, -23.4))
	roam(Vector3(-16, 0, -24), 4.0, 4)
	roam(Vector3(4, 0, -28), 2.6, 2, &"feed")
	find(Vector3(-22.8, 0.02, -18.4), 0.3, ["ammo", "gun"])
	find(Vector3(11.6, 0.02, -26.8), 0.3, ["medical", "gadget"])
	scrap(Vector3(-25.0, 0, -14.0), 10)
	# Round the shops: the alley, if nobody has shut it
	wall_z(8, -46, -30, 0.0, 6.0, BRICK, BRICK)
	wall_x(-30, 8, 14, 0.0, 6.0, BRICK, BRICK)
	if alley_open:
		_bulb(Vector3(4.3, 3.0, -38.0), SODIUM, 1.5, 8.0, true)
	else:
		mesh_fence(Vector3(4, 0, -31.2), Vector3(8, 0, -31.2), 3.0)
		over(Vector3(6, 0, -32.4), Vector3(6, 0, -30.0))
		sign_text("ALLEY CLOSED\nTRY THE BARBER", Vector3(6, 1.8, -31.1), 0.0, 0.26, RED)
	prop("boxes", 2, Vector3(7.1, 0, -36.4), 0.2)
	prop("trash", 1, Vector3(4.9, 0, -41.5), 0.9)
	lair(Vector3(6.9, 0, -34.0))
	scrap(Vector3(7.3, 0, -39.0), 15)

# --- Shops on the corner --------------------------------------------------------------------------------------------------------------------------------

func _barber() -> void:
	section("barber")
	var inn := Color(0.62, 0.72, 0.68)
	house(-20, -46, -8, -30, 0.0, 4.0, Color(0.3, 0.4, 0.42), inn, {"s": [[-18.4, -16.6, 0, 2.3, CREAM]], "n": [[-18.8, -15.4, 0.8, 2.8, CREAM], [-13.9, -12.0, 0, 2.4, CREAM], [-11.2, -8.9, 0.8, 2.8, CREAM]], "e": [[-34.6, -32.8, 0, 2.3]]})
	slab(-20, -46, -8, -30, 0.02, CONC, 0.1)
	tiles(-19.9, -45.9, -8.1, -36.1, 0.02, PAPER, Color(0.16, 0.17, 0.2), 0.8)
	tiles(-19.9, -35.9, -8.1, -30.1, 0.02, Color(0.45, 0.4, 0.34), Color(0.42, 0.37, 0.31), 1.0)
	pane(Vector3(-17.1, 1.8, -46), Vector2(3.4, 2.0), 0.0)
	vault(Vector3(-10.05, 0, -45.0), Vector3(-10.05, 0, -47.0))
	_door(10, Vector3(-18.4, 0, -30), Vector3(-16.6, 0, -30), MINT)
	_door(11, Vector3(-13.9, 0, -46), Vector3(-12.0, 0, -46), CREAM, 1, true)
	opening(Vector3(-18.4, 0, -30), Vector3(-16.6, 0, -30))
	opening(Vector3(-13.9, 0, -46), Vector3(-12.0, 0, -46))
	wall_x(-36, -20, -8, 0.02, 3.98, inn, inn, [[-19.0, -17.2, 0, 2.3, CREAM], [-10.6, -8.8, 0, 2.3, CREAM]])
	for i in 3:
		prop("barber_chair", i, Vector3(-18.0 + i * 2.6, 0.02, -39.2), 0.25 * (i - 1))
		deco(Vector3(-18.0 + i * 2.6, 1.75, -36.14), Vector3(1.5, 1.3, 0.04), Color(0.3, 0.36, 0.38))
		box(Vector3(-18.0 + i * 2.6, 0.85, -36.4), Vector3(1.8, 0.1, 0.45), WOOD, Build.THINGS)
		prop("bottle", i, Vector3(-18.4 + i * 2.6, 0.9, -36.4), 0.3, 0.7, false)
	for i in 4:
		prop("chair", 0, Vector3(-19.4, 0.02, -44.6 + i * 1.0), -PI / 2)
	prop("table", 1, Vector3(-17.0, 0.02, -44.2), 0.05, 0.9)
	prop("hat_stand", 0, Vector3(-8.7, 0.02, -45.3))
	prop("trash", 0, Vector3(-9.2, 0.02, -41.0), 1.0)
	prop("mop", 0, Vector3(-9.0, 0.02, -36.6), 0.4)
	sign_text("TWO SIZES:\nSHORT AND OOPS", Vector3(-10.9, 2.6, -36.13), PI, 0.3, RED)
	_clock(Vector3(-14.1, 3.2, -36.13), PI)
	_hang(Vector3(-8.14, 2.0, -43.4), -PI / 2, 0.9, 1.1, CORAL, NAVY, WOOD)
	_stain(Vector3(-15.4, 0.03, -40.6), 1.2)
	for i in 9:                                                      # what he cut off last
		_s.box(Vector3(-15.4 + _s.rand(-1, 1), 0.05, -39.6 + _s.rand(-1, 1)), Vector3(0.14, 0.03, 0.1), Color(0.2, 0.13, 0.09), Vector2(0.5, 0.5), Vector3(0, _s.rand(0, 3), 0))
	_bulb(Vector3(-17, 3.85, -41), COLD, 1.7, 7.5, true, 1.4)
	_bulb(Vector3(-11, 3.85, -41), COLD, 1.7, 7.5, false, 1.4)
	_bulb(Vector3(-14, 3.85, -33), WARM, 1.4, 6.5)
	prop("barber_pole", 0, Vector3(-11.6, 1.2, -46.25), 0.0, 1.2, false)
	lamp(Vector3(-11.6, 1.9, -46.9), Color(1.0, 0.7, 0.7), 0.9, 4.0)
	_neon("BUZZ'S", Vector3(-14, 4.9, -46.2), PI, 1.1, PINK, 2.2, 11.0, true)
	sign_text("GENTS  LADIES  NO MULLETS", Vector3(-14, 4.2, -46.2), PI, 0.34, CREAM, true, 60.0)
	for p: Array in [["boxes", 0, -13.2, -30.9, 0.0], ["shelf", 1, -11.0, -30.8, 0.0], ["sink", 0, -19.4, -33.2, -PI / 2], ["washer", 2, -19.4, -34.6, -PI / 2], ["stool", 0, -14.9, -34.4, 0.2]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4])
	note(Vector3(-14.9, 0.68, -34.4), 0.4, "Buzz, to whoever finds the shop", "Mayor came in Tuesday for the parade. Gray as dishwater. Said he felt fine.\n\nI had the razor on his neck and I could not find a pulse, and the son of a bitch tipped me four dollars.\n\nI am going to my sister's.")
	find(Vector3(-11.0, 0.55, -30.9), 0.4, ["small", "ammo"])
	find(Vector3(-15.5, 0.95, -36.4), 0.3, ["medical"])
	scrap(Vector3(-9.0, 0.02, -44.4), 10)
	lair(Vector3(-9.0, 0, -31.2))
	roam(Vector3(-14, 0, -42.5), 2.4, 3)
	closet(Vector3(-19.2, 0.02, -31.0), PI / 2, MINT)
	floors.append([AABB(Vector3(-20, -0.2, -46), Vector3(24, 4, 16)), "wood"])
	# Over both shops
	section("corner_roof", true)
	slab(-20, -46, 4, -30, 4.25, Color(0.27, 0.27, 0.29), 0.25, Color(0.6, 0.6, 0.56))
	section("corner_roof_top")
	stairs(Vector3(4.2, 0, -29.0), Vector3(-3.0, 4.25, -29.0), 1.5, WOOD, true)
	slab(-5.6, -30.1, -3.0, -28.2, 4.25, WOOD, 0.14)
	rail(Vector3(-5.6, 4.25, -28.25), Vector3(-3.0, 4.25, -28.25), WOOD)
	rail(Vector3(4.2, 0, -28.25), Vector3(-3.0, 4.25, -28.25), WOOD)
	box(Vector3(-10, 4.5, -46), Vector3(20, 0.5, 0.3), BRICK.darkened(0.2), Build.THINGS)
	box(Vector3(3.1, 4.5, -46), Vector3(1.8, 0.5, 0.3), BRICK.darkened(0.2), Build.THINGS)
	rail(Vector3(-3.0, 4.25, -30.1), Vector3(4.0, 4.25, -30.1), WOOD)
	box(Vector3(-13, 4.5, -30), Vector3(14, 0.5, 0.3), BRICK.darkened(0.2), Build.THINGS)
	box(Vector3(-20, 4.5, -38), Vector3(0.3, 0.5, 16), BRICK.darkened(0.2), Build.THINGS)
	prop("vent", 0, Vector3(-15.0, 4.25, -35.0), 0.2, 1.1)
	prop("vent", 1, Vector3(-3.0, 4.25, -41.0), 0.0)
	prop("sat_dish", 0, Vector3(2.6, 4.25, -32.2), 0.5)
	prop("lounger", 0, Vector3(-17.0, 4.25, -43.0), 0.4)
	prop("parasol", 1, Vector3(-18.3, 4.25, -43.4))
	for i in 5:                                                      # the board on the roof, seen from the street
		_s.rod(Vector3(-16.0 + i * 3.0, 4.25, -44.6), Vector3(-16.0 + i * 3.0, 7.0, -44.6), 0.06, STEEL, 5)
	deco(Vector3(-10, 6.7, -44.7), Vector3(13.4, 2.4, 0.16), SAND)
	sign_text("153 YEARS OF NOTHING HAPPENING", Vector3(-10, 7.1, -44.8), PI, 0.62, RED, false, 90.0)
	scrawl("well", Vector3(-10, 6.2, -44.82), PI - 0.05, 0.5, DARK)
	find(Vector3(-18.6, 4.27, -37.0), 0.4, ["gun", "gadget"])
	find(Vector3(-16.2, 4.27, -41.8), 0.4, ["medical", "ammo"])
	lair(Vector3(-18.6, 4.25, -31.4))
	drops.append(AABB(Vector3(-20, -0.2, -52), Vector3(26, 5.5, 6.5)))
	drop_link(Vector3(1.0, 4.25, -45.4), Vector3(1.0, 0, -47.6))


func _pawn() -> void:
	section("pawn")
	var inn := Color(0.52, 0.47, 0.36)
	wall_x(-46, -8, 4, 0.0, 4.0, PLUM, inn, [[-6.9, -4.1, 1.0, 2.6, STEEL], [-2.9, -1.1, 0, 2.4, STEEL], [0.2, 3.0, 1.0, 2.6, STEEL]])
	wall_x(-30, -8, 4, 0.0, 4.0, inn, BRICK)
	wall_z(4, -46, -30, 0.0, 4.0, BRICK, inn)
	wall_z(-7.9, -46, -34.6, 0.0, 4.0, inn, inn)
	wall_z(-7.9, -32.8, -30, 0.0, 4.0, inn, inn)
	slab(-8, -46, 4, -30, 0.02, Color(0.36, 0.3, 0.26), 0.1)
	for x: float in [-5.5, 1.6]:
		for i in 8:
			_s.rod(Vector3(x - 1.3 + i * 0.37, 1.0, -46.05), Vector3(x - 1.3 + i * 0.37, 2.6, -46.05), 0.025, STEEL.darkened(0.3), 4)
		block(Vector3(x, 1.8, -46), Vector3(2.8, 1.6, 0.1), 0.0, Build.THINGS)
	_door(12, Vector3(-2.9, 0, -46), Vector3(-1.1, 0, -46), PLUM.lightened(0.1), 1, true)
	opening(Vector3(-2.9, 0, -46), Vector3(-1.1, 0, -46))
	_neon("PAWN", Vector3(-2, 4.9, -46.2), PI, 1.1, Color(1.0, 0.75, 0.3), 2.0, 10.0)
	sign_text("WE BUY ANYTHING  (NOT HIM)", Vector3(-2, 4.2, -46.2), PI, 0.32, PAPER, true, 60.0)
	for i in 3:
		prop("glass_case", i, Vector3(-6.4 + i * 2.1, 0.02, -41.0), 0.0)
	for p: Array in [["tv", 1, -7.2, -44.6, PI / 2], ["tv", 0, -7.2, -43.7, PI / 2], ["fan", 0, 3.3, -44.9, -0.6], ["jukebox", 0, 3.4, -42.4, PI / 2], ["photo_camera", 0, 2.4, -44.7, 2.6], ["suitcase", 1, -7.0, -38.4, 0.5], ["bell", 0, -7.0, -36.6, 0.0], ["wall_clock", 0, -7.72, -40.0, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0.02 if p[0] != "wall_clock" else 2.4, p[3]), p[4], 1.0 if p[0] not in ["bell", "wall_clock"] else 0.6, p[0] != "wall_clock")
	for i in 6:
		_hang(Vector3(3.86, 2.3 - 0.5 * (i % 2), -45.0 + i * 1.2), -PI / 2, 0.5, 0.4, [CORAL, TEAL, GREEN][i % 3], SAND.darkened(0.2))
	_bulb(Vector3(-2, 3.85, -43.5), WARM, 1.8, 8.0, false, 0.8)
	_bulb(Vector3(-4, 3.85, -33.4), Color(1.0, 0.5, 0.35), 1.4, 6.5, true)
	# The good things are in the cage, and the cage is on the alarm
	mesh_fence(Vector3(-7.8, 0, -36.2), Vector3(-1.0, 0, -36.2), 3.4, STEEL)
	mesh_fence(Vector3(0.9, 0, -36.2), Vector3(3.9, 0, -36.2), 3.4, STEEL)
	wall_z(-3.0, -36.2, -30, 0.02, 3.9, inn, inn)
	_cage_gate = Node3D.new()
	_cage_gate.position = Vector3(-1.0, 0, -36.2)
	add_child(_cage_gate)
	var g := Shape.new(4)
	for i in 9:
		g.rod(Vector3(0.06 + i * 0.22, 0.05, 0), Vector3(0.06 + i * 0.22, 2.4, 0), 0.022, STEEL.lightened(0.1), 4)
	for y: float in [0.08, 1.2, 2.38]:
		g.box(Vector3(0.95, y, 0), Vector3(1.86, 0.07, 0.05), STEEL)
	g.box(Vector3(1.66, 1.2, 0.06), Vector3(0.24, 0.3, 0.1), GOLD)
	var gm := MeshInstance3D.new()
	gm.mesh = g.commit()
	_cage_gate.add_child(gm)
	Build.solid(_cage_gate, Vector3(1.9, 3.2, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.95, 1.6, 0)), Build.THINGS)
	_cage = Thing.make(self, Vector3(0.4, 0.2, -36.7), "Break the lock", "cage", [], 1.4, 2.0)
	_cage.sub = "Good guns. Loud alarm."
	_cage.mark = 1.0
	shine(Vector3(0.0, 3.5, -36.3), Vector3(0.3, 0.16, 0.16), Color(1.0, 0.2, 0.12), 1.4)
	sign_text("ALARMED\nSO ARE WE", Vector3(-3.4, 2.0, -36.33), PI, 0.3, RED)
	for i in 3:
		prop("shelf", i, Vector3(-1.9 + i * 2.1, 0.02, -30.6), 0.0)
	find(Vector3(-1.4, 0.05, -32.2), 0.4, ["gun"], true)
	find(Vector3(0.6, 0.05, -31.9), 0.4, ["gun"], true)
	find(Vector3(2.6, 0.05, -32.6), 0.4, ["gadget"], true)
	find(Vector3(2.9, 0.05, -34.4), 0.4, ["ammo"], true)
	scrap(Vector3(-2.2, 0.02, -34.4), 30)
	prop("cash_bag", 0, Vector3(3.3, 0.02, -31.4), 0.3, 1.0, false)
	scrawl("he hocked his wife's ring on monday.\nshe ate him on friday.\nfair.", Vector3(-5.5, 1.8, -30.14), PI, 0.2, PAPER)
	prop("desk", 0, Vector3(-5.6, 0.02, -31.2), 0.0)
	find(Vector3(-5.9, 0.8, -31.2), 0.3, ["small", "medical"])
	roam(Vector3(-4, 0, -43.5), 1.8, 2)
	# A hole somebody made to the barber's
	prop("rubble", 0, Vector3(-7.0, 0.02, -32.4), 0.6, 0.7, false)


# --- The corner of Depot and Main ------------------------------------------------------------------------------------------------------------------------

func _depot() -> void:
	section("depot", true)
	ground(-34, -62, 34, -46, 0.0, ROAD, 0.03)
	section("depot_walls")
	wall_x(-46, -34, -20, 0.0, 6.0, BRICK, BRICK)
	wall_x(-46, 8, 34, 0.0, 6.0, SAND.darkened(0.2), BRICK)
	row("twall", Vector3(-30, 0, -46), Vector3(-30, 0, -62), 2.0, 5.0, 0.6)
	row("twall", Vector3(30, 0, -62), Vector3(30, 0, -54), 2.0, 5.0, 0.6)
	mesh_fence(Vector3(30, 0, -54), Vector3(30, 0, -50), 2.8)
	over(Vector3(31.3, 0, -52), Vector3(28.7, 0, -52))
	row("twall", Vector3(30, 0, -50), Vector3(30, 0, -46), 2.0, 5.0, 0.6)
	wall_x(-54, 30, 34, 0, 5, BRICK, BRICK)
	wall_z(33.9, -54, -46, 0, 5, BRICK, BRICK)
	lair(Vector3(32.6, 0, -47.6))
	sign_text("DEPOT ST", Vector3(7.5, 3.3, -59.0), PI / 2, 0.3, PAPER)
	sign_text("MAIN ST", Vector3(7.5, 3.3, -58.86), 0.0, 0.3, PAPER)
	_s.rod(Vector3(7.4, 0, -59.0), Vector3(7.4, 3.5, -59.0), 0.05, STEEL, 5)
	# The banner: this way
	for x: float in [-8.4, 8.4]:
		_s.rod(Vector3(x, 0, -60.5), Vector3(x, 7.4, -60.5), 0.12, STEEL.darkened(0.3), 6)
		block(Vector3(x, 1.5, -60.5), Vector3(0.3, 3, 0.3))
	deco(Vector3(0, 6.6, -60.5), Vector3(16.6, 1.5, 0.06), CREAM)
	sign_text("FOUNDERS' DAY   SATURDAY   EVERYBODY COME", Vector3(0, 6.75, -60.42), 0.0, 0.72, RED, false, 110.0)
	scrawl("everybody came", Vector3(3.6, 6.12, -60.41), -0.04, 0.42, DARK)
	for i in 24:
		_s.tri(Vector3(-8.2 + i * 0.7, 5.8, -60.5), Vector3(-7.6 + i * 0.7, 5.8, -60.5), Vector3(-7.9 + i * 0.7, 5.3, -60.5), [RED, GOLD, TEAL][i % 3])
		_s.tri(Vector3(-7.6 + i * 0.7, 5.8, -60.5), Vector3(-8.2 + i * 0.7, 5.8, -60.5), Vector3(-7.9 + i * 0.7, 5.3, -60.5), [RED, GOLD, TEAL][i % 3])
	lamp(Vector3(0, 5.0, -58.6), SODIUM, 1.4, 11.0)
	var loud := rng.randi() % 3
	car(1, Vector3(-15.5, 0, -52.6), 1.3, loud == 0)
	car(3, Vector3(14.0, 0, -50.0), -1.2, loud == 1)
	car(5, Vector3(4.6, 0, -53.4), 0.5, loud == 2)
	prop("semi", 0, Vector3(-24.5, 0, -56.2), PI / 2 + 0.1, 1.0, true, true)
	for p: Array in [["news_box", 0, -6.9, -47.0, PI], ["news_box", 1, -6.1, -47.0, PI], ["hydrant", 0, 6.8, -47.2, 0.0], ["bench_seat", 0, 11.2, -47.0, PI], ["sawhorse", 0, 19.5, -55.0, 0.5], ["sawhorse", 1, 21.4, -52.0, 1.2], ["cone", 0, 17.8, -56.6, 0.0], ["trash", 1, -21.5, -47.5, 0.3]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	bang(&"gas", Vector3(23.6, 0, -47.3))
	_stain(Vector3(-4.0, 0, -52.0), 1.6)
	lair(Vector3(-28.4, 0, -60.4))
	lair(Vector3(-28.6, 0, -48.0))
	roam(Vector3(-10, 0, -54), 4.0, 5)
	roam(Vector3(16, 0, -54), 4.0, 4)
	find(Vector3(-21.8, 0.02, -60.4), 0.4, ["ammo", "gadget"])
	scrap(Vector3(28.2, 0, -60.6), 15)


## Everybody stayed in their seats.
func _cinema() -> void:
	section("cinema")
	var out := Color(0.3, 0.16, 0.2)
	var inn := Color(0.36, 0.12, 0.15)
	house(-36, -104, -9, -62, 0.0, 6.0, out, inn, {"e": [[-73.4, -71.6, 0, 2.5, GOLD], [-69.4, -67.6, 0, 2.5, GOLD], [-98.6, -96.8, 0, 2.3, STEEL]]})
	slab(-36, -104, -9, -62, 0.02, Color(0.3, 0.1, 0.12), 0.1)
	tiles(-18.0, -75.9, -9.1, -62.1, 0.02, Color(0.42, 0.14, 0.14), Color(0.52, 0.36, 0.16), 1.1)
	slab(-36.2, -104.2, -8.8, -61.8, 6.25, Color(0.24, 0.23, 0.26), 0.3, Color(0.16, 0.12, 0.14))
	_door(20, Vector3(-9, 0, -73.4), Vector3(-9, 0, -71.6), GOLD.darkened(0.4), 1, true)
	_door(21, Vector3(-9, 0, -69.4), Vector3(-9, 0, -67.6), GOLD.darkened(0.4), 1, true)
	opening(Vector3(-9, 0, -73.4), Vector3(-9, 0, -71.6))
	opening(Vector3(-9, 0, -69.4), Vector3(-9, 0, -67.6))
	# Outside: the canopy
	box(Vector3(-7.4, 4.0, -70.5), Vector3(3.2, 1.1, 9.0), DARK)
	for i in 18:
		shine(Vector3(-5.78, 3.5, -74.7 + i * 0.5), Vector3(0.08, 0.08, 0.08), Color(1.0, 0.8, 0.4), 1.5)
		shine(Vector3(-5.78, 4.5, -74.7 + i * 0.5), Vector3(0.08, 0.08, 0.08), Color(1.0, 0.8, 0.4), 1.5)
	deco(Vector3(-5.84, 4.0, -70.5), Vector3(0.1, 0.84, 8.8), PAPER)
	sign_text("TONIGHT:  EVERYBODY DIES AT THE END", Vector3(-5.76, 4.14, -70.5), PI / 2, 0.34, DARK)
	sign_text("NO REFUNDS", Vector3(-5.76, 3.78, -70.5), PI / 2, 0.26, RED)
	_neon("PALACE", Vector3(-8.7, 6.9, -70.5), PI / 2, 1.9, Color(1.0, 0.5, 0.3), 2.6, 14.0)
	deco(Vector3(-8.86, 6.9, -70.5), Vector3(0.2, 2.2, 8.6), DARK)
	lamp(Vector3(-6.0, 3.0, -70.5), WARM, 1.5, 9.0)
	# The foyer
	wall_x(-76, -36, -9, 0.02, 5.8, inn, inn, [[-16.8, -15.0, 0, 2.4, GOLD], [-12.2, -10.4, 0, 2.4, GOLD]])
	wall_z(-18, -76, -62, 0.02, 5.8, inn, inn, [[-65.4, -63.6, 0, 2.3, GOLD]])
	for x: float in [-15.9, -11.3]:
		for side: float in [-1.0, 1.0]:
			_s.box(Vector3(x + side * 0.85, 1.25, -75.84), Vector3(0.3, 2.5, 0.16), inn.lightened(0.1), Vector2(0.7, 1))
	prop("popcorn", 0, Vector3(-14.6, 0.02, -62.8), PI, 1.1)
	prop("glass_case", 0, Vector3(-12.3, 0.02, -63.0), PI)
	prop("glass_case", 1, Vector3(-16.8, 0.02, -63.0), PI)
	sign_text("SNACKS", Vector3(-14, 3.0, -62.14), PI, 0.5, GOLD, true)
	sign_text("POPCORN (OLD)   2.00\nPOPCORN (OLDER)   1.00", Vector3(-14, 2.3, -62.14), PI, 0.24, PAPER)
	prop("hat_stand", 0, Vector3(-17.4, 0.02, -74.8))
	prop("stool", 0, Vector3(-9.9, 0.02, -75.0))
	for i in 3:
		_hang(Vector3(-17.84, 2.2, -68.0 - i * 2.4), PI / 2, 1.0, 1.4, [TEAL, CORAL, SAND][i], [DARK, NAVY, PLUM][i], GOLD)
	_bulb(Vector3(-13.5, 5.6, -66.5), WARM, 2.0, 8.5, false, 0.8)
	_bulb(Vector3(-13.5, 5.6, -73.0), WARM, 1.6, 8.0, true, 0.8)
	_stain(Vector3(-13.2, 0.03, -70.0), 1.1)
	roam(Vector3(-13.5, 0, -68.5), 2.4, 3)
	find(Vector3(-12.6, 1.02, -63.0), 0.3, ["medical"])
	scrap(Vector3(-9.8, 0.02, -62.9), 10)
	# The office, and the stairs to the man with the film
	for p: Array in [["desk", 0, -21.0, -62.9, 0.0], ["file_box", 0, -24.0, -62.7, 0.0], ["file_box", 1, -24.7, -62.7, 0.0], ["chair", 0, -21.0, -64.2, PI], ["boxes", 1, -19.1, -71.5, 0.2], ["reel", 0, -19.3, -74.8, 0.3]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4])
	_bulb(Vector3(-22, 5.6, -67), Color(0.6, 1.0, 0.7), 1.5, 8.5)
	stairs(Vector3(-25.5, 0.02, -74.9), Vector3(-31.6, 3.2, -74.9), 1.9, WOOD)
	rail(Vector3(-25.5, 0.02, -73.95), Vector3(-31.6, 3.2, -73.95), GOLD)
	slab(-35.9, -75.9, -31.6, -62.1, 3.2, WOOD.darkened(0.2), 0.2)
	rail(Vector3(-31.6, 3.2, -73.9), Vector3(-31.6, 3.2, -62.2), GOLD)
	wall_z(-26.5, -73.8, -62, 0.02, 3.0, inn, inn)
	prop("projector", 0, Vector3(-33.6, 3.2, -74.6), 0.0)
	prop("reel", 1, Vector3(-35.0, 3.2, -72.0), 0.6, 0.8)
	prop("stool", 0, Vector3(-32.6, 3.2, -73.4))
	prop("cot", 0, Vector3(-35.1, 3.2, -66.0), 0.0)
	_bulb(Vector3(-33.8, 5.9, -68.0), WARM, 1.2, 6.0, true)
	note(Vector3(-32.6, 3.86, -73.4), 0.7, "Projectionist's log", "Ran the last reel Friday night, full house.\n\nLights came up and nobody moved. I said good night. Nobody moved. One fella in row G turned round and looked at me like I owed him money.\n\nI've been running it ever since. They don't get up as long as it's playing.\n\nDo NOT turn it off.")
	find(Vector3(-35.0, 3.22, -63.4), 0.3, ["gun", "gadget"])
	find(Vector3(-20.6, 0.82, -62.9), 0.3, ["small", "ammo"])
	scrap(Vector3(-33.0, 3.2, -62.9), 15)
	lair(Vector3(-29.2, 0, -64.0))
	# The big room
	for r in 7:
		var z := -79.6 - r * 2.0
		for side in 2:
			var x0 := -34.0 if side == 0 else -21.2
			for i in 4:
				prop("cinema_seats", r + i, Vector3(x0 + 1.2 + i * 2.4, 0.02, z), 0.0, 1.0, false)
			block(Vector3(x0 + 4.8, 0.5, z + 0.08), Vector3(9.5, 1.0, 0.5), 0.0, Build.THINGS)
	wall_x(-100, -36, -9, 0.02, 5.8, inn, inn, [[-35.4, -34.0, 0, 2.2]])
	shine(Vector3(-21.5, 3.2, -99.8), Vector3(17.5, 4.4, 0.06), Color(0.62, 0.68, 0.75), 0.34)
	sign_text("THE MANAGEMENT ASKS\nTHAT YOU REMAIN SEATED", Vector3(-21.5, 3.3, -99.72), 0.0, 0.95, Color(0.16, 0.18, 0.24), false, 70.0)
	lamp(Vector3(-21.5, 3.6, -95.6), Color(0.72, 0.82, 1.0), 1.5, 15.0, true)
	for x: float in [-34.7, -31.4, -11.6, -10.0]:                       # curtains: one of them hides more than a wall
		_s.box(Vector3(x, 2.6, -99.72), Vector3(1.7, 5.2, 0.14), RED.darkened(0.45), Vector2(0.96, 1))
		for i in 4:
			_s.box(Vector3(x - 0.6 + i * 0.4, 2.6, -99.62), Vector3(0.16, 5.2, 0.1), RED.darkened(0.3))
	_bulb(Vector3(-22.6, 0.5, -93.6), Color(1.0, 0.6, 0.3), 0.7, 4.0)
	_bulb(Vector3(-22.6, 0.5, -78.0), Color(1.0, 0.6, 0.3), 0.7, 4.0)
	for p: Vector3 in [Vector3(-30, 0, -84.5), Vector3(-15, 0, -82.5), Vector3(-28, 0, -88.5), Vector3(-16, 0, -88.5)]:
		roam(p, 1.6, 4, &"sit")
	roam(Vector3(-22.3, 0, -96), 2.2, 3)
	find(Vector3(-34.9, 0.05, -95.2), 0.3, ["ammo", "medical"])
	# Two doors out; one has a soda machine in front of it
	sign_text("EXIT", Vector3(-9.2, 2.75, -97.7), -PI / 2, 0.34, Color(0.4, 1.0, 0.5), true)
	_bulb(Vector3(-9.6, 3.4, -97.7), Color(0.4, 1.0, 0.5), 1.0, 5.0)
	_door(22, Vector3(-9, 0, -98.6), Vector3(-9, 0, -96.8), STEEL)
	opening(Vector3(-9, 0, -98.6), Vector3(-9, 0, -96.8))
	if left_exit:
		prop("vending", 0, Vector3(-9.9, 0.02, -93.6), PI / 2)
	else:
		prop("vending", 2, Vector3(-9.9, 0.02, -94.4), PI / 2 + 0.3)
		prop("trash", 1, Vector3(-11.2, 0.02, -98.0), 0.4)
	# Behind the screen
	prop("table", 1, Vector3(-28.0, 0.02, -102.0), 0.1)
	for i in 3:
		prop("doll_stand", 0, Vector3(-24.0 + i * 2.0, 0.02, -102.6))
		var d := MeshInstance3D.new()
		d.mesh = People.doll(i)
		d.position = Vector3(-24.0 + i * 2.0, 0.02, -102.6)
		d.rotation.y = PI + 0.3 * (i - 1)
		add_child(d)
	prop("cot", 0, Vector3(-31.0, 0.02, -102.6), PI / 2)
	prop("lantern", 1, Vector3(-28.4, 0.8, -102.0), 0.0, 0.45, false)
	lamp(Vector3(-28.0, 2.2, -102.0), WARM, 1.4, 6.0)
	scrawl("best seat in the house.\nthey can't see me and I can't see the movie.", Vector3(-29.0, 1.9, -103.86), 0.0, 0.2, PAPER)
	find(Vector3(-27.6, 0.82, -101.9), 0.5, ["medical"], true)
	find(Vector3(-21.0, 0.05, -101.4), 0.5, ["gun"], true)
	find(Vector3(-16.0, 0.05, -102.4), 0.5, ["gadget"], true)
	scrap(Vector3(-11.0, 0.02, -102.6), 30)
	secret(AABB(Vector3(-36, 0, -104), Vector3(27, 4, 3.9)), "Behind the screen")
	floors.append([AABB(Vector3(-36, -0.2, -104), Vector3(27, 7, 42)), "wood"])


func _tooth_and_tan() -> void:
	section("tan")
	var inn := Color(0.72, 0.74, 0.76)
	# The long house on the east side, with one door that still opens
	wall_z(9, -84, -58, 0.0, 5.0, inn, Color(0.44, 0.5, 0.5), [[-75.4, -72.0, 0.8, 2.8, CREAM], [-70.6, -68.8, 0, 2.4, CREAM]])
	wall_x(-58, 9, 30, 0.0, 5.0, BRICK, BRICK)
	wall_x(-62, 9, 22, 0.02, 4.7, inn, inn)
	wall_x(-77, 9, 22, 0.02, 4.7, inn, inn)
	wall_z(22, -77, -62, 0.02, 4.7, inn, inn)
	slab(9, -77, 22, -62, 0.02, CONC, 0.1)
	tiles(9.1, -76.9, 21.9, -62.1, 0.02, PAPER, Color(0.62, 0.76, 0.76), 0.9)
	pane(Vector3(9, 1.8, -73.7), Vector2(3.4, 2.0), PI / 2)
	_door(23, Vector3(9, 0, -70.6), Vector3(9, 0, -68.8), CREAM, 1, true)
	opening(Vector3(9, 0, -70.6), Vector3(9, 0, -68.8))
	_neon("TOOTH & TAN", Vector3(8.8, 3.7, -69.8), -PI / 2, 0.8, Color(0.8, 0.5, 1.0), 2.0, 10.0)
	sign_text("DENTIST   TANNING   ONE RECEIPT", Vector3(8.8, 3.1, -71.0), -PI / 2, 0.28, PAPER, true, 50.0)
	wall_z(14.5, -77, -62, 0.02, 4.7, inn, inn, [[-67.4, -65.6, 0, 2.3, CREAM], [-74.6, -72.8, 0, 2.3, CREAM]])
	wall_x(-69.6, 14.5, 22, 0.02, 4.7, inn, inn)
	for i in 3:
		prop("chair", 0, Vector3(9.8 + i * 1.1, 0.02, -62.8), 0.0)
	prop("desk", 0, Vector3(12.0, 0.02, -71.6), 0.0)
	prop("fan", 0, Vector3(13.8, 0.02, -76.2), -0.6)
	_hang(Vector3(14.36, 2.1, -70.4), -PI / 2, 1.1, 0.9, CORAL, GOLD)
	sign_text("YOU DON'T HAVE TO FLOSS ALL OF THEM.\nJUST THE ONES YOU WANT TO KEEP.", Vector3(11.8, 2.7, -62.14), PI, 0.2, NAVY)
	_bulb(Vector3(11.8, 4.5, -66), COLD, 1.7, 7.5, false, 1.4)
	_bulb(Vector3(11.8, 4.5, -74), COLD, 1.4, 7.0, true, 1.4)
	# Teeth
	prop("barber_chair", 1, Vector3(18.0, 0.02, -65.4), 0.3)
	prop("lamp", 0, Vector3(16.6, 0.02, -63.0), 0.0, 0.6, false)
	prop("sink", 0, Vector3(21.4, 0.02, -64.4), PI / 2)
	prop("cabinet_file", 1, Vector3(18.2, 0.02, -69.2), PI, 0.9)
	for i in 14:
		_s.box(Vector3(18.0 + _s.rand(-0.9, 0.9), 0.05, -66.3 + _s.rand(-0.6, 0.6)), Vector3(0.05, 0.05, 0.05), PAPER, Vector2(0.6, 0.6))
	_stain(Vector3(18.0, 0.03, -66.2), 0.9)
	_bulb(Vector3(18.0, 4.5, -66), COLD, 1.8, 7.0)
	scrawl("he said it wouldn't hurt", Vector3(21.86, 1.9, -66.8), -PI / 2, 0.24)
	# Tan
	for i in 2:
		var z := -71.9 - i * 2.6
		box(Vector3(18.6, 0.4, z), Vector3(2.3, 0.8, 1.0), Color(0.8, 0.8, 0.78), Build.THINGS)
		shine(Vector3(18.6, 0.84, z), Vector3(2.1, 0.05, 0.8), Color(0.55, 0.4, 1.0), 1.1)
		_s.box(Vector3(18.6, 1.5, z + 0.5), Vector3(2.3, 0.16, 1.0), Color(0.8, 0.8, 0.78), Vector2.ONE, Vector3(-1.0, 0, 0))
	lamp(Vector3(18.6, 1.6, -73.2), Color(0.6, 0.4, 1.0), 2.2, 7.5)
	sign_text("20 MINUTES MAX", Vector3(21.84, 2.4, -73.2), -PI / 2, 0.26, RED)
	scrawl("it's been 5 weeks", Vector3(21.84, 2.05, -73.2), -PI / 2, 0.24)
	closet(Vector3(21.3, 0.02, -76.1), PI / 2 + PI, Color(0.5, 0.42, 0.56))
	find(Vector3(21.4, 1.0, -64.4), 0.3, ["medical"], true)
	find(Vector3(12.2, 0.82, -71.6), 0.3, ["small", "gadget"])
	find(Vector3(15.3, 0.05, -76.3), 0.3, ["ammo", "gun"])
	scrap(Vector3(21.3, 0.02, -70.5), 15)
	lair(Vector3(21.2, 0, -62.9))
	roam(Vector3(18.0, 0, -67.4), 1.2, 2)
	roam(Vector3(11.5, 0, -73.5), 1.6, 2)
	floors.append([AABB(Vector3(9, -0.2, -77), Vector3(13, 4, 15)), "concrete"])


func _street() -> void:
	section("main", true)
	ground(-9, -118, 9, -62, 0.0, ROAD, 0.03)
	_lines(0, -117, -62, 0.0)
	section("main_kerb")
	for x: float in [-7.4, 7.4]:
		deco(Vector3(x, 0.05, -90), Vector3(3.2, 0.1, 56), CONC.darkened(0.15))
		deco(Vector3(x - signf(x) * 1.6, 0.05, -90), Vector3(0.16, 0.12, 56), CONC)
	wall_z(-9, -118, -104, 0.0, 7.0, NAVY, BRICK)
	wall_z(9, -118, -88, 0.0, 5.0, BRICK, GREEN)
	# Fronts, and what became of the people behind them
	for p: Array in [[-107.5, "BAIL BONDS\nDON'T RUN", CORAL, -1], [-113.5, "PSYCHIC\nclosed due to unforeseen events", PLUM, -1], [-92.5, "SHOES", TEAL, 1], [-99.5, "LARRY'S TAXES\n& TAXIDERMY", SAND, 1], [-107.0, "CANDLES", CORAL, 1], [-113.6, "GUITARS  GUNS  GOSPEL", NAVY, 1], [-80.5, "BRIDAL\nno returns", CREAM, 1]]:
		var side: float = p[3]
		var x := 9.0 * side
		var yaw := -PI / 2 * side
		deco(Vector3(x - side * 0.16, 3.6, p[0]), Vector3(0.2, 1.3, 5.4), (p[2] as Color).darkened(0.35))
		sign_text(p[1], Vector3(x - side * 0.3, 3.6, p[0]), yaw, 0.4 if not "\n" in p[1] else 0.28, PAPER)
		deco(Vector3(x - side * 0.9, 2.85, p[0]), Vector3(1.5, 0.07, 5.2), p[2])
		if absi(int(p[0])) % 2:
			prop("shutter", 1, Vector3(x - side * 0.2, 0, p[0]), yaw, 1.0, false)
		else:
			deco(Vector3(x - side * 0.14, 1.55, p[0]), Vector3(0.06, 1.9, 3.6), Color(0.16, 0.2, 0.24))
			for i in 3:
				_s.box(Vector3(x - side * 0.19, 1.3 + i * 0.3, p[0] - 1.0 + i), Vector3(0.03, 0.2, 2.6), WOOD.darkened(0.2), Vector2.ONE, Vector3(0.3 - i * 0.25, 0, 0))
	for z: float in [-66.0, -82.0, -98.0, -112.0]:
		for x: float in [-6.0, 6.0]:
			if z == -66.0 and x < 0.0:
				continue
			_s.rod(Vector3(x, 0, z), Vector3(x, 4.4, z), 0.07, DARK, 6)
			_s.box(Vector3(x, 4.5, z), Vector3(0.36, 0.3, 0.36), DARK, Vector2(1.3, 1.3))
	for p: Array in [[6.0, -66.0, false], [-6.0, -82.0, true], [6.0, -98.0, false], [-6.0, -112.0, true]]:
		_bulb(Vector3(p[0], 4.3, p[1]), SODIUM, 2.2, 10.5, p[2])
	var loud := rng.randi() % 4
	car(0, Vector3(3.6, 0, -72.4), 0.2, loud == 0)
	car(4, Vector3(-3.4, 0, -79.0), -0.25, loud == 1)
	car(2, Vector3(3.9, 0, -101.5), PI - 0.3, loud == 2)
	car(5, Vector3(-3.3, 0, -109.4), 0.9, loud == 3)
	for p: Array in [["bench_seat", 0, 7.9, -78.4, PI / 2], ["hydrant", 0, 6.4, -84.0, 0.0], ["news_box", 1, -8.3, -80.6, -PI / 2], ["trash", 0, 7.9, -95.4, 0.7], ["bin", 1, -8.2, -106.0, 0.0], ["boxes", 1, 8.0, -104.4, 0.4], ["suitcase", 2, -1.2, -74.6, 0.8], ["body_bag", 0, -7.4, -86.8, 0.1], ["body_bag", 0, -6.3, -86.9, 0.05], ["body_bag", 0, -6.9, -87.9, 1.4]]:
		prop(p[0], p[1], Vector3(p[2], 0.1 if absf(p[2]) > 5.9 else 0.0, p[3]), p[4])
	_stain(Vector3(1.0, 0, -76.0), 1.6)
	_stain(Vector3(-4.6, 0, -101.0), 1.5)
	bang(&"barrel", Vector3(-7.6, 0.1, -101.6))
	roam(Vector3(0, 0, -72), 4.5, 5)
	roam(Vector3(0, 0, -84), 3.0, 3, &"feed")
	roam(Vector3(0, 0, -101), 4.5, 5)
	roam(Vector3(0, 0, -112), 4.5, 4)
	find(Vector3(-7.9, 0.12, -115.6), 0.3, ["ammo", "medical"])
	scrap(Vector3(8.2, 0.1, -89.2), 10)
	scrawl("DON'T TRUST THE ONES\nTHAT SAY HEY", Vector3(-8.86, 1.9, -116.0), PI / 2, 0.28)
	boss(Vector3(0, 0, -114.5), PI)


## Anybody who walks through it is measured, and it doesn't like what it finds.
func _checkpoint() -> void:
	section("checkpoint")
	row("twall", Vector3(-9, 0, -90), Vector3(-1.5, 0, -90), 2.0, 5.0, 0.6)
	row("twall", Vector3(1.5, 0, -90), Vector3(9, 0, -90), 2.0, 5.0, 0.6)
	prop("scanner", 0, Vector3(0, 0, -90), 0.0, 1.0, false)
	for x: float in [-1.35, 1.35]:
		block(Vector3(x, 1.5, -90), Vector3(0.34, 3.0, 1.0))
	block(Vector3(0, 4.0, -90), Vector3(3.0, 2.0, 0.6))
	deco(Vector3(0, 4.1, -90), Vector3(3.0, 2.1, 0.5), CONC.darkened(0.1))
	sign_text("PULSE CHECK", Vector3(0, 4.3, -89.72), 0.0, 0.5, PAPER, false, 80.0)
	sign_text("PLEASE HAVE ONE READY", Vector3(0, 3.75, -89.72), 0.0, 0.24, GOLD, false, 50.0)
	for z: float in [-89.3, -90.7]:
		_scan_lights.append(Build.lamp_light(self, Vector3(0, 2.3, z), Color(1.0, 0.25, 0.15), 1.5, 6.0))
	# The man with the switch has gone home, in a way
	house(5.4, -88.9, 8.7, -85.4, 0.1, 2.7, Color(0.7, 0.7, 0.64), CREAM, {"w": [[-88.0, -86.3, 0, 2.2, STEEL]], "s": [[6.2, 7.9, 1.0, 2.0, STEEL]]})
	deco(Vector3(7.05, 2.88, -87.15), Vector3(3.7, 0.16, 3.9), STEEL.darkened(0.2))
	block(Vector3(7.05, 2.88, -87.15), Vector3(3.7, 0.16, 3.9))
	prop("breaker", 0, Vector3(8.48, 1.5, -87.2), PI / 2, 1.0, false)
	prop("stool", 0, Vector3(7.6, 0.1, -88.2))
	_bulb(Vector3(7.0, 2.72, -87.2), COLD, 1.3, 4.5)
	_cut = Thing.make(self, Vector3(8.0, 0.3, -87.2), "Cut the power", "cut", [], 1.8, 2.0)
	_cut.sub = "The scanner goes quiet."
	_cut.mark = 1.2
	note(Vector3(7.6, 0.78, -88.2), 0.5, "Notice to checkpoint staff", "The arch rings for anyone without a pulse. It also rings for pacemakers, big belt buckles and Darrell.\n\nIf it rings, do NOT go and look. Step into the booth, switch it off and pray.\n\nDarrell: take off the buckle.")
	row("sandbags", Vector3(-7.6, 0, -84.6), Vector3(-3.4, 0, -84.0), 2.0, 0.95, 0.6)
	prop("flood", 0, Vector3(-8.0, 0.1, -88.6), 0.6)
	prop("jersey", 0, Vector3(-3.0, 0, -87.2), 0.3)
	prop("jersey", 1, Vector3(3.1, 0, -86.2), -0.4)
	sign_text("STOP. STRIP TO THE WAIST.\nBE COOL ABOUT IT.", Vector3(-5.2, 2.3, -89.66), 0.0, 0.34, RED)


func _east_roofs() -> void:
	section("east_roof", true)
	var tar := Color(0.27, 0.27, 0.29)
	slab(9, -84, 30, -58, 5.25, tar, 0.25, Color(0.6, 0.6, 0.56))
	slab(9, -118, 30, -88, 5.25, tar, 0.25, Color(0.6, 0.6, 0.56))
	section("east_roof_top")
	wall_x(-84, 9, 30, 0.0, 5.0, BRICK, BRICK)
	wall_x(-88, 9, 30, 0.0, 5.0, BRICK, BRICK)
	wall_z(30, -118, -58, 5.25, 3.0, BRICK, BRICK)
	slab(9, -88, 30, -84, 0.0, CONC.darkened(0.3), 0.3)
	lair(Vector3(24, 0, -86))
	# Up: what the painters left
	stairs(Vector3(26.0, 0, -57.0), Vector3(16.6, 5.25, -57.0), 1.6, WOOD, true)
	slab(14.0, -58.1, 16.6, -56.1, 5.25, WOOD, 0.14)
	rail(Vector3(14.0, 5.25, -56.15), Vector3(16.6, 5.25, -56.15), STEEL)
	rail(Vector3(26.0, 0, -56.15), Vector3(16.6, 5.25, -56.15), STEEL)
	for x: float in [14.1, 16.5, 20.0]:
		_s.rod(Vector3(x, 0, -56.2), Vector3(x, 5.2 if x < 17 else 3.0, -56.2), 0.05, STEEL, 5)
	scrawl("UP HERE", Vector3(27.4, 1.9, -57.86), 0.0, 0.5, PAPER)
	lamp(Vector3(26.4, 2.6, -56.4), SODIUM, 1.2, 6.0)
	# Across
	if roofs_open:
		for x: float in [17.4, 17.9, 18.4]:
			_s.box(Vector3(x, 5.3, -86), Vector3(0.44, 0.08, 5.4), WOOD.darkened(_s.rand(0, 0.25)), Vector2.ONE, Vector3(0, _s.rand(-0.03, 0.03), 0))
		block(Vector3(17.9, 5.26, -86), Vector3(1.6, 0.14, 5.4))
	else:
		for i in 3:
			_s.box(Vector3(17.4 + i * 0.6, 2.4, -85.4 - i * 0.4), Vector3(0.44, 0.08, 5.6), WOOD.darkened(0.1 * i), Vector2.ONE, Vector3(0.95, 0.1 * i, 0))
		scrawl("WAS a bridge", Vector3(19.6, 5.32, -83.4), 0.0, 0.3, PAPER).rotation.x = -PI / 2
	for w: Array in [[-71.0, 26.0], [-103.0, 30.0]]:
		box(Vector3(9.0, 5.5, w[0]), Vector3(0.3, 0.5, w[1] - (8.0 if w[0] < -100.0 else 0.0)), BRICK.darkened(0.2), Build.THINGS)
	for p: Array in [["vent", 0, 14.0, -66.0, 0.0], ["vent", 1, 24.0, -74.0, 0.0], ["vent", 0, 22.0, -98.0, 0.3], ["ac", 0, 26.6, -64.0, 0.2], ["sat_dish", 0, 11.0, -81.6, 2.0], ["cot", 1, 27.0, -92.0, 0.1], ["bedroll", 0, 25.4, -91.0, 0.4], ["cooler", 1, 24.0, -90.4, 0.5], ["lounger", 1, 12.0, -95.0, 1.2], ["skylight", 0, 15.0, -73.0, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 5.25, p[3]), p[4], 1.15 if p[0] == "ac" else 1.0)
	lamp(Vector3(26.0, 7.0, -92.0), WARM, 1.0, 6.5)
	scrawl("DAY 9: they don't look up.\nDAY 12: one of them looked up.", Vector3(29.86, 7.0, -92.0), -PI / 2, 0.24, PAPER)
	find(Vector3(28.4, 5.27, -80.0), 0.3, ["gun", "ammo"])
	find(Vector3(26.2, 5.27, -90.2), 0.3, ["medical", "gadget"], roofs_open)
	scrap(Vector3(28.8, 5.25, -60.2), 15)
	scrap(Vector3(28.6, 5.25, -116.4), 20)
	lair(Vector3(28.6, 5.25, -69.6))
	lair(Vector3(28.4, 5.25, -108.0))
	roam(Vector3(20, 5.25, -78), 3.0, 3)
	roam(Vector3(18, 5.25, -104), 3.5, 3)
	drops.append(AABB(Vector3(2, -0.2, -118), Vector3(7.5, 6.5, 60)))
	drop_link(Vector3(9.8, 5.25, -115.5), Vector3(7.4, 0.1, -115.5))
	# Down the far end, over a van and into the square
	prop("truck", 1, Vector3(14.0, 0, -121.4), PI / 2, 1.0, true, true)
	drops.append(AABB(Vector3(9, -0.2, -125), Vector3(16, 6.5, 7.5)))
	drop_link(Vector3(14.0, 5.25, -117.4), Vector3(14.0, 0.0, -124.6))

# --- The square --------------------------------------------------------------------------------------------------------------------------------------------

func _plaza() -> void:
	section("square", true)
	ground(-30, -172, 30, -118, 0.0, [Color(0.34, 0.33, 0.33), Color(0.37, 0.36, 0.35), Color(0.3, 0.3, 0.31)], 0.02)
	_lines(0, -171, -119, 0.0)
	section("square_walls")
	wall_x(-118, -30, -9, 0.0, 7.0, BRICK, BRICK)
	wall_x(-118, 9, 30, 0.0, 5.0, GREEN, BRICK)
	wall_z(-30, -134, -118, 0.0, 7.0, SAND.darkened(0.15), BRICK)
	wall_z(-30, -172, -160, 0.0, 7.0, PLUM, BRICK, [[-170.0, -166.0, 0, 3.4, BRICK]])
	wall_z(30, -134, -118, 0.0, 7.0, BRICK, NAVY)
	wall_z(30, -172, -156, 0.0, 7.0, BRICK, CREAM.darkened(0.2), [[-164.5, -160.5, 0, 3.4, BRICK]])
	wall_x(-172, -30, -8, 0.0, 7.0, BRICK, CORAL.darkened(0.35))
	wall_x(-172, 8, 30, 0.0, 7.0, BRICK, TEAL.darkened(0.35))
	# Two dark corners they come out of
	for p: Array in [[-38.0, -30.0, -170.2, -165.8], [30.0, 38.0, -164.7, -160.3]]:
		ground(p[0], p[2], p[1], p[3], 0.0, ROAD)
		wall_x(p[2], p[0], p[1], 0.0, 5.0, BRICK, BRICK)
		wall_x(p[3], p[0], p[1], 0.0, 5.0, BRICK, BRICK)
		wall_z(p[0] if p[0] < 0.0 else p[1], p[2], p[3], 0.0, 5.0, BRICK, BRICK)
		var x: float = -36.6 if p[0] < 0.0 else 36.6
		box(Vector3(x * 0.92, 1.1, (p[2] + p[3]) * 0.5), Vector3(1.0, 2.2, 2.4), Color(0.25, 0.36, 0.3))
		lair(Vector3(x, 0, (p[2] + p[3]) * 0.5))
	# The bandstand
	for i in 8:
		var a := TAU * i / 8.0 + PI / 8
		var q := Vector3(cos(a), 0, sin(a))
		_s.rod(Vector3(10, 0.8, -136) + q * 3.5, Vector3(10, 3.7, -136) + q * 3.5, 0.07, PAPER, 5)
		if i != 1 and i != 2:
			var b := TAU * (i + 1) / 8.0 + PI / 8
			rail(Vector3(10, 0.8, -136) + q * 3.5, Vector3(10, 0.8, -136) + Vector3(cos(b), 0, sin(b)) * 3.5, PAPER, 0.8)
	_s.loft([[Vector3(10, 0, -136), 4.0, 4.0, CONC], [Vector3(10, 0.8, -136), 4.0, 4.0, WOOD]], 8, false, true, PI / 8)
	_s.loft([[Vector3(10, 3.7, -136), 4.5, 4.5, RED.darkened(0.2)], [Vector3(10, 5.3, -136), 0.4, 0.4, RED.darkened(0.3)], [Vector3(10, 5.9, -136), 0.1, 0.1, GOLD]], 8, true, true, PI / 8)
	block(Vector3(10, 0.4, -136), Vector3(7.2, 0.8, 3.2))
	block(Vector3(10, 0.4, -136), Vector3(3.2, 0.8, 7.2))
	block(Vector3(10, 0.4, -136), Vector3(5.6, 0.8, 5.6))
	stairs(Vector3(10, 0, -130.6), Vector3(10, 0.8, -132.3), 2.6, CONC)
	prop("podium", 0, Vector3(10, 0.8, -138.2), PI)
	prop("chair", 0, Vector3(8.4, 0.8, -134.8), 2.0)
	prop("chair", 0, Vector3(12.0, 0.8, -136.4), -2.4)
	lamp(Vector3(10, 3.3, -136), WARM, 1.6, 8.5)
	for i in 8:
		shine(Vector3(10 + cos(TAU * i / 8.0) * 4.1, 3.72, -136 + sin(TAU * i / 8.0) * 4.1), Vector3(0.1, 0.1, 0.1), [Color(1.0, 0.75, 0.35), Color(1.0, 0.4, 0.5), Color(0.45, 0.9, 0.9)][i % 3], 1.5)
	scrawl("UNDER THE BAND", Vector3(10.0, 0.45, -139.92), PI, 0.24, DARK)
	# The founder
	prop("statue", 0, Vector3(-8.5, 0, -136.0), PI, 1.15, true, true)
	sign_text("EZRA T. HAMM\nFOUNDED THIS PLACE. SORRY.", Vector3(-8.5, 1.27, -135.03), 0.0, 0.16, PAPER)
	lamp(Vector3(-8.5, 1.0, -133.6), COLD, 1.0, 6.5)
	# The fair
	for p: Array in [[-21.0, -150.0, 1.45, 0], [-20.0, -156.0, 1.7, 1], [20.0, -152.0, -1.5, 2], [22.0, -129.0, -2.6, 0]]:
		prop("stall", p[3], Vector3(p[0], 0, p[1]), p[2], 1.15)
	for p: Array in [[Vector3(-21.0, 3.3, -150.0), 1.45 + PI, "HAM ON A STICK"], [Vector3(-20.0, 3.3, -156.0), 1.7 + PI, "HAM OFF A STICK"], [Vector3(20.0, 3.3, -152.0), -1.5 + PI, "DUNK THE MAYOR"]]:
		sign_text(p[2], p[0], p[1], 0.42, GOLD, false, 60.0)
	_bulb(Vector3(-20.6, 2.7, -150.0), WARM, 1.7, 8.0, true)
	_bulb(Vector3(19.4, 2.7, -152.0), Color(1.0, 0.5, 0.45), 1.7, 8.0)
	box(Vector3(23.4, 0.9, -148.0), Vector3(2.0, 1.8, 2.0), Color(0.2, 0.32, 0.4), Build.WALLS)           # the mayor is in there
	deco(Vector3(23.4, 1.82, -148.0), Vector3(1.8, 0.04, 1.8), Color(0.2, 0.05, 0.05))
	for p: Array in [["table", 1, -14.0, -152.0, 0.2], ["table", 0, -13.0, -157.4, 1.3], ["chair", 0, -12.4, -151.4, 2.0], ["chair", 0, -15.6, -152.6, -1.0], ["cooler", 0, -18.4, -147.6, 0.3], ["porta", 0, -28.6, -121.0, -PI / 2], ["porta", 1, -28.6, -122.8, -PI / 2], ["porta", 0, -28.6, -124.6, -PI / 2],
			["bench_seat", 0, -14.0, -128.6, 0.0], ["bench_seat", 0, -3.4, -124.4, -PI / 2], ["hay", 0, 14.6, -158.0, 0.3], ["hay", 0, 16.2, -159.0, 1.1], ["hay", 0, 15.5, -161.2, 0.0], ["generator", 0, 26.0, -169.6, 0.0], ["bin", 0, -11.0, -147.0, 0.0], ["trash", 1, 4.8, -126.4, 0.5], ["sawhorse", 0, -6.8, -169.6, 0.2], ["sawhorse", 1, 6.8, -169.8, -0.2], ["barrel", 0, 27.9, -139.0 + 14, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4], 1.0, true, p[0] == "porta")
	prop("truck", 0, Vector3(21.0, 0, -139.0), PI, 1.0, true, true)                                          # left the grill on
	lamp(Vector3(18.6, 2.6, -139.0), WARM, 1.7, 8.0, true)
	for p: Array in [[-3.0, -131.0], [4.4, -147.0], [-12.0, -163.0], [13.0, -148.6], [-25.0, -141.0]]:
		_s.rod(Vector3(p[0], 0, p[1]), Vector3(p[0], 4.4, p[1]), 0.07, DARK, 6)
		_s.box(Vector3(p[0], 4.5, p[1]), Vector3(0.36, 0.3, 0.36), DARK, Vector2(1.3, 1.3))
	_bulb(Vector3(4.4, 4.3, -147.0), SODIUM, 2.0, 10.0)
	_bulb(Vector3(-12.0, 4.3, -163.0), SODIUM, 2.0, 10.0, true)
	for i in 9:                                                      # who sat where
		prop("chair", 0, Vector3(5.6 + (i % 3) * 1.1 + _s.rand(-0.2, 0.2), 0, -128.6 + (i / 3) * 1.2), PI + _s.rand(-0.5, 0.5)) if i not in [2, 6] else prop("chair", 1, Vector3(4.0 + i, 0, -127.0), i)
	for i in 60:                                                     # what they threw
		_s.box(Vector3(_s.rand(-26, 26), 0.03, _s.rand(-168, -122)), Vector3(0.13, 0.008, 0.13), _s.pick([RED, GOLD, TEAL, PAPER]), Vector2.ONE, Vector3(0, _s.rand(0, 3), 0))
	var loud := rng.randi() % 3
	car(1, Vector3(-22.0, 0, -165.0), 0.5, loud == 0)
	car(3, Vector3(21.5, 0, -165.5), -0.8, loud == 1)
	car(0, Vector3(-22.6, 0, -131.0), 1.5, loud == 2)
	bang(&"gas", Vector3(-17.9, 0, -158.4))
	bang(&"gas", Vector3(18.4, 0, -154.6))
	bang(&"barrel", Vector3(7.6, 0, -166.0))
	# Strings of flags over all of it
	for l: Array in [[Vector3(-29.8, 6.4, -128), Vector3(10, 5.6, -136)], [Vector3(29.8, 6.4, -128), Vector3(10, 5.6, -136)], [Vector3(-29.8, 6.4, -162), Vector3(10, 5.6, -136)], [Vector3(-7.8, 6.5, -172), Vector3(7.8, 6.5, -172)]]:
		var n := int((l[0] as Vector3).distance_to(l[1]) / 1.1)
		for i in n:
			var a: Vector3 = (l[0] as Vector3).lerp(l[1], float(i) / n) - Vector3(0, sin(PI * i / n) * 1.2, 0)
			var b: Vector3 = (l[0] as Vector3).lerp(l[1], float(i + 1) / n) - Vector3(0, sin(PI * (i + 1) / n) * 1.2, 0)
			_s.rod(a, b, 0.01, DARK, 3)
			var mid := (a + b) * 0.5
			var c: Color = [RED, GOLD, TEAL][i % 3]
			_s.tri(a.lerp(b, 0.2), a.lerp(b, 0.8), mid - Vector3(0, 0.5, 0), c)
			_s.tri(a.lerp(b, 0.8), a.lerp(b, 0.2), mid - Vector3(0, 0.5, 0), c)
	_stain(Vector3(3, 0, -129), 1.9)
	_stain(Vector3(-16, 0, -140), 1.6)
	note(Vector3(-13.9, 0.85, -152.0), 0.4, "Founders' Day: order of the parade", "1. Mayor (if he's feeling better)\n2. Miss County Ham, on the float\n3. The Grand Marshal, on foot, in the HAT. He has the only keys to the float and he is NOT to be trusted with them.\n4. Fire truck\n5. Horses. Then a man with a shovel.")
	roam(Vector3(-16, 0, -140), 5.0, 6)
	roam(Vector3(18, 0, -140), 4.5, 4)
	roam(Vector3(-4, 0, -162), 5.0, 6)
	roam(Vector3(20, 0, -158), 3.5, 3)
	roam(Vector3(-20, 0, -152), 2.6, 3, &"feed")
	find(Vector3(-13.0, 0.85, -157.4), 0.3, ["medical", "gadget"])
	find(Vector3(-27.2, 0.02, -133.0), 0.3, ["ammo", "gun"])
	find(Vector3(27.4, 0.02, -121.0), 0.3, ["ammo", "small"])
	find(Vector3(8.6, 0.82, -138.0), 0.3, ["medical"])
	scrap(Vector3(28.2, 0, -131.6), 15)
	scrap(Vector3(-28.0, 0, -163.0), 15)
	lair(Vector3(28.4, 0, -119.6))
	lair(Vector3(-28.9, 0, -127.0))
	ammo_pile(Vector3(25.0, 0, -144.9), 0.3)


func _courthouse() -> void:
	section("court")
	var inn := Color(0.66, 0.6, 0.48)
	house(-46, -160, -30, -134, 0.0, 7.0, CREAM.darkened(0.15), inn, {"e": [[-148.8, -145.2, 0, 3.0, PAPER], [-157, -154, 1.2, 3.6, PAPER], [-141, -138, 1.2, 3.6, PAPER]]})
	slab(-46, -160, -30, -134, 0.02, Color(0.4, 0.36, 0.3), 0.1)
	tiles(-45.9, -159.9, -30.1, -134.1, 0.02, PAPER.darkened(0.15), Color(0.42, 0.26, 0.2), 1.3)
	slab(-46.2, -160.2, -29.6, -133.8, 7.25, Color(0.3, 0.3, 0.32), 0.3, inn.darkened(0.3))
	for z: float in [-151.6, -149.4, -144.6, -142.4]:                       # columns
		_s.loft([[Vector3(-28.4, 0, z), 0.5, 0.5, PAPER], [Vector3(-28.4, 0.3, z), 0.38, 0.38, PAPER], [Vector3(-28.4, 5.6, z), 0.32, 0.32, PAPER], [Vector3(-28.4, 5.9, z), 0.5, 0.5, PAPER]], 9)
		block(Vector3(-28.4, 2.9, z), Vector3(0.7, 5.8, 0.7))
	_s.extrude([[-152.6, 5.9], [-141.4, 5.9], [-147, 8.4]], 3.0, PAPER, -28.9)
	sign_text("COURTHOUSE", Vector3(-27.34, 6.5, -147), PI / 2, 0.62, DARK, false, 80.0)
	scrawl("adjourned", Vector3(-27.32, 5.98, -146.4), PI / 2, 0.34)
	_bulb(Vector3(-29.0, 5.3, -147.0), WARM, 1.7, 8.0)
	# The room
	box(Vector3(-43.4, 0.4, -147), Vector3(3.4, 0.8, 7.0), WOOD.darkened(0.15))
	stairs(Vector3(-40.0, 0.02, -144.8), Vector3(-41.7, 0.8, -144.8), 1.6, WOOD)
	stairs(Vector3(-40.0, 0.02, -149.2), Vector3(-41.7, 0.8, -149.2), 1.6, WOOD)
	box(Vector3(-42.0, 1.35, -147), Vector3(0.6, 1.1, 2.6), WOOD, Build.THINGS)
	prop("judge", 0, Vector3(-43.8, 0.8, -147), -PI / 2, 1.0, false)
	for i in 4:
		for z: float in [-151.6, -142.6]:
			prop("bench_seat", i, Vector3(-38.6 + i * 1.9, 0.02, z), PI / 2, 1.2)
	prop("podium", 0, Vector3(-38.6, 0.02, -147.0), PI / 2)
	deco(Vector3(-45.86, 4.6, -147), Vector3(0.06, 1.6, 1.6), GOLD.darkened(0.3))
	sign_text("JUSTICE IS DEAF", Vector3(-45.8, 3.3, -147), PI / 2, 0.44, GOLD)
	_hang(Vector3(-45.84, 2.9, -153.4), PI / 2, 1.0, 1.3, NAVY, SAND, GOLD)
	_hang(Vector3(-45.84, 2.9, -140.6), PI / 2, 1.0, 1.3, RED.darkened(0.2), SAND, GOLD)
	_bulb(Vector3(-38, 6.7, -147), WARM, 2.0, 10.0, true, 1.0)
	_bulb(Vector3(-43, 6.7, -156), COLD, 1.4, 7.5, false, 1.0)
	prop("cabinet_file", 0, Vector3(-38.0, 0.02, -159.4), PI)
	prop("cabinet_file", 1, Vector3(-41.0, 0.02, -159.4), PI)
	prop("desk", 0, Vector3(-43.8, 0.02, -157.0), PI / 2)
	prop("locker", 0, Vector3(-44.9, 0.02, -135.0), 0.0)
	scrawl("they held a vote on whether\nwe were allowed to leave.\nit passed 6 to 5.\nthe 6 ate the 5.", Vector3(-38.0, 2.6, -134.14), PI, 0.26, DARK)
	find(Vector3(-43.6, 0.82, -157.0), 0.3, ["gun", "gadget"])
	find(Vector3(-43.4, 0.82, -149.6), 0.3, ["medical"])
	find(Vector3(-32.4, 0.05, -158.6), 0.3, ["ammo", "small"])
	scrap(Vector3(-45.0, 0.02, -158.8), 15)
	lair(Vector3(-44.8, 0, -137.0))
	lair(Vector3(-31.4, 0, -135.2))
	opening(Vector3(-30, 0, -148.8), Vector3(-30, 0, -145.2))
	roam(Vector3(-36, 0, -147), 2.6, 3, &"sit")
	closet(Vector3(-35.0, 0.02, -134.9), PI, WOOD)
	floors.append([AABB(Vector3(-46, -0.2, -160), Vector3(16, 6, 26)), "wood"])


func _bank() -> void:
	section("bank")
	var inn := Color(0.56, 0.6, 0.5)
	house(30, -156, 46, -134, 0.0, 6.0, CONC, inn, {"w": [[-147.4, -144.6, 0, 2.7, GOLD], [-154, -150.6, 1.3, 3.2, GOLD], [-141.4, -138, 1.3, 3.2, GOLD]]})
	slab(30, -156, 46, -134, 0.02, CONC, 0.1)
	tiles(30.1, -155.9, 45.9, -134.1, 0.02, PAPER.darkened(0.1), GREEN.darkened(0.2), 1.1)
	slab(29.6, -156.2, 46.2, -133.8, 6.25, Color(0.3, 0.3, 0.32), 0.3, inn.darkened(0.3))
	sign_text("FIRST & LAST BANK", Vector3(29.8, 4.8, -146), -PI / 2, 0.8, GOLD, true, 90.0)
	lamp(Vector3(28.4, 3.8, -146), Color(1.0, 0.8, 0.5), 1.5, 8.0)
	for z: float in [-152.3, -139.7]:
		for i in 7:
			_s.rod(Vector3(29.95, 1.3, z - 1.5 + i * 0.5), Vector3(29.95, 3.2, z - 1.5 + i * 0.5), 0.03, GOLD.darkened(0.3), 4)
		block(Vector3(30, 2.2, z), Vector3(0.2, 2.0, 3.4), 0.0, Build.THINGS)
	for i in 5:
		prop("teller", 0, Vector3(38.0, 0.02, -151.6 + i * 1.64), -PI / 2, 1.0, false)
	block(Vector3(38.0, 1.1, -148.3), Vector3(0.5, 2.2, 8.2), 0.0, Build.THINGS)
	wall_z(38.0, -156, -152.6, 0.02, 5.9, inn, inn)
	prop("safe_box", 0, Vector3(45.5, 0.02, -147.0), PI / 2)
	prop("safe_box", 0, Vector3(45.5, 0.02, -144.5), PI / 2)
	for p: Array in [["desk", 1, 34.0, -136.4, PI], ["chair", 0, 34.0, -137.8, 0.0], ["cash_bag", 0, 40.4, -150.4, 0.4], ["cash_bag", 0, 41.0, -151.1, 1.4], ["bin", 0, 31.0, -149.2, 0.0], ["table", 0, 33.6, -152.6, 0.0], ["file_box", 0, 44.9, -155.2, PI], ["file_box", 1, 44.1, -155.2, PI]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4], 1.0, p[0] != "cash_bag")
	for i in 26:                                                       # nobody has bothered to pick it up
		_s.box(Vector3(40.8 + _s.rand(-1.8, 1.8), 0.04, -149.0 + _s.rand(-3, 3)), Vector3(0.17, 0.008, 0.08), Color(0.35, 0.48, 0.34), Vector2.ONE, Vector3(0, _s.rand(0, 3), 0))
	sign_text("YOUR MONEY IS SAFE WITH US.\nYOU, LESS SO.", Vector3(38.0, 3.4, -155.84), 0.0, 0.3, GOLD)
	_bulb(Vector3(34, 5.8, -146), WARM, 1.9, 9.0, false, 1.0)
	_bulb(Vector3(42, 5.8, -146), COLD, 1.6, 8.5, true, 1.0)
	scrawl("took it all.\nput it back.\nwhat was I gonna buy", Vector3(45.86, 2.9, -140.0), -PI / 2, 0.26, DARK)
	find(Vector3(44.6, 0.05, -142.2), 0.3, ["gun"], true)
	find(Vector3(33.8, 0.82, -136.4), 0.3, ["small", "medical"])
	find(Vector3(42.6, 0.05, -154.6), 0.3, ["gadget", "ammo"])
	scrap(Vector3(41.6, 0.02, -149.6), 30)
	lair(Vector3(44.9, 0, -135.2))
	lair(Vector3(31.4, 0, -155.0))
	opening(Vector3(30, 0, -147.4), Vector3(30, 0, -144.6))
	roam(Vector3(34, 0, -142), 2.4, 3)
	floors.append([AABB(Vector3(30, -0.2, -156), Vector3(16, 6, 22)), "concrete"])

# --- Where the parade goes ----------------------------------------------------------------------------------------------------------------------------------

func _parade_route() -> void:
	section("route", true)
	ground(-8, -234, 8, -172, 0.0, ROAD, 0.02)
	_lines(0, -224, -173, 0.0)
	section("route_walls")
	for x: float in [-6.9, 6.9]:
		deco(Vector3(x, 0.05, -199), Vector3(2.2, 0.1, 54), CONC.darkened(0.15))
	wall_z(-8, -232, -172, 0.0, 7.0, SAND.darkened(0.25), BRICK, [[-188.5, -184.5, 0, 3.4, BRICK], [-213.5, -209.5, 0, 3.4, BRICK]])
	wall_z(8, -186, -172, 0.0, 7.0, BRICK, PLUM)
	wall_z(8, -232, -204, 0.0, 7.0, BRICK, GREEN, [[-219.5, -215.5, 0, 3.4, BRICK]])
	for p: Array in [[-16.0, -8.0, -188.7, -184.3], [-16.0, -8.0, -213.7, -209.3], [8.0, 16.0, -219.7, -215.3]]:
		ground(p[0], p[2], p[1], p[3], 0.0, ROAD)
		wall_x(p[2], p[0], p[1], 0.0, 5.0, BRICK, BRICK)
		wall_x(p[3], p[0], p[1], 0.0, 5.0, BRICK, BRICK)
		wall_z(p[0] if p[0] < 0.0 else p[1], p[2], p[3], 0.0, 5.0, BRICK, BRICK)
		var side := signf(p[0] + p[1])
		prop("dumpster", 0, Vector3(side * 11.4, 0, p[2] + 1.3), 0.0, 1.0, true, true)
		lair(Vector3(side * 14.4, 0, p[2] + 1.2))
		lair(Vector3(side * 14.6, 0, p[3] - 1.2))
		opening(Vector3(side * 8, 0, p[2] + 0.2), Vector3(side * 8, 0, p[3] - 0.2))
		_bulb(Vector3(side * 9.0, 3.3, (p[2] + p[3]) * 0.5), SODIUM, 1.3, 6.5, p[2] < -200.0)
	for p: Array in [[-179.0, "BAIT\n& BRIDAL II", CORAL, -1], [-196.0, "MATTRESS KINGDOM\nlie down. it's over.", NAVY, -1], [-203.5, "VACUUMS  (THEY SUCK)", TEAL, -1], [-222.0, "SHOE HOSPITAL", PLUM, -1], [-179.5, "RADIO & TV", TEAL, 1], [-210.0, "FLOWERS\nfor every mistake", CORAL, 1], [-226.5, "PIANOS", SAND, 1]]:
		var side: float = p[3]
		var x := 8.0 * side
		deco(Vector3(x - side * 0.16, 3.6, p[0]), Vector3(0.2, 1.3, 5.2), (p[2] as Color).darkened(0.35))
		sign_text(p[1], Vector3(x - side * 0.3, 3.6, p[0]), -PI / 2 * side, 0.38 if not "\n" in p[1] else 0.28, PAPER)
		deco(Vector3(x - side * 0.8, 2.85, p[0]), Vector3(1.4, 0.07, 5.0), p[2])
		deco(Vector3(x - side * 0.14, 1.5, p[0]), Vector3(0.06, 2.0, 3.4), Color(0.16, 0.2, 0.24))
	for z: float in [-180.0, -200.0, -216.0]:
		for x: float in [-5.9, 5.9]:
			_s.rod(Vector3(x, 0, z), Vector3(x, 4.4, z), 0.07, DARK, 6)
			_s.box(Vector3(x, 4.5, z), Vector3(0.36, 0.3, 0.36), DARK, Vector2(1.3, 1.3))
	for p: Array in [[-5.9, -180.0, false], [5.9, -200.0, true], [-5.9, -216.0, false]]:
		_bulb(Vector3(p[0], 4.3, p[1]), SODIUM, 2.1, 10.5, p[2])
	for p: Array in [["bench_seat", 0, -7.3, -192.5, -PI / 2], ["news_box", 0, 7.3, -182.0, PI / 2], ["bin", 0, -7.2, -200.6, 0.0], ["boxes", 1, 7.2, -213.4, 0.3], ["chair", 0, -6.6, -175.0, -1.2], ["chair", 0, -6.4, -176.4, -1.6], ["chair", 0, 6.5, -174.8, 1.4], ["cooler", 0, 6.8, -176.0, 0.1], ["chair", 0, -6.6, -206.8, -1.4]]:
		prop(p[0], p[1], Vector3(p[2], 0.1, p[3]), p[4])
	scrawl("good spot for the parade.\ngot here early.", Vector3(-7.86, 1.3, -175.0), PI / 2, 0.22, PAPER)
	bang(&"barrel", Vector3(6.9, 0.1, -206.4))
	bang(&"gas", Vector3(-7.0, 0.1, -216.8))
	bang(&"barrel", Vector3(-6.9, 0.1, -182.6))
	_stain(Vector3(2.5, 0, -184), 1.5)
	_stain(Vector3(-2.5, 0, -208), 1.6)
	roam(Vector3(0, 0, -182), 4.0, 5)
	roam(Vector3(0, 0, -199), 4.0, 4)
	find(Vector3(7.0, 0.12, -221.6), 0.3, ["ammo", "medical"])
	find(Vector3(-15.0, 0.02, -186.4), 0.3, ["gadget", "gun"])
	scrap(Vector3(15.2, 0, -217.4), 20)


## A place above all of it, if somebody wants to shoot from there.
func _hardware() -> void:
	section("hardware")
	var inn := Color(0.5, 0.44, 0.34)
	house(8, -204, 22, -186, 0.0, 4.2, Color(0.5, 0.3, 0.16), inn, {"w": [[-196.6, -194.4, 0, 2.5, CREAM], [-193.0, -189.0, 0.8, 2.8, CREAM], [-202.4, -198.4, 0.8, 2.8, CREAM]]})
	slab(8, -204, 22, -186, 0.02, WOOD.darkened(0.2), 0.1)
	pane(Vector3(8, 1.8, -191), Vector2(4.0, 2.0), PI / 2)
	vault(Vector3(9.1, 0, -200.4), Vector3(6.9, 0, -200.4))
	_door(30, Vector3(8, 0, -196.6), Vector3(8, 0, -194.4), CREAM, 1, true)
	opening(Vector3(8, 0, -196.6), Vector3(8, 0, -194.4))
	sign_text("NUTS & BOLTS", Vector3(7.8, 3.5, -195.5), -PI / 2, 0.8, GOLD, false, 70.0)
	sign_text("MOSTLY NUTS", Vector3(7.8, 2.95, -195.5), -PI / 2, 0.3, PAPER, false, 50.0)
	for i in 2:
		for k in 2:
			prop("gondola", i * 2 + k, Vector3(11.8 + k * 2.4, 0.02, -190.4 - i * 3.0), 0.0)
	box(Vector3(12.6, 0.5, -200.4), Vector3(0.7, 1.0, 4.0), WOOD)
	for p: Array in [["pallet", 1, 20.8, -202.6, 0.1], ["boxes", 2, 18.0, -203.2, 0.2], ["sawhorse", 0, 16.0, -202.0, 0.5], ["crate", 0, 15.2, -187.0, 0.2], ["barrel", 0, 9.0, -203.2, 0.0], ["fuel_can", 0, 9.6, -187.0, 0.4]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4])
	for i in 7:
		_s.rod(Vector3(21.8, 1.2 + 0.4 * (i % 2), -199.0 + i * 0.5), Vector3(21.8, 2.2 + 0.4 * (i % 2), -199.0 + i * 0.5), 0.02, WOOD, 4)
		_s.box(Vector3(21.78, 1.15 + 0.4 * (i % 2), -199.0 + i * 0.5), Vector3(0.04, 0.24, 0.26), STEEL)
	_bulb(Vector3(12, 4.05, -195.5), WARM, 1.8, 8.5, false, 0.8)
	_bulb(Vector3(18, 4.05, -201), COLD, 1.3, 7.0, true, 0.8)
	scrawl("NO MORE PLANKS. STOP ASKING.", Vector3(15, 2.6, -203.86), 0.0, 0.26, DARK)
	stairs(Vector3(20.8, 0.02, -198.0), Vector3(20.8, 4.45, -190.0), 1.8, WOOD)
	rail(Vector3(19.85, 0.02, -198.0), Vector3(19.85, 4.45, -190.0), WOOD)
	find(Vector3(12.6, 1.02, -199.4), 0.3, ["gadget"], true)
	find(Vector3(12.6, 1.02, -201.4), 0.3, ["medical", "small"])
	scrap(Vector3(16.8, 0.02, -187.2), 20)
	lair(Vector3(10.0, 0, -202.0))
	roam(Vector3(16, 0, -199), 2.0, 2)
	closet(Vector3(18.6, 0.02, -187.0), PI, WOOD.darkened(0.1))
	floors.append([AABB(Vector3(8, -0.2, -204), Vector3(14, 4, 18)), "wood"])
	section("hardware_roof", true)
	var tar := Color(0.27, 0.27, 0.29)
	slab(8, -204, 19.7, -186, 4.45, tar, 0.25, Color(0.5, 0.48, 0.44))
	slab(19.7, -190.0, 22, -186, 4.45, tar, 0.25, Color(0.5, 0.48, 0.44))
	slab(19.7, -204, 22, -198.4, 4.45, tar, 0.25, Color(0.5, 0.48, 0.44))
	section("hardware_roof_top")
	box(Vector3(8.1, 4.72, -196.4), Vector3(0.3, 0.56, 15), BRICK.darkened(0.2), Build.THINGS)
	rail(Vector3(19.7, 4.45, -198.3), Vector3(19.7, 4.45, -190.2), STEEL)
	rail(Vector3(19.7, 4.45, -198.4), Vector3(21.9, 4.45, -198.4), STEEL)
	prop("vent", 1, Vector3(14.0, 4.45, -201.0))
	prop("lounger", 0, Vector3(10.2, 4.45, -191.0), -PI / 2)
	prop("cooler", 1, Vector3(10.0, 4.45, -192.6), 0.3)
	row("sandbags", Vector3(9.2, 4.45, -193.8), Vector3(9.2, 4.45, -198.2), 2.0, 0.95, 0.6)
	find(Vector3(11.4, 4.47, -194.6), 0.3, ["gun", "ammo"], true)
	ammo_pile(Vector3(12.6, 4.45, -196.4), 0.4)
	scrawl("PARADE SEATING  $5", Vector3(8.3, 5.5, -195), PI / 2, 0.3, PAPER)
	lamp(Vector3(12, 6.2, -195), SODIUM, 1.0, 7.5)
	lair(Vector3(20.8, 4.45, -202.6))
	drops.append(AABB(Vector3(4, -0.2, -204), Vector3(4.5, 5.8, 18)))
	drop_link(Vector3(8.9, 4.45, -188.0), Vector3(6.6, 0.1, -188.0))


## Everything the county could push into a heap.
func _barricade() -> void:
	_wall = Node3D.new()
	_wall.position = Vector3(0, 0, -229.0)
	world.pieces.add_child(_wall)
	for p: Array in [["car", 1, -4.8, 0.0, 0.4, 1.5, 0.0], ["car", 3, -1.0, 0.0, -0.5, 1.7, 0.0], ["car", 0, 3.6, 0.0, 0.2, 1.45, 0.0], ["car", 5, -2.8, 1.35, 0.0, 1.3, 0.15], ["car", 2, 1.8, 1.35, -0.1, 1.75, -0.1], ["fridge", 1, 5.9, 1.3, 0.3, 0.4, 0.3], ["sawhorse", 0, 6.0, 0.0, 1.4, 0.2, 0.0],
			["bench_seat", 0, -5.8, 1.4, 0.5, 0.5, 0.4], ["tires", 1, 0.2, 0.0, 2.6, 0.0, 0.0], ["sandbags", 0, -4.0, 0.0, 2.6, 0.1, 0.0], ["sandbags", 1, 3.2, 0.0, 2.7, -0.1, 0.0]]:
		var m := MeshInstance3D.new()
		m.mesh = Props.get_mesh(p[0], p[1])
		m.transform = Transform3D(Basis.from_euler(Vector3(0, p[5], p[6])), Vector3(p[2], p[3], p[4]))
		_wall.add_child(m)
	_wall_body = Build.solid(world.pieces, Vector3(16, 6.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 3.0, -229.2)))


func _jeweler() -> void:
	section("end", true)
	ground(-22, -258, 26, -234, 0.0, LOT, 0.03)
	section("end_walls")
	wall_x(-232, -22, -8, 0.0, 6.0, BRICK, BRICK)
	wall_x(-232, 8, 26, 0.0, 6.0, BRICK, BRICK)
	sign_text("END OF MAIN STREET\nTHANKS FOR SHOPPING", Vector3(13, 3.0, -232.14), PI, 0.42, PAPER)
	row("twall", Vector3(26, 0, -232), Vector3(26, 0, -258), 2.0, 5.0, 0.6)
	row("twall", Vector3(-22, 0, -252), Vector3(-22, 0, -258), 2.0, 5.0, 0.6)
	wall_z(-22, -252, -232, 0.0, 6.0, BRICK, BRICK)
	mesh_fence(Vector3(-22, 0, -257), Vector3(26, 0, -257), 3.4)
	block(Vector3(2, 3.0, -257.2), Vector3(48, 6, 0.2))
	sign_text("CUSTOMER PARKING\n>>>", Vector3(12.0, 2.2, -256.85), 0.0, 0.5, GOLD)
	car(4, Vector3(15.0, 0, -240.5), 0.6)
	car(0, Vector3(9.5, 0, -249.0), 2.3)
	prop("cart_row", 0, Vector3(19.5, 0, -252.4), 0.7)
	prop("dumpster", 1, Vector3(23.6, 0, -236.0), PI / 2, 1.0, true, true)
	prop("table", 0, Vector3(7.2, 0, -236.2), 0.3)
	_bulb(Vector3(-4, 4.3, -233.0), SODIUM, 1.9, 9.0)
	scrap(Vector3(24.4, 0, -255.4), 20)
	find(Vector3(7.4, 0.84, -236.4), 0.4, ["ammo", "medical"])
	# Last Carat
	var inn := Color(0.34, 0.4, 0.44)
	house(-20, -250, -8, -238, 0.0, 3.8, NAVY, inn, {"e": [[-245.2, -243.5, 0, 2.3, STEEL]]})
	slab(-20, -250, -8, -238, 0.02, CONC, 0.1)
	tiles(-19.9, -249.9, -8.1, -238.1, 0.02, Color(0.3, 0.32, 0.38), Color(0.26, 0.28, 0.34), 1.0)
	slab(-20.3, -250.3, -7.7, -237.7, 4.05, NAVY.darkened(0.2), 0.28, Color(0.5, 0.5, 0.5))
	wall_z(-20, -252, -250, 0.0, 3.8, BRICK, BRICK)
	_door(90, Vector3(-8, 0, -245.2), Vector3(-8, 0, -243.5), Color(0.34, 0.4, 0.42), 1)
	for z: float in [-241.0, -247.8]:
		prop("shutter", 1, Vector3(-7.8, 0.3, z), PI / 2, 0.92, false)
	_neon("LAST CARAT", Vector3(-7.7, 4.9, -244.3), PI / 2, 1.0, AQUA, 2.4, 12.0)
	deco(Vector3(-7.9, 4.9, -244.3), Vector3(0.16, 1.5, 8.0), DARK)
	sign_text("JEWELER", Vector3(-7.7, 3.2, -244.3), PI / 2, 0.4, PAPER, true)
	_bulb(Vector3(-7.6, 2.75, -244.3), Color(0.5, 1.0, 0.6), 1.5, 6.0)
	_bulb(Vector3(-14, 3.7, -241), WARM, 1.8, 7.5)
	_bulb(Vector3(-14, 3.7, -247.5), WARM, 1.8, 7.5)
	for i in 3:
		prop("glass_case", i, Vector3(-18.9, 0.02, -247.0 + i * 2.1), -PI / 2)
	prop("safe_box", 0, Vector3(-14.0, 0.02, -249.6), PI)
	for p: Array in [["cot", 0, -9.2, -239.6, 0.0], ["cot", 1, -10.6, -239.6, 0.05], ["table", 1, -12.0, -248.6, 0.0], ["chair", 0, -12.6, -246.8, 0.4], ["locker", 0, -16.6, -238.7, 0.0], ["lantern", 1, -18.8, -240.0, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0.02, p[3]), p[4], 0.45 if p[0] == "lantern" else 1.0, p[0] != "lantern")
	ammo_pile(Vector3(-9.3, 0.02, -248.6), 0.6)
	for i in 4:
		find(Vector3(-18.9, 1.02, -247.2 + i * 1.3), 0.3 + i, [["medical"], ["medical"], ["gadget"], ["medical"]][i], true)
	scrawl("she said yes.\nthen she said braaah", Vector3(-19.84, 2.3, -240.6), PI / 2, 0.24, PAPER)
	scrawl("the store's still open.\nDON'T go for the chips.\nit's never worth it.", Vector3(-13.5, 2.5, -238.16), PI, 0.22)
	note(Vector3(-12.0, 0.85, -248.5), 0.6, "Left by the radio", "Heard the vet again tonight, clear as a bell.\n\nDoc says they've got patients who can't be moved and a list of things they can't get. Says if anybody passes Big Deal Foods, call in from the service desk.\n\nI was going to go. I packed and everything.")

# --- How it goes -------------------------------------------------------------------------------------------------------------------------------------------------

func begin() -> void:
	world.st.level = s
	_update(true)


func bottom_at(_at: Vector3) -> float:
	return bottom


func left_room() -> void:
	if not Net.guest:
		_say.call_deferred("main_yard", 5.0)


func tick(delta: float) -> void:
	_dress_marshal()
	if s.stage == 4:
		_drive(delta)
	if Net.guest or world.over:
		return
	var d := world.director
	for k: Array in [["main_street", 66.0], ["main_scanner", 92.0], ["main_square", _square]]:
		if d.lead > k[1] and not _passed.has(k[0]):
			_say(k[0], 1.0)
	if s.scan == 0 and Engine.get_physics_frames() % 6 == 0:
		for p: Survivor in world.people.values():
			if p.in_play() and absf(p.at.x) < 1.3 and absf(p.at.z + 90.0) < 0.9 and p.at.y < 2.0:
				Net.tell("scan", [2, p.pid])
				d.alarm(Vector3(0, 1, -90))
				world.horde.noise(Vector3(0, 1, -90), 40.0, p.pid)
				break
	match int(s.stage):
		0:
			if d.lead > _square - 6.0:
				Net.tell("stage", [1, 0])
		1:
			_keep_marshal()
		4:
			if s.p >= 1.0:
				Net.tell("stage", [5, 0])
		5:
			if all_in(ROOM, 90):
				s.stage = 6
				world.finish(true)


## He is an ordinary dead man with a hat, except that he takes more of it, and that one can hear him.
func _keep_marshal() -> void:
	var z: Zed = world.horde.all.get(s.marshal)
	if z and z.alive():
		_jingle -= get_physics_process_delta_time()
		if _jingle <= 0.0:
			_jingle = 3.2 if z.asleep else 1.1
			Net.tell("jingle", [z.at])
		return
	var spot: Array = MARSHAL[marshal_at]
	if world.seen(spot[0]) or world.nearest_gap(spot[0]) < 7.0:
		marshal_at = (marshal_at + 1) % MARSHAL.size()
		return
	z = world.horde.spawn(Zed.COMMON, spot[0], spot[1], &"idle1", 8)
	z.hp *= 6.0 + 1.5 * world.headcount()
	z.hp_full = z.hp
	Net.tell("marshal", [z.id])


func _dress_marshal() -> void:
	if _hat and (not is_instance_valid(_hat_on) or _hat_on.id != s.marshal):
		_hat.queue_free()
		_hat = null
	if _hat or s.marshal == 0 or not world.horde.all.has(s.marshal):
		return
	_hat_on = world.horde.all[s.marshal]
	_hat = Node3D.new()
	_hat_on.sk.add_child(_hat)
	var h := BoneAttachment3D.new()
	_hat.add_child(h)
	h.set_use_external_skeleton(true)
	h.set_external_skeleton(h.get_path_to(_hat_on.sk))
	h.bone_idx = People.HEAD
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("top_hat")
	m.position = Vector3(0, 0.2, 0)
	m.scale = Vector3.ONE * 1.5
	h.add_child(m)
	var c := BoneAttachment3D.new()
	_hat.add_child(c)
	c.set_use_external_skeleton(true)
	c.set_external_skeleton(c.get_path_to(_hat_on.sk))
	c.bone_idx = People.CHEST
	var g := Shape.new(6)
	g.glow = 0.55
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(0, 0.13, side * 0.155), Vector3(0.12, 0.56, 0.025), GOLD, Vector2.ONE, Vector3(0, 0, 0.72 * -side))
	g.disc(Vector3(0.2, -0.1, -0.1), 0.06, 0.03, GOLD, 8)
	var sash := MeshInstance3D.new()
	sash.mesh = g.commit()
	c.add_child(sash)


func fell(z: Zed, _by: int) -> void:
	if s.stage == 1 and z.id == s.marshal:
		var at := world.nav.near(z.at)
		if at.distance_to(z.at) > 3.0:
			at = z.at
		Net.tell("keys_down", [at])


## Keeps going as long as somebody is with it. What stands in front of it doesn't for long.
func _drive(delta: float) -> void:
	if not Net.guest:
		var company := false
		for p: Survivor in world.people.values():
			if p.in_play() and p.at.distance_to(_float.position) < 10.5:
				company = true
		_tell -= delta
		if company != _rolling or _tell <= 0.0:
			_tell = 1.0
			Net.tell("roll", [s.p, company])
		if Engine.get_physics_frames() % 5 == 0 and _rolling:
			var front := _float.position + Vector3(0, 0, -5.0)
			for z: Zed in world.horde.around(front, 2.6):
				if absf(z.at.x) < 1.9 and z.at.z < _float.position.z - 4.0 and z.at.z > _float.position.z - 6.2 and z.alive():
					world.horde.wound(z, 130.0 if z.kind == Zed.COMMON else 24.0, 1, Vector3(signf(z.at.x + 0.01) * 0.5, 0.3, -1).normalized(), 9.0, 0, &"blast")
	if _rolling:
		s.p = minf(s.p + delta * PACE / (FROM - TO), 1.0)
		_horn -= delta
		if _horn <= 0.0:
			_horn = 7.5
			Sound.at("horn", _float.position + Vector3(0, 1.5, -4), -9.0, 14.0, 1.25, 0.0)
	_place_float()
	_float.rotation.z = sin(world.clock * 5.0) * 0.006 if _rolling else 0.0
	# Nobody ends up under it
	for p: Player in world.mine.values():
		var q := p.position - _float.position
		if absf(q.x) < 1.95 and q.z < -3.9 and q.z > -6.1 and q.y < 0.9:
			p.position.x += signf(q.x if q.x != 0.0 else 1.0) * delta * 4.5


func _place_float() -> void:
	_float.position.z = lerpf(FROM, TO, s.p)


func on_ask(p: Survivor, what: String, a: Array) -> void:
	if not p.able():
		return
	match what:
		"cage":
			if s.cage == 0:
				Net.tell("cage", [p.pid])
				world.director.alarm(Vector3(-2, 1, -40))
				world.horde.noise(Vector3(-2, 1, -40), 36.0, p.pid)
				world.banter("main_cage", p.pid)
		"cut":
			if s.scan == 0:
				Net.tell("scan", [1, p.pid])
		"keys":
			if s.stage == 2:
				Net.tell("stage", [3, p.pid])
		"start":
			if s.stage == 3:
				Net.tell("stage", [4, p.pid])


func on_tell(what: String, a: Array) -> void:
	super(what, a)
	match what:
		"cage":
			s.cage = 1
			_update()
			Sound.at("structure_hit_metal", _cage.position, 2.0, 9.0)
			shop_alarm(Vector3(0, 3.4, -36.5), 11.0)
		"scan":
			s.scan = a[0]
			_update()
			if a[0] == 1:
				Sound.at("power_dies", _cut.position, -2.0, 9.0)
				world.hud.note("%s cut the scanner's power" % world.name_of(a[1]))
			else:
				shop_alarm(Vector3(0, 3.0, -90), 13.0)
				world.hud.banner("NO PULSE DETECTED", "%s set off the scanner." % world.name_of(a[1]))
		"marshal":
			s.marshal = a[0]
		"jingle":
			Sound.at("keys", a[0] + Vector3(0, 1, 0), -7.0, 8.0, 1.1)
		"keys_down":
			s.key = a[0]
			s.stage = 2
			_update()
			Sound.at("keys", a[0], 2.0, 9.0)
			world.hud.note("The Grand Marshal dropped his keys")
		"roll":
			_rolling = a[1]
			if Net.guest:
				s.p = lerpf(s.p, a[0], 0.5) if absf(s.p - a[0]) < 0.03 else a[0]
			elif not _rolling:
				world.banter("main_wait", 0)
		"stage":
			_stage(a[0], a[1])


func _stage(n: int, by: int) -> void:
	s.stage = n
	_update()
	match n:
		1:
			world.hud.banner("FIND THE GRAND MARSHAL", "Top hat, gold sash. He has the keys to the float.")
		3:
			world.hud.note("%s has the keys. The ham float is in the middle of the square." % world.name_of(by))
			Sound.at("item_pickup", s.key, -2.0, 6.0)
		4:
			world.hud.banner("START THE PARADE", "Stay with the float. It breaks through at the end of the street.")
			Sound.at("generator", _float.position, 0.0, 12.0)
			_rolling = true
			if not Net.guest:
				_say_now("main_float")
				world.director.begin_event({"name": "float", "waves": 0, "size": 13, "special": 0.55, "gap": 9.0})
		5:
			world.hud.banner("PARADE'S OVER", "The jeweler's, on the left. Go.")
			Sound.at("explosion", _wall.position, 0.0, 24.0, 0.9)
			Sound.at("structure_break", _wall.position, 3.0, 20.0)
			world.rumble(_wall.position, 0.8, 40.0)
			if not Net.guest:
				world.director.end_event()
				for l: Vector3 in [Vector3(24.0, 0, -234.2), Vector3(24.2, 0, -246.0), Vector3(-20.8, 0, -254.6)]:
					hides.append({"at": l, "along": along(l, -1.0)})
				_say("main_end", 4.0)


func _update(quick := false) -> void:
	_cage.enabled = s.cage == 0
	if s.cage and _cage_gate.visible:
		for b in _cage_gate.find_children("*", "StaticBody3D", true, false):
			(b as StaticBody3D).collision_layer = 0
		if quick:
			_cage_gate.rotation.y = -1.9
		else:
			create_tween().tween_property(_cage_gate, "rotation:y", -1.9, 0.4).set_trans(Tween.TRANS_BACK)
	_cut.enabled = s.scan == 0
	for l in _scan_lights:
		l.light_energy = 1.5 if s.scan == 0 else 0.0
	_keys.enabled = s.stage == 2
	_keys.visible = s.stage == 2
	_keys.position = s.key
	_start.enabled = s.stage == 3
	_float_light.light_energy = 2.2 if s.stage >= 3 else 0.9
	_place_float()
	if s.stage == 4 and _engine == null:
		_engine = Sound.loop("place_hum", _float, -1.0, Sound.EFFECTS, 7.0)
	if s.stage >= 5:
		s.p = 1.0
		_place_float()
		if _engine:
			_engine.queue_free()
			_engine = null
		if _wall_body:
			_wall_body.queue_free()
			_wall_body = null
			_scatter(quick)


## The heap goes where the plow sends it: to both sides.
func _scatter(quick: bool) -> void:
	var i := 0
	for m: Node3D in _wall.get_children():
		var side := -1.0 if m.position.x < 0.0 else 1.0
		var to := Vector3(side * (5.6 + 0.5 * (i % 3)), 0.0 if i % 3 else 0.5, -2.4 + 1.5 * (i % 4))
		var turn := Vector3(0.0, m.rotation.y + side * 0.9, side * (0.1 + 0.9 * float(i % 4 == 1)))
		if quick:
			m.position = to
			m.rotation = turn
		else:
			var t := create_tween().set_parallel()
			t.tween_property(m, "position:x", to.x, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			t.tween_property(m, "position:z", to.z, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			t.tween_property(m, "position:y", to.y, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			t.tween_property(m, "rotation", turn, 0.7).set_ease(Tween.EASE_OUT)
			Fx.burst(self, _wall.position + m.position + Vector3(0, 0.8, 0), Color(0.45, 0.4, 0.36), 10, 6.0, 0.14, 0.9)
		i += 1


func catch_up() -> void:
	super()
	s = world.st.level
	_rolling = s.stage == 4
	_update(true)


func objective() -> Array:
	match int(s.stage):
		0:
			var at := world.player.position if world.player else Vector3.ZERO
			if at.y < -1.0:
				return ["Get ready", "Open the door when everybody is."] if not world.director.on and not Net.guest else ["Get up to the street", ""]
			if at.z > -46.0:
				return ["Get to Main Street", "Through the barber's, or over the roof."]
			if at.z > -92.0:
				return ["Get past the scanner", "Cut its power in the booth, or go round: the cinema, or the roofs." if s.scan == 0 else "It's off. Walk through."]
			return ["Get to the square", ""]
		1:
			return ["Find the Grand Marshal", "Top hat, gold sash. Listen for the keys."]
		2:
			return ["Take the keys", ""]
		3:
			return ["Start the float", "It's loud. Get ready first."]
		4:
			return ["Stay with the float", "%d%% of the way" % int(s.p * 100.0) if _rolling else "It waits until somebody is close."]
	return room_line(ROOM, "Get to the jeweler's")


func gather() -> Dictionary:
	return {"at": Vector3(-13.5, 0, -244.5), "in": ROOM} if s.stage >= 5 else {}


func goal() -> Dictionary:
	match int(s.stage):
		0:
			if s.scan == 0 and world.director.lead > along(Vector3(0, 0, -76), -1.0):
				return {"thing": _cut, "at": _cut.position}
			return {"at": Vector3(0, 0, -123), "near": 2.0}
		1:
			var z: Zed = world.horde.all.get(s.marshal)
			return {"at": world.nav.near(z.at), "near": 9.0, "rush": true} if z else {"at": Vector3(0, 0, -144), "near": 2.0}
		2:
			return {"thing": _keys, "at": _keys.position}
		3:
			return {"thing": _start, "at": _float.position + Vector3(0, 0, 5.4)}
		4:
			return {"at": _float.position + Vector3(3.0, 0, 1.5), "near": 1.5, "rush": true}
		5:
			return room_goal(ROOM, Vector3(-13.5, 0, -243.0), 90, Vector3(-9.2, 0, -244.4))
	return {"at": Vector3(0, 0, -120), "near": 2.0}
