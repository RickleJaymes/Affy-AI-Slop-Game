## A place to play in, and the kit it is put together with. What a map has to offer (where the dead come from, where things lie,
## which way is on) goes into the lists below; the Director and the world work with nothing else.
class_name Level
extends Node3D

var world: World
var rng := RandomNumberGenerator.new()          ## the same everywhere: what differs from run to run
var nav: Nav
var route := PackedVector3Array()               ## from the start to the exit
var length := 1.0
var start := Vector3.ZERO
var start_yaw := 0.0
var start_step := Vector3(1.1, 0, 0)
var start_row := Vector3(0, 0, 1.2)
var leave_at := 8.0                             ## metres along the route: now it has begun
var bottom := -30.0
var dark := true
var bounds := AABB(Vector3(-60, -12, -300), Vector3(120, 50, 340))
var hides: Array = []                           ## where nobody looks: the dead come from there
var roams: Array = []                           ## where some stand about
var finds: Array = []                           ## where something may lie
var boss_spots: Array = []
var closets: Array = []                         ## where somebody dead turns up again
var openings: Array = []                        ## doorways that can be boarded up: [a, b]
var scraps: Array = []
var specials: Array = [Zed.TOW, Zed.FRY, Zed.CART, Zed.DEACON, Zed.PLATES, Zed.PRETENDER]
var walks := true                               ## the dead come here
var waters: Array[AABB] = []
var drops: Array[AABB] = []                     ## down here is where one is meant to go
var softs: Array[AABB] = []
var floors: Array = []                          ## [AABB, sound]
var mounts: Array = []                          ## guns that stand there: {"id", "at", "yaw", "arc", "by", "gun", "thing"}
var _links: Array = []
var _scrap_nodes := {}
var _closet_nodes := {}
var _notes: Array = []                          ## [title, text]
# The kit
var _s: Shape
var _name := ""
var _wet := false
var _solid: StaticBody3D
var _things: StaticBody3D
var _occ := PackedVector3Array()
var _occ_i := PackedInt32Array()


static func of(map: StringName) -> Level:
	match map:
		&"detour":
			return Detour.new()
		&"main_street":
			return MainStreet.new()
		&"aisle_nine":
			return AisleNine.new()
		&"clinic":
			return Clinic.new()
		&"base":
			return Base.new()
	return (load("res://tools/proving.gd") as GDScript).new()


func setup(w: World) -> void:
	world = w
	nav = w.nav
	rng.seed = w.seed_
	make()
	_done()
	for i in route.size() - 1:
		length = length + route[i].distance_to(route[i + 1]) if i else route[0].distance_to(route[1])
	for h: Dictionary in hides:
		h.along = along(h.at, -1.0)
	for l: Array in [roams, finds, boss_spots, closets]:
		for d: Dictionary in l:
			d.along = along(d.at, -1.0)
	if walks:
		nav.bake(self, bounds)
	for l: Array in _links:
		nav.link(l[0], l[1], l[2], l[3], l[4], l[5])
	nav.prune(_links, start)
	NavigationServer3D.map_force_update(nav.map)
	after()


## The map itself.
func make() -> void:
	pass


## Where everybody has to be at the end, once it counts: {"at", "in" (AABB)}
func gather() -> Dictionary:
	return {}


## Once one can walk in it.
func after() -> void:
	pass


## Everything stands, somebody is there.
func begin() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func left_room() -> void:
	pass


func people_changed() -> void:
	pass


func gone(_pid: int) -> void:
	pass


func on_ask(_p: Survivor, _what: String, _a: Array) -> void:
	pass


func on_tell(_what: String, _a: Array) -> void:
	pass


## Something one opens for oneself: a panel, a talk.
func open(_what: String, _args: Array) -> void:
	pass


func on_shot(_id: Variant, _pid: int) -> void:
	pass


func catch_up() -> void:
	pass


func broken(_id: int) -> void:
	pass


## Host: one of the dead is down for good.
func fell(_z: Zed, _by: int) -> void:
	pass


## Where nobody is meant to look: [AABB, name]. The first one in there finds it for everybody.
var secrets: Array = []

func secret(room: AABB, name_: String) -> void:
	secrets.append([room, name_])


## Where to go and what to do there, for those the computer plays when nobody leads them: {"at", "thing", "wait"}
func goal() -> Dictionary:
	return {"at": route[-1]}


## [what it is about, one line more]
func objective() -> Array:
	return ["", ""]

# --- Questions ------------------------------------------------------------------------------------------------------------------------------

