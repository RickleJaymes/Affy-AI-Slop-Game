## What stands in The Freight because somebody put it there: the switchyard and its crane, dispatch, the cold store, the tanks, the end
## of the line, an old camp, bay 9 behind its scale and the siding that is only there when the power's out. As places.gd does for
## The Rows. What happens there is in freight.gd.
class_name Depot
extends Site

const TOP := 26.0                       ## how high the crane's arm turns
const LAMPS := [Vector2(26, 4), Vector2(26, 15), Vector2(25.6, 25.6), Vector2(4.2, 26), Vector2(3.8, 14), Vector2(19.4, 27.2)]

var crane: Node3D                       ## its foot
var arm: Node3D
var hook: Node3D
var cable: MeshInstance3D
var load_: MeshInstance3D               ## the piece of wall, once it hangs there
var cab_light: SpotLight3D
var flood_at: Array[Vector3] = []       ## the lamps round the switchyard
var lamps: Array[Dictionary] = []       ## all there are: {at, light, model, lit: Mesh, dark: Mesh, on}
var board: Label3D
var cases: Array[MeshInstance3D] = []
var cup: MeshInstance3D
var office_chairs: Array[MeshInstance3D] = []
var office_light: OmniLight3D
var cold_lights: Array[OmniLight3D] = []
var bags: Array[Node3D] = []            ## hang on hooks and swing
var vents: Array[Dictionary] = []       ## {at, puff, squares}
var box_things: Array[Thing] = []
var box_doors: Array = []               ## [left, right] for each
var bay_door: Node3D
var scale_at: Vector3
var needle: Node3D
var weight: Label3D
var gear_thing: Thing
var way_out: Thing                      ## on to Main Street
var grate: MeshInstance3D
var siding_glow: OmniLight3D
var cage_at: Vector3
var _t := 0.0


func stand() -> void:
	_floor()
	_yard()
	_office()
	_cold()
	_tanks()
	_signal()
	_camp()
	_bay()
	_siding()
	_cage()
	for c in plan.tunnels:
		_tunnel(c)
	_sealed()
	_papers()


func _process(delta: float) -> void:
	_t += delta
	siding_glow.light_energy = 2.0 + sin(_t * 13.0) * sin(_t * 3.1) * 0.5


## Steel on the ground, all of it in one go.
func _floor() -> void:
	var at := []
	for p in plan.plates:
		var nx := maxi(roundi(p.size.x), 1)
		var nz := maxi(roundi(p.size.y), 1)
		for z in nz:
			for x in nx:
				at.append(Transform3D(Basis.IDENTITY.scaled(Vector3(p.size.x / nx * 0.985, 1, p.size.y / nz * 0.985)), Vector3(p.position.x + (x + 0.5) * p.size.x / nx, 0.03, p.position.y + (z + 0.5) * p.size.y / nz)))
	var lists := {}
	for xf: Transform3D in at:
		lists.get_or_add([int(xf.origin.x / 30), int(xf.origin.z / 30)], []).append(xf)
	for key: Array in lists:
		Build.many(self, Props.get_mesh("steel_plate"), lists[key], 70.0, false)


## A lamp that listens to the power. `lit`/`dark`: what it looks like.
func add_lamp(at: Vector3, light: Light3D, model: MeshInstance3D, lit: Mesh, dark: Mesh) -> void:
	lamps.append({"at": at, "light": light, "model": model, "lit": lit, "dark": dark, "on": true, "energy": light.light_energy})

# --- The switchyard ------------------------------------------------------------------------------------------------------------------------

