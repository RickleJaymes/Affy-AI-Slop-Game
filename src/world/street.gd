## What stands on Main Street because somebody put it there: the clock tower and the shops round it, Bunny's bar, the town hall, the
## truck lot, the church, an old camp, the members' store behind its camera and the shop that is only there before six. As depot.gd
## does for The Freight. What happens there is in mainstreet.gd.
class_name Street
extends Site

const SHOPS := ["SHOES", "HARDWARE", "BAKERY", "INSURANCE", "WIGS", "MATTRESSES", "TV REPAIR", "BAIT & CAKE", "LAUNDRY", "LAWYER", "HATS", "USED SPOONS", "TAN & TAX", "RECORDS", "CARPET", "PAWN"]
const STANDS := ["GUM & BOTTLES", "DRUG STORE", "TACOS"]
const UP := 2.62

var tower_at: Vector3
var hands: Array = []                   ## [hour hand, minute hand] on each of the four sides
var tower_light: OmniLight3D
var shutters: Array[MeshInstance3D] = []      ## as plan.shops
var fronts: Array[Node3D] = []
var arcade: Array[MeshInstance3D] = []        ## the shutters of the one that goes through
var arcade_body: StaticBody3D
var dolls: Array[Node3D] = []           ## every real one that may turn its head
var glass_at: Vector3                   ## the window by the gate
var clerk_things: Array[Thing] = []
var clerk_signs: Array[Label3D] = []
var store_door: Node3D
var photo_at: Vector3                   ## the marks on the ground to stand on
var photo_turn := Basis.IDENTITY        ## +Z is out of the wall
var camera_thing: Thing
var bulb: OmniLight3D
var dummy: Node3D                       ## the one that can be dragged into the picture
var dummy_thing: Thing
var dummy_way: Array[Vector3] = []
var photo: Label3D
var gear_thing: Thing
var way_out: Thing                      ## on to The Drains
var cover: MeshInstance3D
var bar_light: OmniLight3D
var neon: OmniLight3D
var tab: Label3D
var stools: Array[MeshInstance3D] = []
var glasses: Array[MeshInstance3D] = []
var regulars: Array[Node3D] = []        ## who sits there later on
var juke: Thing
var _t := 0.0


func stand() -> void:
	_square()
	_gate_window()
	_bar()
	_hall()
	_truck_lot()
	_church()
	_camp()
	_store()
	_lost()
	for i in plan.shops.size():
		_shop(i)
	_arcade()
	for d in plan.dolls:
		_doll(d.at, d.yaw, hash(d.at) % 10, true)
	_clerks()
	_papers()


func _process(delta: float) -> void:
	_t += delta
	neon.light_energy = 2.4 if sin(_t * 17.0) * sin(_t * 2.3) < 0.82 else 0.5


## A real one: it has a plate under it. `into` the corridor: then it's in the way.
func _doll(at: Vector3, yaw: float, k: int, in_the_way := false, base := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at + Vector3(0, base, 0)
	n.rotation.y = yaw
	add_child(n)
	for p: Array in [[People.doll(k), 0.045], [Props.get_mesh("doll_stand"), 0.0]]:
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.position.y = p[1]
		m.visibility_range_end = 50.0
		n.add_child(m)
	if in_the_way:
		Build.solid(n, Vector3(0.5, 1.8, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0)), Build.THINGS)
		plan.block(at, 0.3)
	dolls.append(n)
	return n


func _car(at: Vector3, yaw: float, k: int) -> void:
	_put("car", k, at, yaw, 0.01, 1.0, true)
	var along := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	for i in 5:
		plan.block(at + along * (i - 2.0), 1.0)

# --- The square -------------------------------------------------------------------------------------------------------------------------

func _square() -> void:
	var o := plan.origin("square")
	tower_at = o + Vector3(5.2, 0, 5.2)
	var m := _put("clock_tower", 1, tower_at, 0.0, 0.0, 1.0, false)
	m.visibility_range_end = 0.0
	Build.solid(self, Vector3(4.4, 24, 4.4), Transform3D(Basis.IDENTITY, tower_at + Vector3(0, 12, 0)))
	plan.block(tower_at, 2.5)
	var s := Shape.new(21)                           # a door that hasn't got a handle, and steps
	s.box(tower_at + Vector3(0, 1.3, 2.25), Vector3(1.5, 2.6, 0.12), Color(0.24, 0.17, 0.13))
	s.box(tower_at + Vector3(0, 2.8, 2.25), Vector3(1.9, 0.3, 0.2), Color(0.8, 0.77, 0.7))
	for i in 3:                                      # a crossing on the road, and lines nobody parks between
		for k in 5:
			s.box(o + Vector3([12.6, 24.5, 4.5][i] + k * 0.8, 0.03, [27.0, 4.0, 25.5][i]), Vector3(0.4, 0.012, 2.2), Color(0.8, 0.79, 0.74))
	_mesh(s)
	for i in 4:
		var side := Node3D.new()
		side.transform = Transform3D(Basis(Vector3.UP, i * PI / 2), tower_at) * Transform3D(Basis.IDENTITY, Vector3(0, 18.9, 2.42))
		add_child(side)
		var pair := []
		for k in 2:
			var h := Node3D.new()
			side.add_child(h)
			var g := Shape.new(22 + k)
			g.box(Vector3(0, [0.34, 0.5][k], 0.03 * k), Vector3([0.2, 0.13][k], [0.85, 1.25][k], 0.04), Props.DARK, Vector2(0.5, 1))
			_mesh(g, h)
			pair.append(h)
		hands.append(pair)
	set_clock(6.0)
	tower_light = Build.lamp_light(self, tower_at + Vector3(0, 9, 4.0), Color(1.0, 0.86, 0.6), 0.0, 20.0)
	tower_light.distance_fade_enabled = false
	_car(o + Vector3(23.6, 0, 8.2), 0.25, 0)
	_car(o + Vector3(8.4, 0, 21.6), 1.9, 1)
	_put("bench_seat", 0, o + Vector3(9.4, 0, 9.6), -0.8, 0.7)
	_put("bench_seat", 0, o + Vector3(21.2, 0, 22.6), 2.4, 0.7)
	_put("hydrant", 0, o + Vector3(26.4, 0, 13.6), 0.0, 0.3)
	_put("trash", 0, o + Vector3(7.0, 0, 16.4), 0.0, 0.4)
	_body(&"dummy", 8, o + Vector3(22.4, 0, 12.4), 2.1)
	for p: Array in [[11.0, 5.6, 0.5, 2], [12.1, 6.3, 0.1, 5], [25.4, 22.8, 1.9, 1]]:
		_doll(o + Vector3(p[0], 0, p[1]), p[2] + PI, p[3], true)