## How far on the way a place is. `near`: where it was before; keeps one from jumping to where the way passes by again.
func along(p: Vector3, near: float) -> float:
	var best := 0.0
	var low := INF
	var gone_ := 0.0
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var q := Geometry3D.get_closest_point_to_segment(p, a, b)
		var d := Vector2(q.x - p.x, q.z - p.z).length() + absf(q.y - p.y) * 1.6
		var at := gone_ + a.distance_to(q)
		if near >= 0.0:
			d += maxf(absf(at - near) - 25.0, 0.0) * 0.25
		if d < low:
			low = d
			best = at
		gone_ += a.distance_to(b)
	return best


## Whoever is lower than this has fallen to death.
func bottom_at(_at: Vector3) -> float:
	return bottom


func drag(at: Vector3) -> float:
	for w in waters:
		if w.has_point(at + Vector3(0, 0.2, 0)):
			return lerpf(0.88, 0.56, clampf((w.end.y - at.y) / 1.1, 0.0, 1.0))
	return 1.0


func step_sound(at: Vector3) -> String:
	for w in waters:
		if w.has_point(at + Vector3(0, 0.1, 0)):
			return "water"
	for f: Array in floors:
		if (f[0] as AABB).has_point(at + Vector3(0, 0.2, 0)):
			return f[1]
	return "concrete"


func soft(at: Vector3) -> bool:
	return softs.any(func(b: AABB) -> bool: return b.has_point(at + Vector3(0, 0.2, 0)))


func meant(at: Vector3) -> bool:
	return drops.any(func(b: AABB) -> bool: return b.has_point(at + Vector3(0, 0.5, 0)))

# --- The kit: solid things ---------------------------------------------------------------------------------------------------------------------

## What follows goes into one mesh. Cut by place, so what is out of sight isn't drawn.
func section(name: String, wet := false) -> void:
	_done()
	_name = name
	_wet = wet
	_s = Shape.new(hash(name))
	_s.shade = 0.035
	_solid = StaticBody3D.new()
	_solid.name = name + "_solid"
	_solid.collision_layer = Build.WALLS
	_solid.collision_mask = 0
	add_child(_solid)
	_things = StaticBody3D.new()
	_things.collision_layer = Build.THINGS
	_things.collision_mask = 0
	add_child(_things)


static var _ground: ShaderMaterial

func _done() -> void:
	if _s == null:
		return
	if _s.v.size() > 0:
		var m := MeshInstance3D.new()
		m.name = _name
		m.mesh = _s.commit()
		if _wet:
			if _ground == null:
				_ground = ShaderMaterial.new()
				_ground.shader = load("res://src/art/wet.gdshader")
			m.material_override = _ground
		m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		add_child(m)
	if _occ.size() > 0:
		var o := OccluderInstance3D.new()
		var a := ArrayOccluder3D.new()
		a.set_arrays(_occ, _occ_i)
		o.occluder = a
		add_child(o)
		_occ = PackedVector3Array()
		_occ_i = PackedInt32Array()
	_s = null


func block(at: Vector3, size: Vector3, yaw := 0.0, layer := Build.WALLS, tilt := Vector3.ZERO) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(tilt), at)
	(_solid if layer == Build.WALLS else _things).add_child(c)
	if layer == Build.WALLS and (maxf(size.x, size.z) > 2.5 and size.y > 2.2 or size.x > 5.0 and size.z > 5.0):
		_hides_view(c.transform, size * 0.96)


func _hides_view(xf: Transform3D, size: Vector3) -> void:
	var n := _occ.size()
	for i in 8:
		_occ.append(xf * (Vector3((i & 1) - 0.5, ((i >> 1) & 1) - 0.5, ((i >> 2) & 1) - 0.5) * size))
	for f: Array in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		for k: int in [f[0], f[1], f[2], f[0], f[2], f[3]]:
			_occ_i.append(n + k)


## A solid box. layer 0: only to look at.
func box(at: Vector3, size: Vector3, color: Color, layer := Build.WALLS, yaw := 0.0, top := Vector2.ONE) -> void:
	_s.box(at, size, color, top, Vector3(0, yaw, 0))
	if layer:
		block(at, size, yaw, layer)