func _yard() -> void:
	var o := plan.origin("yard")
	crane = Node3D.new()
	crane.position = o + Vector3(5.2, 0, 5.2)
	add_child(crane)
	Build.prop(crane, "crane_tower", 0, Vector3.ZERO, 0.0, 1.0, false)
	Build.solid(self, Vector3(2.6, 24, 2.6), Transform3D(Basis.IDENTITY, crane.position + Vector3(0, 12, 0)))
	plan.block(crane.position, 1.3)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		plan.block(crane.position + Vector3(q.x, 0, q.y), 0.4)
	arm = Node3D.new()
	arm.position = Vector3(0, TOP, 0)
	crane.add_child(arm)
	Build.prop(arm, "crane_arm", 0, Vector3.ZERO, 0.0, 1.0, false)
	hook = Node3D.new()
	arm.add_child(hook)
	Build.prop(hook, "crane_hook", 0, Vector3.ZERO, 0.0, 1.0, false)
	var s := Shape.new(3)
	s.rod(Vector3(0, 0, 0), Vector3(0, -1, 0), 0.05, Props.DARK, 5)
	cable = _mesh(s, arm)
	cab_light = SpotLight3D.new()
	cab_light.rotation.x = -PI / 2
	cab_light.spot_range = 32.0
	cab_light.spot_angle = 17.0
	cab_light.light_energy = 9.0
	cab_light.light_color = Color(1.0, 0.86, 0.6)
	arm.add_child(cab_light)
	put_crane(0.4, 12.0, 9.0)
	for i in LAMPS.size():
		var at := o + Vector3(LAMPS[i].x, 0, LAMPS[i].y)
		var to := o + Vector3(15, 0, 15) - at
		var yaw := atan2(-to.x, -to.z)
		var m := _put("flood", 0, at, yaw, 0.0, 1.0, false)
		m.visibility_range_end = 0.0
		plan.block(at, 0.3)
		Build.solid(self, Vector3(0.35, 6, 0.35), Transform3D(Basis.IDENTITY, at + Vector3(0, 3, 0)), Build.THINGS)
		var l := SpotLight3D.new()                       # a pool of light on the ground, and dark round it
		l.position = at + Vector3(0, 6.3, 0) + to.normalized() * 0.5
		l.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -1.25)
		l.light_color = Color(1.0, 0.82, 0.55)
		l.light_energy = 9.0
		l.spot_range = 13.0
		l.spot_angle = 50.0
		l.spot_angle_attenuation = 0.7
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 60.0
		add_child(l)
		flood_at.append(at + to.normalized() * 1.5)
		add_lamp(at, l, m, Props.get_mesh("flood", 0), Props.get_mesh("flood", 1))
	# Two tracks, and what was left standing on them.
	var ties := []
	for z: float in [9.6, 23.4]:
		for x in 5:
			if z > 20 or x > 1:
				ties.append(Transform3D(Basis.IDENTITY, o + Vector3(3 + x * 6.0, 0.02, z)))
	Build.many(self, Props.get_mesh("rails"), ties, 80.0, false)
	_boxcar(o + Vector3(21.6, 0, 9.6), 0.0, 0)
	_boxcar(o + Vector3(7.4, 0, 23.4), 0.0, 1)
	_put("generator", 0, o + Vector3(20.4, 0, 13.6), 0.4, 0.8)
	_put("reel", 0, o + Vector3(9.6, 0, 17.2), 0.9, 0.7)
	for p: Vector3 in [Vector3(26.4, 0, 21.8), Vector3(24.9, 0, 21.2)]:
		_put("crate", 1, o + p, p.x, 0.6)
	var n := Shape.new(31)
	for i in 5:                               # stencilled on the ground, under the arm
		n.box(o + Vector3(9.4 + i * 2.6, 0.05, 6.8), Vector3(1.6, 0.015, 0.22), Color(0.82, 0.66, 0.16), Vector2.ONE, Vector3(0, 0.6, 0))
	_mesh(n)
	_body(&"dummy", 5, o + Vector3(13.0, 0, 24.9), 0.5)


func _boxcar(at: Vector3, yaw: float, k: int) -> void:
	_put("boxcar", k, at, yaw, 0.0, 1.0, false).visibility_range_end = 0.0
	Build.solid(self, Vector3(9.3, 4, 2.9), Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 2, 0)))
	var along := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	for i in 10:
		plan.block(at + along * (i - 4.5), 1.4)


## Where the arm points, how far out the hook hangs and how high above the ground.
func put_crane(yaw: float, out: float, height: float) -> void:
	arm.rotation.y = yaw
	hook.position = Vector3(0, height - TOP, -out)
	cable.position = Vector3(0, 0.2, -out)
	cable.scale = Vector3(1, TOP - height, 1)
	cab_light.position = Vector3(0, minf(height - TOP - 2.0, -4.0), -out)


## The piece of wall hangs on it from now on.
func hang(e: int) -> void:
	if load_:
		return
	load_ = MeshInstance3D.new()
	load_.mesh = Looks.wall(1, maze.variant(e))
	load_.position = Vector3(0, -1.7 - maze.look.tall, 0)
	hook.add_child(load_)

# --- Dispatch: nobody follows you in there ------------------------------------------------------------------------------------------------------