## What the tower says, in hours.
func set_clock(hour: float) -> void:
	for pair: Array in hands:
		(pair[0] as Node3D).rotation.z = -hour * TAU / 12.0
		(pair[1] as Node3D).rotation.z = -hour * TAU


## Every shop has a shutter, and something behind it.
func _shop(i: int) -> void:
	var p := plan.shops[i]
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, atan2(p.out.x, p.out.z)), p.at)
	add_child(n)
	fronts.append(n)
	var k := hash([plan.rng.seed, i]) % 12
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("storefront", k)
	n.add_child(m)
	Build.label(n, SHOPS[(i * 5 + plan.rng.seed) % SHOPS.size()], Transform3D(Basis.IDENTITY, Vector3(0, 3.35, 1.77)), 0.42, Color(0.16, 0.13, 0.12))
	for x: float in [-1.95, 1.95]:
		Build.solid(n, Vector3(0.5, 4, 1.15), Transform3D(Basis.IDENTITY, Vector3(x, 2, 1.15)))
	Build.solid(n, Vector3(3.4, 1.0, 1.15), Transform3D(Basis.IDENTITY, Vector3(0, 3.4, 1.15)))
	Build.solid(n, Vector3(3.4, 2.8, 1.15), Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 1.1)), Build.THINGS)          # nobody steps in there, open or not
	var sh := MeshInstance3D.new()
	sh.mesh = Props.get_mesh("shutter", k % 3)
	sh.position = Vector3(0, 0, 1.56)
	n.add_child(sh)
	shutters.append(sh)
	if p.what == "dolls":
		for x: float in [-0.8, 0.75] if k % 3 else [0.0]:
			_doll(n.transform * Vector3(x, 0, 1.12), atan2(-p.out.x, -p.out.z) + x * 0.4, k + int(x > 0), false, 0.04)


func lift(i: int, up: float) -> void:
	_raise(shutters[i], up)


## A shutter rolls up into its box: it is squeezed rather than pushed through the sign.
func _raise(sh: MeshInstance3D, up: float) -> void:
	sh.position.y = up * UP
	sh.scale.y = maxf(1.0 - up * 0.97, 0.03)


## One of them has a back door. The wall over it stays; a shutter on either side goes up.
func _arcade() -> void:
	var e: int = plan.extra.arcade
	var xf := maze._edge_xf(e)
	var n := Node3D.new()
	n.transform = xf
	add_child(n)
	var tall: float = maze.look.tall
	var s := Shape.new(81)
	s.shade = 0.035
	var brick := Color(0.6, 0.33, 0.26)
	var trim := Color(0.88, 0.84, 0.74)
	s.box(Vector3(0, (tall + 3.0) * 0.5, 0), Vector3(6, tall - 3.0, 1.1), brick)
	s.box(Vector3(0, tall - 0.15, 0), Vector3(6.02, 0.5, 1.55), trim)
	for z: float in [-1.0, 1.0]:
		for i in 30:
			s.box(Vector3(s.rand(-2.8, 2.8), s.rand(4.6, tall - 0.6), 0.555 * z), Vector3(0.42, 0.16, 0.03), brick.darkened(s.rand(0.03, 0.22)))
		s.box(Vector3(0, 3.4, 0.62 * z), Vector3(4.6, 0.8, 0.2), trim)
		for i in 3:
			s.box(Vector3(-1.95 + i * 1.95, 7.0, 0.57 * z), Vector3(1.1, 1.8, 0.09), trim)
			s.box(Vector3(-1.95 + i * 1.95, 7.0, 0.61 * z), Vector3(0.88, 1.55, 0.08), Props.GLASS)
	for x: float in [-2.35, 2.35]:
		s.box(Vector3(x, 1.5, 0), Vector3(1.3, 3.0, 1.2), Props.PAINT[1])
	s.glow = 1.4
	s.box(Vector3(0, 2.95, 0), Vector3(2.4, 0.05, 0.14), Color(1.0, 0.9, 0.68))
	s.glow = 0.0
	s.box(Vector3(0, 0.02, 0), Vector3(3.4, 0.03, 1.3), Color(0.5, 0.32, 0.24))
	_mesh(s, n)
	for z: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, 0.0 if z > 0 else PI)
		Build.label(n, "WE NEVER CLOSE", Transform3D(turn, Vector3(0, 3.4, 0.74 * z)), 0.42, Color(0.16, 0.13, 0.12))
		var sh := MeshInstance3D.new()
		sh.mesh = Props.get_mesh("shutter", 1)
		sh.transform = Transform3D(turn, Vector3(0, 0, 0.5 * z))
		n.add_child(sh)
		arcade.append(sh)
	for x: float in [-2.35, 2.35]:
		Build.solid(n, Vector3(1.3, 3.2, 1.2), Transform3D(Basis.IDENTITY, Vector3(x, 1.6, 0)))
	Build.solid(n, Vector3(6, tall - 3.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(0, (tall + 3.0) * 0.5, 0)))
	arcade_body = Build.solid(self, Vector3(6, 3.2, 1.2), xf.translated_local(Vector3(0, 1.6, 0)))
	maze._bodies[e] = arcade_body