## Only to look at.
func deco(at: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	_s.box(at, size, color, Vector2.ONE, Vector3(0, yaw, 0))


## Shines by itself.
func shine(at: Vector3, size: Vector3, color: Color, much := 1.0, yaw := 0.0) -> void:
	_s.glow = much
	_s.box(at, size, color, Vector2.ONE, Vector3(0, yaw, 0))
	_s.glow = 0.0


## From a to b (feet), `high`; `out` is the colour on its left when walking from a to b, `inn` on its right.
## holes: [from, to, low, top] in metres along it; with a fifth value, that is the colour of a frame around it.
func wall(a: Vector3, b: Vector3, high: float, out: Color, inn: Color, holes: Array = [], thick := 0.24) -> void:
	var way := (b - a).normalized()
	var long := a.distance_to(b)
	var yaw := atan2(-way.z, way.x)
	var left := Vector3.UP.cross(way)
	holes = holes.duplicate()
	holes.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var at := 0.0
	for h: Array in holes + [[long, long, 0.0, high]]:
		if h[0] - at > 0.01:
			_wall_piece(a, way, left, yaw, at, h[0], 0.0, high, out, inn, thick)
		if h[1] > h[0]:
			if h[2] > 0.01:
				_wall_piece(a, way, left, yaw, h[0], h[1], 0.0, h[2], out, inn, thick)
			if h[3] < high - 0.01:
				_wall_piece(a, way, left, yaw, h[0], h[1], h[3], high, out, inn, thick)
			if h.size() > 4:
				var c: Color = h[4]
				for x: float in [h[0], h[1]]:
					_s.box(a + way * x + Vector3(0, (h[2] + h[3]) * 0.5, 0), Vector3(0.09, h[3] - h[2] + 0.09, thick + 0.08), c, Vector2.ONE, Vector3(0, yaw, 0))
				_s.box(a + way * (h[0] + h[1]) * 0.5 + Vector3(0, h[3], 0), Vector3(h[1] - h[0] + 0.18, 0.1, thick + 0.1), c, Vector2.ONE, Vector3(0, yaw, 0))
				if h[2] > 0.01:
					_s.box(a + way * (h[0] + h[1]) * 0.5 + Vector3(0, h[2], 0), Vector3(h[1] - h[0] + 0.2, 0.07, thick + 0.16), c, Vector2.ONE, Vector3(0, yaw, 0))
		at = h[1]


func _wall_piece(a: Vector3, way: Vector3, left: Vector3, yaw: float, from: float, to_: float, low: float, top: float, out: Color, inn: Color, thick: float) -> void:
	var size := Vector3(to_ - from, top - low, thick * 0.5)
	var mid := a + way * (from + to_) * 0.5 + Vector3(0, (low + top) * 0.5, 0)
	# Long walls in pieces, so the facets differ and it doesn't look like one slab.
	var n := maxi(int(size.x / 3.2), 1)
	for i in n:
		var x := (-0.5 + (i + 0.5) / n) * size.x
		_s.box(mid + way * x + left * thick * 0.25, Vector3(size.x / n, size.y, size.z), out, Vector2.ONE, Vector3(0, yaw, 0))
		_s.box(mid + way * x - left * thick * 0.25, Vector3(size.x / n, size.y, size.z), inn, Vector2.ONE, Vector3(0, yaw, 0))
	block(mid, Vector3(size.x, size.y, thick), yaw)


## Along x at z: `north` and `south` are the colours of its sides; holes as in wall(), but with their places on x.
func wall_x(z: float, x0: float, x1: float, y: float, high: float, north: Color, south: Color, holes: Array = [], thick := 0.24) -> void:
	wall(Vector3(x0, y, z), Vector3(x1, y, z), high, north, south, holes.map(func(h: Array) -> Array: return [h[0] - x0, h[1] - x0] + h.slice(2)), thick)


## Along z at x, from the north end (z0) to the south end (z1).
func wall_z(x: float, z0: float, z1: float, y: float, high: float, east: Color, west: Color, holes: Array = [], thick := 0.24) -> void:
	wall(Vector3(x, y, z0), Vector3(x, y, z1), high, east, west, holes.map(func(h: Array) -> Array: return [h[0] - z0, h[1] - z0] + h.slice(2)), thick)


## Four walls. `holes`: {"n": [...], "s": [...], "e": [...], "w": [...]}
func house(x0: float, z0: float, x1: float, z1: float, y: float, high: float, out: Color, inn: Color, holes := {}) -> void:
	wall_x(z0, x0, x1, y, high, out, inn, holes.get("n", []))
	wall_x(z1, x0, x1, y, high, inn, out, holes.get("s", []))
	wall_z(x1, z0, z1, y, high, out, inn, holes.get("e", []))
	wall_z(x0, z0, z1, y, high, inn, out, holes.get("w", []))


## The same prop many times in a row, with one solid block behind it. `step`: how long one is.
func row(name: String, a: Vector3, b: Vector3, step: float, high: float, thick: float, kinds := 3, layer := Build.WALLS) -> void:
	var d := b - a
	var n := maxi(roundi(d.length() / step), 1)
	var yaw := atan2(-d.z, d.x)
	var lists := {}
	for i in n:
		var k := (i * 7 + int(a.x)) % kinds
		if not lists.has(k):
			lists[k] = []
		lists[k].append(Transform3D(Basis(Vector3.UP, yaw + (PI if i % 2 else 0.0)) * Basis.from_scale(Vector3(d.length() / n / step, 1, 1)), a + d * (i + 0.5) / n))
	for k: int in lists:
		Build.many(self, Props.get_mesh(name, absi(k)), lists[k])
	block((a + b) * 0.5 + Vector3(0, high * 0.5, 0), Vector3(d.length(), high, thick), yaw, layer)


## A car: solid up to the windows, and one can see over it. `loud`: it has an alarm.
func car(k: int, at: Vector3, yaw: float, loud := false, name := "car") -> MeshInstance3D:
	var m := Build.prop(self, name, k, at, yaw, 1.0, false)
	Build.solid(m, Vector3(1.72, 0.95, 4.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Build.WALLS)
	Build.solid(m, Vector3(1.4, 0.5, 2.2), Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0.25)), Build.THINGS)
	if loud:
		world.pieces.target(&"alarm", m, 1.0)
		var s := Shape.new(5)
		s.glow = 1.6
		s.box(Vector3(0.3, 1.06, -0.72), Vector3(0.05, 0.03, 0.05), Color(1.0, 0.12, 0.08))
		var l := MeshInstance3D.new()
		l.mesh = s.commit()
		m.add_child(l)
		_blink.append(l)
	return m