func _office() -> void:
	var o := plan.origin("office")
	var green := Color(0.36, 0.45, 0.42)
	var cream := Color(0.66, 0.61, 0.48)
	_inside("office", o, Rect2i(7, 3, 11, 9), true)
	var s := Shape.new(401)
	s.shade = 0.04
	_planks(s, o, Rect2i(7, 3, 11, 9), Color(0.33, 0.27, 0.21))
	_wall(s, o, Vector2i(7, 11), Vector2i(17, 11), 3.3, [Vector2i(11, 11), Vector2i(12, 11)], green, cream, [Vector2i(9, 11), Vector2i(15, 11)])
	_wall(s, o, Vector2i(7, 3), Vector2i(17, 3), 3.3, [], green, cream)
	_wall(s, o, Vector2i(7, 4), Vector2i(7, 10), 3.3, [], green, cream, [Vector2i(7, 7)])
	_wall(s, o, Vector2i(17, 4), Vector2i(17, 10), 3.3, [], green, cream, [Vector2i(17, 9)])
	s.box(o + Vector3(12.5, 3.3, 7.5), Vector3(10.4, 0.08, 8.4), cream.darkened(0.3))
	# A flat roof with a lookout on it: one sees it over the stacks, and its light.
	s.box(o + Vector3(12.5, 3.85, 7.5), Vector3(12.2, 0.35, 10.2), Color(0.25, 0.26, 0.27))
	Build.solid(self, Vector3(11, 0.4, 9), Transform3D(Basis.IDENTITY, o + Vector3(12.5, 3.5, 7.5)))
	s.box(o + Vector3(12.5, 6.8, 7.5), Vector3(5.0, 5.6, 4.0), green.darkened(0.12))
	s.box(o + Vector3(12.5, 11.0, 7.5), Vector3(6.4, 3.0, 5.2), green)
	s.glow = 0.7
	s.box(o + Vector3(12.5, 11.3, 7.5), Vector3(6.5, 1.5, 5.3), Color(0.97, 0.74, 0.4))
	s.glow = 0.0
	for x: float in [-3.25, -1.1, 1.1, 3.25]:
		for z: float in [-2.65, 2.65]:
			s.box(o + Vector3(12.5 + x, 11.3, 7.5 + z), Vector3(0.18, 1.6, 0.18), green.darkened(0.3))
	s.box(o + Vector3(12.5, 12.9, 7.5), Vector3(7.4, 0.3, 6.2), Color(0.25, 0.26, 0.27))
	s.box(o + Vector3(12.0, 2.85, 12.7), Vector3(3.6, 0.1, 1.7), Color(0.25, 0.26, 0.27), Vector2.ONE, Vector3(0.12, 0, 0))
	s.box(o + Vector3(12.0, 0.09, 8.8), Vector3(2.0, 0.02, 1.3), Color(0.24, 0.3, 0.36))
	for i in 5:                                      # rings on the counter, one for every hour that was the same
		s.box(o + Vector3(8.1, 1.02, 9.3 + i * 0.05), Vector3(0.3, 0.01, 0.02), Color(0.3, 0.2, 0.12))
	_mesh(s)
	door = Node3D.new()
	door.position = o + Vector3(11.02, 0, 11.5)
	add_child(door)
	var d := Shape.new(6)
	d.box(Vector3(0.97, 1.16, 0), Vector3(1.9, 2.3, 0.08), Color(0.42, 0.44, 0.45))
	d.box(Vector3(0.97, 1.72, 0), Vector3(0.7, 0.5, 0.1), Color(0.8, 0.62, 0.3))
	for i in 3:
		d.box(Vector3(0.7 + i * 0.27, 1.72, 0), Vector3(0.03, 0.52, 0.12), Props.DARK)
	d.box(Vector3(1.7, 1.05, 0), Vector3(0.1, 0.34, 0.16), Props.STEEL)
	d.box(Vector3(0.97, 0.25, 0), Vector3(1.8, 0.3, 0.11), Color(0.8, 0.62, 0.2))
	_mesh(d, door)
	door_at = o + Vector3(12.0, 0, 14.4)
	Build.label(self, "DISPATCH", Transform3D(Basis.IDENTITY, o + Vector3(12.0, 2.62, 11.72)), 0.36, Color(0.95, 0.85, 0.55))
	_put("switchboard", 0, o + Vector3(14.4, 0.07, 6.9), PI, 0.0)
	Build.solid(self, Vector3(2.6, 1.2, 0.9), Transform3D(Basis.IDENTITY, o + Vector3(14.4, 0.6, 6.9)), Build.THINGS)
	for x in 3:
		plan.block(o + Vector3(13.6 + x * 0.8, 0, 6.9), 0.5)
	_put("shelf", 1, o + Vector3(8.35, 0.07, 9.0), PI / 2, 0.5)
	_put("bed", 0, o + Vector3(16.4, 0.07, 5.0), 0.0, 0.7)
	cup = _put("bottle", 0, o + Vector3(13.6, 1.03, 6.55), 0.0, 0.0, 0.7, false)
	for c: Array in [[10.0, 8.9, 0.9], [9.6, 6.6, 1.8], [12.6, 5.4, PI]]:
		office_chairs.append(_put("chair", 0, o + Vector3(c[0], 0.07, c[1]), c[2], 0.0, 1.0, false))
	# The board. It has the departures on it.
	var b := Shape.new(33)
	b.box(Vector3.ZERO, Vector3(3.9, 1.3, 0.1), Props.DARK)
	b.box(Vector3(0, 0, 0.03), Vector3(3.7, 1.12, 0.08), Color(0.045, 0.05, 0.05))
	b.box(Vector3(0, 0.75, 0.02), Vector3(3.9, 0.22, 0.12), Color(0.8, 0.62, 0.2))
	_mesh(b).position = o + Vector3(10.2, 2.05, 4.06)
	Build.label(self, "DEPARTURES", Transform3D(Basis.IDENTITY, o + Vector3(10.2, 2.8, 4.15)), 0.17, Color(0.1, 0.1, 0.1))
	board = Build.label(self, "", Transform3D(Basis.IDENTITY, o + Vector3(8.5, 2.05, 4.15)), 0.17, Color(1.0, 0.72, 0.28))
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i in 4:
		var c := _put("suitcase", i, o + Vector3(9.2 + i * 0.85 + (1.6 if i > 1 else 0.0), 0.07, 10.6), 0.2 - i * 0.12, 0.0, 1.0, false)
		c.visible = false
		cases.append(c)
	office_light = Build.lamp_light(self, o + Vector3(12.2, 2.6, 7.8), Color(1.0, 0.76, 0.46), 2.6, 8.5)
	Build.lamp_light(self, o + Vector3(12.0, 2.5, 13.2), Color(1.0, 0.76, 0.46), 1.8, 7.0)
	_put("bench_seat", 0, o + Vector3(16.4, 0, 13.0), PI, 0.7)
	_put("trash", 0, o + Vector3(8.4, 0, 12.9), 0.0, 0.5)
	for x: float in [3.4, 20.6]:
		_put("pallet", 3, o + Vector3(x, 0, 6.2), x, 0.7)

