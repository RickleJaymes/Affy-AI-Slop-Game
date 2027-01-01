## Campaign 1, map 4. Up the hill, through the tents on the lawn and into the clinic, where a cow vet has locked themself in the lab.
## His file is in the basement, the power is off, and the answer is worth less than the way out: the roof, until the truck comes.
class_name Clinic
extends Street

const LOOK := {"name": "THE CLINIC",
	"sun": Color(0.55, 0.62, 0.95), "energy": 0.2, "angle": Vector3(-0.75, -0.5, 0), "top": Color(0.022, 0.026, 0.06), "low": Color(0.13, 0.1, 0.15), "cloud": Color(0.09, 0.085, 0.13), "cover": 0.68,
	"ambient": Color(0.45, 0.52, 0.85), "ambient_energy": 0.16, "fog": Color(0.05, 0.05, 0.085), "fog_density": 0.014, "exposure": 1.25}
const LOW := -4.0                                  ## the car wash is at the bottom of the hill
const ROOF := 4.5
const DEEP := -3.6                                 ## the records
const PLASTER := Color(0.66, 0.72, 0.7)
const SHELL := Color(0.62, 0.62, 0.58)
const OLIVE := Color(0.34, 0.38, 0.27)
const NAVY := Color(0.2, 0.26, 0.36)
const GOLD := Color(0.9, 0.68, 0.25)
const MINTY := Color(0.5, 1.0, 0.72)
const HOUSE := AABB(Vector3(-22, -4, -150), Vector3(44, 8.3, 44))
const PARK := Vector3(23.9, 0, -128.0)             ## where the truck stops: under the edge of the roof
const BED := AABB(Vector3(22.6, 2.6, -131.0), Vector3(2.7, 2.6, 6.2))
const HOLD := 150.0                                ## seconds until it is there
const FILES := [Vector3(-3.4, DEEP, -148.9), Vector3(12.6, DEEP, -147.6), Vector3(-5.0, DEEP, -135.0)]
const SWITCHES := [[Vector3(21.5, 1.3, -141.0), PI / 2], [Vector3(-21.6, 1.3, -124.0), -PI / 2]]
const PIGS := [Vector3(-9.2, LOW + 0.9, -3.4), Vector3(-29.8, LOW + 0.9, -20.4), Vector3(9.6, 0, -58.8), Vector3(-26.0, 0, -76.0), Vector3(25.8, 0.0, -96.2), Vector3(-5.6, 1.1, -109.8), Vector3(-20.6, 0, -107.4), Vector3(20.8, 0.0, -127.2),
	Vector3(-20.6, 0, -149.0), Vector3(4.0, DEEP, -132.2), Vector3(-20.4, ROOF, -107.6), Vector3(20.6, ROOF, -148.8), Vector3(30.6, 0, -152.6), Vector3(10.6, 1.0, -113.0)]

# What differs from run to run
var kennel_open := true
var xray_open := true
var file_at := 0
var switch_at := 0

var _doc: Node3D
var _doc_body: Body
var _doc_talk := 0.0
var _bell: Thing
var _glass: Thing                                  ## Doc, through the window
var _file: Thing
var _power: Thing
var _radio: Thing
var _up: StaticBody3D                              ## what keeps one off the stairs to the roof until Doc has opened it
var _up_look: Node3D
var _mains: Array = []                             ## [lamp, how bright] once there is power
var _truck: Node3D
var _truck_body: AnimatableBody3D
var _aboard: Array[Thing] = []
var _deck: StaticBody3D
var _arrived := false
var _told := 0.0
var _ring := 0.0


func make() -> void:
	bounds = AABB(Vector3(-46, -10, -206), Vector3(92, 26, 218))
	bottom = -16.0
	rain_from = 0.2
	start = Vector3(-15.4, LOW + 0.07, 3.0)
	start_yaw = 0.0
	start_step = Vector3(1.15, 0, 0)
	start_row = Vector3(0, 0, -1.3)
	leave_at = 9.5
	route = PackedVector3Array([Vector3(-13.5, LOW, 2.0), Vector3(-11.1, LOW, -6), Vector3(-2, LOW, -14), Vector3(0, LOW, -24), Vector3(0, 0, -48), Vector3(0, 0, -100), Vector3(-14, 0, -112), Vector3(0, 0, -129.5), Vector3(12, 0, -131), Vector3(12.5, ROOF, -143), Vector3(4, ROOF, -130), Vector3(21, ROOF, -128)])
	s = {"stage": 0, "met": 0, "file": 0, "power": 0, "left": HOLD}
	var way := rng.randi() % 3
	kennel_open = way != 0
	xray_open = way != 1
	file_at = rng.randi() % FILES.size()
	switch_at = rng.randi() % SWITCHES.size()
	Looks.light(self, LOOK)
	town_beyond([[-400, 8, 400, 300], [-400, -470, -46, 8], [46, -470, 400, 8], [-46, -470, 46, -206]], -206.0, 93)
	prop("steeple", 0, Vector3(64, 0, -70), 0.2, 1.0, false)
	prop("water_tower", 0, Vector3(-66, 0, -150), 0.4, 1.0, false)
	suds_room(LOW, 0.0, true)
	_hill()
	_funeral()
	_lawn()
	_shell()
	_reception()
	_kennels()
	_exam()
	_back_rooms()
	_lab()
	_basement()
	_roof()
	_sides()
	eggs("piggy", "pig", PIGS, 6, "Piggy bank", "BANKS CLOSED", "All 6 of Doc's piggy banks. They were saving up to leave.", 1.1)
	rain(1700)
	Sound.loop("rain", self, -15.0)
	Sound.loop("wind", self, -19.0)
	# While the ground is measured, something stands where the truck will
	_deck = Build.solid(self, Vector3(2.1, 3.0, 6.0), Transform3D(Basis.IDENTITY, PARK + Vector3(0, 1.5, -0.4)), Build.WALLS)
	for z: float in [-130.0, -128.0, -126.4]:
		drop_link(Vector3(21.2, ROOF, z), Vector3(23.9, 3.0, z))


func after() -> void:
	_deck.queue_free()
	for l: RID in nav.links.keys():                    # nothing to jump on yet
		if nav.links[l].b.x == 23.9 and nav.links[l].b.y == 3.0:
			nav.unlink(l)
	_truck = Node3D.new()
	_truck.visible = false
	world.pieces.add_child(_truck)
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("truck", 1)
	_truck.add_child(m)
	for side: float in [1.0, -1.0]:
		Build.label(_truck, "TDOG'S BBQ", Transform3D(Basis(Vector3.UP, PI / 2 * side), Vector3(1.13 * side, 2.0, 1.0)), 0.8, RED).font = Ui.font("title")
	for x: float in [-0.75, 0.75]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 0.9, -3.4)
		l.light_color = Color(1.0, 0.92, 0.72)
		l.light_energy = 6.0
		l.spot_range = 26.0
		l.spot_angle = 24.0
		l.shadow_enabled = false
		_truck.add_child(l)
	_truck_body = AnimatableBody3D.new()
	_truck_body.collision_layer = 0
	_truck_body.collision_mask = 0
	_truck_body.sync_to_physics = false
	_truck.add_child(_truck_body)
	for q: Array in [[Vector3(0, 1.5, 1.05), Vector3(2.2, 3.0, 4.9)], [Vector3(0, 1.1, -2.4), Vector3(2.0, 2.1, 1.9)]]:
		var c := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = q[1]
		c.shape = x
		c.position = q[0]
		_truck_body.add_child(c)
	# The way up, until Doc says so
	_up_look = Node3D.new()
	_up_look.position = Vector3(11.4, 0, -132.6)
	world.pieces.add_child(_up_look)
	var g := Shape.new(5)
	for i in 10:
		g.rod(Vector3(0.05 + i * 0.25, 0, 0), Vector3(0.05 + i * 0.25, 2.5, 0), 0.025, STEEL.lightened(0.1), 4)
	for y: float in [0.1, 1.25, 2.45]:
		g.box(Vector3(1.2, y, 0), Vector3(2.4, 0.07, 0.05), STEEL)
	g.glow = 1.2
	g.box(Vector3(1.2, 1.25, 0.07), Vector3(0.22, 0.28, 0.08), Color(1.0, 0.25, 0.15))
	var gm := MeshInstance3D.new()
	gm.mesh = g.commit()
	_up_look.add_child(gm)
	_up = Build.solid(world.pieces, Vector3(2.4, 2.9, 0.16), Transform3D(Basis.IDENTITY, Vector3(12.6, 1.45, -132.6)))
	# The vet
	_doc = Node3D.new()
	add_child(_doc)
	_doc_body = Body.new()
	_doc_body.setup(People.survivor(&"doc"), false, 0.3)
	_doc.add_child(_doc_body)
	_bell = Thing.make(self, Vector3(1.7, 0.4, -105.7), "Ring the bell", "ring", [], 0.0, 2.2)
	_bell.mark = 0.9
	_glass = Thing.make(self, Vector3(1.0, 0.3, -130.7), "Talk to Doc Hollis", "doc", [], 0.0, 2.6)
	_glass.mark = 1.2
	_file = Thing.make(self, FILES[file_at] + Vector3(0, 0.95, 0), "Take his file", "file", [], 0.8, 2.3)
	_file.sub = "This Old Man. The thick one."
	_file.mark = 0.3
	var f := Shape.new(2)
	f.glow = 0.5
	f.box(Vector3(0, 0.05, 0), Vector3(0.34, 0.08, 0.46), Color(0.85, 0.7, 0.4))
	f.box(Vector3(0.02, 0.1, 0.01), Vector3(0.3, 0.03, 0.42), PAPER)
	f.box(Vector3(0, 0.12, 0.12), Vector3(0.2, 0.01, 0.06), RED)
	_file.model(f.commit())
	_power = Thing.make(self, (SWITCHES[switch_at][0] as Vector3) - Vector3(0, 1.0, 0), "Turn the power on", "power", [], 2.0, 2.2)
	_power.sub = "Every light, every bell. They'll all see it."
	_power.mark = 1.0
	_radio = Thing.make(self, Vector3(1.0, ROOF + 0.9, -126.0), "Call Gob", "call", [], 1.2, 2.5)
	_radio.sub = "Then hold the roof until the truck's here."
	_radio.mark = 0.5

# --- The hill -------------------------------------------------------------------------------------------------------------------------------------------------