## Goes off when it's shot: "barrel" or "gas".
func bang(kind: StringName, at: Vector3, yaw := 0.0) -> void:
	var m := Build.prop(self, "barrel" if kind == &"barrel" else "gas_bottle", 1, at, yaw, 1.0, true, false)
	world.pieces.target(kind, m, 20.0)


## A pane that breaks. `size`: wide, high.
func pane(at: Vector3, size: Vector2, yaw: float) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x, size.y, 0.03)
	m.mesh = b
	if _pane == null:
		_pane = StandardMaterial3D.new()
		_pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pane.albedo_color = Color(0.5, 0.62, 0.66, 0.22)
		_pane.roughness = 0.08
		_pane.metallic_specular = 0.6
	m.material_override = _pane
	m.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(m)
	Build.solid(m, Vector3(size.x, size.y, 0.08), Transform3D.IDENTITY, Build.THINGS)
	world.pieces.target(&"glass", m, 1.0)


static var _pane: StandardMaterial3D
var _blink: Array[Node3D] = []


## Planks nailed over a doorway or a window: only to look at, the wall behind is whole. Local z of `at` points away from the wall.
func planks(at: Transform3D, wide: float, high: float) -> void:
	var was := _s.at
	_s.at = at
	var n := maxi(int(high / 0.5), 2)
	for i in n:
		_s.box(Vector3(_s.rand(-0.06, 0.06), (i + 0.5) * high / n, 0.05 + 0.02 * (i % 2)), Vector3(wide + 0.3, 0.2, 0.04), Color(0.46, 0.35, 0.23).darkened(_s.rand(0, 0.25)), Vector2.ONE, Vector3(0, 0, _s.rand(-0.12, 0.12)))
	_s.at = was


## A level slab whose top is at y.
func slab(x0: float, z0: float, x1: float, z1: float, y: float, color: Color, thick := 0.3, under: Variant = null) -> void:
	if y > rain_from:
		_dry.append([Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.5, 0, (z1 - z0) * 0.5)])
	var size := Vector3(absf(x1 - x0), thick, absf(z1 - z0))
	var mid := Vector3((x0 + x1) * 0.5, y - thick * 0.5, (z0 + z1) * 0.5)
	block(mid, size)
	var nx := maxi(int(size.x / 3.0), 1)
	var nz := maxi(int(size.z / 3.0), 1)
	for i in nx:
		for k in nz:
			var at := mid + Vector3((-0.5 + (i + 0.5) / nx) * size.x, 0, (-0.5 + (k + 0.5) / nz) * size.z)
			if under == null:
				_s.box(at, Vector3(size.x / nx, thick, size.z / nz), color)
			else:
				_s.box(at + Vector3(0, thick * 0.25, 0), Vector3(size.x / nx, thick * 0.5, size.z / nz), color)
				_s.box(at - Vector3(0, thick * 0.25, 0), Vector3(size.x / nx, thick * 0.5, size.z / nz), under)


## Squares on a floor, in two colours.
func tiles(x0: float, z0: float, x1: float, z1: float, y: float, a: Color, b: Color, size := 0.8) -> void:
	var nx := maxi(roundi(absf(x1 - x0) / size), 1)
	var nz := maxi(roundi(absf(z1 - z0) / size), 1)
	var sx := (x1 - x0) / nx
	var sz := (z1 - z0) / nz
	for i in nx:
		for k in nz:
			var p := Vector3(x0 + i * sx, y + 0.012, z0 + k * sz)
			var c := a if (i + k) % 2 == 0 else b
			_s.tri(p, p + Vector3(sx, 0, 0), p + Vector3(sx, 0, sz), c)
			_s.tri(p, p + Vector3(sx, 0, sz), p + Vector3(0, 0, sz), c)