# --- The cold store ---------------------------------------------------------------------------------------------------------------------------------

func _cold() -> void:
	var o := plan.origin("cold")
	var white := Color(0.72, 0.76, 0.78)
	var inner := Color(0.56, 0.63, 0.68)
	_inside("cold", o, Rect2i(3, 4, 18, 15))
	var s := Shape.new(402)
	s.shade = 0.04
	_wall(s, o, Vector2i(3, 18), Vector2i(20, 18), 5.2, [Vector2i(10, 18), Vector2i(11, 18), Vector2i(12, 18), Vector2i(13, 18)], white, inner)
	_wall(s, o, Vector2i(3, 4), Vector2i(20, 4), 5.2, [Vector2i(11, 4), Vector2i(12, 4)], white, inner)
	_wall(s, o, Vector2i(3, 5), Vector2i(3, 17), 5.2, [Vector2i(3, 10), Vector2i(3, 11)], white, inner)
	_wall(s, o, Vector2i(20, 5), Vector2i(20, 17), 5.2, [Vector2i(20, 11), Vector2i(20, 12)], white, inner)
	s.box(o + Vector3(12, 5.55, 11.5), Vector3(19.4, 0.5, 16.4), white.darkened(0.4))
	Build.solid(self, Vector3(18, 0.4, 15), Transform3D(Basis.IDENTITY, o + Vector3(12, 5.5, 11.5)))
	for x: float in [6.5, 12.0, 17.5]:               # the machines on the roof
		s.box(o + Vector3(x, 6.7, 9.0), Vector3(3.2, 1.9, 2.6), white.darkened(0.25))
		s.box(o + Vector3(x, 6.7, 10.35), Vector3(2.6, 1.3, 0.1), Props.DARK)
	s.box(o + Vector3(12, 0.035, 11.5), Vector3(17.4, 0.03, 14.4), Color(0.6, 0.66, 0.7))
	for i in 26:                                      # frost, and what dripped into it
		s.box(o + Vector3(s.rand(4.2, 19.8), 0.055, s.rand(5.2, 17.8)), Vector3(s.rand(0.5, 1.7), 0.012, s.rand(0.4, 1.3)), Color(0.83, 0.9, 0.95), Vector2.ONE, Vector3(0, s.rand(0, 3), 0))
	for rail_z: float in [8.0, 15.4]:
		s.box(o + Vector3(12, 3.05, rail_z), Vector3(15.6, 0.14, 0.1), Props.STEEL.darkened(0.2))
		for x: float in [4.8, 9.4, 14.6, 19.2]:
			s.rod(o + Vector3(x, 3.05, rail_z), o + Vector3(x, 5.2, rail_z), 0.03, Props.STEEL, 4)
	for g: float in [10.35, 13.65]:                 # strips of plastic in the doorway, tied back
		for i in 3:
			s.box(o + Vector3(g + (i - 1) * 0.11, 1.5, 18.2), Vector3(0.09, 2.7, 0.03), Color(0.7, 0.82, 0.85), Vector2(0.5, 1), Vector3(0, 0, 0.05 * (i - 1)))
	_mesh(s)
	Build.label(self, "COLD STORAGE", Transform3D(Basis.IDENTITY, o + Vector3(12, 4.1, 18.75)), 0.62, Color(0.2, 0.3, 0.38))
	Build.label(self, "17", Transform3D(Basis.IDENTITY, o + Vector3(8.0, 1.9, 18.75)), 0.9, Color(0.55, 0.12, 0.1))
	for i in 17:
		var n := Node3D.new()
		var row := i / 9
		n.position = o + Vector3(4.9 + (i - row * 9) * (1.78 if row == 0 else 2.02), 3.0, 8.0 if row == 0 else 15.4)
		n.rotation.y = PI * row + sin(i * 2.3) * 0.5
		add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = Props.get_mesh("body_bag", i % 3)
		m.scale = Vector3.ONE * (0.95 + 0.1 * (i % 3))
		m.visibility_range_end = 40.0
		n.add_child(m)
		bags.append(n)
	for c: Array in [[18.8, 6.3, 0], [18.7, 13.0, 1], [5.0, 12.8, 2]]:
		_put("crate", c[2], o + Vector3(c[0], 0, c[1]), c[0], 0.6)
	for q: Vector3 in [Vector3(7.5, 4.6, 11.6), Vector3(16.5, 4.6, 11.6)]:
		cold_lights.append(Build.lamp_light(self, o + q, Color(0.66, 0.86, 1.0), 2.8, 11.0))
		var b := Shape.new(9)
		b.glow = 1.5
		b.box(Vector3.ZERO, Vector3(1.8, 0.08, 0.22), Color(0.8, 0.93, 1.0))
		_mesh(b).position = o + q + Vector3(0, 0.55, 0)
	_body(&"dont_know", 6, plan.meals[1] + Vector3(0.2, 0, -0.9), 1.4)