func lift_arcade(up: float) -> void:
	for sh in arcade:
		_raise(sh, up)

# --- By the gate: a shop window, and the lesson in it ---------------------------------------------------------------------------------------

func _gate_window() -> void:
	glass_at = plan.beds[0]
	var s := Shape.new(71)
	for x: float in [-1.6, 1.6]:
		for z: float in [-1.6, 1.6]:
			s.box(glass_at + Vector3(x, 1.4, z), Vector3(0.14, 2.8, 0.14), Props.PAINT[0])
	s.box(glass_at + Vector3(0, 2.95, 0), Vector3(3.7, 0.5, 3.7), Props.PAINT[0])
	s.box(glass_at + Vector3(0, 0.06, 0), Vector3(3.3, 0.12, 3.3), Props.WOOD)
	s.glow = 1.2
	s.box(glass_at + Vector3(0, 2.68, 0), Vector3(1.6, 0.05, 0.2), Color(1.0, 0.9, 0.7))
	s.glow = 0.0
	for side: Array in [[0, -1.6, 3.2, 0.06], [0, 1.6, 3.2, 0.06], [-1.6, 0, 0.06, 3.2], [1.6, 0, 0.06, 3.2]]:
		s.box(glass_at + Vector3(side[0], 0.3, side[1]), Vector3(side[2], 0.4, side[3]), Props.PAINT[0].darkened(0.2))
		Build.solid(self, Vector3(maxf(side[2], 0.12), 2.8, maxf(side[3], 0.12)), Transform3D(Basis.IDENTITY, glass_at + Vector3(side[0], 1.4, side[1])), Build.THINGS)
		for i in 5:
			var along := Vector3(1, 0, 0) if side[2] > 1 else Vector3(0, 0, 1)
			plan.block(glass_at + Vector3(side[0], 0, side[1]) + along * (i * 0.8 - 1.6), 0.4)
	_mesh(s)
	var g := Shape.new(72)                            # the glass: a few lines of light on it, nothing that hides what's inside
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2)
		for k in 3:
			g.box(glass_at + turn * Vector3(-0.9 + k * 0.28, 1.6, 1.6), Vector3(0.03, 1.5, 0.03) if side % 2 == 0 else Vector3(0.03, 1.5, 0.03), Color(0.9, 0.95, 1.0), Vector2.ONE, turn.get_euler() + Vector3(0, 0, 0.0))
	_mesh(g)
	_doll(glass_at + Vector3(-1.0, 0, -0.9), PI * 0.8, 1, false, 0.12)
	_doll(glass_at + Vector3(1.0, 0, -0.95), PI * 1.1, 3, false, 0.12)
	Build.label(self, "MANNEQUINS STAND ON A PLATE", Transform3D(Basis.IDENTITY, glass_at + Vector3(0, 3.04, 1.87)), 0.21)
	Build.label(self, "NO PLATE? DON'T LOOK AWAY", Transform3D(Basis.IDENTITY, glass_at + Vector3(0, 2.84, 1.87)), 0.21, Color(1.0, 0.82, 0.4))
	Build.label(self, "MANNEQUINS STAND ON A PLATE", Transform3D(Basis(Vector3.UP, PI / 2), glass_at + Vector3(1.87, 3.04, 0)), 0.2)
	Build.label(self, "NO PLATE? DON'T LOOK AWAY", Transform3D(Basis(Vector3.UP, PI / 2), glass_at + Vector3(1.87, 2.84, 0)), 0.2, Color(1.0, 0.82, 0.4))
	Build.lamp_light(self, glass_at + Vector3(0, 2.3, 0.3), Color(1.0, 0.88, 0.66), 1.6, 5.0)
	_car(plan.origin("front") + Vector3(14.6, 0, 10.5), PI / 2 + 0.03, 2)

# --- Bunny's bar: nobody follows you in there ----------------------------------------------------------------------------------------------------