func _hill() -> void:
	section("foot", true)
	ground(-34, -26, 30, -6.2, LOW, ROAD, 0.03)
	ground(-8, -6.2, 30, 8, LOW, LOT, 0.03)
	section("hill")
	wall_x(8, -8, 30, LOW, 6, BRICK, BRICK)
	wall_z(30, -26, 8, LOW, 8, BRICK, BRICK)
	wall_z(-34, -48, -6, LOW, 9, BRICK, BRICK)
	wall_x(-6.2, -34, -20, LOW, 6, BRICK, BRICK)
	slope(Vector3(0, LOW, -25.9), Vector3(0, 0, -48.2), 22.0, 0.4, ROAD[0])
	for i in 7:                                       # lines up the middle
		var k := (i + 0.5) / 7.0
		_s.box(Vector3(0, lerpf(LOW, 0, k) + 0.02, lerpf(-25.9, -48.2, k)), Vector3(0.13, 0.02, 1.8), PAPER.darkened(0.2), Vector2.ONE, Vector3(atan2(4.0, 22.3), 0, 0))
	for x: float in [-11.2, 11.2]:                     # walls that hold the hill back
		for i in 8:
			var z := -27.3 - i * 2.8
			var y := lerpf(LOW, 0, clampf((-z - 25.9) / 22.3, 0, 1))
			box(Vector3(x, (LOW + y + 1.0) * 0.5, z), Vector3(0.4, y + 1.0 - LOW, 2.8), CONC.darkened(0.06 * (i % 3)))
	section("hill_east", true)
	ground(11.4, -48, 30, -26, LOW, LOT, 0.04)           # a yard under the wall on the right, with steps up at its end
	section("hill_east_things")
	wall_z(30, -48, -26, LOW, 8, BRICK, BRICK)
	wall_x(-48, 11.4, 24.0, LOW, 4.0, CONC, CONC.darkened(0.1))
	wall_x(-48, 26.4, 30, LOW, 4.0, CONC, CONC.darkened(0.1))
	stairs(Vector3(25.2, LOW, -41.0), Vector3(25.2, 0, -48.1), 2.3, CONC)
	prop("semi", 0, Vector3(19.0, LOW, -38.0), 0.3, 1.0, true, true)
	prop("dumpster", 0, Vector3(13.2, LOW, -30.0), PI / 2, 1.0, true, true)
	_bulb(Vector3(29.8, LOW + 3.2, -36.0), SODIUM, 1.7, 9.0, true)
	sign_text("PATIENTS  ^\nVISITORS  ^\nVISITORS WHO BIT A PATIENT  <<", Vector3(10.8, LOW + 2.3, -25.6), 0.0, 0.3, PAPER)
	_s.box(Vector3(10.8, LOW + 2.3, -25.7), Vector3(3.7, 1.3, 0.08), NAVY)
	_s.rod(Vector3(10.8, LOW, -25.72), Vector3(10.8, LOW + 1.7, -25.72), 0.06, STEEL, 5)
	block(Vector3(10.8, LOW + 0.9, -25.7), Vector3(0.3, 1.8, 0.3))
	prop("fire_truck", 0, Vector3(5.4, lerpf(LOW, 0, 0.3), -33.0), 0.35, 1.0, true, true)
	var loud := rng.randi() % 3
	car(0, Vector3(10.0, LOW, -15.0), 1.3, loud == 0)
	car(3, Vector3(20.0, LOW, -9.0), -0.3, loud == 1)
	car(2, Vector3(-3.4, LOW, -19.6), 2.5, loud == 2)
	for p: Array in [["jersey", 0, -5.0, -24.6, 0.2], ["jersey", 1, 1.0, -24.9, -0.1], ["hydrant", 0, 12.6, -8.0, 0.0], ["bench_seat", 0, 22.0, -2.0, 0.3], ["trash", 0, 6.0, -8.8, 0.5], ["body_bag", 0, -5.6, -16.4, 0.3], ["tires", 0, 27.6, -22.0, 0.0], ["cone", 0, 2.8, -23.4, 0.0], ["crate", 0, 27.8, -44.4, 0.3], ["barrel", 0, 28.6, -29.4, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], LOW, p[3]), p[4])
	for p: Array in [[3.0, -11.0, false], [-7.0, -22.8, false], [24.0, -16.0, true]]:
		_s.rod(Vector3(p[0], LOW, p[1]), Vector3(p[0], LOW + 4.6, p[1]), 0.07, DARK, 6)
		_s.box(Vector3(p[0], LOW + 4.7, p[1]), Vector3(0.36, 0.3, 0.36), DARK, Vector2(1.3, 1.3))
		_bulb(Vector3(p[0], LOW + 4.5, p[1]), SODIUM, 2.2, 11.0, p[2])
	_stain(Vector3(2.0, LOW, -17.0), 1.6)
	scrawl("up the hill they said.\nit'll be quiet they said.", Vector3(29.86, LOW + 1.9, -14.0), -PI / 2, 0.34, PAPER)
	bang(&"barrel", Vector3(7.8, LOW, -23.0))
	bang(&"gas", Vector3(15.4, LOW, -33.4))
	roam(Vector3(2, LOW, -16), 4.0, 5)
	roam(Vector3(18, LOW, -18), 4.0, 4)
	roam(Vector3(0, -1.6, -40), 3.0, 4)
	roam(Vector3(22, LOW, -34), 3.0, 3)
	find(Vector3(28.0, LOW + 0.02, -5.0), 0.3, ["ammo", "gun"])
	find(Vector3(28.6, LOW + 0.02, -46.6), 0.3, ["gadget", "gun"])
	find(Vector3(14.0, LOW + 0.02, -46.0), 0.3, ["medical", "ammo"])
	scrap(Vector3(12.8, LOW, -44.2), 20)
	scrap(Vector3(28.8, LOW, 6.6), 10)
	lair(Vector3(28.4, LOW, 5.0))
	lair(Vector3(28.6, LOW, -24.4))
	lair(Vector3(16.6, LOW, -46.4))


## Buy now, save later.
func _funeral() -> void:
	section("funeral")
	var inn := Color(0.44, 0.34, 0.38)
	house(-32, -25, -14, -9, LOW, 4.0, Color(0.5, 0.48, 0.5), inn, {"e": [[-19.0, -16.8, 0, 2.5, WOOD], [-14.6, -11.6, 0.8, 2.8, WOOD]], "n": [[-30.4, -28.6, 0, 2.3, WOOD]]})
	slab(-32, -25, -14, -9, LOW + 0.02, Color(0.34, 0.16, 0.18), 0.1)
	slab(-32.3, -25.3, -13.7, -8.7, LOW + 4.25, Color(0.24, 0.24, 0.27), 0.28, inn.lightened(0.2))
	_door(10, Vector3(-14, LOW, -19.0), Vector3(-14, LOW, -16.8), WOOD, 1)
	_door(11, Vector3(-30.4, LOW, -25), Vector3(-28.6, LOW, -25), WOOD)
	opening(Vector3(-14, LOW, -19.0), Vector3(-14, LOW, -16.8))
	pane(Vector3(-14, LOW + 1.8, -13.1), Vector2(3.0, 2.0), PI / 2)
	_neon("REST EASY", Vector3(-13.7, LOW + 4.9, -17.0), PI / 2, 0.9, Color(0.75, 0.6, 1.0), 2.0, 10.0, true)
	sign_text("FUNERALS   NOTARY   TUX RENTAL", Vector3(-13.8, LOW + 3.3, -17.8), PI / 2, 0.3, PAPER, true, 50.0)
	for i in 4:                                        # one of them has been used
		var at := Vector3(-28.6 + i * 3.4, LOW, -11.4)
		box(at + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 2.2), DARK, Build.THINGS)
		_s.box(at + Vector3(0, 0.98, 0), Vector3(0.86, 0.4, 2.1), [WOOD, Color(0.7, 0.7, 0.68), Color(0.3, 0.16, 0.1), WOOD][i])
		if i == 2:
			_s.box(at + Vector3(0.9, 0.7, 0.1), Vector3(0.1, 0.9, 2.1), Color(0.3, 0.16, 0.1), Vector2.ONE, Vector3(0, 0, -0.35))
			_s.box(at + Vector3(0, 1.19, 0), Vector3(0.7, 0.04, 1.9), PAPER)
		else:
			_s.box(at + Vector3(0, 1.24, 0), Vector3(0.9, 0.14, 2.14), [WOOD, Color(0.7, 0.7, 0.68), DARK, WOOD][i].darkened(0.15), Vector2(0.8, 0.95))
	scrawl("TRIED IT. TOO SHORT.", Vector3(-21.8, LOW + 2.3, -9.14), PI, 0.26, PAPER)
	sign_text("PRE-PAY AND SAVE 10%", Vector3(-28.0, LOW + 2.9, -9.14), PI, 0.28, GOLD)
	for i in 3:
		prop("bench_seat", i, Vector3(-27.0 + i * 3.0, LOW + 0.02, -18.0), 0.0)
	prop("podium", 0, Vector3(-24.0, LOW + 0.02, -14.6), 0.0)
	prop("doll_stand", 0, Vector3(-15.2, LOW + 0.02, -23.8))
	prop("hat_stand", 0, Vector3(-16.4, LOW + 0.02, -24.0))
	prop("desk", 0, Vector3(-19.6, LOW + 0.02, -24.2), PI)
	prop("fan", 0, Vector3(-31.0, LOW + 0.02, -22.0), 1.2)
	_hang(Vector3(-31.84, LOW + 2.2, -16.0), PI / 2, 1.2, 0.9, TEAL, NAVY, GOLD)
	_bulb(Vector3(-23, LOW + 3.85, -14), WARM, 1.6, 8.0, true, 0.8)
	_bulb(Vector3(-23, LOW + 3.85, -21.5), WARM, 1.3, 7.0, false, 0.8)
	note(Vector3(-20.2, LOW + 0.84, -24.2), 0.2, "Order book", "Mon: 1 service\nTue: 3 services\nWed: 11 services\nThu: 11 complaints, same 11 people\nFri: closed early\n\nPS: If you're one of the eleven, I am keeping the deposit.")
	find(Vector3(-25.2, LOW + 1.25, -11.4), 0.3, ["gun", "small"], true)
	find(Vector3(-18.8, LOW + 0.84, -24.2), 0.3, ["medical", "ammo"])
	scrap(Vector3(-31.0, LOW + 0.02, -10.2), 15)
	roam(Vector3(-24, LOW, -20.5), 2.6, 4, &"sit")
	lair(Vector3(-15.4, LOW, -10.4))
	closet(Vector3(-25.0, LOW + 0.02, -24.3), PI, WOOD.darkened(0.2))
	floors.append([AABB(Vector3(-32, LOW - 0.2, -25), Vector3(18, 4, 16)), "wood"])
	# Out the back, and up the steps past the graves
	section("graves", true)
	ground(-34, -48, -11.4, -26, LOW, [Color(0.2, 0.25, 0.18), Color(0.23, 0.28, 0.2), Color(0.18, 0.22, 0.17)], 0.05)
	section("graves_things")
	wall_x(-48, -34, -31.2, LOW, 4.0, CONC, CONC.darkened(0.1))
	wall_x(-48, -28.8, -11.4, LOW, 4.0, CONC, CONC.darkened(0.1))
	stairs(Vector3(-30.0, LOW, -41.0), Vector3(-30.0, 0, -48.1), 2.3, CONC)
	for i in 9:
		prop("grave", i, Vector3(-26.0 + (i % 3) * 5.0, LOW, -31.0 - (i / 3) * 4.6), 0.1 * (i % 3 - 1))
	for i in 3:                                          # the ones that are empty
		deco(Vector3(-26.0 + i * 5.0, LOW + 0.03, -32.6 - i * 4.6), Vector3(1.1, 0.03, 2.1), Color(0.07, 0.05, 0.04))
	prop("lantern", 1, Vector3(-28.4, LOW, -38.0), 0.0, 0.5, false)
	lamp(Vector3(-28.4, LOW + 1.0, -38.0), WARM, 1.3, 7.0)
	scrawl("HE OWED ME $40\n(he still does)", Vector3(-20.9, LOW + 0.9, -35.4), 0.0, 0.18, PAPER)
	roam(Vector3(-20, LOW, -38), 4.0, 4)
	find(Vector3(-13.0, LOW + 0.02, -46.2), 0.3, ["gadget", "medical"])
	scrap(Vector3(-32.6, LOW, -28.0), 20)
	lair(Vector3(-12.6, LOW, -28.6))
	lair(Vector3(-32.4, LOW, -45.0))