# --- The tanks ---------------------------------------------------------------------------------------------------------------------------------------------

func _tanks() -> void:
	var o := plan.origin("tanks")
	for t: Array in [[5.3, 5.3, 0], [18.7, 5.3, 1], [5.3, 15.2, 2]]:
		var at := o + Vector3(t[0], 0, t[1])
		_put("tank", t[2], at, PI if t[1] < 10 else -PI / 2, 0.0, 1.0, false).visibility_range_end = 0.0
		var round_ := CylinderShape3D.new()
		round_.radius = 2.5
		round_.height = 13.0
		var c := Build.solid(self, Vector3.ONE, Transform3D(Basis.IDENTITY, at + Vector3(0, 6.5, 0)))
		(c.get_child(0) as CollisionShape3D).shape = round_
		plan.block(at, 2.7)
	var s := Shape.new(41)                            # pipes overhead, from one to the other
	for q: Array in [[Vector3(5.3, 5.2, 5.3), Vector3(18.7, 5.2, 5.3), 0], [Vector3(5.3, 4.6, 5.3), Vector3(5.3, 4.6, 15.2), 2], [Vector3(12, 5.2, 5.3), Vector3(12, 5.2, 20.6), 1]]:
		s.rod(o + q[0], o + q[1], 0.17, Props.SIGN[q[2]].darkened(0.15), 7)
	for p: Vector2 in [Vector2(12, 20.6), Vector2(12, 5.3)]:
		s.rod(o + Vector3(p.x, 0, p.y), o + Vector3(p.x, 5.2, p.y), 0.14, Props.RUST, 7)
		plan.block(o + Vector3(p.x, 0, p.y), 0.3)
		Build.solid(self, Vector3(0.35, 5, 0.35), Transform3D(Basis.IDENTITY, o + Vector3(p.x, 2.5, p.y)), Build.THINGS)
	_mesh(s)
	Build.label(self, "DALE  1974 - TUESDAY", Transform3D(Basis.IDENTITY, o + Vector3(17.6, 1.2, 20.35)), 0.15, Color(0.95, 0.92, 0.82))
	_put("table", 0, o + Vector3(17.6, 0, 20.8), 0.0, 0.8)                     # the coffee can, and a candle in it
	var can := Shape.new(43)
	can.loft([[Vector3.ZERO, 0.11, 0.11, Color(0.6, 0.17, 0.12)], [Vector3(0, 0.26, 0), 0.11, 0.11, Color(0.6, 0.17, 0.12)]], 9)
	can.rod(Vector3(0, 0.26, 0), Vector3(0, 0.42, 0), 0.025, Color(0.92, 0.9, 0.82))
	can.glow = 2.2
	can.rock(Vector3(0, 0.47, 0), Vector3(0.05, 0.1, 0.05), Color(1.0, 0.7, 0.3))
	_mesh(can).position = o + Vector3(17.6, 0.95, 20.7)
	Build.lamp_light(self, o + Vector3(17.6, 1.9, 20.2), Color(1.0, 0.66, 0.34), 1.5, 5.0)
	for v: Vector2 in [Vector2(8.6, 9.2), Vector2(17.4, 12.0), Vector2(8.4, 18.4)]:
		_vent(o + Vector3(v.x, 0, v.y))


