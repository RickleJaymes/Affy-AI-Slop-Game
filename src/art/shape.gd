## Builds low-poly meshes: triangles with a colour each and hard edges. Every face gets a slightly different shade,
## which is most of the look. Triangles are wound the way Godot wants them, clockwise from outside.
class_name Shape

static var _solid: ShaderMaterial
static var _leaves: ShaderMaterial

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var b := PackedInt32Array()
var w := PackedFloat32Array()

var at := Transform3D.IDENTITY       ## everything is placed through this
var glow := 0.0
var sway := 0.0                      ## at the height `sway_at` and above; none at the foot
var sway_from := 0.0
var shade := 0.06                    ## how much faces differ
var skinned := false
var bone := 0                        ## for what isn't a limb
var blood := 0.0                     ## how red the spots are
var blood_from := 0.18               ## higher = fewer
var _spots := FastNoiseLite.new()
var _r := RandomNumberGenerator.new()


func _init(p_seed := 1) -> void:
	_r.seed = p_seed
	_spots.seed = p_seed
	_spots.frequency = 5.5


static func material(leaves := false) -> ShaderMaterial:
	if _solid == null:
		_solid = ShaderMaterial.new()
		_solid.shader = load("res://src/art/lowpoly.gdshader")
		_leaves = ShaderMaterial.new()
		_leaves.shader = load("res://src/art/leaves.gdshader")
	return _leaves if leaves else _solid


func tri(p: Vector3, q: Vector3, r: Vector3, color: Color, bones := PackedInt32Array(), weights := PackedFloat32Array()) -> void:
	p = at * p
	q = at * q
	r = at * r
	var normal := (r - p).cross(q - p)
	if normal.length_squared() < 1e-12:
		return
	normal = normal.normalized()
	if at.basis.determinant() < 0.0:
		var swap := q
		q = r
		r = swap
		normal = -normal
		if not bones.is_empty():
			bones = bones.slice(0, 4) + bones.slice(8, 12) + bones.slice(4, 8)
			weights = weights.slice(0, 4) + weights.slice(8, 12) + weights.slice(4, 8)
	if blood > 0.0 and _spots.get_noise_3dv((p + q + r) / 3.0) > blood_from:
		color = color.lerp(Color(0.62, 0.05, 0.04), blood)
	var k := 1.0 + _r.randf_range(-shade, shade)
	var tone := Color(color.r * k, color.g * k, color.b * k).srgb_to_linear()
	for x: Vector3 in [p, q, r]:
		v.append(x)
		n.append(normal)
		c.append(tone)
		u.append(Vector2(glow, maxf(x.y - sway_from, 0.0) * sway if sway > 0.0 else 0.0))
	if skinned:
		if bones.is_empty():
			for i in 3:
				b.append_array([bone, 0, 0, 0])
				w.append_array([1.0, 0.0, 0.0, 0.0])
		else:
			b.append_array(bones)
			w.append_array(weights)


## Corners in order around the face, clockwise from outside.
func quad(p: Vector3, q: Vector3, r: Vector3, s: Vector3, color: Color) -> void:
	tri(p, q, r, color)
	tri(p, r, s, color)


## `top` scales the upper face, `rot` turns it (radians).
func box(center: Vector3, size: Vector3, color: Color, top := Vector2.ONE, rot := Vector3.ZERO) -> void:
	var m := Basis.from_euler(rot)
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		var s := top if y > 0.0 else Vector2.ONE
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(center + m * Vector3(q.x * h.x * s.x, y * h.y, q.y * h.z * s.y))
	quad(p[4], p[5], p[6], p[7], color)
	quad(p[3], p[2], p[1], p[0], color.darkened(0.12))
	for i in 4:
		var j := (i + 1) % 4
		quad(p[i], p[j], p[j + 4], p[i + 4], color)