## Ground in triangles of changing tones, top at y; `h` lifts corners a little.
func ground(x0: float, z0: float, x1: float, z1: float, y: float, tones: Array, rough := 0.02, size := 2.0) -> void:
	if y > rain_from:
		_dry.append([Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.5, 0, (z1 - z0) * 0.5)])
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.07
	var nx := maxi(roundi((x1 - x0) / size), 1)
	var nz := maxi(roundi((z1 - z0) / size), 1)
	var sx := (x1 - x0) / nx
	var sz := (z1 - z0) / nz
	var at := func(i: int, k: int) -> Vector3:
		var p := Vector3(x0 + i * sx, 0, z0 + k * sz)
		var edge := i == 0 or k == 0 or i == nx or k == nz
		p.y = y + (0.0 if edge else noise.get_noise_2d(p.x * 7.0, p.z * 7.0) * rough)
		return p
	for i in nx:
		for k in nz:
			var v := noise.get_noise_2d(x0 + i * sx, z0 + k * sz) + _s.rand(-0.18, 0.18)
			var c: Color = tones[0] if absf(v) < 0.16 else tones[1 % tones.size()] if v < 0.0 else tones[2 % tones.size()]
			var a: Vector3 = at.call(i, k)
			var b: Vector3 = at.call(i + 1, k)
			var d: Vector3 = at.call(i + 1, k + 1)
			var e: Vector3 = at.call(i, k + 1)
			if (i + k) % 2:
				_s.tri(a, b, d, c)
				_s.tri(a, d, e, c)
			else:
				_s.tri(a, b, e, c)
				_s.tri(b, d, e, c)
	block(Vector3((x0 + x1) * 0.5, y - 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, 1.0, z1 - z0))


## Steps to look at, a slope to walk on. From the foot of the first step to the edge of the last one.
func stairs(from: Vector3, to_: Vector3, wide: float, color: Color, open := false) -> void:
	var flat := Vector3(to_.x - from.x, 0, to_.z - from.z)
	var long := flat.length()
	var up := to_.y - from.y
	var way := flat / long
	var yaw := atan2(-way.z, way.x)
	var n := maxi(int(up / 0.19), 1)
	for i in n:
		var high := 0.06 if open else up * (i + 1) / n
		_s.box(from + way * long * (i + 0.5) / n + Vector3(0, up * (i + 1) / n - high * 0.5, 0), Vector3(long / n + (0.05 if open else 0.0), high, wide), color, Vector2.ONE, Vector3(0, yaw, 0))
	if open:
		for z: float in [-wide * 0.5, wide * 0.5]:
			_s.rod(from + Vector3.UP.cross(way) * z, to_ + Vector3.UP.cross(way) * z - Vector3(0, 0.1, 0), 0.07, color.darkened(0.2), 4)
	slope(from, to_, wide)


## Something to walk on between two heights, not to be seen.
func slope(from: Vector3, to_: Vector3, wide: float, thick := 0.25, color: Variant = null) -> void:
	var d := to_ - from
	var flat := Vector3(d.x, 0, d.z)
	var yaw := atan2(-flat.z, flat.x)
	var tilt := atan2(d.y, flat.length())
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	var mid := (from + to_) * 0.5 - b.y * thick * 0.5
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(d.length() + 0.1, thick, wide)
	c.shape = s
	c.transform = Transform3D(b, mid)
	_solid.add_child(c)
	if color != null:
		var was := _s.at
		_s.at = Transform3D(b, mid)
		var n := maxi(int(d.length() / 2.0), 1)
		for i in n:
			_s.box(Vector3((-0.5 + (i + 0.5) / n) * d.length(), 0, 0), Vector3(d.length() / n, thick, wide), color)
		_s.at = was


## A railing with posts.
func rail(a: Vector3, b: Vector3, color: Color, high := 1.05, solid := true) -> void:
	var n := maxi(int(a.distance_to(b) / 1.6), 1)
	for y: float in [high, high * 0.55]:
		_s.rod(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.03, color, 4)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_s.rod(p, p + Vector3(0, high, 0), 0.028, color, 4)
	if solid:
		var d := b - a
		var flat := Vector2(d.x, d.z).length()
		block((a + b) * 0.5 + Vector3(0, high * 0.5, 0), Vector3(d.length(), high, 0.08), atan2(-d.z, d.x), Build.THINGS, Vector3(0, 0, atan2(d.y, flat)))