func _bar() -> void:
	var o := plan.origin("bar")
	var wine := Color(0.4, 0.14, 0.24)
	var warm := Color(0.5, 0.3, 0.26)
	_inside("bar", o, Rect2i(7, 3, 11, 9), true)
	var s := Shape.new(501)
	s.shade = 0.04
	_planks(s, o, Rect2i(7, 3, 11, 9), Color(0.31, 0.2, 0.15))
	_wall(s, o, Vector2i(7, 11), Vector2i(17, 11), 3.3, [Vector2i(11, 11), Vector2i(12, 11)], wine, warm, [Vector2i(9, 11), Vector2i(15, 11)])
	_wall(s, o, Vector2i(7, 3), Vector2i(17, 3), 3.3, [], wine, warm)
	_wall(s, o, Vector2i(7, 4), Vector2i(7, 10), 3.3, [], wine, warm, [Vector2i(7, 7)])
	_wall(s, o, Vector2i(17, 4), Vector2i(17, 10), 3.3, [], wine, warm, [Vector2i(17, 9)])
	s.box(o + Vector3(12.5, 3.3, 7.5), Vector3(10.4, 0.08, 8.4), warm.darkened(0.35))
	s.box(o + Vector3(12.5, 3.85, 7.5), Vector3(12.0, 0.4, 10.0), wine.darkened(0.3))
	Build.solid(self, Vector3(11, 0.4, 9), Transform3D(Basis.IDENTITY, o + Vector3(12.5, 3.5, 7.5)))
	# Two ears and a sign on the roof: one sees them over the walls.
	s.box(o + Vector3(12.5, 5.2, 11.0), Vector3(6.4, 2.2, 0.3), Props.DARK)
	for x: float in [-2.6, 2.6]:
		s.rod(o + Vector3(12.5 + x, 3.9, 10.4), o + Vector3(12.5 + x, 6.0, 10.9), 0.07, Props.STEEL)
	s.rod(o + Vector3(12.5, 6.2, 11.0), o + Vector3(12.5, 11.4, 11.0), 0.12, Props.STEEL)
	s.glow = 0.9
	var pink := Color(1.0, 0.42, 0.6)
	s.loft([[o + Vector3(12.5, 11.0, 11.0), 0.9, 0.4, pink], [o + Vector3(12.5, 12.1, 11.0), 1.25, 0.5, pink], [o + Vector3(12.5, 13.2, 11.0), 0.8, 0.35, pink]], 9)
	s.loft([[o + Vector3(12.0, 13.0, 11.0), 0.3, 0.2, pink], [o + Vector3(11.7, 14.6, 11.0), 0.4, 0.2, pink], [o + Vector3(11.5, 16.0, 11.0), 0.1, 0.1, pink]], 7)
	s.loft([[o + Vector3(13.0, 13.0, 11.0), 0.3, 0.2, pink], [o + Vector3(13.4, 14.4, 11.0), 0.4, 0.2, pink], [o + Vector3(14.3, 15.0, 11.0), 0.1, 0.1, pink]], 7)
	for y: float in [4.25, 6.2]:
		s.box(o + Vector3(12.5, y, 11.18), Vector3(6.1, 0.07, 0.06), pink)
	s.glow = 0.0
	# The counter along the back, bottles behind it, a mirror nobody is in.
	s.box(o + Vector3(13.6, 0.6, 6.7), Vector3(5.0, 1.06, 0.6), Color(0.3, 0.16, 0.11))
	s.box(o + Vector3(13.6, 1.16, 6.72), Vector3(5.2, 0.08, 0.8), Color(0.46, 0.25, 0.15))
	s.box(o + Vector3(13.6, 1.95, 4.1), Vector3(4.6, 1.3, 0.08), Color(0.24, 0.3, 0.34))
	for y: float in [1.25, 1.9]:
		s.box(o + Vector3(13.6, y, 4.25), Vector3(4.6, 0.05, 0.28), Props.WOOD)
		for i in 15:
			if s.rand(0, 1) < 0.8:
				var c: Color = [Color(0.5, 0.28, 0.1), Color(0.2, 0.4, 0.24), Color(0.6, 0.62, 0.6), Color(0.45, 0.12, 0.1)][int(s.rand(0, 3.99))]
				var at := o + Vector3(11.5 + i * 0.3, y + 0.03, 4.25)
				s.loft([[at, 0.055, 0.055, c], [at + Vector3(0, 0.22, 0), 0.055, 0.055, c], [at + Vector3(0, 0.38, 0), 0.02, 0.02, c]], 6)
	s.box(o + Vector3(12.0, 0.09, 8.9), Vector3(2.0, 0.02, 1.3), Color(0.42, 0.16, 0.24))
	_mesh(s)
	Build.solid(self, Vector3(5.1, 1.3, 0.8), Transform3D(Basis.IDENTITY, o + Vector3(13.6, 0.65, 6.7)), Build.THINGS)
	for x in 6:
		plan.block(o + Vector3(11.3 + x * 0.92, 0, 6.7), 0.45)
	door = Node3D.new()
	door.position = o + Vector3(11.02, 0, 11.5)
	add_child(door)
	var d := Shape.new(6)
	d.box(Vector3(0.97, 1.16, 0), Vector3(1.9, 2.3, 0.08), Color(0.24, 0.12, 0.1))
	d.glow = 0.5
	d.loft([[Vector3(0.97, 1.5, 0.05), 0.26, 0.02, pink], [Vector3(0.97, 1.9, 0.05), 0.26, 0.02, pink]], 9)
	d.glow = 0.0
	d.box(Vector3(1.7, 1.05, 0), Vector3(0.1, 0.34, 0.16), Color(0.75, 0.55, 0.2))
	_mesh(d, door)
	door_at = o + Vector3(12.0, 0, 14.4)
	Build.label(self, "BIG BUNNY BAR", Transform3D(Basis.IDENTITY, o + Vector3(12.5, 5.35, 11.2)), 0.72, Color(1.0, 0.6, 0.72)).visibility_range_end = 45.0
	Build.label(self, "TWO DRINK MINIMUM", Transform3D(Basis.IDENTITY, o + Vector3(12.5, 4.72, 11.2)), 0.3, Color(1.0, 0.86, 0.6))
	for i in 4:
		stools.append(_put("stool", 0, o + Vector3(11.7 + i * 1.15, 0.07, 7.75), 0.0, 0.0, 1.0, false))
		var g := Shape.new(510 + i)
		g.loft([[Vector3.ZERO, 0.05, 0.05, Color(0.7, 0.74, 0.74)], [Vector3(0, 0.07, 0), 0.055, 0.055, Color(0.6, 0.34, 0.1)], [Vector3(0, 0.12, 0), 0.058, 0.058, Color(0.8, 0.84, 0.84)]], 8)
		var m := _mesh(g)
		m.position = o + Vector3(11.7 + i * 1.15, 1.2, 6.85)
		m.visible = false
		glasses.append(m)
	# The board: who owes what.
	var b := Shape.new(33)
	b.box(Vector3.ZERO, Vector3(2.9, 1.6, 0.08), Props.WOOD.darkened(0.2))
	b.box(Vector3(0, 0, 0.03), Vector3(2.7, 1.4, 0.06), Color(0.09, 0.12, 0.11))
	_mesh(b).position = o + Vector3(9.55, 2.1, 4.05)
	tab = Build.label(self, "", Transform3D(Basis.IDENTITY, o + Vector3(9.55, 2.1, 4.14)), 0.19, Color(0.9, 0.9, 0.84))
	_put("bed", 1, o + Vector3(16.5, 0.07, 5.0), 0.0, 0.0)
	plan.block(o + Vector3(16.5, 0, 4.6), 0.5)
	juke = Thing.make(self, o + Vector3(8.25, 0.07, 6.4), "Play a song", "juke", [], 0.0, 2.0)
	juke.mark = 1.9
	Build.prop(juke, "jukebox", 0, Vector3.ZERO, -PI / 2)
	plan.block(juke.position, 0.5)
	bar_light = Build.lamp_light(self, o + Vector3(12.4, 2.7, 8.2), Color(1.0, 0.66, 0.5), 2.6, 9.0)
	neon = Build.lamp_light(self, o + Vector3(12.0, 2.8, 13.2), pink, 2.4, 8.0)
	_put("bench_seat", 0, o + Vector3(16.4, 0, 13.0), PI, 0.7)
	_put("dumpster", 0, o + Vector3(3.4, 0, 5.6), PI / 2, 1.0)
	_put("crate", 0, o + Vector3(20.6, 0, 6.2), 0.4, 0.6)

