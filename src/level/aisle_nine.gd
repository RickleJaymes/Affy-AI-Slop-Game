## Campaign 1, map 3. A parking lot full of car alarms, and a supermarket that is open 24 hours and means it. In through the shutter
## with a pickup, or quietly through the garden center or the roof; three things for the vet on the radio; and then out the back door,
## which has an alarm of its own, and no stopping until the car wash.
class_name AisleNine
extends Street

const LOOK := {"name": "AISLE NINE",
	"sun": Color(0.5, 0.62, 0.9), "energy": 0.16, "angle": Vector3(-0.9, 0.7, 0), "top": Color(0.018, 0.03, 0.055), "low": Color(0.1, 0.12, 0.14), "cloud": Color(0.07, 0.085, 0.11), "cover": 0.8,
	"ambient": Color(0.42, 0.56, 0.78), "ambient_energy": 0.15, "fog": Color(0.045, 0.06, 0.075), "fog_density": 0.016, "exposure": 1.25}
const LOW := -1.2                                  ## the yard behind the store lies lower
const STORE := AABB(Vector3(-34, -0.5, -150), Vector3(68, 9, 71))
const SUDS := -248.0
const ROOM := AABB(Vector3(-19.8, LOW - 0.5, SUDS - 5.8), Vector3(11.6, 3.4, 11.6))
const WALL := Color(0.72, 0.7, 0.6)
const GREEN := Color(0.3, 0.42, 0.36)
const NAVY := Color(0.2, 0.26, 0.36)
const GOLD_DULL := Color(0.7, 0.56, 0.2)
const SHELL := Color(0.42, 0.44, 0.46)
const RAMP := [Vector3(0, 1.5, -25.5), Vector3(0, 1.5, -28.2), Vector3(0, 0.02, -35.5), Vector3(0, 0.02, -82.5)]
## What Doc wants: [name, mesh, the places it can be in]
const LIST := [
	["Fish antibiotics", "fish_pills", [Vector3(24.6, 1.02, -122.0), Vector3(26.0, 1.05, -125.4), Vector3(29.35, 0.92, -100.6)]],
	["Vodka", "vodka", [Vector3(-31.2, 4.65, -79.2), Vector3(-3.0, 1.02, -132.6), Vector3(-20.0, 0.87, -146.0)]],
	["A turkey baster", "baster", [Vector3(-31.9, 0.87, -141.8), Vector3(-9.2, 1.02, -96.4), Vector3(11.5, 1.1, -90.6)]],
]
const GNOMES := [Vector3(-39.0, 0, -14.0), Vector3(36.6, 0, -8.5), Vector3(36.0, 0, -106.8), Vector3(48.6, 0, -94.0), Vector3(-32.9, 0, -90.9), Vector3(-23.2, 3.82, -79.0), Vector3(-12.6, 1.05, -88.6), Vector3(31.8, 0, -149.0), Vector3(-36.0, 0.9, -148.4),
	Vector3(33.0, 1.05, -81.0), Vector3(-26.0, 1.0, -170.6), Vector3(30.8, LOW, -189.0), Vector3(-14.0, LOW, -235.6), Vector3(5.0, 8.27, -120.0)]

# What differs from run to run
var garden_open := true
var roof_open := true
var cold_open := true                              ## the short way through the cold room
var picks: Array[int] = []

var _truck: Node3D
var _strap: Thing
var _shutter: Node3D
var _shutter_body: StaticBody3D
var _sills: Array[StaticBody3D] = []
var _radio: Thing
var _goods: Array[Thing] = []
var _good_lights: Array[OmniLight3D] = []
var _exit: Thing
var _exit_leaf: Node3D
var _exit_body: StaticBody3D
var _red: Array[OmniLight3D] = []
var _bell := 0.0
var _rollers: Array[Node3D] = []
var _hit := {}


func make() -> void:
	bounds = AABB(Vector3(-54, -5, -270), Vector3(110, 22, 284))
	bottom = -14.0
	start = Vector3(-15.0, 0.07, -1.8)
	start_yaw = -PI / 2
	start_step = Vector3(0, 0, 1.15)
	start_row = Vector3(-1.3, 0, 0)
	leave_at = 8.5
	route = PackedVector3Array([Vector3(-14, 0, -2.3), Vector3(-7, 0, -2.3), Vector3(0, 0, -12), Vector3(0, 0, -78), Vector3(1, 0, -94), Vector3(9, 0, -135), Vector3(9, 0, -152), Vector3(-9, 0, -180), Vector3(-9, LOW, -190), Vector3(-13, LOW, -206), Vector3(-13, LOW, -238), Vector3(-6, LOW, -248), Vector3(-14, LOW, -248)])
	s = {"stage": 0, "loud": 0, "got": [0, 0, 0]}
	var way := rng.randi() % 3                      # both quiet ways, or one of them
	garden_open = way != 0
	roof_open = way != 1
	cold_open = rng.randf() < 0.6
	for i in 3:
		picks.append(rng.randi() % 3)
	Looks.light(self, LOOK)
	town_beyond([[-400, 8, 400, 300], [-400, -470, -54, 8], [56, -470, 400, 8], [-54, -470, 56, -270]], -270.0, 77)
	prop("water_tower", 0, Vector3(-70, 0, -120), 0.4, 1.0, false)
	last_carat(0.0, true)
	_lot()
	_front()
	_garden()
	_roof()
	_inside()
	_office()
	_aisles()
	_pharmacy()
	_butcher()
	_stock()
	_yard()
	_wash()
	suds_room(LOW, SUDS, false)
	eggs("gnome", "gnome", GNOMES, 6, "Garden gnome", "GNOME MORE", "All 6 gnomes. They saw everything.", 1.15)
	rain(1700)
	Sound.loop("rain", self, -15.0)
	Sound.loop("wind", self, -22.0)


func after() -> void:
	for b in _sills:                                   # the dead only learn that one can walk here once one can
		b.queue_free()
	_truck = Node3D.new()
	_truck.transform = _at_roll(0.0)
	world.pieces.add_child(_truck)
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("pickup", 0)
	_truck.add_child(m)
	var body := AnimatableBody3D.new()
	body.collision_layer = Build.WALLS
	body.collision_mask = 0
	body.sync_to_physics = false
	_truck.add_child(body)
	for q: Array in [[Vector3(0, 0.6, 0), Vector3(1.95, 1.1, 5.2)], [Vector3(0, 1.4, -0.3), Vector3(1.8, 0.7, 1.5)]]:
		var c := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = q[1]
		c.shape = x
		c.position = q[0]
		body.add_child(c)
	_strap = Thing.make(self, Vector3(1.7, 0.2, -24.2), "Cut the strap", "strap", [], 1.4, 2.6)
	_strap.sub = "The pickup rolls through the store's shutter. Everybody hears it."
	_strap.mark = 1.3
	_shutter = Node3D.new()
	_shutter.position = Vector3(0, 0, -78)
	world.pieces.add_child(_shutter)
	var sh := Shape.new(9)
	for i in 14:
		sh.box(Vector3(0, 0.13 + i * 0.25, 0.03 * (i % 2)), Vector3(8.0, 0.24, 0.06), Color(0.5, 0.52, 0.52).darkened(0.05 * (i % 3)))
	var sm := MeshInstance3D.new()
	sm.mesh = sh.commit()
	_shutter.add_child(sm)
	Build.label(_shutter, "OPEN 24 HOURS", Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0.09)), 0.7, RED).font = Ui.font("title")
	Build.label(_shutter, "well, we were", Transform3D(Basis(Vector3.BACK, 0.05), Vector3(1.6, 1.8, 0.09)), 0.34, DARK).font = Ui.font("hand")
	_shutter_body = Build.solid(world.pieces, Vector3(8.0, 3.5, 0.24), Transform3D(Basis.IDENTITY, Vector3(0, 1.75, -78)))
	# The door with a mind of its own
	_exit_leaf = Node3D.new()
	_exit_leaf.position = Vector3(8.0, 0, -150)
	world.pieces.add_child(_exit_leaf)
	var em := MeshInstance3D.new()
	em.mesh = Pieces._door_mesh(2.0, RED, false)
	_exit_leaf.add_child(em)
	_exit_body = Build.solid(world.pieces, Vector3(2.0, 2.4, 0.2), Transform3D(Basis.IDENTITY, Vector3(9, 1.2, -150)))
	_exit = Thing.make(self, Vector3(9, 0.2, -149.6), "Open the fire door", "exit", [], 1.2, 2.3)
	_exit.sub = "The alarm won't stop. Neither should you."
	_exit.mark = 1.0
	_exit.enabled = false

# --- Outside -----------------------------------------------------------------------------------------------------------------------------------------------