## A grate that blows. While it does, nobody sees into it or through it.
func _vent(at: Vector3) -> void:
	var s := Shape.new(44)
	s.box(at + Vector3(0, 0.03, 0), Vector3(1.3, 0.05, 1.3), Props.DARK)
	for i in 6:
		s.box(at + Vector3(-0.5 + i * 0.2, 0.07, 0), Vector3(0.05, 0.04, 1.2), Props.STEEL)
	_mesh(s)
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 3.4)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = g
	mat.albedo_color = Color(0.72, 0.7, 0.72)
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 0.4
	mat.distance_fade_max_distance = 2.6
	q.material = mat
	p.mesh = q
	p.amount = 26
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	p.direction = Vector3.UP
	p.spread = 38.0
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.9
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.position = at + Vector3(0, 0.4, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	var squares: Array[Vector2i] = []
	for z in range(-3, 4):
		for x in range(-3, 4):
			var t := plan.tile(at) + Vector2i(x, z)
			if Vector2(t.x + 0.5 - at.x, t.y + 0.5 - at.z).length() < 2.5:
				squares.append(t)
	vents.append({"at": at, "puff": p, "squares": squares})

# --- The end of the line ------------------------------------------------------------------------------------------------------------------------------------------

func _signal() -> void:
	var o := plan.origin("signal")
	var at := o + Vector3(3.4, 0, 3.4)
	_put("mast", 0, at, 0.0, 0.0, 1.0, false).visibility_range_end = 0.0
	Build.solid(self, Vector3(1.8, 20, 1.8), Transform3D(Basis.IDENTITY, at + Vector3(0, 10, 0)), Build.THINGS)
	plan.block(at, 1.3)
	for x in 3:
		Build.prop(self, "rails", 0, o + Vector3(3 + x * 6.0, 0.02, 12.4), 0.0, 1.0, false)
	var s := Shape.new(51)                            # the end of it: two posts and a beam
	for z: float in [11.6, 13.2]:
		s.box(o + Vector3(16.4, 0.7, z), Vector3(0.35, 1.4, 0.35), Props.WOOD.darkened(0.2))
	s.box(o + Vector3(16.4, 1.15, 12.4), Vector3(0.4, 0.45, 2.8), Color(0.62, 0.17, 0.12))
	_mesh(s)
	for z: float in [11.6, 12.4, 13.2]:
		plan.block(o + Vector3(16.4, 0, z), 0.4)
	Build.solid(self, Vector3(0.5, 1.5, 2.8), Transform3D(Basis.IDENTITY, o + Vector3(16.4, 0.75, 12.4)), Build.THINGS)
	var c := o + Vector3(5.2, 0, 16.2)
	grate = _put("culvert", 0, c, 0.0, 0.8)
	for x: float in [-1.0, 0.0, 1.0]:
		plan.block(c + Vector3(x, 0, 0.5), 0.6)
	Build.label(self, "MAIN ST.  >", Transform3D(Basis(Vector3.UP, PI), c + Vector3(0, 1.62, -0.22)), 0.24, Color(0.95, 0.85, 0.55))
	way_out = Thing.make(self, c + Vector3(0, 0, -0.9), "Through the culvert", "culvert", [], 0.8, 2.4)
	way_out.mark = 0.9
	_body(&"dummy", 8, plan.meals[0] + Vector3(0.2, 0, -0.9), 1.4)

# --- Where they slept, the other times --------------------------------------------------------------------------------------------------------------------------------

func _camp() -> void:
	var o := plan.origin("camp")
	_put("tarp", 0, o + Vector3(2.9, 0, 3.2), PI * 0.75, 0.0, 0.85, false)
	for i in 3:
		_put("bedroll", (i + 1) % 3, o + Vector3(3.0 + i * 1.15, 0.02, 2.6 - (i % 2) * 0.3 + i * 0.2), 0.2 * i, 0.0, 1.0, false)
	_put("barrel", 3, o + Vector3(8.4, 0, 8.6), 0.0, 0.5)
	var f := _put("flame", 0, o + Vector3(8.4, 0.75, 8.6), 0.0, 0.0, 0.8, false)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.lamp_light(self, o + Vector3(8.4, 1.9, 8.6), Color(1.0, 0.55, 0.22), 2.0, 7.0)


## A door that wants two men on the scale. It says nothing about their condition.
func _bay() -> void:
	var e: int = plan.extra.bay
	var xf := maze._edge_xf(e)
	var a := plan.ends(e)
	var out_cell := a.x if plan.room_of(a.x) < 0 else a.y
	var out_way := (plan.middle(out_cell) - plan.edge_at(e)).normalized()
	var turn := Basis(Vector3.UP, 0.0 if (xf.basis.inverse() * out_way).z > 0 else PI)
	bay_door = Node3D.new()
	bay_door.transform = xf
	add_child(bay_door)
	var s := Shape.new(61)
	for i in 8:
		s.box(Vector3(0, 0.75 + i * 1.5, 0), Vector3(6, 1.46, 0.9), Color(0.36, 0.38, 0.4).darkened(s.rand(0, 0.12)))
		for z: float in [-1.0, 1.0]:
			s.box(Vector3(0, 0.75 + i * 1.5, 0.48 * z), Vector3(5.6, 0.16, 0.08), Props.DARK.lightened(0.1))
	for z: float in [-1.0, 1.0]:
		for i in 9:
			s.box(Vector3(-2.6 + i * 0.65, 0.3, 0.5 * z), Vector3(0.3, 0.55, 0.05), Color(0.85, 0.65, 0.12), Vector2.ONE, Vector3(0, 0, 0.6))
	_mesh(s, bay_door)
	Build.label(bay_door, "BAY 9", Transform3D(turn, turn * Vector3(0, 5.2, 0.6)), 1.0)
	Build.label(bay_door, "TWO MEN ON THE SCALE.  NO EXCEPTIONS.", Transform3D(turn, turn * Vector3(0, 3.6, 0.6)), 0.19, Color(0.95, 0.8, 0.4))
	maze._bodies[e] = Build.solid(self, Vector3(6, 12, 1.2), xf.translated_local(Vector3(0, 6, 0)))
	scale_at = plan.middle(out_cell)
	var side := xf.basis.x * 1.95
	var head := plan.edge_at(e) + out_way * 1.1 + side
	var face := Basis(Vector3.UP, atan2(-out_way.x, -out_way.z))
	var m := _put("scale_head", 0, head, face.get_euler().y, 0.35)
	needle = Node3D.new()
	needle.position = Vector3(0, 1.85, -0.15)
	m.add_child(needle)
	var n := Shape.new(62)
	n.box(Vector3(0, 0.17, 0), Vector3(0.04, 0.36, 0.02), Color(0.7, 0.12, 0.1), Vector2(0.4, 1))
	_mesh(n, needle)
	weight = Build.label(m, "0", Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.62, -0.14)), 0.17, Color(0.15, 0.12, 0.1))
	Build.lamp_light(self, scale_at + Vector3(0, 4.4, 0), Color(1.0, 0.75, 0.35), 2.0, 8.0)
	var o := plan.origin("bay")
	for c: Array in [[2.6, 2.8, 0], [4.0, 2.4, 1], [5.6, 2.2, 2]]:
		_put("crate", c[2], o + Vector3(c[0], 0, c[1] - 0.2), c[0], 0.6)
	Build.lamp_light(self, o + Vector3(6, 3.6, 6), Color(1.0, 0.75, 0.4), 2.4, 10.0)
	var at := o + Vector3(6.0, 0, 6.0)
	gear_thing = Thing.make(self, at, "Take the galoshes", "galoshes", [], 0.5, 2.0)
	gear_thing.mark = 1.1
	Build.prop(gear_thing, "crate", 1, Vector3.ZERO, 0.3, 0.8, false)
	gear_thing.model(Props.get_mesh("galoshes"), Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 1.2), Vector3(0, 0.82, 0)))
	plan.block(at, 0.45)