## A fence one can see through and not pass.
func mesh_fence(a: Vector3, b: Vector3, high := 2.6, color := Color(0.42, 0.45, 0.46)) -> void:
	var d := b - a
	var n := maxi(int(d.length() / 2.4), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_s.rod(p, p + Vector3(0, high + 0.1, 0), 0.045, color.darkened(0.25), 5)
	_s.rod(a + Vector3(0, high, 0), b + Vector3(0, high, 0), 0.03, color, 4)
	var step := 0.42
	var k := int(d.length() / step)
	for i in k:
		var p := a + d * (float(i) / k)
		var q := a + d * (float(i + 1) / k)
		for y in int(high / step):
			_s.rod(p + Vector3(0, y * step, 0), q + Vector3(0, (y + 1) * step, 0), 0.008, color, 3)
			_s.rod(q + Vector3(0, y * step, 0), p + Vector3(0, (y + 1) * step, 0), 0.008, color, 3)
	block((a + b) * 0.5 + Vector3(0, high * 0.5, 0), Vector3(d.length(), high, 0.1), atan2(-d.z, d.x), Build.THINGS)


func prop(name: String, k: int, at: Vector3, yaw := 0.0, scale_ := 1.0, collide := true, big := false) -> MeshInstance3D:
	return Build.prop(self, name, k, at, yaw, scale_, collide, big)


func lamp(at: Vector3, color: Color, energy := 2.0, reach := 9.0, flicker := false) -> OmniLight3D:
	var l := Build.lamp_light(self, at, color, energy, reach)
	if flicker:
		_flicker.append([l, energy, randf() * 9.0])
	return l


var _flicker: Array = []

func _process(delta: float) -> void:
	if not _blink.is_empty():
		var lit := Time.get_ticks_msec() % 1400 < 160
		for b in _blink:
			b.visible = lit
	for f: Array in _flicker:
		f[2] += delta
		var t: float = f[2]
		var l: OmniLight3D = f[0]
		l.light_energy = f[1] * (0.25 if fposmod(t * 0.37, 1.0) < 0.1 and fposmod(t * 13.0, 1.0) < 0.5 else 1.0)


func sign_text(text: String, at: Vector3, yaw: float, size: float, color: Color, lit := false, far := 60.0) -> Label3D:
	var l := Build.label(self, text, Transform3D(Basis(Vector3.UP, yaw), at), size, color)
	l.font = Ui.font("title")
	l.outline_size = 0
	l.visibility_range_end = far
	l.shaded = not lit
	if lit:
		l.modulate = Color(color.r * 1.25, color.g * 1.25, color.b * 1.25)
	return l


## Somebody wrote this on a wall.
func scrawl(text: String, at: Vector3, yaw: float, size := 0.2, color := Color(0.5, 0.05, 0.04)) -> Label3D:
	var l := Build.label(self, text, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.03), at), size, color)
	l.font = Ui.font("hand")
	l.shaded = true
	l.visibility_range_end = 22.0
	return l

# --- The kit: what a map has to offer --------------------------------------------------------------------------------------------------------------

func lair(at: Vector3) -> void:
	hides.append({"at": at})


func roam(at: Vector3, wide: float, many: int, rest := &"") -> void:
	roams.append({"at": at, "wide": wide, "many": many, "rest": rest})


## `what`: any of "medical", "gadget", "gun", "small", "ammo". `sure`: something always lies there.
func find(at: Vector3, yaw: float, what: Array, sure := false) -> void:
	finds.append({"at": at, "yaw": yaw, "what": what, "sure": sure})


func opening(a: Vector3, b: Vector3) -> void:
	openings.append([a, b])


func boss(at: Vector3, yaw: float, only: Array = []) -> void:
	var d := {"at": at, "yaw": yaw}
	if not only.is_empty():
		d.only = only
	boss_spots.append(d)


## Zombies climb from a (low) to b (high) and drop back.
func climb(a: Vector3, b: Vector3) -> void:
	_links.append([a, b, Nav.CLIMB, false, 4.0, true])
	_links.append([b, a, Nav.DROP, false, 2.0, false])


## Zombies come over something too high for people; both sides are down below.
func over(a: Vector3, b: Vector3) -> void:
	_links.append([a, b, Nav.CLIMB, true, 4.0, true])


func drop_link(a: Vector3, b: Vector3) -> void:
	_links.append([a, b, Nav.DROP, false, 1.0, false])


func vault(a: Vector3, b: Vector3) -> void:
	_links.append([a, b, Nav.VAULT, true, 2.0, false])