func _lot() -> void:
	section("lot", true)
	ground(-40, -78, 40, 8, 0.0, LOT, 0.03)
	section("lot_edge")
	wall_x(8, -40, 40, 0.0, 6.5, BRICK, BRICK)
	row("twall", Vector3(-40, 0, 8), Vector3(-40, 0, -64), 2.0, 5.0, 0.6)
	wall_z(-40, -104, -64, 0.0, 6.0, BRICK, BRICK)
	row("twall", Vector3(40, 0, -22), Vector3(40, 0, 8), 2.0, 5.0, 0.6)
	row("twall", Vector3(40, 0, -78), Vector3(40, 0, -28), 2.0, 5.0, 0.6)
	# Where they come in: through the line, where somebody drove through it
	ground(40, -28.4, 47, -21.6, 0.0, LOT)
	wall_x(-28.4, 40, 47, 0, 4.5, BRICK, BRICK)
	wall_x(-21.6, 40, 47, 0, 4.5, BRICK, BRICK)
	wall_z(47, -28.4, -21.6, 0, 4.5, BRICK, BRICK)
	prop("semi", 1, Vector3(43.6, 0, -23.0), 1.2, 1.0, true, true)
	lair(Vector3(45.8, 0, -27.2))
	lair(Vector3(-38.6, 0, 5.8))
	lair(Vector3(38.4, 0, 5.6))
	lair(Vector3(-38.4, 0, -61.0))
	lair(Vector3(38.3, 0, -62.0))
	# Bays, and who never came back out to their car
	for x: float in [-30.0, -18.0, 18.0, 30.0]:
		for z: float in [-20.0, -36.0, -52.0]:
			for i in 5:
				if absf(x) < 20.0 and i == 4:
					continue
				deco(Vector3(x - 6.0 + i * 3.0, 0.016, z), Vector3(0.1, 0.012, 9.6), Color(0.62, 0.61, 0.55))
	var n := 0
	for z: float in [-17.6, -22.6, -33.6, -38.6, -49.6, -54.6]:
		for c in 16:
			var x: float = (-34.5 + c * 3.0) if c < 8 else (13.5 + (c - 8) * 3.0)
			if rng.randf() > 0.34 or x > 36.0:
				continue
			n += 1
			car((c + int(-z)) % 6, Vector3(x + rng.randf_range(-0.2, 0.2), 0, z + rng.randf_range(-0.3, 0.3)), (0.0 if c % 2 else PI) + rng.randf_range(-0.09, 0.09), n % 2 == 0)
	for p: Array in [[-7.5, -44.0, 0.9], [8.0, -63.0, 2.2], [9.0, -14.0, 1.2]]:                       # and some who nearly did
		car(int(-p[1]) % 6, Vector3(p[0], 0, p[1]), p[2], int(p[1]) % 2 == 0)
	for p: Array in [[-24.0, -28.0], [24.0, -28.0], [-24.0, -44.0], [24.0, -44.0], [-6.0, -60.0], [14.0, -6.0]]:
		_s.rod(Vector3(p[0], 0, p[1]), Vector3(p[0], 7.0, p[1]), 0.1, STEEL.darkened(0.3), 6)
		_s.box(Vector3(p[0], 0.4, p[1]), Vector3(0.6, 0.8, 0.6), GOLD_DULL)
		block(Vector3(p[0], 1.5, p[1]), Vector3(0.6, 3, 0.6))
		_s.box(Vector3(p[0], 7.05, p[1]), Vector3(1.9, 0.16, 0.4), DARK)
	for p: Array in [[-24.0, -28.0, false], [24.0, -44.0, true], [-6.0, -60.0, false], [14.0, -6.0, false]]:
		_bulb(Vector3(p[0], 6.9, p[1]), SODIUM, 2.6, 14.0, p[2], 1.2)
	for p: Array in [[-12.5, -28.4, 0.0], [12.6, -45.4, PI], [-33.0, -61.0, 0.8], [7.0, -70.0, 1.9]]:
		prop("cart_row", 0, Vector3(p[0], 0, p[1]), p[2])
	for p: Array in [["cart", 0, -2.4, -48.0, 0.4], ["cart", 0, 3.4, -55.4, 2.0], ["cart", 0, 15.2, -66.0, 1.0], ["trash", 0, -15.6, -44.2, 0.4], ["trash", 1, 20.6, -30.4, 0.9], ["bin", 0, -5.2, -76.9, 0.0], ["bin", 1, 5.2, -76.9, 0.0], ["bench_seat", 0, -9.0, -76.8, 0.0], ["ice_box", 0, 8.0, -77.3, 0.0], ["ice_box", 0, 9.6, -77.3, 0.0],
			["vending", 0, 11.6, -77.4, 0.0], ["vending", 1, 12.7, -77.4, 0.0], ["cone", 0, -2.8, -37.0, 0.0], ["cone", 0, 2.8, -37.0, 0.0], ["suitcase", 1, -16.6, -30.0, 0.5], ["jersey", 0, -6.2, -11.0, 1.2], ["jersey", 1, 6.4, -9.0, 1.9]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	prop("tent", 0, Vector3(-30.0, 0, -8.0), PI / 2 + 0.1)
	prop("cot_sick", 0, Vector3(-31.0, 0, -7.4), PI / 2)
	prop("cot_sick", 1, Vector3(-28.4, 0, -9.0), PI / 2)
	_bulb(Vector3(-30.0, 2.9, -8.0), COLD, 1.5, 7.0, true)
	sign_text("TESTING\nRESULTS IN 15 MINUTES\nOR SOONER", Vector3(-26.0, 2.2, -5.0), PI / 2, 0.3, RED)
	_s.box(Vector3(-26.1, 2.2, -5.0), Vector3(0.08, 1.3, 2.4), PAPER)
	_s.rod(Vector3(-26.1, 0, -5.0), Vector3(-26.1, 1.6, -5.0), 0.05, STEEL, 5)
	# The pickup on its trailer, pointed the way people point things they have given up on
	box(Vector3(0, 0.75, -25.4), Vector3(3.0, 1.5, 6.4), Color(0.3, 0.3, 0.32))
	deco(Vector3(0, 0.3, -21.6), Vector3(1.0, 0.2, 1.6), DARK)
	for x: float in [-1.35, 1.35]:
		for z: float in [-23.6, -26.2]:
			_s.disc(Vector3(x * 1.13, 0.45, z), 0.45, 0.2, DARK, 9, STEEL)
	slope(Vector3(0, 1.5, -28.5), Vector3(0, 0.0, -35.6), 3.0, 0.2, STEEL.darkened(0.2))
	lamp(Vector3(2.6, 2.6, -24.2), WARM, 1.5, 7.0)
	scrawl("PLAN B", Vector3(1.56, 0.8, -25.2), PI / 2, 0.55, PAPER)
	stairs(Vector3(0, 0, -19.6), Vector3(0, 1.5, -22.2), 1.6, STEEL.darkened(0.3))
	_stain(Vector3(-4.0, 0, -40.0), 1.7)
	_stain(Vector3(6.0, 0, -58.0), 1.4)
	bang(&"gas", Vector3(7.0, 0, -77.0))
	bang(&"gas", Vector3(-20.6, 0, -55.0))
	bang(&"barrel", Vector3(21.4, 0, -19.4))
	bang(&"barrel", Vector3(-9.2, 0, -33.6))
	roam(Vector3(-8, 0, -36), 6.0, 5)
	roam(Vector3(12, 0, -28), 5.0, 4)
	roam(Vector3(-26, 0, -44), 5.0, 5)
	roam(Vector3(26, 0, -46), 5.0, 5)
	roam(Vector3(0, 0, -66), 6.0, 6)
	roam(Vector3(-29, 0, -12), 3.0, 3, &"feed")
	find(Vector3(-30.8, 0.9, -7.4), 0.3, ["medical"], true)
	find(Vector3(28.6, 0.02, -28.0), 0.3, ["ammo", "gun"])
	find(Vector3(-36.0, 0.02, -45.0), 0.3, ["gadget", "gun"])
	find(Vector3(12.0, 0.02, -7.0), 0.3, ["ammo", "small"])
	find(Vector3(36.4, 0.02, -70.0), 0.3, ["medical", "ammo"])
	scrap(Vector3(-37.6, 0, -26.0), 15)
	scrap(Vector3(37.6, 0, -42.0), 15)
	scrap(Vector3(-24.0, 0, -63.0), 10)
	scrawl("honk if you're still alive", Vector3(-39.3, 2.4, -36.0), PI / 2, 0.5, PAPER)
	boss(Vector3(16, 0, -70), PI * 0.8)



func _front() -> void:
	section("front")
	var sill := block_out(Vector3(0, 0.6, -78), Vector3(8.2, 1.2, 0.5))
	_sills.append(sill)
	wall_x(-78, -34, 34, 0.0, 8.2, WALL.darkened(0.2), SHELL, [[-4, 4, 0, 3.5, STEEL]])
	deco(Vector3(0, 6.6, -77.7), Vector3(40, 2.6, 0.3), RED.darkened(0.35))
	sign_text("BIG DEAL FOODS", Vector3(0, 6.9, -77.5), 0.0, 2.2, Color(1.0, 0.72, 0.3), true, 160.0)
	sign_text("OPEN 24 HOURS  (WE MEAN IT)", Vector3(0, 5.75, -77.5), 0.0, 0.7, Color(1.0, 0.4, 0.3), true, 120.0)
	for x: float in [-13.0, 0.0, 13.0]:
		lamp(Vector3(x, 5.4, -74.6), Color(1.0, 0.7, 0.42), 1.7, 11.0)
	box(Vector3(0, 4.2, -76.6), Vector3(14, 0.3, 2.8), RED.darkened(0.2))
	for x: float in [-6.6, 6.6]:
		_s.rod(Vector3(x, 0, -75.5), Vector3(x, 4.1, -75.5), 0.1, PAPER, 6)
		block(Vector3(x, 1.5, -75.5), Vector3(0.3, 3, 0.3))
	for i in 6:
		var x := -30.0 + i * 4.0 if i < 3 else 14.0 + (i - 3) * 6.0
		_hang(Vector3(x, 2.0, -77.86), 0.0, 3.2, 2.2, [CORAL, TEAL, CREAM][i % 3], [PAPER, RED, NAVY][i % 3], DARK)
		sign_text(["HAM\n2 FOR 1", "EGGS\nDON'T ASK", "FRESH-ISH\nPRODUCE", "TRY OUR\nCHEESE ROOM", "MILK\n(SOLID)", "WE BUY\nBOTTLES"][i], Vector3(x, 2.15, -77.78), 0.0, 0.5, [DARK, PAPER, RED][i % 3])
	scrawl("< ROOF STAIRS IF YOU'RE SHY", Vector3(-24.0, 3.7, -77.84), 0.02, 0.4, PAPER)
	scrawl("GARDEN CENTER'S QUIET  >", Vector3(27.0, 3.7, -77.84), -0.02, 0.4, PAPER)



## In the way while the ground is measured for walking, and gone afterwards.
func block_out(at: Vector3, size: Vector3) -> StaticBody3D:
	return Build.solid(self, size, Transform3D(Basis.IDENTITY, at), Build.WALLS)


func _garden() -> void:
	section("garden", true)
	ground(34, -112, 50, -78, 0.0, [Color(0.3, 0.27, 0.23), Color(0.34, 0.31, 0.26), Color(0.27, 0.25, 0.22)], 0.04)
	section("garden_things")
	wall_z(50, -112, -78, 0, 4.0, BRICK, BRICK)
	wall_x(-112, 34, 50, 0, 4.0, BRICK, BRICK)
	# The way in, if it isn't chained up
	wall_x(-78, 34, 36, 0, 4.0, WALL.darkened(0.2), SHELL)
	mesh_fence(Vector3(39.6, 0, -78), Vector3(40, 0, -78), 3.2)
	if garden_open:
		mesh_fence(Vector3(36.0, 0, -78.4), Vector3(35.0, 0, -81.4), 2.6, GREEN)
		_bulb(Vector3(36.4, 3.3, -77.8), Color(0.5, 1.0, 0.6), 1.7, 8.0)
	else:
		mesh_fence(Vector3(36.0, 0, -78), Vector3(39.6, 0, -78), 3.2, GREEN)
		sign_text("CLOSED\nON ACCOUNT OF THE BEES", Vector3(37.8, 1.9, -77.9), 0.0, 0.34, RED)
		_bulb(Vector3(36.4, 3.3, -77.8), Color(1.0, 0.35, 0.25), 1.4, 7.0)
	sign_text("GARDEN CENTER", Vector3(37.6, 4.4, -77.9), 0.0, 0.7, Color(0.6, 1.0, 0.6), true, 90.0)
	_s.rod(Vector3(34.4, 4.0, -77.95), Vector3(41.0, 4.0, -77.95), 0.05, STEEL, 5)
	for p: Array in [[-84.0, 38.0, 44.4], [-91.0, 40.0, 49.6], [-103.0, 36.0, 45.0]]:                       # tables of what used to be plants
		var x0: float = p[1]
		while x0 + 2.2 <= p[2] + 0.1:
			box(Vector3(x0 + 1.1, 0.42, p[0]), Vector3(2.1, 0.84, 1.1), WOOD)
			for i in 7:
				var at := Vector3(x0 + 0.2 + i * 0.28, 0.84, p[0] + _s.rand(-0.35, 0.35))
				_s.disc(at + Vector3(0, 0.07, 0), 0.08, 0.14, CORAL.darkened(0.2), 6)
				for k in 3:
					_s.rod(at + Vector3(0, 0.12, 0), at + Vector3(_s.rand(-0.16, 0.16), _s.rand(0.25, 0.5), _s.rand(-0.16, 0.16)), 0.012, Color(0.3, 0.26, 0.14), 3)
			x0 += 2.2
	for p: Array in [["hay", 0, 47.6, -81.0, 0.2], ["hay", 0, 48.4, -82.6, 1.0], ["pallet", 0, 44.0, -109.0, 0.1], ["fence", 0, 47.0, -106.0, 0.3], ["tires", 0, 36.0, -110.0, 0.0], ["crate", 1, 48.6, -98.0, 0.4], ["pallet_rack", 0, 42.0, -97.0, 0.0], ["cart", 0, 41.0, -87.4, 0.8], ["scarecrow", 0, 46.4, -101.4, 2.6], ["hose", 0, 35.0, -108.0, 0.0], ["wet_sign", 0, 36.4, -93.0, 0.3]]:
		if p[0] != "hose":
			prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	row("sandbags", Vector3(38.0, 0, -107.4), Vector3(42.0, 0, -107.4), 2.0, 0.95, 0.6)
	sign_text("MANURE  3 FOR 2", Vector3(40.0, 1.5, -107.0), 0.0, 0.34, GOLD_DULL)
	_s.rod(Vector3(40.0, 0, -107.05), Vector3(40.0, 1.3, -107.05), 0.03, WOOD, 4)
	_bulb(Vector3(49.7, 3.0, -95.0), WARM, 1.5, 8.5, true)
	_bulb(Vector3(34.3, 3.1, -96.4), Color(0.5, 1.0, 0.6), 1.5, 7.0)
	scrawl("watered them every day.\nstupid. loved it.", Vector3(49.86, 1.9, -88.0), -PI / 2, 0.3, PAPER)
	lair(Vector3(48.4, 0, -110.4))
	lair(Vector3(35.4, 0, -100.4))
	roam(Vector3(44, 0, -88), 3.0, 3)
	roam(Vector3(40, 0, -100), 3.0, 3)
	find(Vector3(44.0, 0.86, -91.0), 0.3, ["gadget", "medical"], garden_open)
	find(Vector3(48.0, 0.02, -104.4), 0.3, ["gun", "ammo"])
	scrap(Vector3(37.0, 0, -109.8), 20)
	if not garden_open:
		over(Vector3(37.8, 0, -76.9), Vector3(37.8, 0, -79.1))


func _roof() -> void:
	# Up the side
	section("roof_way", true)
	ground(-40, -104, -34, -78, 0.0, LOT, 0.02)
	section("roof_stairs")
	wall_x(-104, -40, -34, 0, 6, BRICK, BRICK)
	if roof_open:
		stairs(Vector3(-37.6, 0, -83.0), Vector3(-37.6, 8.25, -98.0), 1.8, STEEL.darkened(0.2), true)
		slab(-38.6, -101.5, -34.0, -98.0, 8.25, STEEL.darkened(0.2), 0.14)
		rail(Vector3(-38.6, 0, -83.0), Vector3(-38.6, 8.25, -98.0), STEEL)
		rail(Vector3(-38.6, 8.25, -98.0), Vector3(-38.6, 8.25, -101.5), STEEL)
		rail(Vector3(-38.6, 8.25, -101.5), Vector3(-34.0, 8.25, -101.5), STEEL)
		_bulb(Vector3(-34.2, 3.0, -82.0), Color(0.5, 1.0, 0.6), 1.7, 8.0)
	else:
		for i in 4:
			_s.box(Vector3(-37.6 + i * 0.5, 0.3 + i * 0.16, -88.0 - i * 1.3), Vector3(1.8, 0.08, 3.0), STEEL.darkened(0.3), Vector2.ONE, Vector3(0.2 * i, 0.5 * i, 0.1))
		prop("rubble", 0, Vector3(-37.0, 0, -91.0), 0.3)
		scrawl("roof stairs fell down.\nso did Kevin.", Vector3(-34.16, 2.0, -85.0), -PI / 2, 0.3, PAPER)
		_bulb(Vector3(-34.2, 3.0, -82.0), Color(1.0, 0.35, 0.25), 1.4, 7.0)
	lair(Vector3(-38.8, 0, -102.6))
	scrap(Vector3(-35.2, 0, -102.4), 20)
	find(Vector3(-35.0, 0.02, -95.0), 0.3, ["ammo", "small"])
	# On top. One pane of the skylight is out, and the manager's office is under it.
	section("roof", true)
	var tar := Color(0.25, 0.26, 0.27)
	for p: Array in [[-34.2, -150.2, -29.6, -77.8], [-29.6, -150.2, -27.0, -88.2], [-29.6, -85.6, -27.0, -77.8], [-27.0, -150.2, 0.0, -77.8], [0.0, -150.2, 34.2, -77.8]]:
		slab(p[0], p[1], p[2], p[3], 8.25, tar, 0.3, Color(0.2, 0.21, 0.22))
	section("roof_top")
	for p: Array in [[Vector3(0, 8.5, -77.9), Vector3(68, 0.5, 0.3)], [Vector3(34.1, 8.5, -114), Vector3(0.3, 0.5, 72)], [Vector3(-34.1, 8.5, -126.2), Vector3(0.3, 0.5, 47.8)], [Vector3(-34.1, 8.5, -87.6), Vector3(0.3, 0.5, 20)], [Vector3(0, 8.5, -150.1), Vector3(68, 0.5, 0.3)]]:
		box(p[0], p[1], SHELL.darkened(0.3), Build.THINGS)
	for z: float in [-88.3, -85.5]:
		box(Vector3(-28.3, 8.35, z), Vector3(3.0, 0.2, 0.2), STEEL, Build.THINGS)
	shine(Vector3(-28.3, 8.28, -88.42), Vector3(2.4, 0.03, 0.05), Color(0.5, 1.0, 0.6), 1.2)
	for p: Array in [["skylight", 0, -16.0, -96.0], ["skylight", 0, 2.0, -96.0], ["skylight", 0, 18.0, -96.0], ["skylight", 0, -16.0, -124.0], ["skylight", 0, 2.0, -124.0], ["skylight", 0, 18.0, -124.0], ["ac", 0, -24.0, -106.0], ["ac", 0, 10.0, -84.0], ["ac", 0, 26.0, -108.0], ["vent", 0, -8.0, -86.0], ["vent", 1, 12.0, -110.0], ["vent", 0, -22.0, -136.0], ["sat_dish", 0, -30.0, -96.0]]:
		prop(p[0], p[1], Vector3(p[2], 8.25, p[3]), 0.0, 1.2 if p[0] == "ac" else 1.0)
	prop("tent", 0, Vector3(4.0, 8.25, -116.0), 0.3, 0.8)
	prop("bedroll", 0, Vector3(4.2, 8.25, -116.4), 0.4)
	prop("lantern", 1, Vector3(3.0, 8.25, -113.0), 0.0, 0.45, false)
	lamp(Vector3(3.0, 9.4, -113.0), WARM, 1.3, 7.0)
	for i in 3:                                          # somebody asked nicely
		sign_text(["S", "O", "S"][i], Vector3(14.0 + i * 3.4, 8.29, -134.0), 0.0, 3.6, PAPER).rotation.x = -PI / 2
	scrawl("(SEND OLD SCOTCH)", Vector3(17.4, 8.29, -131.0), 0.0, 0.7, PAPER).rotation.x = -PI / 2
	find(Vector3(5.2, 8.27, -117.6), 0.3, ["gun"], roof_open)
	find(Vector3(2.4, 8.27, -115.0), 0.3, ["gadget", "medical"], roof_open)
	scrap(Vector3(30.0, 8.25, -146.0), 25)
	if roof_open:
		lair(Vector3(31.0, 8.25, -84.0))
		lair(Vector3(-31.0, 8.25, -146.0))
		roam(Vector3(-20, 8.25, -90), 4.0, 3)
		roam(Vector3(8, 8.25, -104), 5.0, 4)
	drops.append(AABB(Vector3(-30.2, 3.0, -89), Vector3(4.0, 6.5, 4.2)))
	drop_link(Vector3(-28.3, 8.25, -84.6), Vector3(-28.3, 3.8, -87.0))

# --- The store ---------------------------------------------------------------------------------------------------------------------------------------------------

func _inside() -> void:
	section("store")
	wall_z(-34, -150, -78, 0.0, 8.2, SHELL, WALL.darkened(0.2), [[-147.0, -145.6, 0, 2.2]])
	wall_z(34, -150, -78, 0.0, 8.2, WALL.darkened(0.2), SHELL, [[-98.2, -95.2, 0, 2.8, GREEN]])
	wall_x(-150, -34, 34, 0.0, 8.2, SHELL, SHELL, [[8.0, 10.0, 0, 2.4, RED]])
	slab(-34, -150, 34, -78, 0.0, CONC, 0.3)
	tiles(-33.9, -149.9, 33.9, -78.1, 0.0, Color(0.62, 0.62, 0.58), Color(0.56, 0.57, 0.55), 1.6)
	for x: float in [-11.5, 11.5]:                         # posts
		for z: float in [-95.0, -114.5, -134.0]:
			box(Vector3(x, 4.0, z), Vector3(0.5, 8.0, 0.5), SHELL.lightened(0.1))
	for z: float in [-86.0, -104.0, -122.0, -140.0]:
		deco(Vector3(0, 7.6, z), Vector3(67, 0.3, 0.3), SHELL.darkened(0.3))
	# What light is left
	for p: Array in [[-8.0, -84.0, COLD, 2.2, false], [18.0, -84.5, COLD, 2.0, true], [-9.0, -106.0, COLD, 2.0, true], [14.0, -109.0, COLD, 2.0, false], [-1.0, -126.0, COLD, 1.8, true], [-26.0, -112.0, Color(0.7, 1.0, 0.75), 1.7, false], [22.0, -130.0, COLD, 1.7, false]]:
		_s.rod(Vector3(p[0], 5.6, p[1]), Vector3(p[0], 8.0, p[1]), 0.02, DARK, 3)
		_bulb(Vector3(p[0], 5.6, p[1]), p[2], p[3], 13.0, p[4], 2.6)
	# Where one pays
	for i in 8:
		prop("checkout", i, Vector3(-13.0 + i * 3.5, 0, -90.5), 0.0, 1.0, false)
		block(Vector3(-13.0 + i * 3.5, 0.52, -90.5), Vector3(0.9, 1.04, 2.9), 0.0, Build.THINGS)
	box(Vector3(-9.2, 0.5, -96.4), Vector3(1.0, 1.0, 0.8), WOOD)
	sign_text("KITCHEN STUFF", Vector3(-9.2, 0.6, -95.98), 0.0, 0.2, PAPER)
	for p: Array in [[-7.8, -90.5], [6.2, -90.5]]:
		_bulb(Vector3(p[0], 2.72, p[1] - 0.2), Color(1.0, 0.85, 0.6), 0.8, 4.5)
	prop("cash_bag", 0, Vector3(-6.0, 0.95, -90.1), 0.3, 0.7, false)
	prop("cart_row", 0, Vector3(6.6, 0, -80.3), PI / 2)
	prop("cart_row", 0, Vector3(9.6, 0, -80.3), PI / 2)
	for p: Array in [["cart", 0, -2.0, -85.0, 0.5], ["cart", 0, 16.0, -86.4, 2.4], ["trash", 1, -14.6, -86.0, 0.4], ["wet_sign", 0, 2.0, -95.2, 0.3], ["mop", 0, 2.7, -95.6, 0.0], ["news_box", 0, 13.0, -78.9, 0.0], ["photo_camera", 0, 15.0, -79.4, PI], ["vending", 2, 17.4, -78.9, PI], ["fan", 0, -17.0, -79.4, 2.4]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	scrawl("10 ITEMS OR LESS\nlike you're in a hurry", Vector3(11.5, 3.2, -94.74), 0.0, 0.34, PAPER)
	_stain(Vector3(2.0, 0, -87.0), 1.8)
	_stain(Vector3(-8.0, 0, -100.0), 1.5)
	# The desk with the radio
	box(Vector3(26.0, 0.5, -86.0), Vector3(9.0, 1.0, 0.8), TEAL.darkened(0.2))
	box(Vector3(21.9, 0.5, -84.0), Vector3(0.8, 1.0, 3.2), TEAL.darkened(0.2))
	deco(Vector3(26.0, 1.03, -86.0), Vector3(9.1, 0.07, 0.95), PAPER)
	sign_text("CUSTOMER DISSERVICE", Vector3(26.0, 3.6, -86.3), PI, 0.7, GOLD_DULL, true, 70.0)
	sign_text("CUSTOMER DISSERVICE", Vector3(26.0, 3.6, -86.2), 0.0, 0.7, GOLD_DULL, true, 70.0)
	_bulb(Vector3(27.0, 3.1, -84.0), WARM, 1.9, 8.0)
	prop("desk", 0, Vector3(29.6, 0, -79.0), 0.0)
	for p: Array in [["file_box", 0, 32.6, -79.0, 0.0], ["boxes", 1, 32.6, -82.6, 0.2], ["stool", 0, 27.0, -84.2, 0.0], ["locker", 0, 33.3, -85.0, PI / 2], ["boxes", 2, 23.6, -79.4, 0.5]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	scrawl("IF THE RADIO TALKS, TALK BACK.\nit's a real person. I checked.", Vector3(27.0, 2.2, -78.14), PI, 0.24, RED)
	_radio = Thing.make(self, Vector3(27.0, 1.06, -85.9), "Call the vet", "radio", [], 1.0, 2.3)
	_radio.mark = 0.5
	_radio.enabled = false
	var rs := Shape.new(8)
	rs.box(Vector3(0, 0.16, 0), Vector3(0.56, 0.3, 0.26), Color(0.24, 0.28, 0.26))
	rs.box(Vector3(-0.12, 0.17, 0.135), Vector3(0.22, 0.2, 0.01), DARK)
	rs.rod(Vector3(0.22, 0.3, -0.06), Vector3(0.34, 0.9, -0.06), 0.008, STEEL, 4)
	rs.glow = 1.4
	rs.box(Vector3(0.15, 0.22, 0.135), Vector3(0.16, 0.06, 0.01), Color(0.4, 1.0, 0.55))
	_radio.model(rs.commit())
	note(Vector3(24.2, 1.08, -86.0), 0.3, "Complaints, last page", "1. Ham was warm.\n2. Ham was moving.\n3. Cashier bit me.\n4. Asked for the manager. Manager bit me.\n5. You are out of dog food and I do not own a dog, I just want you to know that is where things are at.")
	find(Vector3(29.2, 0.82, -79.0), 0.3, ["small", "ammo"])
	find(Vector3(-14.4, 0.02, -80.6), 0.3, ["medical", "gadget"])
	ammo_pile(Vector3(31.6, 0, -84.0), 0.4)
	scrap(Vector3(32.8, 0, -87.6), 15)
	lair(Vector3(32.8, 0, -80.6))
	lair(Vector3(-19.4, 0, -79.6))
	roam(Vector3(-4, 0, -85), 4.0, 4)
	roam(Vector3(18, 0, -95), 2.4, 2)
	floors.append([AABB(Vector3(-34, -0.2, -182), Vector3(68, 9, 104)), "concrete"])
	waters.append(AABB(Vector3(-4, -0.1, -148.6), Vector3(10, 0.25, 3.4)))                       # the freezers have given up
	deco(Vector3(1, 0.02, -146.9), Vector3(10, 0.02, 3.4), Color(0.2, 0.27, 0.3))


func _office() -> void:
	section("office")
	var inn := Color(0.5, 0.46, 0.36)
	slab(-34, -94.0, -22, -78, 3.8, WOOD.darkened(0.1), 0.25, SHELL)
	wall_z(-22, -91.6, -78, 3.8, 1.05, inn, inn)
	wall_z(-22, -91.6, -78, 6.9, 1.1, inn, inn)
	wall_x(-94.0, -34, -22, 3.8, 4.3, inn, SHELL, [[-31.0, -25.0, 1.05, 3.1, STEEL]])
	for z: float in [-88.2, -84.8, -81.4]:
		_s.rod(Vector3(-22, 4.8, z), Vector3(-22, 7.0, z), 0.05, STEEL, 4)
	stairs(Vector3(-15.2, 0, -92.8), Vector3(-22.0, 3.8, -92.8), 1.8, WOOD)
	rail(Vector3(-15.2, 0, -91.9), Vector3(-22.0, 3.8, -91.9), STEEL)
	wall_z(-22, -94.0, -78, 0.0, 3.6, SHELL, SHELL, [[-88.0, -85.0, 0, 2.5, STEEL]])
	wall_x(-94.0, -34, -22, 0.0, 3.6, SHELL, SHELL)
	sign_text("MANAGER ON DUTY", Vector3(-21.8, 5.1, -85.0), PI / 2, 0.44, PAPER)
	scrawl("sure", Vector3(-21.78, 4.72, -83.4), PI / 2, 0.3, RED)
	for p: Array in [["desk", 0, -31.0, -79.1, 0.0], ["cabinet_file", 0, -26.0, -78.9, 0.0], ["cot", 0, -33.2, -90.6, 0.0], ["chair", 0, -30.6, -80.6, 2.8], ["fan", 0, -33.2, -83.6, 1.2], ["safe_box", 0, -33.5, -87.0, -PI / 2], ["hat_stand", 0, -22.8, -79.0, 0.0], ["table", 1, -25.8, -92.9, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 3.82, p[3]), p[4])
	_bulb(Vector3(-28.0, 7.9, -81.6), WARM, 1.8, 8.0)
	_bulb(Vector3(-28.0, 3.4, -86.0), COLD, 1.5, 7.5, true)
	note(Vector3(-30.0, 4.64, -79.0), 0.2, "Manager's diary", "Day 1: Corporate says stay open.\nDay 3: Corporate says stay open.\nDay 9: Corporate says braaah.\nDay 10: Stayed open.\n\nSold one (1) turkey baster today. Man paid in teeth. Put it in the book as cash.")
	find(Vector3(-25.2, 4.64, -92.9), 0.3, ["gun", "gadget"], true)
	find(Vector3(-33.2, 4.4, -90.6), 0.3, ["medical"])
	scrap(Vector3(-32.8, 3.82, -85.0), 30)
	lair(Vector3(-33.0, 3.8, -93.0))
	# Under it: where the staff smoked
	for p: Array in [["table", 0, -28.6, -82.0, 0.2], ["chair", 0, -27.0, -81.2, 1.9], ["chair", 0, -30.2, -82.6, -1.4], ["vending", 1, -33.3, -80.0, -PI / 2], ["fridge", 0, -33.3, -81.4, -PI / 2], ["locker", 0, -24.0, -78.9, 0.0], ["locker", 1, -25.0, -78.9, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	scrawl("BREAK ROOM\nit sure did", Vector3(-28.0, 2.5, -78.14), PI, 0.34, RED)
	find(Vector3(-28.4, 0.84, -82.0), 0.3, ["small", "medical"])
	closet(Vector3(-32.0, 0, -93.2), PI, TEAL.darkened(0.2))
	closet(Vector3(-30.0, 0, -93.2), PI, TEAL.darkened(0.2))
	roam(Vector3(-28, 0, -87), 2.4, 3, &"sit")
	opening(Vector3(-22, 0, -88.0), Vector3(-22, 0, -85.0))


const SIGNS := ["BREAD\nit's moving", "SOUP\nno hoarding", "CHIPS\nnever worth it", "LIQUOR\n& greeting cards", "CANDY\n& insulin", "PAPER\none per asshole", "TOOLS\nfor fools", "BEANS\n(the musical aisle)", "PETS & SEASONAL\ngod help you"]

func _aisles() -> void:
	section("aisles")
	var xs: Array[float] = [-20.0, -14.6, -9.2, -3.8, 1.6, 7.0, 12.4, 18.6]
	for i in xs.size():
		var x := xs[i]
		for part: Array in [[-112.0, -97.6], [-131.2, -116.8]]:
			if i == 2 and part[0] < -120.0 or i == 5 and part[0] > -113.0:
				continue
			row("gondola", Vector3(x, 0, part[0]), Vector3(x, 0, part[1]), 2.4, 1.98, 1.0, 9)
	for i in 6:                                          # two that fell over, and what was on them
		for p: Array in [[-9.2, -130.0], [7.0, -110.8]]:
			_s.box(Vector3(p[0] + 0.2, 0.42, p[1] + i * 2.4), Vector3(2.0, 0.5, 2.36), PAPER.darkened(0.25), Vector2.ONE, Vector3(0, 0, 0.16))
			_s.box(Vector3(p[0] - 1.3 + _s.rand(-0.4, 0.4), 0.12, p[1] + i * 2.4 + _s.rand(-0.7, 0.7)), Vector3(0.3, 0.24, 0.4), _s.pick([CORAL, TEAL, GOLD_DULL, RED]), Vector2.ONE, Vector3(0, _s.rand(0, 3), 0))
	block(Vector3(-9.0, 0.4, -124.0), Vector3(2.1, 0.8, 14.4), 0.0, Build.THINGS)
	block(Vector3(7.2, 0.4, -104.8), Vector3(2.1, 0.8, 14.4), 0.0, Build.THINGS)
	for i in 9:
		var x := -24.0 if i == 0 else 22.0 if i == 8 else (xs[i - 1] + xs[i]) * 0.5
		for z: float in [-98.4, -129.6]:
			var nine := i == 8
			_s.rod(Vector3(x, 4.9, z), Vector3(x, 8.0, z), 0.015, DARK, 3)
			_s.box(Vector3(x, 4.2, z), Vector3(3.5, 1.3, 0.1), RED if nine else NAVY.lightened(0.05))
			for side: float in [1.0, -1.0]:
				sign_text(str(i + 1), Vector3(x - 1.38 * side, 4.25, z + 0.07 * side), 0.0 if side > 0.0 else PI, 0.9, PAPER, nine, 70.0)
				sign_text(SIGNS[i], Vector3(x + 0.32 * side, 4.25, z + 0.07 * side), 0.0 if side > 0.0 else PI, 0.26, PAPER, nine, 40.0)
	lamp(Vector3(22.0, 3.4, -98.0), Color(1.0, 0.3, 0.2), 1.3, 6.0)
	# Aisle nine: pets, Christmas, and the people who fought over both
	for z: float in [-104.0, -109.6, -122.0]:
		prop("glass_case", 1, Vector3(24.6, 0, z), PI / 2)
		shine(Vector3(24.6, 0.9, z), Vector3(0.5, 0.3, 1.8), Color(0.3, 0.7, 0.9), 0.7)
		lamp(Vector3(23.8, 1.4, z), Color(0.35, 0.75, 1.0), 1.0, 4.5)
	scrawl("fish are fine.\nfish are doing GREAT.", Vector3(33.86, 2.5, -107.0), -PI / 2, 0.34, PAPER)
	for i in 4:                                          # trees nobody will decorate
		_s.loft([[Vector3(28.0 + i * 1.3, 0.2, -112.0 + (i % 2) * 1.4), 0.7, 0.7, Color(0.13, 0.25, 0.17)], [Vector3(28.0 + i * 1.3, 2.3, -112.0 + (i % 2) * 1.4), 0.03, 0.03, Color(0.16, 0.3, 0.2)]], 7, true, true)
		block(Vector3(28.0 + i * 1.3, 0.8, -112.0 + (i % 2) * 1.4), Vector3(0.7, 1.6, 0.7), 0.0, Build.THINGS)
	for k in 10:
		shine(Vector3(28.0 + (k % 4) * 1.3 + _s.rand(-0.3, 0.3), 0.6 + k * 0.14, -111.5 + (k % 2) * 1.4), Vector3(0.06, 0.06, 0.06), [Color(1.0, 0.3, 0.25), Color(0.4, 1.0, 0.5), Color(1.0, 0.8, 0.35)][k % 3], 1.6)
	prop("doll_stand", 0, Vector3(31.8, 0, -102.0))
	prop("fan", 0, Vector3(32.8, 0, -115.6), 1.8)
	box(Vector3(30.0, 0.45, -100.6), Vector3(4.0, 0.9, 1.2), WOOD)
	for i in 3:
		prop("dog_bowl", 0, Vector3(28.8 + i * 1.1, 0.9, -100.6), 0.0, 1.0, false)
	# Vegetables, or what they became
	for i in 5:
		prop("produce", i, Vector3(-27.0 - (i % 2) * 3.6, 0, -101.0 - i * 3.0), 0.0)
	sign_text("PRODUCE\nIT'S PRODUCING SOMETHING", Vector3(-33.84, 4.0, -108.0), PI / 2, 0.6, Color(0.5, 0.8, 0.45))
	# Milk, along the back
	for i in 7:
		prop("freezer", i, Vector3(-9.0 + i * 2.45 + (2.6 if i > 6 else 0.0), 0, -149.3), PI)
	for x: float in [-7.0, -1.0, 4.0]:
		lamp(Vector3(x, 1.7, -147.6), Color(0.7, 0.9, 1.0), 1.5, 6.5, x == -1.0)
	sign_text("DAIRY", Vector3(-1.0, 4.4, -149.8), 0.0, 1.3, PAPER)
	sign_text("DIARY", Vector3(-1.0, 3.5, -149.8), -0.0, 0.5, RED)
	box(Vector3(-3.4, 0.5, -132.9), Vector3(3.0, 1.0, 1.0), WOOD)                                      # end of the liquor aisle
	for i in 7:
		prop("bottle", i, Vector3(-4.6 + i * 0.36, 1.0, -133.0), 0.0, 0.8, false)
	sign_text("LAST CALL", Vector3(-3.4, 1.9, -132.9), 0.0, 0.4, RED)
	scrawl("DAY 15: built a fort out of beans.\nDAY 16: ate the north wall.", Vector3(19.0, 2.4, -149.84), 0.0, 0.3, DARK)
	for i in 4:
		prop("boxes", i, Vector3(16.6 + i * 1.5, 0, -147.0 + (i % 2) * 0.8), 0.2 * i)
	# The way out
	sign_text("EMERGENCY EXIT", Vector3(9.0, 2.95, -149.82), 0.0, 0.5, Color(1.0, 0.35, 0.25), true, 70.0)
	sign_text("ALARM WILL SOUND. REALLY.", Vector3(9.0, 2.58, -149.82), 0.0, 0.24, PAPER)
	_bulb(Vector3(9.0, 3.5, -149.7), Color(1.0, 0.3, 0.2), 1.5, 7.0)
	bang(&"gas", Vector3(14.6, 0, -114.4))
	bang(&"gas", Vector3(-17.2, 0, -114.6))
	bang(&"barrel", Vector3(-24.6, 0, -132.0))
	roam(Vector3(-17, 0, -105), 1.5, 2)
	roam(Vector3(-1, 0, -114), 2.5, 3)
	roam(Vector3(10, 0, -124), 1.5, 2)
	roam(Vector3(-25, 0, -106), 2.6, 3, &"feed")
	roam(Vector3(22, 0, -112), 1.8, 3)
	roam(Vector3(2, 0, -141), 4.0, 5)
	roam(Vector3(24, 0, -142), 3.0, 3)
	lair(Vector3(-32.6, 0, -127.0))
	lair(Vector3(32.6, 0, -119.2))
	lair(Vector3(32.4, 0, -147.6))
	lair(Vector3(-31.8, 0, -98.6))
	find(Vector3(-1.1, 0.02, -104.0), 0.3, ["gadget", "small"])
	find(Vector3(9.8, 0.02, -128.0), 0.3, ["medical", "gadget"])
	find(Vector3(-17.3, 0.02, -122.0), 0.3, ["ammo", "small"])
	find(Vector3(30.8, 0.92, -100.6), 0.3, ["medical"])
	find(Vector3(15.5, 0.02, -106.0), 0.3, ["gun", "ammo"])
	find(Vector3(18.0, 0.9, -146.4), 0.3, ["ammo"], true)
	scrap(Vector3(-32.6, 0, -117.0), 15)
	scrap(Vector3(32.6, 0, -104.6), 15)
	scrap(Vector3(4.3, 0, -120.0), 10)
	boss(Vector3(-16, 0, -138), PI)
	closet(Vector3(31.0, 0, -149.2), 0.0, SHELL.lightened(0.1))


func _pharmacy() -> void:
	section("pharmacy")
	var inn := Color(0.75, 0.8, 0.78)
	wall_z(26, -137, -121, 0, 3.6, inn, TEAL, [[-130.0, -123.0, 1.0, 2.6, PAPER], [-136.2, -134.4, 0, 2.4, PAPER]])
	wall_x(-121, 26, 34, 0, 3.6, TEAL, inn)
	wall_x(-137, 26, 34, 0, 3.6, inn, TEAL)
	slab(25.9, -137.1, 34, -120.9, 3.75, TEAL.darkened(0.3), 0.16, PAPER)
	box(Vector3(26.0, 0.5, -126.5), Vector3(0.9, 1.0, 7.0), PAPER)
	sign_text("PHARMACY", Vector3(25.8, 4.4, -128.0), -PI / 2, 0.9, Color(0.5, 1.0, 0.7), true, 80.0)
	sign_text("ASK ABOUT OUR SIDE EFFECTS", Vector3(25.82, 3.2, -128.0), -PI / 2, 0.3, DARK)
	for z: float in [-131.4, -128.8, -126.2]:
		prop("shelf", int(-z) % 3, Vector3(30.6, 0, z), PI / 2)
	prop("desk", 0, Vector3(30.0, 0, -121.8), 0.0)
	prop("stool", 0, Vector3(27.4, 0, -125.0))
	prop("incubator", 0, Vector3(33.2, 0, -124.0), PI / 2)
	_bulb(Vector3(29.0, 3.55, -125.4), COLD, 1.8, 7.5, false, 1.4)
	_bulb(Vector3(29.0, 3.55, -134.0), COLD, 1.4, 6.0, true, 1.4)
	scrawl("two a day. then four a day.\nthen the bottle. then the pharmacist.", Vector3(33.86, 2.3, -131.0), -PI / 2, 0.2, RED)
	find(Vector3(29.4, 0.82, -121.8), 0.3, ["medical"], true)
	find(Vector3(32.6, 0.02, -135.6), 0.3, ["medical", "small"], true)
	scrap(Vector3(33.0, 0, -122.4), 15)
	lair(Vector3(33.0, 0, -136.0))
	roam(Vector3(28.4, 0, -131.0), 1.2, 2)


func _butcher() -> void:
	section("butcher")
	var tile := Color(0.78, 0.8, 0.78)
	wall_x(-143.6, -34, -12, 0, 3.8, tile, RED.darkened(0.3), [[-29.0, -18.0, 1.05, 2.8, PAPER], [-15.0, -13.2, 0, 2.4, PAPER]])
	wall_z(-12, -150, -143.6, 0, 3.8, SHELL, tile)
	slab(-34, -150, -11.9, -143.5, 3.95, SHELL.darkened(0.3), 0.16, tile)
	box(Vector3(-23.5, 0.52, -143.0), Vector3(11.0, 1.04, 0.9), PAPER)
	shine(Vector3(-23.5, 0.7, -142.53), Vector3(10.4, 0.4, 0.02), Color(1.0, 0.75, 0.7), 0.35)
	for i in 6:
		_s.rock(Vector3(-28.0 + i * 1.7, 1.14, -142.9), Vector3(0.5, 0.2, 0.34), [Color(0.5, 0.2, 0.18), Color(0.42, 0.3, 0.24)][i % 2])
	sign_text("MEAT", Vector3(-23.5, 4.5, -143.4), 0.0, 1.3, Color(1.0, 0.4, 0.32), true, 80.0)
	sign_text("DON'T ASK WHO", Vector3(-23.5, 3.35, -143.44), 0.0, 0.36, PAPER)
	for p: Array in [["table", 1, -20.6, -146.0, 0.0], ["hog", 0, -28.0, -147.0, 0.3], ["sink", 0, -16.0, -149.4, PI], ["table", 1, -31.9, -142.2, PI / 2], ["barrel", 1, -33.0, -144.8, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	for i in 4:                                          # hooks
		_s.rod(Vector3(-26.0 + i * 2.0, 3.8, -148.4), Vector3(-26.0 + i * 2.0, 2.9, -148.4), 0.015, STEEL, 4)
		if i % 2 == 0:
			_s.rock(Vector3(-26.0 + i * 2.0, 2.2, -148.4), Vector3(0.5, 1.3, 0.4), Color(0.5, 0.24, 0.2))
	_bulb(Vector3(-22.0, 3.7, -146.8), COLD, 1.7, 7.5, true, 1.2)
	_stain(Vector3(-24.0, 0, -146.2), 1.6)
	scrawl("NOT HAM", Vector3(-20.0, 2.6, -149.86), 0.0, 0.5)
	find(Vector3(-21.2, 0.86, -146.0), 0.3, ["small", "gadget"])
	lair(Vector3(-13.2, 0, -149.0))
	roam(Vector3(-24, 0, -147.4), 1.6, 2, &"feed")
	# The plastic strips at the back don't lead to the cold room
	for i in 5:
		_s.box(Vector3(-33.82, 1.1, -147.0 + 0.14 + i * 0.28), Vector3(0.02, 2.2, 0.26), Color(0.62, 0.68, 0.66), Vector2.ONE, Vector3(0, 0, 0.03 * (i % 3)))
	section("cheese")
	var gold := Color(0.7, 0.58, 0.34)
	wall_z(-40, -150, -143.6, 0, 3.0, gold, BRICK)
	wall_x(-150, -40, -34, 0, 3.0, BRICK, gold)
	wall_x(-143.6, -40, -34, 0, 3.0, gold, BRICK)
	slab(-40.1, -150.1, -34, -143.5, 0.0, WOOD, 0.2)
	slab(-40.1, -150.1, -34, -143.5, 3.15, BRICK, 0.16, WOOD)
	for i in 3:
		prop("shelf", 0, Vector3(-38.8 + i * 1.9, 0, -149.5), PI)
		for k in 3:
			_s.disc(Vector3(-38.8 + i * 1.9, 1.24 - k * 0.5, -149.4), 0.24, 0.2, [Color(0.9, 0.72, 0.28), Color(0.86, 0.8, 0.6), Color(0.8, 0.5, 0.2)][(i + k) % 3], 9)
	prop("lounger", 0, Vector3(-38.4, 0, -146.0), 0.5)
	prop("lamp", 0, Vector3(-39.3, 0, -144.4), 0.0, 0.6, false)
	lamp(Vector3(-38.0, 2.0, -145.6), WARM, 1.9, 6.5)
	scrawl("THE CHEESE ROOM IS REAL.\nsix years they lied to me.", Vector3(-37.0, 2.3, -143.74), PI, 0.24, DARK)
	find(Vector3(-36.0, 0.02, -144.6), 0.4, ["gun"], true)
	find(Vector3(-37.2, 0.02, -144.8), 0.4, ["medical"], true)
	find(Vector3(-39.2, 0.02, -147.8), 0.4, ["gadget"], true)
	scrap(Vector3(-34.9, 0, -149.0), 35)
	secret(AABB(Vector3(-40, 0, -150), Vector3(5.8, 3, 6.3)), "The cheese room")

# --- Out the back ------------------------------------------------------------------------------------------------------------------------------------------------

func _stock() -> void:
	section("stock")
	var conc := Color(0.45, 0.45, 0.44)
	slab(-34, -185, 34, -150, 0.0, conc, 0.3)
	slab(-34.2, -182.2, 34.2, -150.2, 7.25, Color(0.24, 0.25, 0.26), 0.25, Color(0.2, 0.2, 0.21))
	wall_z(-34, -182, -150, 0, 7, conc, BRICK)
	wall_z(34, -182, -150, 0, 7, BRICK, conc)
	wall_x(-182, -34, 34, 0, 7, WALL.darkened(0.3), conc, [[-12.0, -7.0, 0, 3.6, GOLD_DULL], [20.0, 22.0, 0, 2.4, STEEL], [-28.0, -23.0, 0, 3.6, GOLD_DULL]])
	for p: Array in [[-27.0, -180.0, -156.0], [-20.5, -170.0, -152.0], [-14.0, -176.0, -160.0], [-2.0, -178.0, -158.0], [4.4, -170.0, -152.0], [13.6, -166.0, -154.0]]:
		var cut: float = (p[1] + p[2]) * 0.5
		if p[2] - p[1] > 18.5:
			row("pallet_rack", Vector3(p[0], 0, p[1]), Vector3(p[0], 0, cut - 1.6), 3.1, 3.9, 1.1)
			row("pallet_rack", Vector3(p[0], 0, cut + 1.6), Vector3(p[0], 0, p[2]), 3.1, 3.9, 1.1)
		else:
			row("pallet_rack", Vector3(p[0], 0, p[1]), Vector3(p[0], 0, p[2]), 3.1, 3.9, 1.1)
	prop("forklift", 0, Vector3(-8.2, 0, -166.0), 0.5, 1.0, true, true)
	prop("forklift", 0, Vector3(9.4, 0, -174.4), 2.4, 1.0, true, true)
	for p: Array in [["pallet", 1, 1.0, -155.6, 0.1], ["crate", 0, 1.3, -168.0, 0.3], ["crate", 1, -10.6, -158.0, 0.1], ["boxes", 1, -17.4, -164.0, 0.4], ["boxes", 2, 7.4, -162.0, 0.2], ["pallet", 0, -24.0, -174.0, 0.2], ["cart", 0, 10.6, -156.6, 1.0], ["barrel", 0, -32.8, -170.0, 0.0], ["desk", 0, -31.4, -151.0, 0.0], ["boxes", 0, -26.0, -170.6, 0.3]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	for p: Vector3 in [Vector3(9, 5.6, -158), Vector3(-5, 5.6, -170), Vector3(-17, 5.6, -178), Vector3(-9.5, 4.2, -181.4)]:
		_s.rod(p, p + Vector3(0, 1.6, 0), 0.02, DARK, 3)
		_red.append(lamp(p, Color(1.0, 0.22, 0.14), 1.2, 11.0))
		shine(p, Vector3(0.3, 0.14, 0.3), Color(1.0, 0.25, 0.15), 1.4)
	_bulb(Vector3(-9.5, 3.9, -181.6), Color(0.5, 1.0, 0.6), 1.8, 9.0)
	_bulb(Vector3(-31.0, 4.0, -152.0), WARM, 1.4, 7.0, true)
	sign_text("DOCK  <<<", Vector3(-2.0, 4.4, -157.8), 0.0, 0.6, GOLD_DULL, true, 60.0)
	sign_text("DOCK", Vector3(-9.5, 4.3, -181.8), 0.0, 0.7, GOLD_DULL, true, 60.0)
	scrawl("they stack real neat\nif you let them go stiff first", Vector3(-33.86, 2.4, -160.0), PI / 2, 0.3, DARK)
	find(Vector3(-31.0, 0.82, -151.0), 0.3, ["ammo", "gun"], true)
	find(Vector3(-31.8, 0.02, -176.0), 0.3, ["medical", "gadget"])
	scrap(Vector3(-32.6, 0, -180.4), 20)
	lair(Vector3(-32.4, 0, -165.0))
	lair(Vector3(-24.0, 0, -152.0))
	lair(Vector3(15.6, 0, -180.4))
	lair(Vector3(16.6, 0, -151.6))
	lair(Vector3(-16.8, 0, -152.4))
	# The cold room: shorter, if its door gives
	var ice := Color(0.74, 0.82, 0.86)
	wall_x(-168, 17, 34, 0, 4.2, ice, conc)
	wall_z(17, -182, -168, 0, 4.2, ice, conc, [[-172.4, -170.2, 0, 2.5, STEEL]])
	slab(17, -182, 34, -168, 4.35, conc, 0.16, ice)
	if cold_open:
		sign_text("COLD ROOM", Vector3(16.8, 3.0, -171.3), -PI / 2, 0.5, Color(0.6, 0.9, 1.0), true, 60.0)
	else:
		planks(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(16.8, 0, -171.3)), 2.2, 2.4)
		block(Vector3(17, 1.2, -171.3), Vector3(0.2, 2.4, 2.2))
		scrawl("froze shut", Vector3(16.8, 2.9, -171.3), -PI / 2, 0.36, PAPER)
	for i in 8:
		var at := Vector3(21.0 + (i % 4) * 3.0, 4.2, -172.0 - (i / 4) * 5.0)
		_s.rod(at, at - Vector3(0, 1.0, 0), 0.015, STEEL, 4)
		_s.rock(at - Vector3(0, 1.9, 0), Vector3(0.6, 1.6, 0.46), [Color(0.52, 0.26, 0.24), Color(0.58, 0.34, 0.3)][i % 2])
	lamp(Vector3(24.0, 3.2, -175.0), Color(0.6, 0.85, 1.0), 1.7, 10.0)
	shine(Vector3(24.0, 4.1, -175.0), Vector3(1.6, 0.07, 0.16), Color(0.7, 0.9, 1.0), 1.3)
	for i in 3:
		prop("body_bag", 0, Vector3(31.6, 0, -171.0 - i * 1.3), PI / 2 + 0.1 * i)
	scrawl("coldest first date ever", Vector3(33.84, 2.2, -177.0), -PI / 2, 0.26, DARK)
	find(Vector3(32.0, 0.02, -180.6), 0.3, ["gun", "medical"])
	scrap(Vector3(18.4, 0, -169.2), 20)
	lair(Vector3(32.6, 0, -169.4))


func _yard() -> void:
	section("yard", true)
	ground(-40, -262, 40, -185, LOW, LOT, 0.04)
	section("yard_things")
	# The dock, and off it
	box(Vector3(0, LOW * 0.5 - 0.15, -184.9), Vector3(68, -LOW - 0.1, 0.3), Color(0.5, 0.49, 0.45))
	for p: Array in [[-25.5, 0], [-15.6, 1]]:
		prop("semi", p[1], Vector3(p[0], LOW, -188.4), PI, 1.0, true, true)
	stairs(Vector3(-9.5, LOW, -187.6), Vector3(-9.5, 0, -185.0), 4.4, CONC)
	stairs(Vector3(21.0, LOW, -187.6), Vector3(21.0, 0, -185.0), 2.2, CONC)
	drops.append(AABB(Vector3(-34, LOW - 0.2, -190), Vector3(68, 2.5, 6)))
	drop_link(Vector3(6.0, 0, -184.3), Vector3(6.0, LOW, -186.4))
	drop_link(Vector3(14.0, 0, -184.3), Vector3(14.0, LOW, -186.4))
	drop_link(Vector3(-2.0, 0, -184.3), Vector3(-2.0, LOW, -186.4))
	row("twall", Vector3(-40, LOW, -182), Vector3(-40, LOW, -262), 2.0, 5.0, 0.6)
	row("twall", Vector3(40, LOW, -262), Vector3(40, LOW, -182), 2.0, 5.0, 0.6)
	wall_x(-182, -40, -34, LOW, 7, BRICK, BRICK)
	wall_x(-182, 34, 40, LOW, 7, BRICK, BRICK)
	wall_x(-262, -40, 40, LOW, 6, BRICK, BRICK)
	for p: Array in [["dumpster", 0, 1.8, -187.2, 0.0], ["dumpster", 1, 31.0, -186.8, 0.0], ["hydro_tank", 0, 27.0, -194.0, 0.3], ["pallet", 1, 8.0, -191.0, 0.3], ["crate", 0, -3.0, -193.6, 0.2], ["tires", 1, -31.6, -199.0, 0.0], ["jersey", 0, -4.0, -201.0, 0.4], ["jersey", 1, 3.6, -199.4, -0.5], ["generator", 0, 34.0, -206.0, 0.4], ["boulder", 0, 36.0, -226.0, 0.2]]:
		prop(p[0], p[1], Vector3(p[2], LOW, p[3]), p[4])
	prop("truck", 1, Vector3(14.0, LOW, -201.0), 1.2, 1.0, true, true)
	car(3, Vector3(-27.0, LOW, -204.0), 0.7, true)
	car(0, Vector3(6.4, LOW, -213.0), 2.6, rng.randf() < 0.5)
	car(5, Vector3(22.0, LOW, -216.0), 0.4, rng.randf() < 0.5)
	car(1, Vector3(12.0, LOW, -230.0), 1.4)
	car(2, Vector3(28.0, LOW, -236.0), 2.9, rng.randf() < 0.5)
	for p: Array in [[-3.0, -196.0, false], [20.0, -208.0, true], [2.0, -226.0, false], [-4.0, -246.0, false]]:
		_s.rod(Vector3(p[0], LOW, p[1]), Vector3(p[0], LOW + 5.0, p[1]), 0.08, STEEL.darkened(0.3), 6)
		_s.box(Vector3(p[0], LOW + 5.1, p[1]), Vector3(1.2, 0.14, 0.34), DARK)
		_bulb(Vector3(p[0], LOW + 4.95, p[1]), SODIUM, 2.3, 12.0, p[2], 0.8)
	sign_text("CAR WASH  >>\nYOU NEED ONE", Vector3(-3.0, LOW + 3.0, -195.9), 0.0, 0.5, AQUA, true, 80.0)
	_s.box(Vector3(-3.0, LOW + 3.0, -195.98), Vector3(3.2, 1.3, 0.08), DARK)
	scrawl("run, dumbass", Vector3(-3.0, LOW + 2.2, -195.92), 0.05, 0.34, PAPER)
	scrawl("nobody ever washed\nthe inside", Vector3(-39.3, LOW + 2.2, -226.0), PI / 2, 0.4, PAPER)
	bang(&"barrel", Vector3(4.6, LOW, -196.0))
	bang(&"gas", Vector3(-20.0, LOW, -196.4))
	bang(&"barrel", Vector3(17.0, LOW, -220.0))
	roam(Vector3(-4, LOW, -205), 5.0, 5)
	roam(Vector3(14, LOW, -222), 5.0, 4)
	roam(Vector3(-2, LOW, -238), 3.5, 4)
	lair(Vector3(-37.6, LOW, -186.0))
	lair(Vector3(37.8, LOW, -189.0))
	lair(Vector3(37.6, LOW, -214.0))
	lair(Vector3(36.0, LOW, -258.0))
	lair(Vector3(-37.6, LOW, -232.0))
	lair(Vector3(16.0, LOW, -259.6))
	find(Vector3(32.6, LOW + 0.02, -198.0), 0.3, ["gun", "ammo"])
	find(Vector3(-34.0, LOW + 0.02, -214.0), 0.3, ["medical", "gadget"])
	scrap(Vector3(37.0, LOW, -240.0), 25)
	scrap(Vector3(-36.8, LOW, -250.0), 25)


func _wash() -> void:
	section("wash")
	var blue := Color(0.3, 0.5, 0.6)
	wall_z(-19, -237, -211, LOW, 4.4, blue.lightened(0.15), blue)
	wall_z(-8.6, -237, -211, LOW, 4.4, blue, blue.lightened(0.15), [[-225.6, -222.6, 0, 2.6, PAPER]])
	slab(-19.3, -237.2, -8.3, -210.8, LOW + 4.6, blue.darkened(0.3), 0.24, PAPER.darkened(0.3))
	slab(-19, -237, -8.6, -211, LOW + 0.03, CONC.darkened(0.15), 0.1)
	deco(Vector3(-13.8, LOW + 3.9, -210.9), Vector3(10.6, 1.3, 0.3), PINK.darkened(0.45))
	_neon("SUDS", Vector3(-13.8, LOW + 5.6, -210.7), 0.0, 1.7, AQUA, 2.8, 15.0)
	sign_text("TOUCHLESS  (NOT ANYMORE)", Vector3(-13.8, LOW + 3.9, -210.7), 0.0, 0.5, PAPER, true, 60.0)
	for i in 6:
		var n := Node3D.new()
		n.position = Vector3(-16.9 if i % 2 else -10.7, LOW + 0.05, -214.6 - i * 3.9)
		add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = Props.get_mesh("brush", i)
		m.scale = Vector3(1.25, 1.1, 1.25)
		n.add_child(m)
		block(n.position + Vector3(0, 1.4, 0), Vector3(1.0, 2.8, 1.0))
		_rollers.append(n)
	for i in 30:                                         # foam
		_s.rock(Vector3(-13.8 + _s.rand(-4.6, 4.6), LOW + 0.1, _s.rand(-235, -213)), Vector3(_s.rand(0.3, 1.0), 0.16, _s.rand(0.3, 0.9)), Color(0.78, 0.84, 0.88))
	lamp(Vector3(-13.8, LOW + 3.4, -216.5), PINK, 1.9, 9.0)
	lamp(Vector3(-13.8, LOW + 3.4, -224.0), AQUA, 1.9, 9.0)
	lamp(Vector3(-13.8, LOW + 3.4, -232.0), PINK, 1.9, 9.0)
	for i in 3:
		shine(Vector3(-13.8, LOW + 4.3, -216.5 - i * 7.7), Vector3(8.0, 0.08, 0.12), [PINK, AQUA, PINK][i], 1.5)
	waters.append(AABB(Vector3(-19, LOW - 0.1, -236), Vector3(10.4, 0.25, 24)))
	# The other way: round the side, past the hoovers
	for i in 3:
		box(Vector3(-5.0, LOW + 0.8, -216.0 - i * 6.0), Vector3(0.6, 1.6, 0.6), CORAL)
		_s.rod(Vector3(-5.0, LOW + 1.5, -216.0 - i * 6.0), Vector3(-4.0, LOW + 0.1, -215.2 - i * 6.0), 0.05, DARK, 5)
	sign_text("VACUUMS 50c\nTHEY DON'T TAKE TEETH", Vector3(-8.44, LOW + 3.0, -218.0), PI / 2, 0.34, RED)
	lair(Vector3(-17.6, LOW, -236.2 + 1.4))
	# Round the staff room
	for p: Array in [["bin", 0, -7.0, -252.0, 0.0], ["tires", 0, -6.6, -240.6, 0.0], ["bench_seat", 0, -5.0, -258.0, 0.1], ["trash", 0, -22.0, -243.0, 0.4]]:
		prop(p[0], p[1], Vector3(p[2], LOW, p[3]), p[4])

# --- How it goes ----------------------------------------------------------------------------------------------------------------------------------------------------

func begin() -> void:
	world.st.level = s
	for i in 3:
		var at: Vector3 = LIST[i][2][picks[i]]
		var t := Thing.make(self, at, "Take the " + ["fish antibiotics", "vodka", "turkey baster"][i], "good", [i], 0.0, 2.2)
		t.mark = 0.45
		var m := t.model(Props.get_mesh(LIST[i][1]))
		m.scale = Vector3.ONE * 1.5
		_goods.append(t)
		_good_lights.append(Build.lamp_light(self, at + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.45), 1.6, 3.6))
	_update(true)


func bottom_at(_at: Vector3) -> float:
	return bottom


func left_room() -> void:
	if not Net.guest:
		_say.call_deferred("aisle_lot", 4.0)


## Where the pickup is, `f` of the way down.
func _at_roll(f: float) -> Transform3D:
	var full := 0.0
	for i in 3:
		full += (RAMP[i] as Vector3).distance_to(RAMP[i + 1])
	var d := f * full
	for i in 3:
		var a: Vector3 = RAMP[i]
		var b: Vector3 = RAMP[i + 1]
		if d <= a.distance_to(b) or i == 2:
			return Transform3D(Basis(Vector3.RIGHT, asin(((b - a).normalized()).y)), a.lerp(b, clampf(d / a.distance_to(b), 0.0, 1.0)))
		d -= a.distance_to(b)
	return Transform3D.IDENTITY


func tick(delta: float) -> void:
	if s.stage == 4:
		_bell -= delta
		if _bell <= 0.0:
			_bell = 1.1
			Sound.at("klaxon", Vector3(9, 4, -152), -8.0, 20.0, 1.3, 0.0)
		for l in _red:
			l.light_energy = 2.4 if fmod(world.clock, 1.1) < 0.55 else 0.3
	for i in _rollers.size():
		_rollers[i].rotation.y += delta * (3.0 if i % 2 else -3.0)
	if Net.guest or world.over:
		return
	match int(s.stage):
		0:
			if Engine.get_physics_frames() % 10 == 0:
				for p: Survivor in world.people.values():
					if p.in_play() and STORE.has_point(p.at + Vector3(0, 0.3, 0)) and p.at.z < -79.0:
						Net.tell("stage", [1, p.pid])
						break
		4:
			if all_in(ROOM, 90):
				s.stage = 6
				world.finish(true)
			elif not _passed.has("aisle_wash"):
				for p: Survivor in world.people.values():
					if p.in_play() and p.at.z < -206.0:
						_say_now("aisle_wash")
						break


func on_ask(p: Survivor, what: String, a: Array) -> void:
	if not p.able():
		return
	match what:
		"strap":
			if s.loud == 0:
				Net.tell("roll", [p.pid])
		"radio":
			if s.stage == 1:
				Net.tell("stage", [2, p.pid])
		"good":
			if s.stage == 2 and a[1] in [0, 1, 2] and s.got[a[1]] == 0:
				Net.tell("good", [a[1], p.pid])
				if 0 not in s.got:
					Net.tell("stage", [3, p.pid])
		"exit":
			if s.stage == 3:
				Net.tell("stage", [4, p.pid])


func on_tell(what: String, a: Array) -> void:
	super(what, a)
	match what:
		"roll":
			s.loud = 1
			_strap.enabled = false
			world.hud.note("%s cut the strap" % world.name_of(a[0]))
			_roll()
		"good":
			s.got[a[0]] = 1
			_update()
			Sound.at("item_pickup", _goods[a[0]].position, -2.0, 7.0)
			world.hud.note("%s: got it" % LIST[a[0]][0])
			if not Net.guest and 0 in s.got:
				world.banter("aisle_good", a[1])
		"stage":
			_stage(a[0], a[1])


func _roll() -> void:
	Sound.at("structure_hit_metal", _truck.position, 0.0, 9.0, 1.3)
	if not Net.guest:
		world.banter("aisle_strap", 0)
	var t := 0.0
	var last := 0.0
	while t < 1.0:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		last += get_physics_process_delta_time()
		t = minf(pow(last / 4.4, 1.9), 1.0)
		_truck.transform = _at_roll(t)
		if not Net.guest:                                # whoever is in front of it
			for z: Zed in world.horde.around(_truck.position - Vector3(0, 0, 2.6), 2.2):
				if z.alive() and not _hit.has(z.id):
					_hit[z.id] = true
					world.horde.wound(z, 260.0, 1, Vector3(signf(z.at.x + 0.01) * 0.5, 0.4, -1).normalized(), 12.0, 0, &"blast")
		for p: Player in world.mine.values():
			var q := p.position - _truck.position
			if absf(q.x) < 1.5 and absf(q.z) < 3.0 and q.y < 1.6:
				p.position.x += signf(q.x if q.x != 0.0 else 1.0) * 0.16
	_smash(false)


func _smash(quick: bool) -> void:
	_truck.transform = _at_roll(1.0)
	_truck.position += Vector3(1.9, 0, 0)
	_truck.rotation.y = -0.45
	_shutter_body.queue_free()
	_shutter.rotation = Vector3(-1.45, 0.06, 0)
	_shutter.position = Vector3(-0.4, 0.06, -78.6)
	for x: float in [-3.1, -1.4]:
		nav.link(Vector3(x, 0, -76.9), Vector3(x, 0, -79.2), Nav.VAULT, true, 0.0)
	nav.link(Vector3(-2.3, 0, -76.9), Vector3(-2.3, 0, -79.2), Nav.VAULT, true, 0.0)
	if quick:
		return
	Sound.at("structure_break", Vector3(0, 1, -78), 4.0, 26.0)
	Sound.at("structure_hit_metal", Vector3(0, 1, -78), 2.0, 26.0, 0.7)
	world.rumble(Vector3(0, 0, -78), 0.8, 45.0)
	Fx.burst(self, Vector3(0, 1.6, -78), Color(0.5, 0.52, 0.52), 26, 7.0, 0.14, 1.0)
	shop_alarm(Vector3(0, 4.6, -74.4), 16.0)
	if not Net.guest:
		world.director.alarm(Vector3(0, 1, -78))
		world.horde.noise(Vector3(0, 1, -78), 60.0, 0)


func _stage(n: int, by: int) -> void:
	s.stage = n
	_update()
	match n:
		1:
			world.hud.banner("BIG DEAL FOODS", "The radio is at the service desk, on the right.")
			if not Net.guest:
				_say("aisle_store", 2.5)
		2:
			Sound.at("lamp_on", _radio.position, -4.0, 6.0)
			world.hud.banner("THE VET'S SHOPPING LIST", "Fish antibiotics, vodka, a turkey baster. Look for the yellow lights.")
			if not Net.guest:
				_chat([["doc", "This is Doc Hollis. If you're dead, hang up."], ["rick", "We're lookin' for the clinic, Doc. We got a friend who got bit."], ["affy", "We got a friend who got bit, Doc! He's turnin' real slow!"],
						["doc", "Slow? How slow? No. Don't tell me. Bring me a few things and I'll look at his file."], ["doc", "Fish antibiotics. Vodka. And a turkey baster. Don't ask about the baster."]], 0.6)
		3:
			world.hud.banner("THAT'S EVERYTHING", "The fire door is at the back. Once it's open, don't stop.")
			if not Net.guest:
				_chat([["doc", "Got it all? Good. Out the back, past the car wash, up the hill."], ["doc", "That fire door's loud. Don't stand there and apologize to it."]], 1.0)
		4:
			world.hud.banner("RUN", "Dock, yard, car wash. Green light, then shut the door.")
			Sound.at("gate_open", _exit.position, 0.0, 12.0)
			if not Net.guest:
				_say_now("aisle_run")
				world.director.begin_event({"name": "run", "waves": 0, "size": 15, "special": 0.6, "gap": 7.0})
				world.horde.noise(_exit.position, 70.0, by)


func _update(quick := false) -> void:
	_strap.enabled = s.loud == 0 and s.stage == 0
	_radio.enabled = s.stage == 1
	for i in _goods.size():
		_goods[i].enabled = s.stage == 2 and s.got[i] == 0
		_goods[i].visible = s.got[i] == 0
		_good_lights[i].visible = s.stage == 2 and s.got[i] == 0
	_exit.enabled = s.stage == 3
	if s.stage >= 4 and _exit_body:
		_exit_body.queue_free()
		_exit_body = null
		if quick:
			_exit_leaf.rotation.y = 1.9
		else:
			create_tween().tween_property(_exit_leaf, "rotation:y", 1.9, 0.35).set_trans(Tween.TRANS_BACK)


func catch_up() -> void:
	super()
	s = world.st.level
	if s.loud:
		_smash(true)
	_update(true)


func objective() -> Array:
	match int(s.stage):
		0:
			if not world.director.on and world.director.lead < 8.0 and not Net.guest:
				return ["Get ready", "Open the door when everybody is."]
			var quiet := "the garden center or the roof" if garden_open and roof_open else "the garden center" if garden_open else "the roof"
			return ["Get into the store", "Loud: the pickup. Quiet: %s." % quiet] if s.loud == 0 else ["Get into the store", "The shutter's open."]
		1:
			return ["Call the vet", "The radio's at the service desk."]
		2:
			var left := []
			for i in 3:
				if s.got[i] == 0:
					left.append(["fish antibiotics", "vodka", "turkey baster"][i])
			return ["Get what Doc needs", "Left: " + ", ".join(left)]
		3:
			return ["Open the fire door", "At the back. Get ready to run."]
	return room_line(ROOM, "RUN. The room behind the car wash")


func gather() -> Dictionary:
	return {"at": Vector3(-13.5, LOW, SUDS + 0.5), "in": ROOM} if s.stage == 4 else {}


func goal() -> Dictionary:
	match int(s.stage):
		0:
			if s.loud == 0:
				return {"thing": _strap, "at": Vector3(2.3, 0, -24.2)}
			return {"at": Vector3(-2.3, 0, -84.5), "near": 2.0} if _shutter.rotation.x < -1.0 else {"at": Vector3(-4.5, 0, -40.0), "near": 2.0}
		1:
			return {"thing": _radio, "at": Vector3(27.0, 0, -87.4)}
		2:
			var best := {}
			var far := 9999.0
			for i in 3:
				var d: float = world.people[1].at.distance_to(_goods[i].position) if world.people.has(1) else float(i)
				if s.got[i] == 0 and d < far:
					far = d
					best = {"thing": _goods[i], "at": nav.near(Vector3(_goods[i].position.x, 0 if _goods[i].position.y < 3.0 else 3.8, _goods[i].position.z))}
			return best
		3:
			return {"thing": _exit, "at": Vector3(9, 0, -148.4)}
	return room_goal(ROOM, Vector3(-13.5, LOW, SUDS + 1.0), 90, Vector3(-9.2, LOW, SUDS - 0.1))