# --- The town hall -------------------------------------------------------------------------------------------------------------------------------------

func _hall() -> void:
	var o := plan.origin("hall")
	var stone := Color(0.78, 0.74, 0.65)
	var inner := Color(0.5, 0.38, 0.3)
	_inside("hall", o, Rect2i(3, 4, 18, 15))
	var s := Shape.new(502)
	s.shade = 0.04
	_planks(s, o, Rect2i(3, 4, 18, 15), Color(0.42, 0.27, 0.18), 0.05)
	_wall(s, o, Vector2i(3, 18), Vector2i(20, 18), 5.2, [Vector2i(10, 18), Vector2i(11, 18), Vector2i(12, 18), Vector2i(13, 18)], stone, inner, [Vector2i(6, 18), Vector2i(17, 18)])
	_wall(s, o, Vector2i(3, 4), Vector2i(20, 4), 5.2, [Vector2i(11, 4), Vector2i(12, 4)], stone, inner)
	_wall(s, o, Vector2i(3, 5), Vector2i(3, 17), 5.2, [Vector2i(3, 10), Vector2i(3, 11)], stone, inner, [Vector2i(3, 7), Vector2i(3, 14)])
	_wall(s, o, Vector2i(20, 5), Vector2i(20, 17), 5.2, [Vector2i(20, 11), Vector2i(20, 12)], stone, inner, [Vector2i(20, 8), Vector2i(20, 15)])
	s.box(o + Vector3(12, 5.5, 11.5), Vector3(19.4, 0.6, 16.4), stone.darkened(0.2))
	Build.solid(self, Vector3(18, 0.4, 15), Transform3D(Basis.IDENTITY, o + Vector3(12, 5.5, 11.5)))
	# A dome with a flag on it, and columns before the door.
	s.loft([[o + Vector3(12, 5.8, 11.5), 4.2, 4.2, stone], [o + Vector3(12, 8.0, 11.5), 4.0, 4.0, stone], [o + Vector3(12, 8.3, 11.5), 4.5, 4.5, stone.lightened(0.1)], [o + Vector3(12, 10.6, 11.5), 3.6, 3.6, Color(0.36, 0.5, 0.45)], [o + Vector3(12, 12.4, 11.5), 1.9, 1.9, Color(0.36, 0.5, 0.45)], [o + Vector3(12, 13.1, 11.5), 0.4, 0.4, Color(0.36, 0.5, 0.45)]], 12)
	s.rod(o + Vector3(12, 13, 11.5), o + Vector3(12, 17.5, 11.5), 0.07, Props.STEEL)
	s.box(o + Vector3(12.9, 16.7, 11.5), Vector3(1.8, 1.1, 0.05), Color(0.6, 0.17, 0.14), Vector2.ONE, Vector3(0, 0, -0.12))
	for x: float in [8.6, 15.4]:
		s.loft([[o + Vector3(x, 0, 19.9), 0.42, 0.42, stone.lightened(0.08)], [o + Vector3(x, 5.2, 19.9), 0.34, 0.34, stone.lightened(0.1)]], 10)
		Build.solid(self, Vector3(0.7, 5, 0.7), Transform3D(Basis.IDENTITY, o + Vector3(x, 2.5, 19.9)), Build.THINGS)
		plan.block(o + Vector3(x, 0, 19.9), 0.5)
	s.box(o + Vector3(12, 5.45, 19.4), Vector3(8.6, 0.7, 2.0), stone.lightened(0.06))
	s.box(o + Vector3(12, 0.11, 14.9), Vector3(2.2, 0.02, 6.4), Color(0.5, 0.13, 0.12))
	_mesh(s)
	Build.label(self, "TOWN HALL", Transform3D(Basis.IDENTITY, o + Vector3(12, 5.45, 20.42)), 0.62, Color(0.25, 0.2, 0.17))
	_put("judge", 0, o + Vector3(7.4, 2.9, 5.05), PI, 0.0, 1.15, false)
	Build.label(self, "THE JUDGE", Transform3D(Basis.IDENTITY, o + Vector3(7.4, 1.5, 4.95)), 0.24, Color(0.9, 0.78, 0.5))
	_put("table", 0, o + Vector3(16.6, 0.05, 6.4), 0.0, 0.0)
	for x: float in [-0.8, 0.0, 0.8]:
		plan.block(o + Vector3(16.6 + x, 0, 6.4), 0.45)
	_put("chair", 0, o + Vector3(16.6, 0.05, 5.4), PI, 0.0, 1.0, false)
	Build.label(self, "VOTE  TODAY.  VOTE  TODAY.  VOTE  TODAY.", Transform3D(Basis.IDENTITY, o + Vector3(16.0, 3.7, 4.95)), 0.24, Color(0.9, 0.86, 0.74))
	for p: Array in [[17.2, 14.4, 0.5, 4], [18.6, 15.0, 0.7, 7], [5.4, 13.2, -0.6, 2], [6.6, 14.4, -0.4, 9]]:
		_doll(o + Vector3(p[0], 0.05, p[1]), p[2], p[3], true)
	for q: Vector3 in [Vector3(7.5, 4.2, 9.5), Vector3(16.5, 4.2, 12.5)]:
		Build.lamp_light(self, o + q, Color(1.0, 0.84, 0.6), 2.6, 11.0)
	_body(&"dont_know", 6, plan.meals[1] + Vector3(0.2, 0, -0.9), 1.4)