## A gun on a stand. `at`: where one stands behind it, on the ground.
func mounted_gun(at: Vector3, yaw: float, arc := 1.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var n := Node3D.new()
	n.transform = Transform3D(b, at + b * Vector3(0, 0, -0.85))
	add_child(n)
	var s := Shape.new(3)
	for a: float in [0.5, 2.6, 4.7]:
		s.rod(Vector3(sin(a) * 0.5, 0, cos(a) * 0.5), Vector3(0, 0.95, 0), 0.03, Color(0.24, 0.25, 0.26), 5)
	s.box(Vector3(0, 1.0, 0), Vector3(0.14, 0.14, 0.16), Color(0.3, 0.31, 0.3))
	s.box(Vector3(0.34, 0.15, 0.2), Vector3(0.3, 0.26, 0.42), Color(0.3, 0.34, 0.24))
	s.box(Vector3(0, 1.28, -0.34), Vector3(0.95, 0.62, 0.03), Color(0.36, 0.38, 0.33), Vector2.ONE, Vector3(-0.12, 0, 0))
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	n.add_child(m)
	Build.solid(n, Vector3(0.9, 1.5, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, -0.25)), Build.THINGS)
	var g := MeshInstance3D.new()
	g.mesh = Guns.whole(&"baler")
	g.position = Vector3(0, 1.22, 0.1)
	n.add_child(g)
	var t := Thing.make(self, at, "Use the gun", "mount", [mounts.size()], 0.0, 1.7)
	t.mark = 1.1
	t.sub = "Never runs dry. Gets hot."
	mounts.append({"id": mounts.size(), "at": at, "yaw": yaw, "arc": arc, "by": 0, "gun": g, "thing": t})


func man(i: int, pid: int) -> void:
	mounts[i].by = pid
	(mounts[i].gun as Node3D).visible = pid == 0
	(mounts[i].thing as Thing).enabled = pid == 0


func ammo_pile(at: Vector3, yaw := 0.0) -> Thing:
	var t := Thing.make(self, at, "Fill up on ammo", "pile", [], 0.7, 2.3)
	t.rotation.y = yaw
	t.mark = 0.5
	t.model(Props.get_mesh("ammo_pile"))
	t.add_to_group("piles")
	return t


func scrap(at: Vector3, much: int) -> void:
	var i := scraps.size()
	scraps.append({"at": at, "much": much})
	var t := Thing.make(self, at, "Take scrap (%d)" % much, "scrap", [i], 0.0, 2.3)
	t.rotation.y = i * 1.7
	t.mark = 0.15
	t.sub = "Everybody gets it."
	t.model(Props.get_mesh("scrap", i % 3))
	_scrap_nodes[i] = t


func take_scrap(i: int) -> void:
	if _scrap_nodes.has(i):
		var t: Thing = _scrap_nodes[i]
		Fx.burst(self, t.position + Vector3(0, 0.2, 0), Color(1.0, 0.75, 0.35), 8, 2.0, 0.04, 0.5)
		t.queue_free()
		_scrap_nodes.erase(i)


## Paper somebody left. Read once, kept for good.
func note(at: Vector3, yaw: float, title: String, text: String, flat := true) -> void:
	var i := _notes.size()
	_notes.append([title, text])
	var t := Thing.make(self, at, "Read", "read", [i], 0.0, 2.0)
	t.sub = title
	t.rotation.y = yaw
	t.mark = 0.05
	var s := Shape.new(i + 3)
	if flat:
		s.box(Vector3.ZERO, Vector3(0.22, 0.008, 0.3), Color(0.9, 0.86, 0.74))
		for k in 5:
			s.box(Vector3(0, 0.006, -0.1 + k * 0.05), Vector3(0.15, 0.002, 0.008), Color(0.25, 0.22, 0.25))
	else:
		s.box(Vector3.ZERO, Vector3(0.24, 0.32, 0.01), Color(0.9, 0.86, 0.74))
		for k in 5:
			s.box(Vector3(0, 0.1 - k * 0.05, 0.007), Vector3(0.16, 0.008, 0.002), Color(0.25, 0.22, 0.25))
	t.model(s.commit())


func show_note(i: int, by: int) -> void:
	var key := "%s/%d" % [world.map, i]
	var first: bool = not Game.profile.notes.has(key)
	if first or not Game.profile.notes[key] is Array:
		Game.profile.notes[key] = [_notes[i][0], _notes[i][1]]
		Game.changed()
	if by == Net.my_id():
		world.hud.paper(_notes[i][0], _notes[i][1])
	elif first:
		world.hud.note("%s found a note: %s" % [world.name_of(by), _notes[i][0]])