## They put the sick on the lawn.
func _lawn() -> void:
	section("lawn", true)
	ground(-34, -106, 34, -48, 0.0, [Color(0.22, 0.27, 0.19), Color(0.25, 0.3, 0.21), Color(0.2, 0.24, 0.18)], 0.05)
	section("lawn_path", true)
	ground(-4, -105.9, 4, -48.1, 0.03, ROAD, 0.01)
	section("lawn_things")
	row("twall", Vector3(-34, 0, -48), Vector3(-34, 0, -106), 2.0, 5.0, 0.6)
	row("twall", Vector3(34, 0, -106), Vector3(34, 0, -48), 2.0, 5.0, 0.6)
	wall_x(-48, -46, -34, 0, 5, BRICK, BRICK)
	for p: Array in [[-34.0, -31.4], [-28.6, -11.4], [11.4, 23.8], [26.6, 34.0]]:
		rail(Vector3(p[0], 0, -48.3), Vector3(p[1], 0, -48.3), STEEL)
	# The line: an arch that rings, and a fence one can go round
	mesh_fence(Vector3(-16.0, 0, -60), Vector3(-5.0, 0, -60), 2.6)
	mesh_fence(Vector3(5.0, 0, -60), Vector3(20.0, 0, -60), 2.6)
	over(Vector3(-10, 0, -61.2), Vector3(-10, 0, -58.8))
	over(Vector3(12, 0, -61.2), Vector3(12, 0, -58.8))
	row("sandbags", Vector3(-4.6, 0, -58.4), Vector3(-1.6, 0, -58.0), 2.0, 0.95, 0.6)
	sign_text("SICK  <<      >>  SICKER", Vector3(0, 3.5, -59.9), 0.0, 0.5, PAPER, false, 70.0)
	_s.box(Vector3(0, 3.5, -60), Vector3(6.4, 0.9, 0.1), OLIVE)
	for x: float in [-4.9, 4.9]:
		_s.rod(Vector3(x, 0, -60), Vector3(x, 3.9, -60), 0.07, STEEL, 5)
	for p: Array in [[-11.0, -68.0, 0.05, 0], [-22.0, -69.0, -0.06, 1], [-11.5, -80.0, 0.0, 1], [-23.0, -82.0, 0.1, 0], [11.0, -69.0, -0.05, 1], [22.0, -68.0, 0.04, 0], [12.0, -82.0, 0.06, 0], [23.0, -83.0, -0.08, 1]]:
		prop("tent", p[3], Vector3(p[0], 0, p[1]), p[2], 1.15, false)
		var b := Basis(Vector3.UP, p[2])
		for side: float in [-1.0, 1.0]:
			block(Vector3(p[0], 1.1, p[1]) + b * Vector3(side * 2.25, 0, 0), Vector3(0.12, 2.2, 6.8), p[2])
		for i in 2:
			prop("cot_sick", i + p[3], Vector3(p[0], 0, p[1]) + b * Vector3(-1.2 if i else 1.2, 0, 1.4 - i * 2.6), p[2] + PI * i)
	for p: Array in [[-11.0, -68.0, WARM, true], [23.0, -83.0, COLD, true], [12.0, -82.0, WARM, false], [-23.0, -82.0, Color(0.6, 1.0, 0.7), false]]:
		lamp(Vector3(p[0], 2.3, p[1]), p[2], 1.5, 7.0, p[3])
		shine(Vector3(p[0], 2.75, p[1]), Vector3(0.2, 0.14, 0.2), p[2], 1.3)
	for p: Array in [["generator", 0, 17.0, -75.4, 0.2], ["flood", 0, -6.0, -75.0, 1.2], ["flood", 0, 6.4, -90.0, -1.0], ["gurney", 0, -2.0, -70.6, 0.5], ["gurney", 0, 2.6, -86.2, 2.0], ["gurney", 1, -7.0, -95.0, 1.2], ["crate", 0, 27.6, -74.6, 0.2], ["crate", 1, 28.6, -75.6, 0.4], ["boxes", 1, -27.6, -75.8, 0.1], ["table", 1, -17.0, -74.2, 0.1], ["cooler", 1, 18.0, -90.4, 0.3], ["porta", 0, -32.4, -90.0, -PI / 2], ["porta", 1, -32.4, -92.0, -PI / 2],
			["barrel", 1, 31.8, -58.0, 0.0], ["jersey", 0, 2.6, -56.2, 0.2], ["helicopter", 0, 22.0, -97.0, 0.7]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4], 1.0, true, p[0] in ["porta", "helicopter"])
	for i in 12:
		prop("body_bag", i % 2, Vector3(-28.0 + (i % 6) * 1.5, 0, -97.0 - (i / 6) * 2.4), PI / 2 + _s.rand(-0.12, 0.12), 1.0, false)
	sign_text("DO NOT WAKE", Vector3(-24.3, 1.5, -94.7), 0.0, 0.5, RED)
	_s.box(Vector3(-24.3, 1.5, -94.78), Vector3(3.4, 0.8, 0.07), PAPER)
	for x: float in [-25.6, -23.0]:
		_s.rod(Vector3(x, 0, -94.8), Vector3(x, 1.2, -94.8), 0.04, WOOD, 4)
	for p: Array in [[5.4, -52.0, false], [-5.4, -64.0, true], [5.4, -78.0, false], [-5.4, -92.0, false]]:
		_s.rod(Vector3(p[0], 0, p[1]), Vector3(p[0], 4.4, p[1]), 0.07, DARK, 6)
		_s.box(Vector3(p[0], 4.5, p[1]), Vector3(0.36, 0.3, 0.36), DARK, Vector2(1.3, 1.3))
		_bulb(Vector3(p[0], 4.3, p[1]), COLD, 2.0, 10.5, p[2])
	var loud := rng.randi() % 2
	prop("truck", 1, Vector3(-9.6, 0, -101.0), 1.2, 1.0, true, true)
	car(4, Vector3(8.4, 0, -54.0), 0.4, loud == 0)
	car(1, Vector3(-27.0, 0, -55.0), 1.9, loud == 1)
	_stain(Vector3(1.0, 0.04, -66.0), 1.7)
	_stain(Vector3(-2.0, 0.04, -88.0), 1.8)
	note(Vector3(-16.6, 0.85, -74.2), 0.4, "Triage, in three colors", "GREEN: can wait\nYELLOW: can't wait\nBLACK: tied down, then wait\n\nHandwritten: We're out of black. Use green and a wink.")
	scrawl("the vet went inside with the keys.\nthe vet was the smart one.", Vector3(-33.3, 2.1, -72.0), PI / 2, 0.36, PAPER)
	bang(&"gas", Vector3(-14.6, 0, -73.0))
	bang(&"gas", Vector3(15.0, 0, -87.0))
	bang(&"gas", Vector3(7.4, 0, -72.4))
	roam(Vector3(0, 0, -68), 3.5, 5)
	roam(Vector3(-17, 0, -88), 4.0, 5)
	roam(Vector3(17, 0, -62), 4.0, 4)
	roam(Vector3(4, 0, -96), 4.0, 5)
	roam(Vector3(24, 0, -78), 3.0, 4, &"feed")
	roam(Vector3(-24, 0, -62), 3.0, 3)
	find(Vector3(-22.6, 0.9, -83.4), 0.3, ["medical"])
	find(Vector3(11.6, 0.9, -68.0), 0.3, ["medical", "small"])
	find(Vector3(28.6, 1.02, -75.6), 0.3, ["ammo", "gun"], true)
	find(Vector3(31.0, 0.02, -103.0), 0.3, ["gun", "gadget"])
	find(Vector3(-31.6, 0.02, -58.0), 0.3, ["ammo", "gadget"])
	scrap(Vector3(32.0, 0, -88.0), 20)
	scrap(Vector3(-32.0, 0, -101.4), 20)
	ammo_pile(Vector3(6.8, 0, -62.0), 0.3)
	lair(Vector3(32.4, 0, -51.0))
	lair(Vector3(-32.4, 0, -66.0))
	lair(Vector3(32.4, 0, -79.6))
	lair(Vector3(-32.2, 0, -96.0))
	boss(Vector3(0, 0, -98), PI)
	floors.append([AABB(Vector3(-34, -0.3, -106), Vector3(30, 3, 58)), "grass"])
	floors.append([AABB(Vector3(4, -0.3, -106), Vector3(30, 3, 58)), "grass"])

# --- The clinic ------------------------------------------------------------------------------------------------------------------------------------------------------