# --- The truck lot ---------------------------------------------------------------------------------------------------------------------------------------------

func _truck_lot() -> void:
	var o := plan.origin("truck")
	var at := o + Vector3(4.6, 0, 4.6)
	_put("taco_sign", 0, at, 0.5, 0.0, 1.0, false).visibility_range_end = 0.0
	Build.solid(self, Vector3(0.8, 18, 0.8), Transform3D(Basis.IDENTITY, at + Vector3(0, 9, 0)), Build.THINGS)
	plan.block(at, 0.6)
	for p: Array in [[6.0, 15.4, 0.4], [18.2, 17.8, -0.5]]:
		_put("bench_seat", 0, o + Vector3(p[0], 0, p[1]), p[2], 0.7)
	_put("trash", 0, o + Vector3(8.2, 0, 18.4), 0.0, 0.4)
	_put("trash", 0, o + Vector3(20.2, 0, 15.0), 0.0, 0.4)
	_put("crate", 1, o + Vector3(5.0, 0, 10.4), 0.3, 0.6)
	_body(&"dummy", 4, o + Vector3(7.0, 0, 16.9), 0.9)
	var s := Shape.new(91)                             # a string of bulbs from the sign to the far corner
	s.glow = 1.6
	for i in 15:
		var f := i / 14.0
		s.rock(o + Vector3(lerpf(4.6, 21.0, f), 6.4 - sin(f * PI) * 1.5, lerpf(4.6, 21.0, f)), Vector3(0.14, 0.18, 0.14), [Color(1.0, 0.8, 0.4), Color(1.0, 0.45, 0.3), Color(0.5, 0.9, 0.7)][i % 3])
	s.glow = 0.0
	s.rod(o + Vector3(21.0, 0, 21.0), o + Vector3(21.0, 6.5, 21.0), 0.09, Props.WOOD)
	_mesh(s)
	plan.block(o + Vector3(21, 0, 21), 0.3)
	Build.solid(self, Vector3(0.25, 6, 0.25), Transform3D(Basis.IDENTITY, o + Vector3(21, 3, 21)), Build.THINGS)
	for p: Array in [[20.6, 9.2, 1.9, 8], [6.8, 8.4, -2.0, 6]]:
		_doll(o + Vector3(p[0], 0, p[1]), p[2], p[3], true)

# --- The church, and the way down -----------------------------------------------------------------------------------------------------------------------------------

func _church() -> void:
	var o := plan.origin("church")
	var at := o + Vector3(5.0, 0, 5.0)                 # there's a way round it, whichever side one comes in from
	_put("steeple", 1, at, 0.0, 0.0, 1.0, false).visibility_range_end = 0.0
	Build.solid(self, Vector3(4.2, 22, 4.2), Transform3D(Basis.IDENTITY, at + Vector3(0, 11, 0)))
	plan.block(at, 2.4)
	for g: Array in [[3.0, 9.4, 0], [3.0, 11.6, 1], [15.2, 11.6, 2]]:
		_put("grave", g[2], o + Vector3(g[0], 0, g[1]), PI / 2 if g[0] < 9 else -PI / 2, 0.5)
	var b := Shape.new(95)
	b.box(Vector3(0, 1.5, 0), Vector3(2.3, 1.3, 0.14), Props.DARK)
	for x: float in [-1.0, 1.0]:
		b.box(Vector3(x, 0.75, 0), Vector3(0.12, 1.5, 0.12), Props.WOOD)
	var board := o + Vector3(9.4, 0, 3.0)
	_mesh(b).position = board
	Build.solid(self, Vector3(2.3, 2.1, 0.2), Transform3D(Basis.IDENTITY, board + Vector3(0, 1.05, 0)), Build.THINGS)
	for x: float in [-0.8, 0.0, 0.8]:
		plan.block(board + Vector3(x, 0, 0), 0.35)
	Build.label(self, "SERVICE 6:00 AM\nALSO 6:00 AM\nTHEN 6:00 AM", Transform3D(Basis.IDENTITY, board + Vector3(0, 1.5, 0.09)), 0.28)
	var c := o + Vector3(4.8, 0, 14.6)
	cover = _put("manhole", 0, c, 0.0, 0.0, 1.0, false)
	plan.block(c, 0.8)
	Build.solid(self, Vector3(1.5, 0.5, 1.5), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.0, 0)), Build.THINGS)
	Build.label(self, "THE DRAINS", Transform3D(Basis(Vector3.RIGHT, -PI / 2), c + Vector3(0, 0.05, 1.3)), 0.3, Color(0.95, 0.85, 0.55))
	way_out = Thing.make(self, c + Vector3(0.4, 0, -0.4), "Go to The Drains", "manhole", [], 0.8, 2.6)
	way_out.mark = 0.7
	_body(&"dummy", 2, plan.meals[0] + Vector3(0.2, 0, -0.9), 1.4)

# --- Where they slept, the other times --------------------------------------------------------------------------------------------------------------------------------