## A cupboard, a toilet, a cage: somebody who died waits in it. The front looks to -Z of `yaw`.
func closet(at: Vector3, yaw: float, color := Color(0.33, 0.42, 0.4)) -> void:
	var i := closets.size()
	var b := Basis(Vector3.UP, yaw)
	closets.append({"at": at, "yaw": yaw, "out": at + b * Vector3(0, 0, -1.15)})
	for w: Array in [[Vector3(0, 1.1, 0.55), Vector3(1.3, 2.2, 0.08)], [Vector3(-0.62, 1.1, 0), Vector3(0.08, 2.2, 1.1)], [Vector3(0.62, 1.1, 0), Vector3(0.08, 2.2, 1.1)], [Vector3(0, 2.2, 0), Vector3(1.34, 0.08, 1.2)]]:
		box(at + b * (w[0] as Vector3), w[1], color, Build.WALLS, yaw)
	var n := Node3D.new()
	n.transform = Transform3D(b, at + b * Vector3(-0.58, 0, -0.55))
	add_child(n)
	var m := MeshInstance3D.new()
	m.mesh = Pieces._door_mesh(1.16, color.lightened(0.12), false)
	n.add_child(m)
	var body := Build.solid(m, Vector3(1.16, 2.15, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.58, 1.08, 0)), Build.WALLS)
	var t := Thing.make(self, at + b * Vector3(0, 0.2, -0.6), "", "let_out", [i], 0.7, 2.0)
	t.mark = 1.0
	t.enabled = false
	_closet_nodes[i] = {"door": m, "body": body, "thing": t}


func fill_closet(i: int, pid: int) -> void:
	var c: Dictionary = _closet_nodes[i]
	(c.thing as Thing).enabled = true
	(c.thing as Thing).prompt = "Let %s out" % world.name_of(pid)
	c.who = pid


func open_closet(i: int) -> void:
	var c: Dictionary = _closet_nodes[i]
	(c.thing as Thing).enabled = false
	(c.body as StaticBody3D).collision_layer = 0
	create_tween().tween_property(c.door, "rotation:y", -1.9, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	Sound.at("door_bang", closets[i].at + Vector3.UP, -4.0, 8.0)

# --- Weather -------------------------------------------------------------------------------------------------------------------------------------------

func rain(amount := 1500) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := GPUParticles3D.new()
	p.amount = [amount / 3, amount * 2 / 3, amount, amount][Display.level()]
	p.lifetime = 0.85
	p.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(15, 0.5, 15)
	m.direction = Vector3(0.1, -1, 0.04)
	m.spread = 1.0
	m.initial_velocity_min = 19.0
	m.initial_velocity_max = 23.0
	m.gravity = Vector3.ZERO
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.62)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = RAIN
	q.material = mat
	p.draw_pass_1 = q
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(p)
	_rain = p
	_rain_mat = mat


## A drop is drawn unless there is a roof over it. The nearest roofs are told to it: middle and height, half the size.
const RAIN := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 roof[16];
uniform vec4 wide[16];
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	for (int i = 0; i < 16; i++) {
		vec3 d = at - roof[i].xyz;
		if (d.y < 0.3 && d.y > -11.0 && abs(d.x) < wide[i].x && abs(d.z) < wide[i].z) VERTEX = vec3(0.0);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	ALBEDO = vec3(0.72, 0.78, 0.86);
	ALPHA = 0.2 * smoothstep(1.6, 5.0, -VERTEX.z);
}
"""
var _rain: GPUParticles3D
var _rain_mat: ShaderMaterial
var rain_from := 2.4                               ## what lies higher than this keeps the rain off
var _dry: Array = []                                ## [middle, half the size]
var _dry_for := Vector3(9999, 0, 0)


func _tell_rain(e: Vector3) -> void:
	_dry_for = e
	var near := _dry.filter(func(r: Array) -> bool:
		return absf(e.x - r[0].x) < r[1].x + 17.0 and absf(e.z - r[0].z) < r[1].z + 17.0)
	near.sort_custom(func(x: Array, y: Array) -> bool:
		return x[1].x * x[1].z > y[1].x * y[1].z)
	var at := PackedVector4Array()
	var w := PackedVector4Array()
	for i in 16:
		var r: Array = near[i] if i < near.size() else [Vector3(0, -900, 0), Vector3.ZERO]
		at.append(Vector4(r[0].x, r[0].y, r[0].z, 0))
		w.append(Vector4(r[1].x, r[1].y, r[1].z, 0))
	_rain_mat.set_shader_parameter("roof", at)
	_rain_mat.set_shader_parameter("wide", w)



func _physics_process(_delta: float) -> void:
	if _rain:
		var e := world.eye()
		_rain.global_position = e + Vector3(0, 11.0, 0)
		if e.distance_squared_to(_dry_for) > 4.0:
			_tell_rain(e)