## Eight chairs, all of them facing the wall.
func _siding() -> void:
	var o := plan.origin("siding")
	for i in 8:
		_put("chair", 0, o + Vector3(2.4 + (i % 4) * 1.15, 0, 4.6 + i / 4 * 1.5), 0.0, 0.0, 1.0, false)
	Build.label(self, "NOW BOARDING", Transform3D(Basis.IDENTITY, o + Vector3(4.1, 2.6, 0.72)), 0.55, Color(1.0, 0.72, 0.28))
	Build.label(self, "TRY 44", Transform3D(Basis.IDENTITY, o + Vector3(6.6, 1.9, 0.72)), 0.2)
	for i in 4:
		_put("suitcase", i, o + Vector3(8.4 + (i % 2) * 0.9, 0, 3.4 + i / 2 * 0.9), i * 0.7, 0.0, 1.0, false)
	siding_glow = Build.lamp_light(self, o + Vector3(6, 2.8, 3.0), Color(1.0, 0.7, 0.35), 2.2, 9.0)
	var e: int = plan.extra.siding
	var a := plan.ends(e)
	var out := plan.middle(a.x if plan.room_of(a.x) < 0 else a.y) - plan.edge_at(e)
	Build.label(self, "WAIT TILL THE POWER GOES.  A.", Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, -PI / 2), plan.edge_at(e) + out.normalized() * 1.15 + Vector3(0, 0.07, 0)), 0.26, Color(0.95, 0.92, 0.82))


## The first one anybody meets: wide awake, behind wire, and with good ears.
func _cage() -> void:
	cage_at = plan.beds[0]
	var s := Shape.new(71)
	for side: Array in [[-1.6, -1.6, 1.6, -1.6], [-1.6, 1.6, 1.6, 1.6], [-1.6, -1.6, -1.6, 1.6], [1.6, -1.6, 1.6, 1.6]]:
		var a := cage_at + Vector3(side[0], 0, side[1])
		var b := cage_at + Vector3(side[2], 0, side[3])
		s.rod(a, a + Vector3(0, 2.6, 0), 0.05, Props.STEEL, 5)
		s.rod(b, b + Vector3(0, 2.6, 0), 0.05, Props.STEEL, 5)
		for y: float in [0.1, 1.3, 2.55]:
			s.rod(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.025, Props.STEEL, 4)
		for i in 9:                                        # the wire, both ways
			var f := (i + 0.5) / 9.0
			s.rod(a.lerp(b, f), a.lerp(b, minf(f + 0.35, 1.0)) + Vector3(0, minf(2.55, (minf(f + 0.35, 1.0) - f) * 7.3), 0), 0.008, Props.STEEL.lightened(0.1), 3)
			s.rod(a.lerp(b, f), a.lerp(b, maxf(f - 0.35, 0.0)) + Vector3(0, minf(2.55, (f - maxf(f - 0.35, 0.0)) * 7.3), 0), 0.008, Props.STEEL.lightened(0.1), 3)
		var size := (b - a).abs()
		Build.solid(self, Vector3(maxf(size.x, 0.12), 2.6, maxf(size.z, 0.12)), Transform3D(Basis.IDENTITY, (a + b) * 0.5 + Vector3(0, 1.3, 0)), Build.THINGS)
		for i in 5:
			plan.block(a.lerp(b, i / 4.0), 0.4)
	_mesh(s)
	Build.label(self, "HE HEARS THE STEEL.", Transform3D(Basis.IDENTITY, cage_at + Vector3(0, 2.85, 1.68)), 0.24)

# --- In the corridors --------------------------------------------------------------------------------------------------------------------------------------------------------