func _camp() -> void:
	var o := plan.origin("camp")
	_put("tarp", 0, o + Vector3(2.9, 0, 3.2), PI * 0.75, 0.0, 0.85, false)
	for i in 3:
		_put("bedroll", i, o + Vector3(3.0 + i * 1.15, 0.02, 2.6 - (i % 2) * 0.3 + i * 0.2), 0.2 * i, 0.0, 1.0, false)
	_put("barrel", 3, o + Vector3(8.4, 0, 8.6), 0.0, 0.5)
	var f := _put("flame", 0, o + Vector3(8.4, 0.75, 8.6), 0.0, 0.0, 0.8, false)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.lamp_light(self, o + Vector3(8.4, 1.9, 8.6), Color(1.0, 0.55, 0.22), 2.0, 7.0)


## Members only. To be a member one has to be in a picture, and it has to be a group.
func _store() -> void:
	var e: int = plan.extra.store
	var xf := maze._edge_xf(e)
	var a := plan.ends(e)
	var out_cell := a.x if plan.room_of(a.x) < 0 else a.y
	var out := (plan.middle(out_cell) - plan.edge_at(e)).normalized()
	photo_turn = Basis(Vector3.UP, atan2(out.x, out.z))
	var turn := Basis(Vector3.UP, 0.0 if (xf.basis.inverse() * out).z > 0 else PI)
	store_door = Node3D.new()
	store_door.transform = xf * Transform3D(turn, Vector3.ZERO)
	add_child(store_door)
	var tall: float = maze.look.tall
	var s := Shape.new(61)
	s.box(Vector3(0, tall * 0.5, 0), Vector3(6, tall, 1.0), Color(0.3, 0.34, 0.42))
	s.box(Vector3(0, 1.9, 0.53), Vector3(4.6, 3.5, 0.08), Color(0.5, 0.68, 0.78))                     # a painted beach
	s.box(Vector3(0, 0.75, 0.56), Vector3(4.6, 1.2, 0.06), Color(0.86, 0.76, 0.52))
	s.box(Vector3(0, 1.55, 0.57), Vector3(4.6, 0.45, 0.05), Color(0.2, 0.46, 0.6))
	s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(1.5, 3.0, 0.58))
	s.disc(Vector3.ZERO, 0.34, 0.05, Color(0.98, 0.84, 0.4), 12)
	s.at = Transform3D.IDENTITY
	s.rod(Vector3(-1.6, 0.9, 0.62), Vector3(-1.3, 2.9, 0.62), 0.07, Props.WOOD)
	for i in 5:
		s.box(Vector3(-1.3 + cos(i * 1.25) * 0.45, 2.95 + sin(i * 1.25) * 0.3, 0.62), Vector3(0.95, 0.16, 0.04), Color(0.26, 0.46, 0.26), Vector2(1, 0.4), Vector3(0, 0, i * 1.25))
	s.box(Vector3(0, 4.35, 0.58), Vector3(5.2, 1.1, 0.2), Color(0.72, 0.18, 0.14))
	for z: float in [-1.0, 1.0]:
		for x: float in [-2.8, 2.8]:
			s.box(Vector3(x, tall * 0.5, 0.5 * z), Vector3(0.35, tall, 0.25), Color(0.85, 0.82, 0.74))
	_mesh(s, store_door)
	Build.label(store_door, "MEMBERS ONLY", Transform3D(Basis.IDENTITY, Vector3(0, 4.5, 0.7)), 0.56)
	Build.label(store_door, "PHOTO NEEDED. 2 PEOPLE", Transform3D(Basis.IDENTITY, Vector3(0, 4.05, 0.7)), 0.26, Color(1.0, 0.9, 0.55))
	maze._bodies[e] = Build.solid(self, Vector3(6, 12, 1.2), xf.translated_local(Vector3(0, 6, 0)))
	photo_at = plan.edge_at(e) + out * 2.0
	var g := Shape.new(62)                             # marks on the ground
	for x: float in [-1.7, 1.7]:
		g.box(Vector3(x, 0.03, 0), Vector3(0.1, 0.015, 2.0), Color(0.95, 0.78, 0.2))
	for z: float in [-1.0, 1.0]:
		g.box(Vector3(0, 0.03, z), Vector3(3.5, 0.015, 0.1), Color(0.95, 0.78, 0.2))
	_mesh(g).transform = Transform3D(photo_turn, photo_at)
	Build.label(self, "STAND HERE", Transform3D(photo_turn * Basis(Vector3.RIGHT, -PI / 2), photo_at + out * 0.62 + Vector3(0, 0.05, 0)), 0.3, Color(0.95, 0.78, 0.2))
	var mid := plan.edge_at(e) + out * 3.0
	var cam := mid + photo_turn * Vector3(1.85, 0, 1.85)
	camera_thing = Thing.make(self, cam, "Take a photo", "photo", [], 0.4, 2.2)
	camera_thing.mark = 1.9
	var to := photo_at - cam
	Build.prop(camera_thing, "photo_camera", 0, Vector3.ZERO, atan2(-to.x, -to.z))
	plan.block(cam, 0.35)
	bulb = Build.lamp_light(self, cam + Vector3(0, 2.1, 0) + to.normalized() * 0.5, Color(1.0, 0.98, 0.92), 0.0, 14.0)
	photo = Build.label(self, "", Transform3D(Basis.looking_at(-to.normalized()), cam + Vector3(0, 2.35, 0)), 0.2, Color(1.0, 0.9, 0.55))
	dummy_way.assign([mid + photo_turn * Vector3(-1.85, 0, 1.85), mid + photo_turn * Vector3(-1.75, 0, 0.9), mid + photo_turn * Vector3(-1.55, 0, 0.0), photo_at + photo_turn * Vector3(-1.2, 0, -0.35)])
	plan.block(dummy_way[0], 0.3)
	dummy = _doll(dummy_way[0], photo_turn.get_euler().y + PI, 5)
	dolls.erase(dummy)
	dummy_thing = Thing.make(dummy, Vector3.ZERO, "Drag the mannequin", "dummy", [], 1.3, 2.0)
	dummy_thing.sub = "Alone? Put it in the picture"
	dummy_thing.mark = 2.1
	# Inside: a lot of everything, and one thing of use.
	var o := plan.origin("store")
	for c: Array in [[2.6, 2.6, 0], [4.0, 2.2, 1], [5.6, 2.0, 2]]:
		_put("crate", c[2], o + Vector3(c[0], 0, c[1]), c[0], 0.6)
	Build.lamp_light(self, o + Vector3(6, 3.6, 6), Color(1.0, 0.88, 0.66), 2.4, 10.0)
	Build.label(self, "THANK YOU FOR BEING A MEMBER", Transform3D(Basis.IDENTITY, o + Vector3(6, 2.9, 1.25)), 0.24, Color(1.0, 0.9, 0.55))
	var at := o + Vector3(6, 0, 6)
	gear_thing = Thing.make(self, at, "Take the flour", "flour", [], 0.5, 2.0)
	gear_thing.sub = "TDOG needs this"
	gear_thing.mark = 1.5
	Build.prop(gear_thing, "crate", 1, Vector3.ZERO, 0.3, 0.8, false)
	gear_thing.model(Props.get_mesh("flour_sack"), Transform3D(Basis(Vector3.UP, 0.4), Vector3(0, 0.82, 0)))
	plan.block(at, 0.45)