## A body of rings: each [center, rx, rz, color] (color of what goes up from it). Rings may carry [bone, bone, share] as 5th.
func loft(rings: Array, sides := 7, cap_low := true, cap_top := true, turn := 0.0, jitter := 0.0) -> void:
	var points := []
	for ring: Array in rings:
		var row: Array[Vector3] = []
		for i in sides:
			var a := TAU * i / sides + turn
			var k := 1.0 + (_r.randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
			row.append(ring[0] + Vector3(cos(a) * ring[1] * k, 0, sin(a) * ring[2] * k))
		points.append(row)
	for y in rings.size() - 1:
		var lo: Array = rings[y]
		var hi: Array = rings[y + 1]
		for i in sides:
			var j := (i + 1) % sides
			_skin_tri(points[y][i], points[y][j], points[y + 1][j], _tone(lo, i), lo, lo, hi)
			_skin_tri(points[y][i], points[y + 1][j], points[y + 1][i], _tone(lo, i), lo, hi, hi)
	for i in range(1, sides - 1):
		if cap_low:
			_skin_tri(points[0][0], points[0][i + 1], points[0][i], _tone(rings[0], i), rings[0], rings[0], rings[0])
		if cap_top:
			_skin_tri(points[-1][0], points[-1][i], points[-1][i + 1], _tone(rings[-1], i), rings[-1], rings[-1], rings[-1])


## A ring's colour, or one for each side of it.
func _tone(ring: Array, side: int) -> Color:
	return ring[3][side % ring[3].size()] if ring[3] is Array else ring[3]


func _skin_tri(p: Vector3, q: Vector3, r: Vector3, color: Color, a: Array, bb: Array, cc: Array) -> void:
	if not skinned or a.size() < 5:
		tri(p, q, r, color)
		return
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for ring: Array in [a, bb, cc]:
		bones.append_array([ring[4][0], ring[4][1], 0, 0])
		weights.append_array([1.0 - ring[4][2], ring[4][2], 0.0, 0.0])
	tri(p, q, r, color, bones, weights)


## A leaf or blade: seen from both sides (use the leaves material).
func blade(from: Vector3, to: Vector3, wide: Vector3, color: Color, belly := 0.4) -> void:
	var mid := from.lerp(to, belly)
	tri(from, mid - wide, mid + wide, color)
	tri(mid - wide, to, mid + wide, color.lightened(0.05))


func rock(center: Vector3, size: Vector3, color: Color) -> void:
	loft([[center - Vector3(0, size.y * 0.5, 0), size.x * 0.42, size.z * 0.42, color], [center - Vector3(0, size.y * 0.1, 0), size.x * 0.52, size.z * 0.5, color],
			[center + Vector3(size.x * 0.04, size.y * 0.32, 0), size.x * 0.36, size.z * 0.38, color.lightened(0.04)], [center + Vector3(0, size.y * 0.5, 0), size.x * 0.14, size.z * 0.16, color]], 7, false, true, _r.randf() * TAU, 0.16)


func rand(a: float, z: float) -> float:
	return _r.randf_range(a, z)


func pick(from: Array) -> Variant:
	return from[_r.randi() % from.size()]


func commit(leaves := false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if v.is_empty():
		return mesh
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	if skinned:
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = w
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, material(leaves))
	return mesh


## A side view (points of [z, y], any order round) made `wide` thick along x around `x`. `narrow` pinches points above `from`.
func extrude(points: Array, wide: float, color: Color, x := 0.0, narrow := 0.0, from := INF) -> void:
	var flat := PackedVector2Array()
	for p: Array in points:
		flat.append(Vector2(p[0], p[1]))
	if Geometry2D.is_polygon_clockwise(flat):
		flat.reverse()
	var place := func(p: Vector2, side: float) -> Vector3:
		return Vector3(x + side * (wide * 0.5 - (narrow if p.y > from else 0.0)), p.y, p.x)
	var ids := Geometry2D.triangulate_polygon(flat)
	for i in range(0, ids.size(), 3):
		var t: Array[Vector2] = [flat[ids[i]], flat[ids[i + 1]], flat[ids[i + 2]]]
		var ccw: bool = (t[1] - t[0]).cross(t[2] - t[0]) > 0.0
		if ccw:
			t = [t[0], t[2], t[1]]
		tri(place.call(t[0], -1.0), place.call(t[1], -1.0), place.call(t[2], -1.0), color)
		tri(place.call(t[0], 1.0), place.call(t[2], 1.0), place.call(t[1], 1.0), color)
	for i in flat.size():
		var a := flat[i]
		var z := flat[(i + 1) % flat.size()]
		quad(place.call(a, -1.0), place.call(z, -1.0), place.call(z, 1.0), place.call(a, 1.0), color)


## Round thing lying along x: wheels, valves, drums.
func disc(center: Vector3, radius: float, wide: float, color: Color, sides := 10, face: Variant = null) -> void:
	var keep := at
	at = at * Transform3D(Basis(Vector3(0, 0, 1), PI / 2), center)
	var side: Color = face if face != null else color
	loft([[Vector3(0, -wide * 0.5, 0), radius, radius, color], [Vector3(0, wide * 0.5, 0), radius, radius, side]], sides)
	at = keep


## Round thing that stands on its flat side: a drum, a mark on the ground.
func plate(center: Vector3, radius: float, high: float, color: Color, sides := 12) -> void:
	loft([[center - Vector3(0, high * 0.5, 0), radius, radius, color], [center + Vector3(0, high * 0.5, 0), radius, radius, color]], sides)


## A pole or cable from one point to another.
func rod(from: Vector3, to: Vector3, thick: float, color: Color, sides := 5) -> void:
	var d := to - from
	var keep := at
	var up := d.normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	at = at * Transform3D(Basis(side, up, side.cross(up)), from)
	loft([[Vector3.ZERO, thick, thick, color], [Vector3(0, d.length(), 0), thick, thick, color]], sides)
	at = keep