## A stack of containers fills the whole corridor, and the lowest one is open at both ends.
func _tunnel(c: int) -> void:
	var along_x := plan.open[plan.edge(c, c + 1)] == 1
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, PI / 2 if along_x else 0.0), plan.middle(c))
	add_child(n)
	var s := Shape.new(c)
	s.shade = 0.04
	var paint := [Color(0.5, 0.19, 0.13), Color(0.17, 0.31, 0.42), Color(0.27, 0.38, 0.29), Color(0.55, 0.36, 0.13)]
	var tone: Color = paint[c % 4]
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(1.6 * x, 1.5, 0), Vector3(0.12, 3.0, 5.7), tone)
		for i in 9:
			s.box(Vector3(1.52 * x, 1.5, -2.6 + i * 0.65), Vector3(0.07, 2.8, 0.3), tone.darkened(0.18))
		s.box(Vector3(2.05 * x, 1.5, 0), Vector3(0.8, 3.0, 5.5), tone.darkened(0.45))
		Build.solid(n, Vector3(0.95, 3.0, 5.8), Transform3D(Basis.IDENTITY, Vector3(2.0 * x, 1.5, 0)))
		for z: float in [-1.0, 1.0]:                       # the doors, folded back
			s.box(Vector3(2.1 * x, 1.5, 2.92 * z), Vector3(1.0, 2.8, 0.08), tone.lightened(0.05), Vector2.ONE, Vector3(0, 0.12 * x * z, 0))
	s.box(Vector3(0, 3.06, 0), Vector3(3.3, 0.14, 5.7), tone.darkened(0.3))
	Build.solid(n, Vector3(4.9, 0.6, 5.8), Transform3D(Basis.IDENTITY, Vector3(0, 3.3, 0)))
	var h: float = (maze.look.tall - 3.1) / 3.0
	for y in 3:
		var t: Color = paint[(c + y + 1) % 4]
		s.box(Vector3(s.rand(-0.1, 0.1), 3.15 + h * (y + 0.5), 0), Vector3(4.7, h - 0.06, 5.6), t)
		for z: float in [-1.0, 1.0]:
			for i in 7:
				s.box(Vector3(-2.0 + i * 0.66, 3.15 + h * (y + 0.5), 2.83 * z), Vector3(0.3, h - 0.4, 0.07), t.darkened(0.18))
	_mesh(s, n)
	for x: float in [-1.0, 1.0]:
		for z in 6:
			plan.block(n.transform * Vector3(2.0 * x, 0, -2.5 + z), 0.26)


## Sealed boxes. What is in them depends; one can listen first.
func _sealed() -> void:
	for i in plan.boxes.size():
		var b := plan.boxes[i]
		var at: Vector3 = b.at
		var turn := Basis(Vector3.UP, b.yaw)
		var m := _put("sealed", i % 3, at, b.yaw, 0.0, 1.0, false)
		m.visibility_range_end = 60.0
		for w: Array in [[Vector3(0, 1.25, 0.8), Vector3(2.4, 2.5, 0.15)], [Vector3(-1.15, 1.25, 0), Vector3(0.15, 2.5, 1.7)], [Vector3(1.15, 1.25, 0), Vector3(0.15, 2.5, 1.7)], [Vector3(0, 1.25, 0), Vector3(2.2, 2.4, 1.5)]]:
			Build.solid(m, w[1], Transform3D(Basis.IDENTITY, w[0]))
		for x: float in [-0.8, 0.0, 0.8]:
			for z: float in [-0.45, 0.45]:
				plan.block(at + turn * Vector3(x, 0, z), 0.4)
		var leaves := []
		for side in 2:
			var hinge := Node3D.new()
			hinge.position = Vector3(-1.13 if side == 0 else 1.13, 0, -0.88)
			hinge.scale.x = 1.0 if side == 0 else -1.0
			m.add_child(hinge)
			var leaf := MeshInstance3D.new()
			leaf.mesh = Props.get_mesh("sealed_door", i % 3)
			hinge.add_child(leaf)
			leaves.append(hinge)
		box_doors.append(leaves)
		if b.kind == "quiet":                               # the one that keeps still leaks
			var s := Shape.new(i)
			for k in 5:
				s.box(Vector3(s.rand(-0.35, 0.35), 0.05, -1.05 - k * 0.13), Vector3(s.rand(0.3, 0.8), 0.012, s.rand(0.2, 0.4)), Color(0.24, 0.05, 0.035), Vector2.ONE, Vector3(0, s.rand(-0.6, 0.6), 0))
			_mesh(s, m)
		var t := Thing.make(self, at + turn * Vector3(0, 0, -1.05), "Break the seal", "box", [i, false], 1.1, 2.1)
		t.mark = 1.2
		box_things.append(t)


func open_box(i: int, at_once: bool) -> void:
	box_things[i].enabled = false
	for side in 2:
		var h: Node3D = box_doors[i][side]
		var to := 1.95 if side == 0 else -1.95
		if at_once:
			h.rotation.y = to
		else:
			create_tween().tween_property(h, "rotation:y", to, 0.7).set_trans(Tween.TRANS_BACK)