## Everything anybody ever lost in there. There's a name on all of it.
func _lost() -> void:
	var o := plan.origin("lost")
	Build.label(self, "LOST & FOUND", Transform3D(Basis.IDENTITY, o + Vector3(6, 3.3, 0.95)), 0.62, Color(1.0, 0.82, 0.45))
	var s := Shape.new(65)
	for y: float in [0.5, 1.15, 1.8]:
		s.box(o + Vector3(6, y, 1.15), Vector3(7.4, 0.06, 0.5), Props.WOOD)
	for x: float in [2.4, 6.0, 9.6]:
		s.box(o + Vector3(x, 1.0, 1.15), Vector3(0.1, 2.0, 0.5), Props.WOOD.darkened(0.2))
	_mesh(s)
	Build.solid(self, Vector3(7.4, 2, 0.6), Transform3D(Basis.IDENTITY, o + Vector3(6, 1, 1.15)), Build.THINGS)
	for x in 8:
		plan.block(o + Vector3(2.5 + x, 0, 1.2), 0.4)
	for p: Array in [["straw_hat", 1, 3.0, 1.83], ["galoshes", 0, 4.4, 1.18], ["bottle", 0, 5.1, 1.83], ["suitcase", 1, 7.0, 0.53], ["suitcase", 2, 8.3, 0.53], ["bandage", 0, 7.2, 1.18], ["hard_hat", 1, 8.5, 1.83], ["taco_hat", 0, 6.4, 1.86], ["flour_sack", 0, 3.2, 0.53]]:
		_put(p[0], p[1], o + Vector3(p[2], p[3], 1.15), PI + p[2], 0.0, 0.9, false)
	for p: Array in [["AFFY", 4.4, 1.12], ["MOIST", 6.4, 1.77], ["RICK", 7.0, 0.47], ["LAPPER", 8.5, 1.77], ["TDOG", 3.2, 0.47], ["BUNNY", 5.1, 1.77]]:
		Build.label(self, p[0], Transform3D(Basis.IDENTITY, o + Vector3(p[1], p[2], 1.43)), 0.13)
	Build.lamp_light(self, o + Vector3(6, 2.8, 3.4), Color(1.0, 0.78, 0.45), 2.4, 9.0)
	_doll(o + Vector3(2.2, 0, 4.6), PI * 1.25, 0, true)
	var e: int = plan.extra.lost
	var a := plan.ends(e)
	var out := plan.middle(a.x if plan.room_of(a.x) < 0 else a.y) - plan.edge_at(e)
	Build.label(self, "WE OPEN WHEN IT GETS DARK", Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, -PI / 2), plan.edge_at(e) + out.normalized() * 1.15 + Vector3(0, 0.07, 0)), 0.3, Color(0.95, 0.92, 0.82))


## Three stands with somebody behind them who hasn't been told.
func _clerks() -> void:
	for i in plan.clerks.size():
		var c := plan.clerks[i]
		var turn := Basis(Vector3.UP, c.yaw)
		_put("stall", [1, 0, 2][i], c.at, c.yaw, 0.0)
		Build.solid(self, Vector3(2.5, 1.0, 1.0), Transform3D(turn, c.at + Vector3(0, 0.5, 0)), Build.THINGS)
		for x: float in [-1.0, 0.0, 1.0]:
			plan.block(c.at + turn * Vector3(x, 0, 0), 0.5)
		var m := _put("tray", i, c.at + Vector3(0, 0.9, 0), c.yaw + PI, 0.0, 1.0, false)
		m.visibility_range_end = 40.0
		var t := Thing.make(self, c.at + turn * Vector3(0, 0, -0.55), "", "buy", [i], 0.5, 2.3)
		t.mark = 1.5
		clerk_things.append(t)
		var b := Shape.new(40 + i)                       # a board for its name
		b.box(Vector3(0, 2.72, -0.56), Vector3(2.5, 0.52, 0.08), Color(0.2, 0.14, 0.12))
		_mesh(b).transform = Transform3D(turn, c.at)
		clerk_signs.append(Build.label(self, STANDS[i], Transform3D(turn * Basis(Vector3.UP, PI), c.at + turn * Vector3(0, 2.72, -0.62)), 0.36, Color(1.0, 0.9, 0.6)))