func _shell() -> void:
	section("shell")
	var east: Array = [[-116.6, -113.0, 0.8 if xray_open else 1.0, 2.8, PAPER], [-124.4, -121.4, 1.0, 2.8, PAPER]]
	var west: Array = [[-112.4, -110.2, 0, 2.5, STEEL]] if kennel_open else []
	house(-22, -150, 22, -106, 0.0, 4.25, SHELL, PLASTER, {"s": [[-2.4, 2.4, 0, 2.6, STEEL], [-7.4, -4.0, 1.0, 2.8, PAPER], [4.0, 7.4, 1.0, 2.8, PAPER]], "e": east, "w": west, "n": [[-16.0, -12.6, 1.0, 2.7, PAPER]]})
	# The floor, with a way down in it
	for p: Array in [[-22.0, -150.0, 8.2, -106.0], [10.8, -150.0, 22.0, -106.0], [8.2, -150.0, 10.8, -140.6], [8.2, -133.2, 10.8, -106.0]]:
		slab(p[0], p[1], p[2], p[3], 0.0, CONC, 0.3, PLASTER.darkened(0.3))
	tiles(-21.9, -130.9, 21.9, -128.1, 0.0, PAPER, Color(0.45, 0.6, 0.56), 0.9)
	deco(Vector3(0, 3.7, -105.8), Vector3(20, 1.0, 0.3), TEAL.darkened(0.35))
	for x: float in [-5.7, 5.7]:
		for i in 6:
			_s.rod(Vector3(x - 1.6 + i * 0.64, 1.0, -105.9), Vector3(x - 1.6 + i * 0.64, 2.8, -105.9), 0.03, STEEL, 4)
		block(Vector3(x, 1.9, -106), Vector3(3.4, 1.8, 0.14), 0.0, Build.THINGS)
	box(Vector3(0, 3.0, -104.4), Vector3(8, 0.24, 3.4), TEAL.darkened(0.2))
	box(Vector3(0, 3.16, -102.72), Vector3(8.2, 0.84, 0.14), TEAL.darkened(0.35))
	for x: float in [-3.6, 3.6]:
		_s.rod(Vector3(x, 0, -103.0), Vector3(x, 2.9, -103.0), 0.09, PAPER, 6)
		block(Vector3(x, 1.5, -103.0), Vector3(0.3, 3, 0.3))
	# The front doors, and how seriously Doc takes them
	box(Vector3(0, 1.25, -106), Vector3(4.6, 2.5, 0.16), Color(0.34, 0.42, 0.44))
	for i in 5:
		_s.rod(Vector3(-0.9, 0.7 + i * 0.3, -105.88), Vector3(0.9, 1.0 + i * 0.3 * (1 if i % 2 else 0.8), -105.88), 0.035, STEEL.lightened(0.15), 5)
	_s.box(Vector3(0, 1.3, -105.84), Vector3(0.3, 0.36, 0.12), GOLD)
	scrawl("IF YOU CAN READ THIS, RING.\nIF YOU CAN'T, FUCK OFF.", Vector3(-1.1, 2.15, -105.86), 0.0, 0.19, PAPER)
	shine(Vector3(1.7, 1.3, -105.85), Vector3(0.14, 0.2, 0.06), Color(1.0, 0.75, 0.35), 1.5)
	lamp(Vector3(1.4, 2.4, -104.8), WARM, 1.6, 7.0)
	sign_text("WALK-IN CLINIC", Vector3(0, 3.28, -102.62), 0.0, 0.5, PAPER, true, 120.0)
	sign_text("PEOPLE (ALSO COWS)", Vector3(0, 2.94, -102.62), 0.0, 0.22, PAPER, false, 60.0)
	if kennel_open:
		_door(20, Vector3(-22, 0, -112.4), Vector3(-22, 0, -110.2), STEEL)
		opening(Vector3(-22, 0, -112.4), Vector3(-22, 0, -110.2))
	_bulb(Vector3(-22.3, 2.9, -111.3), MINTY if kennel_open else Color(1.0, 0.35, 0.25), 1.7, 7.5)
	_bulb(Vector3(22.3, 3.2, -114.8), MINTY if xray_open else Color(1.0, 0.35, 0.25), 1.7, 7.5)
	if xray_open:
		vault(Vector3(23.1, 0, -114.8), Vector3(20.9, 0, -114.8))
		for i in 7:
			_s.tri(Vector3(21.98, 0.8, -116.5 + i * 0.5), Vector3(21.98, 0.8, -116.2 + i * 0.5), Vector3(21.98, 1.0 + 0.1 * (i % 3), -116.4 + i * 0.5), Color(0.6, 0.75, 0.78))
	else:
		for i in 5:
			_s.rod(Vector3(22.05, 1.0, -116.4 + i * 0.8), Vector3(22.05, 2.8, -116.4 + i * 0.8), 0.03, STEEL, 4)
		block(Vector3(22, 1.9, -114.8), Vector3(0.14, 1.8, 3.6), 0.0, Build.THINGS)
	for z: float in [-122.9]:
		for i in 4:
			_s.rod(Vector3(22.05, 1.0, z - 1.3 + i * 0.85), Vector3(22.05, 2.8, z - 1.3 + i * 0.85), 0.03, STEEL, 4)
		block(Vector3(22, 1.9, z), Vector3(0.14, 1.8, 3.0), 0.0, Build.THINGS)
	for i in 5:
		_s.rod(Vector3(-15.8 + i * 0.75, 1.0, -150.05), Vector3(-15.8 + i * 0.75, 2.7, -150.05), 0.03, STEEL, 4)
	block(Vector3(-14.3, 1.85, -150), Vector3(3.4, 1.7, 0.14), 0.0, Build.THINGS)
	# What divides it
	wall_x(-128, -22, 22, 0.0, 4.2, PLASTER, PLASTER, [[-16.4, -14.4, 0, 2.4, TEAL], [-3.0, 3.0, 0, 2.8, TEAL], [14.4, 16.4, 0, 2.4, TEAL]])
	wall_x(-131, -22, 22, 0.0, 4.2, PLASTER, PLASTER, [[-15.0, -12.8, 0, 2.4, TEAL], [-1.4, 3.4, 1.0, 2.5, STEEL], [4.9, 6.7, 0, 2.3, STEEL], [8.3, 10.7, 0, 2.5, TEAL], [11.4, 13.8, 0, 2.5, TEAL], [17.0, 19.0, 0, 2.4, TEAL]])
	wall_z(-8, -128, -106, 0.0, 4.2, PLASTER, PLASTER, [[-117.0, -115.0, 0, 2.4, TEAL]])
	wall_z(8, -128, -106, 0.0, 4.2, PLASTER, PLASTER, [[-124.0, -122.0, 0, 2.4, TEAL]])
	for z: float in [-130.9, -128.1]:
		deco(Vector3(0, 1.1, z), Vector3(43.6, 0.12, 0.03), TEAL)
	for p: Array in [[-18.0, COLD], [-6.0, COLD], [7.0, COLD], [19.0, COLD]]:
		_main(Vector3(p[0], 4.05, -129.5), p[1], 1.9, 8.5)
	_bulb(Vector3(0, 4.0, -129.5), Color(1.0, 0.45, 0.3), 1.4, 7.5, true)
	_bulb(Vector3(-20.8, 3.2, -129.5), Color(1.0, 0.45, 0.3), 1.0, 5.5)
	for p: Array in [["gurney", 0, -10.0, -129.0, PI / 2], ["cart", 0, 5.0, -128.7, 0.4], ["wet_sign", 0, -18.4, -129.8, 0.2], ["trash", 1, 20.8, -129.0, 0.3]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	_stain(Vector3(-5.0, 0, -129.6), 1.2)
	sign_text("<<  WARD      LAB      ROOF & RECORDS  >>", Vector3(-4.6, 2.95, -130.86), 0.0, 0.3, NAVY)
	scrawl("DOC'S ALIVE. DOC'S MEAN.\nKNOCK.", Vector3(-5.0, 1.9, -130.85), 0.0, 0.26, RED)
	roam(Vector3(-14, 0, -129.5), 1.0, 2)
	roam(Vector3(15, 0, -129.5), 1.0, 2)
	floors.append([AABB(Vector3(-22, -4, -150), Vector3(44, 8, 44)), "concrete"])


## A lamp that only burns once somebody has turned the power on.
func _main(at: Vector3, color: Color, energy: float, reach: float, long := 1.4) -> void:
	deco(at, Vector3(long, 0.07, 0.16), PAPER)
	var l := lamp(at - Vector3(0, 0.25, 0), color, 0.0, reach)
	_mains.append([l, energy * 0.55])


func _reception() -> void:
	section("reception")
	tiles(-7.9, -127.9, 7.9, -106.1, 0.0, PAPER, Color(0.45, 0.6, 0.56), 1.1)
	box(Vector3(0, 0.55, -113.0), Vector3(7.0, 1.1, 0.8), TEAL.darkened(0.15))
	deco(Vector3(0, 1.13, -113.0), Vector3(7.2, 0.07, 1.0), PAPER)
	sign_text("SIGN IN. SIT DOWN. STAY DEAD.", Vector3(0, 0.7, -112.57), 0.0, 0.3, PAPER)
	for i in 4:
		prop("chair", 0, Vector3(-7.3, 0, -107.6 - i * 1.1), -PI / 2)
		prop("chair", 0, Vector3(7.3, 0, -107.6 - i * 1.1), PI / 2)
	for p: Array in [["table", 1, -5.2, -108.6, 0.1], ["cabinet_file", 0, -4.6, -117.4, 0.0], ["cabinet_file", 1, 4.6, -117.4, 0.0], ["stool", 0, 0.8, -114.2, 0.0], ["fan", 0, 7.2, -119.0, 1.2], ["vending", 1, -7.4, -121.0, -PI / 2], ["gurney", 0, 4.8, -124.0, 0.4], ["boxes", 1, -6.6, -125.6, 0.3], ["bench_seat", 0, 0.0, -119.6, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	# What they pushed against the door from in here
	prop("desk", 0, Vector3(-0.8, 0, -107.0), 0.06)
	prop("crate", 0, Vector3(1.6, 0, -107.0), 0.3)
	prop("locker", 0, Vector3(0.4, 0.82, -107.1), 0.1)
	_hang(Vector3(-7.84, 2.1, -113.0), PI / 2, 1.0, 1.3, CREAM, CORAL)
	_clock(Vector3(0, 3.3, -127.84), 0.0)
	_main(Vector3(0, 4.05, -110.5), COLD, 2.1, 10.0)
	_main(Vector3(0, 4.05, -121.5), COLD, 2.1, 10.0)
	_bulb(Vector3(0, 3.9, -115.6), Color(1.0, 0.45, 0.3), 1.3, 8.0)
	note(Vector3(-1.6, 1.18, -113.0), 0.2, "Sign-in sheet", "NAME: Gary    REASON: bit\nNAME: Gary's wife    REASON: bit (Gary)\nNAME: Gary's lawyer    REASON: bit (both)\nNAME: Gary    REASON: hungry")
	scrawl("we're outta lollipops", Vector3(5.0, 2.4, -106.14), PI, 0.24, RED)
	find(Vector3(2.2, 1.18, -113.0), 0.3, ["medical"])
	find(Vector3(-5.2, 0.86, -108.6), 0.3, ["small", "ammo"])
	scrap(Vector3(7.0, 0, -126.8), 15)
	roam(Vector3(-3, 0, -124), 2.0, 3)
	roam(Vector3(4, 0, -109.6), 1.6, 3, &"sit")
	lair(Vector3(-6.8, 0, -119.0))


func _kennels() -> void:
	section("kennels")
	tiles(-21.9, -127.9, -8.1, -106.1, 0.0, Color(0.55, 0.56, 0.5), Color(0.48, 0.5, 0.46), 1.2)
	for i in 4:
		prop("kennel", 1, Vector3(-19.0 + i * 2.6, 0, -107.0), PI)
		if i < 3:
			prop("kennel", 1, Vector3(-16.4 + i * 2.6, 0, -117.6), 0.0)
			prop("kennel", 1, Vector3(-16.4 + i * 2.6, 0, -119.3), PI)
	scrawl("LET THEM ALL OUT.\nthey ran like hell.\ngood dogs.", Vector3(-21.84, 2.3, -119.0), PI / 2, 0.32, PAPER)
	sign_text("KENNELS", Vector3(-22.3, 2.9, -113.6), -PI / 2, 0.5, MINTY, true, 60.0)
	for i in 5:
		prop("dog_bowl", 0, Vector3(-20.6 + i * 2.1, 0, -109.4 - (i % 2) * 0.7), 0.0, 1.0, false)
	for p: Array in [["table", 1, -9.0, -124.6, PI / 2], ["sink", 0, -11.0, -127.4, PI], ["locker", 1, -18.0, -127.4, PI], ["hay", 0, -20.6, -122.0, 0.2], ["boxes", 0, -9.0, -108.0, 0.2]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	_main(Vector3(-15, 4.05, -112), COLD, 1.9, 9.0)
	_main(Vector3(-15, 4.05, -123.6), COLD, 1.9, 9.0)
	_bulb(Vector3(-13.0, 3.9, -114.0), Color(1.0, 0.5, 0.3), 1.1, 7.0, true)
	if switch_at == 1:
		prop("breaker", 0, SWITCHES[1][0] + Vector3(-0.1, 0.2, 0), -PI / 2, 1.0, false)
		_bulb(Vector3(-21.7, 2.9, -124.0), Color(1.0, 0.8, 0.4), 1.5, 5.0)
		sign_text("MAIN POWER", Vector3(-21.84, 2.5, -124.0), PI / 2, 0.24, GOLD)
	find(Vector3(-9.0, 0.86, -124.2), 0.3, ["medical", "gadget"])
	find(Vector3(-20.8, 0.02, -126.6), 0.3, ["ammo", "small"])
	scrap(Vector3(-9.0, 0, -113.6), 15)
	lair(Vector3(-20.8, 0, -115.6))
	lair(Vector3(-9.0, 0, -120.6))
	roam(Vector3(-15, 0, -112.5), 2.6, 4)
	roam(Vector3(-15, 0, -124.5), 2.0, 2, &"feed")


func _exam() -> void:
	section("exam")
	tiles(8.1, -127.9, 21.9, -106.1, 0.0, PAPER, Color(0.5, 0.58, 0.66), 1.0)
	wall_x(-118.6, 8, 22, 0.0, 4.2, PLASTER, PLASTER, [[12.0, 14.2, 0, 2.4, TEAL]])
	prop("xray", 0, Vector3(13.0, 0, -109.6), 0.0)
	prop("exam_table", 0, Vector3(17.4, 0, -110.0), 0.0)
	for i in 4:                                          # pictures of people's insides
		shine(Vector3(8.16, 2.1, -108.4 - i * 1.5), Vector3(0.03, 1.0, 0.9), Color(0.5, 0.72, 0.85), 0.55)
		for k in 4:
			_s.box(Vector3(8.2, 1.75 + k * 0.2, -108.4 - i * 1.5), Vector3(0.02, 0.05, 0.5 - 0.06 * k), PAPER)
	lamp(Vector3(9.4, 2.1, -110.6), Color(0.5, 0.75, 1.0), 1.4, 6.0)
	scrawl("that's a fork", Vector3(8.2, 1.35, -109.9), PI / 2, 0.2, RED)
	for p: Array in [["desk", 0, 10.6, -113.0, 0.0], ["monitor", 1, 19.4, -109.0, -0.5], ["locker", 0, 20.9, -106.9, 0.0], ["exam_table", 1, 12.0, -125.0, 0.2], ["exam_table", 0, 17.2, -122.2, 1.5], ["monitor", 0, 13.6, -126.0, 2.4], ["sink", 0, 21.4, -126.0, PI / 2], ["cot_sick", 0, 20.6, -120.6, 0.1]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	_main(Vector3(15, 4.05, -111.4), COLD, 2.0, 9.0)
	_main(Vector3(15, 4.05, -123.4), COLD, 2.0, 9.0)
	_bulb(Vector3(17.0, 3.9, -126.6), Color(1.0, 0.5, 0.3), 1.0, 6.0, true)
	sign_text("TURN YOUR HEAD AND COUGH.\nIF IT COMES OFF, TELL US.", Vector3(18.0, 2.5, -118.44), 0.0, 0.26, NAVY)
	_stain(Vector3(12.0, 0, -123.6), 1.1)
	find(Vector3(10.0, 0.82, -113.0), 0.3, ["small", "gadget"])
	find(Vector3(17.2, 1.0, -122.2), 0.3, ["medical"], true)
	find(Vector3(9.0, 0.02, -119.6), 0.3, ["ammo", "gun"])
	scrap(Vector3(21.0, 0, -117.6), 15)
	lair(Vector3(9.2, 0, -107.2))
	lair(Vector3(20.8, 0, -124.0))
	roam(Vector3(15, 0, -113.5), 2.0, 3)
	roam(Vector3(14, 0, -121), 1.6, 2)
	closet(Vector3(9.2, 0, -126.9), PI, TEAL.darkened(0.2))


func _back_rooms() -> void:
	section("ward")
	wall_z(-6, -150, -131, 0.0, 4.2, PLASTER, PLASTER)
	tiles(-21.9, -149.9, -6.1, -131.1, 0.0, PAPER, Color(0.6, 0.62, 0.68), 1.1)
	for i in 5:
		for side in 2:
			if i == 2 and side == 1:
				continue
			var z := -133.8 - i * 3.2
			prop("cot_sick", i + side, Vector3(-20.6 if side == 0 else -7.5, 0, z), PI / 2 if side == 0 else -PI / 2)
			_s.rod(Vector3(-21.9 if side == 0 else -6.1, 2.6, z - 1.5), Vector3(-18.6 if side == 0 else -9.4, 2.6, z - 1.5), 0.015, STEEL, 3)
			if (i + side) % 3 != 1:
				_s.box(Vector3(-20.0 if side == 0 else -8.0, 1.6, z - 1.5), Vector3(2.4, 1.9, 0.05), Color(0.55, 0.7, 0.66))
	for p: Array in [["monitor", 0, -18.8, -135.4, 1.0], ["monitor", 1, -9.4, -141.6, -1.2], ["cart", 0, -14.0, -141.0, 0.6], ["table", 1, -14.0, -149.3, 0.0]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	for p: Array in [[-14.0, -136.0], [-14.0, -145.0]]:
		_main(Vector3(p[0], 4.05, p[1]), COLD, 2.1, 10.0)
	_bulb(Vector3(-14.0, 3.9, -140.5), Color(0.55, 0.9, 0.7), 1.2, 8.0, true)
	scrawl("bed 4: says he's fine\nbed 5: says bed 4 is not fine\nbed 4: ate bed 5", Vector3(-21.84, 2.9, -141.0), PI / 2, 0.24, RED)
	sign_text("WARD", Vector3(-13.9, 2.9, -130.86), 0.0, 0.4, NAVY)
	_stain(Vector3(-14.4, 0, -138.6), 1.7)
	find(Vector3(-13.6, 0.86, -149.3), 0.3, ["medical"], true)
	find(Vector3(-7.4, 0.02, -148.6), 0.3, ["gun", "gadget"])
	scrap(Vector3(-20.8, 0, -148.2), 20)
	roam(Vector3(-14, 0, -138), 2.6, 4)
	roam(Vector3(-13, 0, -146), 2.0, 2, &"sit")
	lair(Vector3(-19.0, 0, -149.0))
	lair(Vector3(-8.0, 0, -132.4))
	opening(Vector3(-15.0, 0, -131), Vector3(-12.8, 0, -131))
	closet(Vector3(-16.9, 0, -149.2), 0.0, Color(0.5, 0.62, 0.6))
	# The stairs: one lot down, one lot up
	section("steps")
	wall_z(8, -150, -131, 0.0, 4.2, PLASTER, PLASTER)
	wall_z(14.2, -150, -131, 0.0, 4.2, PLASTER, PLASTER)
	wall_z(11.0, -143.0, -131, 0.0, 4.2, PLASTER, PLASTER)
	wall_x(-143.0, 8, 14.2, 0.0, 4.2, PLASTER, PLASTER)
	stairs(Vector3(9.5, DEEP, -140.6), Vector3(9.5, 0, -133.2), 2.4, CONC.darkened(0.15))
	stairs(Vector3(12.5, 0, -133.4), Vector3(12.5, ROOF, -141.8), 2.4, CONC.darkened(0.1))
	sign_text("RECORDS\nv", Vector3(9.5, 3.2, -130.86), 0.0, 0.4, NAVY)
	sign_text("ROOF\n^", Vector3(12.6, 3.2, -130.86), 0.0, 0.4, NAVY)
	_bulb(Vector3(9.5, 3.9, -132.4), Color(1.0, 0.5, 0.3), 1.2, 7.0)
	_bulb(Vector3(12.5, 3.9, -132.4), Color(1.0, 0.5, 0.3), 1.0, 6.0)
	scrawl("NOBODY GOES UP\nUNTIL I SAY.  -H.", Vector3(12.6, 2.72, -130.84), 0.0, 0.16, RED)
	# Brooms, pipes and the fuse box
	section("plant")
	slab(14.2, -149.9, 21.9, -131.1, 0.02, CONC.darkened(0.25), 0.05)
	for p: Array in [["hydro_tank", 0, 18.0, -148.4, 0.0], ["generator", 0, 20.2, -136.0, PI / 2], ["shelf", 1, 15.0, -138.0, PI / 2], ["mop", 0, 15.0, -132.2, 0.3], ["boxes", 2, 20.6, -144.8, 0.4], ["barrel", 1, 15.2, -145.0, 0.0], ["washer", 0, 15.0, -141.6, PI / 2]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	if switch_at == 0:
		prop("breaker", 0, SWITCHES[0][0] + Vector3(0.1, 0.2, 0), PI / 2, 1.0, false)
		_bulb(Vector3(21.7, 2.9, -141.0), Color(1.0, 0.8, 0.4), 1.5, 5.0)
		sign_text("MAIN POWER", Vector3(21.84, 2.5, -141.0), -PI / 2, 0.24, GOLD)
	_main(Vector3(18, 4.05, -140), COLD, 1.7, 9.0)
	_bulb(Vector3(18.0, 3.9, -134.0), Color(1.0, 0.5, 0.3), 1.0, 6.5, true)
	sign_text("PLANT ROOM\n(no plants)", Vector3(18.0, 2.9, -130.86), 0.0, 0.3, NAVY)
	find(Vector3(15.2, 0.55, -138.0), 0.3, ["gadget", "ammo"], true)
	scrap(Vector3(21.0, 0, -149.0), 15)
	lair(Vector3(16.0, 0, -149.0))
	roam(Vector3(18, 0, -142), 1.8, 2)
	opening(Vector3(17.0, 0, -131), Vector3(19.0, 0, -131))


## Where somebody has been sitting for five weeks with a view of a corridor.
func _lab() -> void:
	section("lab")
	tiles(-5.9, -149.9, 7.9, -131.1, 0.0, PAPER, Color(0.7, 0.72, 0.66), 1.0)
	_door(30, Vector3(4.9, 0, -131), Vector3(6.7, 0, -131), TEAL, 2)
	box(Vector3(5.8, 1.1, -131), Vector3(1.9, 2.2, 0.14), TEAL.darkened(0.25))
	planks(Transform3D(Basis.IDENTITY, Vector3(5.8, 0, -130.86)), 1.9, 2.2)
	for i in 4:
		_s.rod(Vector3(-1.3 + i * 1.55, 1.0, -130.95), Vector3(-1.3 + i * 1.55, 2.5, -130.95), 0.03, STEEL, 4)
	block(Vector3(1.0, 1.75, -131), Vector3(4.8, 1.5, 0.14), 0.0, Build.THINGS)
	sign_text("LAB", Vector3(1.0, 3.1, -130.86), 0.0, 0.5, NAVY)
	sign_text("DO NOT TAP THE GLASS", Vector3(1.0, 2.72, -130.86), 0.0, 0.2, RED)
	for p: Array in [["table", 1, 0.0, -138.0, 0.0], ["table", 1, 0.0, -142.0, 0.0], ["incubator", 0, -5.2, -134.0, -PI / 2], ["incubator", 1, -5.2, -136.0, -PI / 2], ["cot", 0, 6.8, -147.6, 0.0], ["fridge", 0, 7.2, -140.0, PI / 2], ["cabinet_file", 0, -2.0, -149.3, PI], ["shelf", 0, 3.4, -149.3, PI]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4])
	prop("microscope", 0, Vector3(-0.6, 0.82, -138.0), 0.2, 1.0, false)
	prop("microscope", 0, Vector3(0.7, 0.82, -142.0), 2.0, 1.0, false)
	for i in 5:
		prop("bottle", i, Vector3(-0.2 + i * 0.3, 0.82, -138.1), 0.0, 0.5, false)
	_bulb(Vector3(1.0, 3.9, -135.0), WARM, 2.2, 9.0, false, 1.0)
	_main(Vector3(1.0, 4.05, -144.0), COLD, 2.0, 9.0)
	scrawl("DAY 33: talked to the cow chart.\nDAY 34: it made some good points.", Vector3(1.4, 2.7, -149.84), 0.0, 0.26, DARK)
	deco(Vector3(-5.84, 2.3, -142.0), Vector3(0.05, 1.7, 2.6), CREAM)          # the cow chart
	_s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-5.8, 2.3, -142.0))
	_s.box(Vector3(0, 0.1, 0), Vector3(1.3, 0.7, 0.02), Color(0.75, 0.42, 0.34))
	_s.box(Vector3(0.85, 0.34, 0), Vector3(0.42, 0.34, 0.02), Color(0.75, 0.42, 0.34))
	for x: float in [-0.5, -0.25, 0.3, 0.52]:
		_s.box(Vector3(x, -0.44, 0), Vector3(0.13, 0.42, 0.02), Color(0.75, 0.42, 0.34))
	for x: float in [-0.3, 0.1, 0.4]:
		_s.box(Vector3(x, 0.1, 0.012), Vector3(0.02, 0.7, 0.01), DARK)
	_s.at = Transform3D.IDENTITY


func _basement() -> void:
	section("records")
	var st := Color(0.42, 0.44, 0.44)
	slab(-6.2, -150.2, 14.4, -130.8, DEEP, CONC.darkened(0.3), 0.3)
	wall_x(-131, -6, 14.2, DEEP, 3.3, st, st)
	wall_x(-150, -6, 14.2, DEEP, 3.3, st, st, [[-1.2, 0.4, 0, 2.1]])
	wall_z(-6, -150, -131, DEEP, 3.3, st, st)
	wall_z(14.2, -150, -131, DEEP, 3.3, st, st, [[-136.4, -134.4, 0, 2.3, STEEL]])
	wall_z(8.1, -140.6, -131, DEEP, 3.3, st, st)
	wall_z(10.9, -140.6, -131, DEEP, 3.3, st, st)
	for p: Array in [[-3.4, -134.4], [-3.4, -138.0], [-3.4, -141.6], [-3.4, -145.2], [2.0, -136.0], [2.0, -139.6], [2.0, -143.2], [2.0, -146.8], [6.4, -142.6], [12.4, -144.0]]:
		prop("cabinet_file", int(-p[1]) % 2, Vector3(p[0], DEEP, p[1]), 0.0 if p[0] < 10.0 else PI / 2, 1.1)
	waters.append(AABB(Vector3(-6, DEEP - 0.1, -150), Vector3(20, 0.3, 19)))
	deco(Vector3(4.0, DEEP + 0.03, -140.5), Vector3(20.0, 0.02, 19.0), Color(0.12, 0.17, 0.19))
	for i in 26:                                          # paper everywhere
		_s.box(Vector3(_s.rand(-5.4, 13.4), DEEP + 0.05, _s.rand(-149.4, -131.6)), Vector3(0.24, 0.006, 0.32), PAPER, Vector2.ONE, Vector3(0, _s.rand(0, 3), 0))
	_bulb(Vector3(9.5, DEEP + 3.0, -142.4), Color(1.0, 0.55, 0.3), 1.4, 7.5)
	_bulb(Vector3(-4.4, DEEP + 3.0, -143.0), Color(1.0, 0.55, 0.3), 1.1, 6.5, true)
	_main(Vector3(0, DEEP + 3.2, -137), COLD, 1.7, 8.5)
	_main(Vector3(4, DEEP + 3.2, -146), COLD, 1.7, 8.5)
	for at: Vector3 in [FILES[file_at]]:
		box(at + Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.8), WOOD)
		lamp(at + Vector3(0, 2.3, 0), Color(1.0, 0.85, 0.45), 2.0, 4.5)
	sign_text("A - DEAD", Vector3(-3.4, DEEP + 2.5, -131.16), PI, 0.34, PAPER)
	sign_text("DEAD - Z", Vector3(3.0, DEEP + 2.5, -131.16), PI, 0.34, PAPER)
	scrawl("filed under O, for Old", Vector3(13.9, DEEP + 2.0, -141.0), -PI / 2, 0.24, PAPER)
	note(Vector3(6.2, DEEP + 1.66, -142.6), 0.3, "Somebody's chart", "Patient reports no pain, no pulse and no appetite except for the nurse.\n\nPrescribed: nurse moved to nights.")
	find(Vector3(1.6, DEEP + 1.66, -139.6), 0.3, ["small", "ammo"])
	find(Vector3(13.2, DEEP + 0.02, -149.0), 0.3, ["medical", "gadget"])
	scrap(Vector3(-5.2, DEEP, -132.0), 20)
	lair(Vector3(-5.0, DEEP, -148.8))
	lair(Vector3(13.0, DEEP, -140.0))
	roam(Vector3(-0.6, DEEP, -141.0), 1.6, 3)
	roam(Vector3(5.0, DEEP, -147.0), 1.8, 2)
	# Under the plant room: what is still warm
	section("still")
	var wood := Color(0.44, 0.32, 0.22)
	slab(14.2, -141.0, 21.8, -130.8, DEEP, wood.darkened(0.2), 0.3)
	wall_x(-141, 14.2, 21.8, DEEP, 3.3, wood, wood)
	wall_x(-131, 14.2, 21.8, DEEP, 3.3, wood, wood)
	wall_z(21.8, -141, -131, DEEP, 3.3, wood, wood)
	prop("cabinet_file", 1, Vector3(13.0, DEEP, -133.4), PI / 2, 1.1)
	_s.plate(Vector3(19.6, DEEP + 0.8, -138.0), 0.75, 1.4, Color(0.72, 0.4, 0.22), 11)       # the still
	_s.loft([[Vector3(19.6, DEEP + 1.5, -138.0), 0.75, 0.75, Color(0.72, 0.4, 0.22)], [Vector3(19.6, DEEP + 2.1, -138.0), 0.16, 0.16, Color(0.78, 0.46, 0.26)]], 11, true, true)
	_s.rod(Vector3(19.6, DEEP + 2.1, -138.0), Vector3(17.6, DEEP + 1.5, -138.6), 0.06, Color(0.78, 0.46, 0.26), 6)
	_s.plate(Vector3(17.4, DEEP + 0.5, -138.6), 0.4, 1.0, WOOD, 9)
	block(Vector3(19.6, DEEP + 1.0, -138.0), Vector3(1.4, 2.0, 1.4))
	block(Vector3(17.4, DEEP + 0.5, -138.6), Vector3(0.8, 1.0, 0.8), 0.0, Build.THINGS)
	shine(Vector3(19.6, DEEP + 0.12, -137.2), Vector3(0.8, 0.14, 0.1), Color(1.0, 0.45, 0.15), 1.6)
	lamp(Vector3(18.6, DEEP + 1.8, -135.8), Color(1.0, 0.62, 0.3), 2.0, 7.0)
	prop("shelf", 0, Vector3(17.6, DEEP, -131.6), 0.0)
	for i in 8:
		prop("bottle", i, Vector3(16.8 + i * 0.2, DEEP + 1.02, -131.7), 0.0, 0.6, false)
	scrawl("FOR CLEANING WOUNDS.\nAND HOLLIS.", Vector3(18.0, DEEP + 2.6, -140.86), 0.0, 0.26, PAPER)
	find(Vector3(20.8, DEEP + 0.02, -132.4), 0.4, ["gun"], true)
	find(Vector3(20.8, DEEP + 0.02, -133.8), 0.4, ["medical"], true)
	find(Vector3(15.2, DEEP + 0.02, -139.8), 0.4, ["gadget"], true)
	scrap(Vector3(21.0, DEEP, -140.2), 35)
	secret(AABB(Vector3(14.4, DEEP - 0.2, -141), Vector3(7.4, 3.3, 10)), "Doc's other lab")
	# And one pipe nobody should crawl out of
	slab(-1.4, -152.4, 0.6, -150.0, DEEP, DARK, 0.2)
	wall_x(-152.4, -1.4, 0.6, DEEP, 2.2, DARK, DARK)
	wall_z(-1.3, -152.4, -150, DEEP, 2.2, DARK, DARK)
	wall_z(0.5, -152.4, -150, DEEP, 2.2, DARK, DARK)
	slab(-1.4, -152.4, 0.6, -150.0, DEEP + 2.3, DARK, 0.1)
	lair(Vector3(-0.4, DEEP, -151.6))

# --- The roof ----------------------------------------------------------------------------------------------------------------------------------------------------------

func _roof() -> void:
	section("roof", true)
	var tar := Color(0.26, 0.27, 0.29)
	for p: Array in [[-22.2, -150.2, 0.0, -105.8], [0.0, -150.2, 11.2, -105.8], [13.8, -150.2, 22.2, -105.8], [11.2, -150.2, 13.8, -141.9], [11.2, -133.3, 13.8, -105.8]]:
		slab(p[0], p[1], p[2], p[3], ROOF, tar, 0.25, PLASTER.darkened(0.1))
	section("roof_top")
	for p: Array in [[Vector3(0, ROOF + 0.25, -105.9), Vector3(44, 0.5, 0.3)], [Vector3(0, ROOF + 0.25, -150.1), Vector3(44, 0.5, 0.3)], [Vector3(-22.1, ROOF + 0.25, -128), Vector3(0.3, 0.5, 44)], [Vector3(22.1, ROOF + 0.25, -140.6), Vector3(0.3, 0.5, 19)], [Vector3(22.1, ROOF + 0.25, -115.5), Vector3(0.3, 0.5, 19)]]:
		box(p[0], p[1], SHELL.darkened(0.25), Build.THINGS)
	for z: float in [-131.0, -125.1]:                       # the one place without a wall round it
		shine(Vector3(22.1, ROOF + 0.6, z), Vector3(0.2, 0.2, 0.2), Color(1.0, 0.75, 0.3), 1.5)
	for i in 6:
		deco(Vector3(21.2, ROOF + 0.02, -130.4 + i * 0.96), Vector3(1.4, 0.015, 0.4), GOLD)
	# Where the stairs come out
	for x: float in [11.1, 13.9]:
		box(Vector3(x, ROOF + 1.25, -137.6), Vector3(0.2, 2.5, 8.8), SHELL)
	box(Vector3(12.5, ROOF + 1.25, -133.2), Vector3(3.0, 2.5, 0.2), SHELL)
	slab(10.8, -142.2, 14.2, -133.0, ROOF + 2.65, SHELL.darkened(0.3), 0.15)
	_bulb(Vector3(12.5, ROOF + 2.4, -142.2), MINTY, 1.8, 8.0)
	# Doc's side of it
	house(3.6, -141.0, 7.6, -137.0, ROOF, 2.6, SHELL.darkened(0.1), PLASTER, {"s": [[4.5, 6.7, 0, 2.2, STEEL]]})
	slab(3.3, -141.3, 7.9, -136.7, ROOF + 2.75, SHELL.darkened(0.35), 0.15)
	for i in 8:
		_s.rod(Vector3(4.6 + i * 0.29, ROOF, -136.95), Vector3(4.6 + i * 0.29, ROOF + 2.2, -136.95), 0.02, STEEL.lightened(0.1), 4)
	block(Vector3(5.6, ROOF + 1.1, -137.0), Vector3(2.2, 2.2, 0.12), 0.0, Build.THINGS)
	sign_text("ELEVATOR\n(it used to)", Vector3(5.6, ROOF + 2.42, -136.86), 0.0, 0.18, PAPER)
	_bulb(Vector3(5.6, ROOF + 2.3, -139.0), WARM, 1.5, 5.5)
	# One good place: the landing pad that never got a helicopter
	box(Vector3(-13.0, ROOF + 0.5, -140.0), Vector3(10.0, 1.0, 10.0), CONC.darkened(0.15))
	stairs(Vector3(-13.0, ROOF, -132.8), Vector3(-13.0, ROOF + 1.0, -135.0), 2.6, CONC)
	stairs(Vector3(-5.8, ROOF, -140.0), Vector3(-8.0, ROOF + 1.0, -140.0), 2.6, CONC)
	_s.plate(Vector3(-13.0, ROOF + 1.01, -140.0), 3.6, 0.02, GOLD.darkened(0.2), 20)
	_s.plate(Vector3(-13.0, ROOF + 1.02, -140.0), 3.2, 0.02, CONC.darkened(0.25), 20)
	sign_text("H", Vector3(-13.0, ROOF + 1.04, -139.9), 0.0, 4.0, GOLD.darkened(0.2)).rotation.x = -PI / 2
	scrawl("is for Hope", Vector3(-11.0, ROOF + 1.05, -137.2), 0.1, 0.5, PAPER).rotation.x = -PI / 2
	row("sandbags", Vector3(-17.6, ROOF + 1.0, -135.4), Vector3(-14.8, ROOF + 1.0, -135.4), 2.0, 0.95, 0.6)
	row("sandbags", Vector3(-8.5, ROOF + 1.0, -138.0), Vector3(-8.5, ROOF + 1.0, -135.4), 2.0, 0.95, 0.6)
	row("sandbags", Vector3(-17.6, ROOF + 1.0, -144.4), Vector3(-13.0, ROOF + 1.0, -144.4), 2.0, 0.95, 0.6)
	ammo_pile(Vector3(-15.6, ROOF + 1.0, -142.6), 0.4)
	# The other: behind the machines at the front
	for p: Array in [["ac", 0, 8.0, -115.0, 0.0], ["ac", 0, 11.0, -115.0, 0.0], ["ac", 0, 16.6, -119.6, PI / 2], ["ac", 0, 16.6, -116.6, PI / 2], ["vent", 0, -6.0, -112.0, 0.0], ["vent", 1, -18.0, -122.0, 0.0], ["vent", 0, 2.0, -147.0, 0.0], ["vent", 1, 18.4, -146.0, 0.0], ["sat_dish", 0, -19.0, -148.0, 0.6], ["skylight", 0, -4.0, -120.0, 0.0], ["skylight", 0, -14.0, -113.6, 0.0], ["crate", 0, 20.6, -108.0, 0.2], ["generator", 0, -2.0, -129.0, 0.2]]:
		prop(p[0], p[1], Vector3(p[2], ROOF, p[3]), p[4], 1.25 if p[0] == "ac" else 1.0)
	row("sandbags", Vector3(7.0, ROOF, -121.6), Vector3(13.0, ROOF, -121.6), 2.0, 0.95, 0.6)
	mounted_gun(Vector3(12.0, ROOF, -118.6), 0.35, 1.3)
	ammo_pile(Vector3(9.6, ROOF, -117.4), 0.2)
	for i in 4:
		find([Vector3(-10.0, ROOF + 1.02, -143.6), Vector3(14.0, ROOF + 0.02, -116.4), Vector3(-20.4, ROOF + 0.02, -110.0), Vector3(20.4, ROOF + 0.02, -145.0)][i], 0.3, [["medical"], ["medical"], ["gadget"], ["ammo", "gun"]][i], i < 3)
	bang(&"gas", Vector3(-2.0, ROOF, -109.0))
	bang(&"gas", Vector3(-19.6, ROOF, -131.0))
	bang(&"gas", Vector3(18.4, ROOF, -136.6))
	bang(&"barrel", Vector3(-4.0, ROOF, -147.6))
	bang(&"barrel", Vector3(3.0, ROOF, -112.0))
	# Five weeks of Doc's evenings
	prop("deckchair", 0, Vector3(6.6, ROOF, -108.2), 0.2)
	prop("cooler", 0, Vector3(7.8, ROOF, -108.0), 0.1)
	prop("grill", 0, Vector3(4.2, ROOF, -108.4), 0.4)
	prop("parasol", 0, Vector3(8.0, ROOF, -109.4), 0.0, 1.0, false)
	prop("telescope", 0, Vector3(4.6, ROOF, -107.2), 0.5)
	for i in 9:
		prop("bottle", i, Vector3(5.5 + (i % 4) * 0.22, ROOF, -107.0 - (i / 4) * 0.2), 0.0, 0.6, false)
	scrawl("herd count: 1,114\nstopped counting.\nstarted drinking.", Vector3(5.0, ROOF + 0.3, -106.1), 0.0, 0.2, PAPER)
	for x: float in [-20.0, -11.0]:
		_s.rod(Vector3(x, ROOF, -118.0), Vector3(x, ROOF + 2.2, -118.0), 0.05, STEEL, 5)
		block(Vector3(x, ROOF + 1.1, -118.0), Vector3(0.2, 2.2, 0.2))
	_s.rod(Vector3(-20.0, ROOF + 2.1, -118.0), Vector3(-11.0, ROOF + 2.05, -118.0), 0.012, PAPER, 3)
	for i in 6:                                          # lab coats, drying since October
		_s.box(Vector3(-18.9 + i * 1.35, ROOF + 1.5, -118.0), Vector3(0.75, 1.1, 0.05), [PAPER, PAPER, Color(0.5, 0.66, 0.6), PAPER, CORAL.darkened(0.2), PAPER][i], Vector2(0.7, 1.0), Vector3(_s.rand(-0.1, 0.1), 0, 0))
	for p: Array in [[-7.0, -112.0, 9.0, -115.0], [2.0, -147.0, 2.0, -129.5], [16.6, -122.0, 16.6, -131.0], [-18.0, -122.0, -18.0, -130.6]]:       # pipes to step over
		var a := Vector3(p[0], ROOF + 0.14, p[1])
		var b := Vector3(p[2], ROOF + 0.14, p[3])
		_s.rod(a, b, 0.11, STEEL.darkened(0.15), 6)
		for i in 3:
			_s.box(a.lerp(b, (i + 0.5) / 3.0) - Vector3(0, 0.07, 0), Vector3(0.34, 0.14, 0.34), CONC)
	prop("hydro_tank", 0, Vector3(-1.0, ROOF, -140.6), 0.0, 1.2)
	prop("solar_rack", 0, Vector3(-4.6, ROOF, -134.0), 0.0)
	prop("boxes", 1, Vector3(19.8, ROOF, -113.4), 0.4)
	prop("pallet", 0, Vector3(-9.4, ROOF, -126.0), 0.3)
	row("sandbags", Vector3(-9.0, ROOF, -124.6), Vector3(-5.0, ROOF, -124.6), 2.0, 0.95, 0.6)
	# A mast to call from
	for a: float in [0.3, 2.4, 4.5]:
		_s.rod(Vector3(1.0 + sin(a) * 1.0, ROOF, -126.8 + cos(a) * 1.0), Vector3(1.0, ROOF + 6.0, -126.8), 0.04, STEEL, 5)
	_s.rod(Vector3(1.0, ROOF, -126.8), Vector3(1.0, ROOF + 9.0, -126.8), 0.05, STEEL, 6)
	shine(Vector3(1.0, ROOF + 9.1, -126.8), Vector3(0.24, 0.24, 0.24), Color(1.0, 0.2, 0.12), 2.0)
	box(Vector3(1.0, ROOF + 0.45, -126.1), Vector3(0.9, 0.9, 0.5), Color(0.24, 0.3, 0.28), Build.THINGS)
	shine(Vector3(1.0, ROOF + 0.96, -125.86), Vector3(0.4, 0.08, 0.02), MINTY, 1.4)
	lamp(Vector3(1.0, ROOF + 2.4, -125.0), WARM, 1.7, 8.5)
	for p: Array in [[-20.0, -134.0], [-2.0, -107.4], [20.4, -122.8], [6.0, -149.0], [-4.0, -131.0]]:
		_s.rod(Vector3(p[0], ROOF, p[1]), Vector3(p[0], ROOF + 3.2, p[1]), 0.05, STEEL, 5)
		_main(Vector3(p[0], ROOF + 3.3, p[1]), COLD, 5.5, 17.0, 0.9)
	sign_text("MERCY HILL", Vector3(0, ROOF + 2.3, -105.8), 0.0, 2.0, Color(0.6, 1.0, 0.85), true, 200.0)
	for x: float in [-5.0, 0.0, 5.0]:
		_s.rod(Vector3(x, ROOF, -106.2), Vector3(x, ROOF + 3.0, -106.2), 0.05, STEEL, 5)
	scrawl("good view.\nbad neighborhood.", Vector3(13.99, ROOF + 1.6, -137.0), PI / 2, 0.3, DARK)
	_bulb(Vector3(-13.0, ROOF + 0.2, -134.8), SODIUM, 1.2, 6.0)
	scrap(Vector3(-20.8, ROOF, -149.0), 25)
	# How they get up here: everywhere
	for x: float in [-17.0, -9.0, 8.0, 17.0]:
		climb(Vector3(x, 0, -104.9), Vector3(x, ROOF, -107.0))
	for x: float in [-17.0, -4.0, 9.0, 18.0]:
		climb(Vector3(x, 0, -151.1), Vector3(x, ROOF, -148.9))
	for z: float in [-112.0, -128.0, -143.0]:
		climb(Vector3(-23.1, 0, z), Vector3(-20.9, ROOF, z))
	for z: float in [-110.0, -138.0]:
		climb(Vector3(23.1, 0, z), Vector3(20.9, ROOF, z))
	lair(Vector3(-20.6, ROOF, -106.8))


## The strips round the building, and where the truck comes in.
func _sides() -> void:
	section("sides", true)
	ground(-34, -164, -22, -106, 0.0, LOT, 0.04)
	ground(-22, -164, 22, -150, 0.0, LOT, 0.04)
	ground(22, -204, 34, -106, 0.0, ROAD, 0.03)
	section("sides_things")
	row("twall", Vector3(-34, 0, -106), Vector3(-34, 0, -164), 2.0, 5.0, 0.6)
	row("twall", Vector3(-34, 0, -164), Vector3(20, 0, -164), 2.0, 5.0, 0.6)
	row("twall", Vector3(34, 0, -204), Vector3(34, 0, -106), 2.0, 5.0, 0.6)
	wall_z(21, -204, -164, 0, 6, BRICK, BRICK)
	wall_x(-204, 21, 34, 0, 6, BRICK, BRICK)
	for p: Array in [["dumpster", 0, -23.4, -119.0, PI / 2], ["dumpster", 1, -14.0, -151.3, PI], ["boxes", 1, -30.0, -130.0, 0.3], ["pallet", 0, 4.0, -160.0, 0.1], ["tires", 1, -31.0, -158.0, 0.0], ["crate", 0, 32.4, -112.0, 0.2], ["bin", 0, 32.6, -140.0, 0.0], ["cot_sick", 0, -29.0, -142.0, 0.4], ["body_bag", 0, -27.0, -149.0, 0.3], ["jersey", 0, 30.6, -165.4, 0.3]]:
		prop(p[0], p[1], Vector3(p[2], 0, p[3]), p[4], 1.0, true, p[0] == "dumpster")
	car(3, Vector3(-29.0, 0, -122.0), 0.2, true)
	car(1, Vector3(8.0, 0, -157.0), 1.3, rng.randf() < 0.5)
	for p: Array in [[-33.0, -116.0, SODIUM], [-33.0, -146.0, SODIUM], [33.0, -124.0, SODIUM], [0.0, -163.0, SODIUM]]:
		_bulb(Vector3(p[0], 4.4, p[1]), p[2], 2.0, 11.0, p[1] == -146.0)
	sign_text("DELIVERIES\n& ESCAPES", Vector3(33.3, 2.6, -128.0), -PI / 2, 0.6, PAPER)
	scrawl("turned the whole herd loose.\nbest day of my life.  -H.", Vector3(-33.3, 2.0, -134.0), PI / 2, 0.36, PAPER)
	find(Vector3(-31.6, 0.02, -162.0), 0.3, ["gun", "gadget"])
	find(Vector3(32.2, 0.02, -150.0), 0.3, ["ammo", "medical"])
	scrap(Vector3(18.0, 0, -161.6), 20)
	for p: Vector3 in [Vector3(-32.6, 0, -162.6), Vector3(-32.4, 0, -126.0), Vector3(18.6, 0, -162.4), Vector3(0, 0, -162.0), Vector3(32.4, 0, -108.4), Vector3(32.0, 0, -160.0), Vector3(-16.0, 0, -162.2), Vector3(27.0, 0, -186.0)]:
		lair(p)
	roam(Vector3(-28, 0, -136), 3.0, 4)
	roam(Vector3(28, 0, -134), 3.0, 4)
	roam(Vector3(-4, 0, -157), 4.0, 4)

# --- How it goes --------------------------------------------------------------------------------------------------------------------------------------------------------

func begin() -> void:
	world.st.level = s
	_update(true)


func bottom_at(_at: Vector3) -> float:
	return bottom


func left_room() -> void:
	if not Net.guest:
		_say.call_deferred("clinic_hill", 4.0)


func _process(delta: float) -> void:
	super(delta)
	_doc_talk -= delta
	if not _doc.visible:
		return
	_doc_body.talk = Body._damp(_doc_body.talk, 1.0 if _doc_talk > 0.0 else 0.0, 8.0, delta)
	var eye := world.eye()
	if _doc.global_position.distance_to(eye) < 45.0:
		var near := Vector3.INF
		for p: Survivor in world.people.values():
			if p.in_play() and p.at.distance_to(_doc.global_position) < near.distance_to(_doc.global_position):
				near = p.at
		if near != Vector3.INF and s.stage < 5:
			var to := near - _doc.global_position
			_doc.rotation.y = lerp_angle(_doc.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-3.5 * delta))
		_doc_body.animate(delta)


func tick(delta: float) -> void:
	if s.stage == 4 or s.stage == 5:
		_drive(delta)
	if s.power and s.stage == 2 and _ring > 0.0:
		_ring -= delta
		if fmod(_ring, 1.2) < delta:
			Sound.at("bell", Vector3(0, 3.5, -120), -12.0, 20.0, 1.4, 0.0)
	if Net.guest or world.over:
		return
	var d := world.director
	match int(s.stage):
		0:
			if d.lead > along(Vector3(0, 0, -50), -1.0):
				_say("clinic_lawn", 1.0)
			if Engine.get_physics_frames() % 10 == 0:
				for p: Survivor in world.people.values():
					if p.in_play() and HOUSE.has_point(p.at + Vector3(0, 0.2, 0)):
						Net.tell("stage", [1, p.pid])
						break
		4:
			s.left -= delta
			if s.left < HOLD * 0.55 and not _passed.has("big"):
				_passed["big"] = true
				_send_big()
			_told -= delta
			if _told <= 0.0:
				_told = 5.0
				Net.tell("truck_in", [s.left])
			if s.left < 45.0:
				_say_half()
			if s.left <= 0.0:
				Net.tell("stage", [5, 0])
		5:
			if _arrived and all_in(BED):
				s.stage = 6
				world.finish(true)


func _say_half() -> void:
	if not _passed.has("half"):
		_passed["half"] = true
		_chat([["gob", "I see your lights! Lotta company up there. Two minutes, maybe less!"], ["doc", "Define less!"]], 0.1)


## Halfway through somebody large hears about it.
func _send_big() -> void:
	var best := Vector3.INF
	for h: Dictionary in hides:
		if h.at.y > -0.5 and h.at.y < 0.5 and h.at.z < -104.0 and absf(h.at.x) > 17.0 and not world.seen(h.at) and (best == Vector3.INF or randf() < 0.4):
			best = h.at
	if best == Vector3.INF:
		best = Vector3(-32.6, 0, -162.6)
	var z := world.horde.spawn(Zed.CARL, best, 0.0)
	world.horde.alert(z, 0)
	world.special_comes(z)


## The truck: in through the back lane, and it stops under the edge of the roof. Backwards, because she can.
func _drive(delta: float) -> void:
	if s.stage == 4:
		if Net.guest:
			s.left -= delta
		return
	if _arrived:
		return
	_truck.visible = true
	s.p = minf(s.get("p", 0.0) + delta / 7.0, 1.0)
	_truck.position = Vector3(PARK.x, 0, lerpf(-198.0, PARK.z + 1.0, 1.0 - pow(1.0 - s.p, 1.8)))
	_truck.rotation.y = PI
	if not Net.guest:
		for z: Zed in world.horde.around(_truck.position + Vector3(0, 0, 3.0), 2.4):
			if z.alive() and z.at.y < 1.5 and s.p < 0.95:
				world.horde.wound(z, 300.0, 1, Vector3(signf(z.at.x - PARK.x + 0.01) * 0.5, 0.4, 1).normalized(), 12.0, 0, &"blast")
	if s.p >= 1.0:
		_park()


func _park() -> void:
	_arrived = true
	_truck.visible = true
	_truck.position = Vector3(PARK.x, 0, PARK.z + 1.0)
	_truck.rotation.y = PI
	_truck_body.collision_layer = Build.WALLS
	for z: float in [-130.0, -128.0, -126.4]:
		nav.link(Vector3(21.2, ROOF, z), Vector3(23.9, 3.0, z), Nav.DROP, false, 0.0)
	drops.append(AABB(Vector3(21.5, -0.5, -132), Vector3(4, 6, 8)))
	_doc.visible = false
	for x: float in [-1.75, 1.75]:                     # for whoever missed it
		var t := Thing.make(self, PARK + Vector3(x, 0, 0.6), "Climb on the truck", "aboard", [], 0.9, 2.0)
		t.mark = 1.3
		_aboard.append(t)
	Sound.at("horn", _truck.position + Vector3(0, 2, 2), 0.0, 20.0, 1.1, 0.0)


func on_ask(p: Survivor, what: String, _a: Array) -> void:
	if not p.able():
		return
	match what:
		"ring":
			Net.tell("ring", [p.pid])
		"doc":
			if s.stage == 1 and s.met == 0:
				Net.tell("stage", [2, p.pid])
			elif s.stage == 3 and s.met == 1:
				Net.tell("open_up", [p.pid])
		"file":
			if s.stage == 2 and s.file == 0:
				Net.tell("file", [p.pid])
				_both()
		"power":
			if s.stage == 2 and s.power == 0:
				Net.tell("power", [p.pid])
				world.director.alarm(Vector3(0, 1, -120))
				_both()
		"call":
			if s.stage == 3 and s.met == 2:
				Net.tell("stage", [4, p.pid])
		"aboard":
			if _arrived and p.at.distance_to(PARK) < 6.0:
				Net.tell("aboard", [p.pid])


func _both() -> void:
	if s.file and s.power:
		Net.tell("stage", [3, 0])


func on_tell(what: String, a: Array) -> void:
	super(what, a)
	match what:
		"ring":
			Sound.at("bell", _bell.position + Vector3(0, 1, 0), -6.0, 9.0, 1.5)
			if not Net.guest and not _passed.has("ring"):
				_passed["ring"] = true
				_chat([["doc", "Front's chained. I chained it. Try the %s." % ("kennels, round the left" if kennel_open and not xray_open else "broken window, round the right" if not kennel_open else "kennels on the left, or the broken window on the right")]], 0.5)
		"file":
			s.file = 1
			_update()
			Sound.at("note", _file.position, -2.0, 6.0)
			world.hud.note("%s has his file" % world.name_of(a[0]))
			if not Net.guest and s.power == 0:
				world.banter("clinic_file", a[0])
		"power":
			s.power = 1
			_ring = 14.0
			_update()
			Sound.at("lamp_on", _power.position, 0.0, 14.0)
			Sound.at("generator", Vector3(18, 1, -138), -4.0, 14.0)
			world.hud.note("%s turned the power on" % world.name_of(a[0]))
			if not Net.guest and s.file == 0:
				world.banter("clinic_power", a[0])
		"open_up":
			s.met = 2
			_update()
			Sound.at("gate_open", Vector3(12.6, 1, -132.6), -2.0, 10.0)
			world.hud.banner("GET TO THE ROOF", "The stairs are open. Call Gob from the mast.")
			if not Net.guest:
				_say("clinic_doc", 6.0)
		"truck_in":
			s.left = a[0]
		"aboard":
			if world.mine.has(a[0]):
				var p: Player = world.mine[a[0]]
				p.position = PARK + Vector3(0, 3.05, randf_range(-1.8, 1.0))
				p.velocity = Vector3.ZERO
				p.reset_physics_interpolation()
			Sound.at("step_metal_2", PARK + Vector3(0, 3, 0), -6.0, 10.0)
		"stage":
			_stage(a[0], a[1])


func _stage(n: int, by: int) -> void:
	s.stage = n
	if n >= 3:
		s.file = 1
		s.power = 1
	if n >= 4:
		s.met = 2
	match n:
		1:
			world.hud.banner("FIND THE VET", "Doc Hollis is in the lab, off the back corridor.")
			if not Net.guest:
				_say("clinic_in", 2.0)
		2:
			s.met = 1
			world.hud.banner("HIS FILE, AND THE POWER", "The file's in the basement. The fuse box is behind a yellow light.")
			if not Net.guest:
				_chat([["doc", "You're the ones from the radio. You look worse than you sound."], ["doc", "His file's in the basement, under O, for Old. And I need the power on to look at his blood."], ["doc", "It'll light up the whole hill. Sorry about that."]], 0.3)
		3:
			world.hud.banner("BACK TO THE LAB", "Show Doc what you've got.")
			if not Net.guest:
				_say("clinic_both", 1.0)
		4:
			world.hud.banner("HOLD THE ROOF", "Gob's bringing the truck.")
			if not Net.guest:
				world.director.begin_event({"name": "roof", "waves": 0, "size": 15, "special": 0.7, "gap": 9.0})
				_chat([["gob", "Roof of the clinic? In this weather? Gimme three minutes. Don't die, I just waxed it."], ["tdog", "She waxed my truck? She waxed MY TRUCK?"], ["rick", "Three minutes, Gob. I'm countin' out loud."]], 0.3)
		5:
			world.hud.banner("THE TRUCK'S HERE", "East edge, by the yellow lights. Jump down on top of it.")
			Sound.at("horn", Vector3(PARK.x, 2, -180), 2.0, 30.0, 1.1, 0.0)
			if not Net.guest:
				_say_now("clinic_truck")
	_update()


## Doc has looked at it. This is the campaign's answer.
func _verdict() -> Array:
	return [["doc", "Well, hell. He's got the same thing they've all got."], ["doc", "In him it's just slow. Real slow. I don't know why. I'm a cow vet."], ["affy", "So he ain't dead! He's just LATE!"], ["doc", "He's on his way. But I'd like to meet him first. Roof's open. Get me out of here."]]


func _update(quick := false) -> void:
	_bell.enabled = s.stage == 0
	_glass.enabled = s.stage == 1 or s.stage == 3 and s.met == 1
	_glass.prompt = "Talk to Doc Hollis" if s.stage < 3 else "Show Doc the file"
	_file.enabled = s.stage == 2 and s.file == 0
	_file.visible = s.file == 0
	_power.enabled = s.stage == 2 and s.power == 0
	_radio.enabled = s.stage == 3 and s.met == 2
	for l: Array in _mains:
		(l[0] as OmniLight3D).light_energy = l[1] if s.power else 0.0
		(l[0] as OmniLight3D).visible = s.power == 1
	if s.met == 2 and _up:
		_up.queue_free()
		_up = null
		if quick:
			_up_look.position.y = 3.2
		else:
			create_tween().tween_property(_up_look, "position:y", 3.2, 1.0).set_trans(Tween.TRANS_CUBIC)
			if not Net.guest:
				_chat(_verdict(), 0.2)
	_doc.position = Vector3(1.0, 0, -132.4) if s.met < 2 else Vector3(5.6, ROOF, -138.4)
	_doc.visible = not _arrived


func catch_up() -> void:
	super()
	s = world.st.level
	_update(true)
	if s.stage >= 5 and s.get("p", 0.0) >= 1.0:
		_park()


func objective() -> Array:
	match int(s.stage):
		0:
			if world.director.lead < 9.0 and not world.director.on and not Net.guest:
				return ["Get ready", "Open the door when everybody is."]
			if world.director.lead < along(Vector3(0, 0, -96), -1.0):
				return ["Get up the hill to the clinic", ""]
			return ["Get into the clinic", "The front's chained. Look for a green light at the side."]
		1:
			return ["Find Doc Hollis", "The lab, off the corridor at the back."]
		2:
			return ["Get Doc what they need", ("" if s.file else "His file: in the basement") + ("  /  " if not s.file and not s.power else "") + ("" if s.power else "The power: look for a yellow light")]
		3:
			return ["Show Doc the file", "At the lab window."] if s.met == 1 else ["Call Gob", "From the mast on the roof."]
		4:
			return ["Hold the roof", "%s until the truck's here" % Ui.clock(maxf(s.left, 0.0))]
	var c := count_in(BED)
	return ["Jump on the truck", "East edge of the roof, or climb on from the ground. %d of %d on it" % c] if _arrived else ["Get to the east edge", "Yellow lights. Here she comes."]


func gather() -> Dictionary:
	return {"at": Vector3(23.9, 3.0, -128.0), "in": BED, "up": _aboard} if s.stage == 5 and _arrived else {}


func goal() -> Dictionary:
	match int(s.stage):
		0:
			return {"at": Vector3(-20.4, 0, -113.4) if kennel_open else Vector3(20.2, 0, -116.6), "near": 1.5}
		1:
			return {"thing": _glass, "at": Vector3(1.0, 0, -129.9)}
		2:
			return {"thing": _file, "at": _file.position} if s.file == 0 else {"thing": _power, "at": _power.position}
		3:
			return {"thing": _glass, "at": Vector3(1.0, 0, -129.9)} if s.met == 1 else {"thing": _radio, "at": Vector3(1.0, ROOF, -124.8)}
		4:
			return {"at": Vector3(-12.0, ROOF + 1.0, -139.0), "near": 3.0}
	return {"at": Vector3(23.9, 3.0, -128.0), "near": 1.2, "rush": true} if _arrived else {"at": Vector3(19.4, ROOF, -128.0), "near": 2.0}
