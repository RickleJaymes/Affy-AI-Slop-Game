## Builds small meshes from boards, sheets, bevelled blocks and turned shapes, using the same
## materials as the sculpted props and the town. One mesh per object keeps draw calls low.
class_name MeshKit

const PLANK_ROWS := 8      ## boards painted across one tile of the planks texture
const PLANK_TILE := 1.5    ## metres per tile
const PROP := "prop"
const PLANKS := "lumber"
const LUMBER_GAIN := 2.6   ## the material's own brightness; board tints are given relative to the plain texture
const CORRUGATED := "town_corrugated"
const METAL := "town_metal"

## Where the next shape goes.
var at := Transform3D.IDENTITY
var _groups := {}          # material name -> arrays
var _row := 0


static func place(pos: Vector3, euler := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(euler), pos)


# ---------------------------------------------------------------- shapes

## One sawn board; the grain follows its longest side.
func board(size: Vector3, xform: Transform3D, tint := Color.WHITE) -> void:
	_row = (_row + 3) % PLANK_ROWS
	var long := size.max_axis_index()
	_textured(size, xform, PLANKS, tint / LUMBER_GAIN, func(p: Vector3, axis: int) -> Vector2:
		var across := 3 - axis - long if axis != long else (long + 1) % 3
		var along := p[long] if axis != long else p[(long + 2) % 3]
		var t := (p[across] / size[across] + 0.5) * 0.84 + 0.08
		return Vector2(along / PLANK_TILE + _row * 0.37, (_row + t) / PLANK_ROWS))


## Flat piece of sheet metal.
func sheet(size: Vector3, xform: Transform3D, tint := Color.WHITE, material := METAL) -> void:
	_textured(size, xform, material, tint, func(p: Vector3, axis: int) -> Vector2:
		var uv: Vector2 = [Vector2(p.z, p.y), Vector2(p.x, p.z), Vector2(p.x, p.y)][axis]
		return uv / 2.0 + Vector2(xform.origin.x, -xform.origin.y) * 0.31)


## Corrugated wall: `ribs` half-waves along x, facing both ways.
func corrugated(size: Vector2, depth: float, ribs: int, xform: Transform3D, tint := Color.WHITE) -> void:
	var g := _group(CORRUGATED)
	for side: float in [1.0, -1.0]:
		var base: int = g.verts.size()
		var steps := ribs * 4
		for i in steps + 1:
			var x := (float(i) / steps - 0.5) * size.x
			var phase := float(i) / 4.0 * PI
			var n := Vector3(-cos(phase) * depth * PI / (size.x / ribs) * 0.5, 0, 1).normalized() * side
			for y: float in [0.0, size.y]:
				_vertex(g, xform, Vector3(x, y, sin(phase) * depth * 0.5 + side * 0.004), n, Vector2(x, -y) / 2.4, Color(tint, 0.75 if y == 0.0 else 1.0), Vector3.RIGHT)
		for i in steps:
			var a := base + i * 2
			var order := [a, a + 1, a + 2, a + 2, a + 1, a + 3] if side > 0 else [a, a + 2, a + 1, a + 2, a + 3, a + 1]
			g.indices.append_array(order)


## Block with bevelled edges. `metal` and `rough` 0..1.
func block(size: Vector3, xform: Transform3D, color: Color, metal := 0.0, rough := 0.7, bevel := 0.01) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.6)
	var inner := h - Vector3.ONE * b
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for a in 3:
		for s: float in [1.0, -1.0]:
			var u: Vector3 = axes[(a + 1) % 3]
			var v: Vector3 = axes[(a + 2) % 3]
			var n: Vector3 = axes[a] * s
			var c := n * h[a]
			var hu := u * inner[(a + 1) % 3]
			var hv := v * inner[(a + 2) % 3]
			_quad(xform, [c - hu - hv, c + hu - hv, c + hu + hv, c - hu + hv], n, color, metal, rough)
			# Bevel strips: each edge once
			for t: float in [1.0, -1.0]:
				var m := u * t
				var edge_n := (n + m).normalized()
				var far := m * h[(a + 1) % 3] + n * inner[a]
				_quad(xform, [c + m * inner[(a + 1) % 3] - hv, far - hv, far + hv, c + m * inner[(a + 1) % 3] + hv], edge_n, color, metal, rough * 0.8)
	for x: float in [1.0, -1.0]:
		for y: float in [1.0, -1.0]:
			for z: float in [1.0, -1.0]:
				var s := Vector3(x, y, z)
				var p := inner * s
				_triangle(xform, p + Vector3(b * x, 0, 0), p + Vector3(0, b * y, 0), p + Vector3(0, 0, b * z), s.normalized(), color, metal, rough)


## Turned shape around Y. `profile`: Vector2(radius, height) from bottom to top. `colors` may
## give every ring its own colour.
func lathe(profile: Array[Vector2], xform: Transform3D, color: Color, metal := 0.0, rough := 0.5, sides := 16, colors: Array[Color] = []) -> void:
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var slope := Vector2(b.y - a.y, a.x - b.x).normalized()   # outward normal (radius, height)
		var c := colors[i] if i < colors.size() else color
		for k in sides:
			var t0 := TAU * k / sides
			var t1 := TAU * (k + 1) / sides
			var d0 := Vector3(cos(t0), 0, sin(t0))
			var d1 := Vector3(cos(t1), 0, sin(t1))
			var pts: Array[Vector3] = [d0 * a.x + Vector3.UP * a.y, d1 * a.x + Vector3.UP * a.y, d1 * b.x + Vector3.UP * b.y, d0 * b.x + Vector3.UP * b.y]
			var n0 := d0 * slope.x + Vector3.UP * slope.y
			var n1 := d1 * slope.x + Vector3.UP * slope.y
			_quad(xform, pts, Vector3.ZERO, c, metal, rough, [n0, n1, n1, n0])


## Rod between two points.
func rod(from: Vector3, to: Vector3, radius: float, color: Color, metal := 0.0, rough := 0.6, sides := 8) -> void:
	var y := (to - from).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	lathe([Vector2(0, 0), Vector2(radius, 0), Vector2(radius, from.distance_to(to)), Vector2(0, from.distance_to(to))], Transform3D(Basis(x, y, x.cross(y)), from), color, metal, rough, sides)


# ---------------------------------------------------------------- output

func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for name: String in _groups:
		var g: Dictionary = _groups[name]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g.verts
		arrays[Mesh.ARRAY_NORMAL] = g.normals
		arrays[Mesh.ARRAY_COLOR] = g.colors
		arrays[Mesh.ARRAY_TEX_UV] = g.uvs
		arrays[Mesh.ARRAY_INDEX] = g.indices
		var flags := 0
		if name == PROP:
			arrays[Mesh.ARRAY_TEX_UV2] = g.uvs2
			arrays[Mesh.ARRAY_CUSTOM0] = g.custom
			flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		else:
			arrays[Mesh.ARRAY_TANGENT] = g.tangents
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, load("res://assets/materials/%s.tres" % name))
	return mesh


func instance(parent: Node3D, pos := Vector3.ZERO, far := 90.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = commit()
	mi.position = pos
	mi.visibility_range_end = far
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- internals

func _group(name: String) -> Dictionary:
	if not _groups.has(name):
		_groups[name] = {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(), "uvs": PackedVector2Array(),
				"uvs2": PackedVector2Array(), "custom": PackedFloat32Array(), "tangents": PackedFloat32Array(), "indices": PackedInt32Array()}
	return _groups[name]


func _vertex(g: Dictionary, xform: Transform3D, p: Vector3, n: Vector3, uv: Vector2, color: Color, tangent: Vector3) -> void:
	var x := at * xform
	g.verts.append(x * p)
	g.normals.append((x.basis * n).normalized())
	var t := (x.basis * tangent).normalized()
	g.tangents.append_array([t.x, t.y, t.z, 1.0])
	g.uvs.append(uv)
	g.colors.append(color)


## Box whose texture coordinates come from `uv_of(point, face axis)`.
func _textured(size: Vector3, xform: Transform3D, material: String, tint: Color, uv_of: Callable) -> void:
	var g := _group(material)
	var h := size * 0.5
	for a in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		u[(a + 1) % 3] = h[(a + 1) % 3]
		v[(a + 2) % 3] = h[(a + 2) % 3]
		for s: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[a] = s
			var base: int = g.verts.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := n * h[a] + u * q.x + v * q.y
				_vertex(g, xform, p, n, uv_of.call(p, a), tint, u.normalized())
			g.indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2] if s > 0.0 else [base, base + 1, base + 2, base, base + 2, base + 3])


func _quad(xform: Transform3D, p: Array, n: Vector3, color: Color, metal: float, rough: float, normals := []) -> void:
	var g := _group(PROP)
	var base: int = g.verts.size()
	for i in 4:
		_prop_vertex(g, xform, p[i], normals[i] if normals else n, color, metal, rough)
	var facing: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if facing.length_squared() < 1e-14:
		facing = (p[2] - p[0]).cross(p[3] - p[0])
	var out: Vector3 = normals[0] if normals else n
	g.indices.append_array([base, base + 2, base + 1, base, base + 3, base + 2] if facing.dot(out) > 0.0 else [base, base + 1, base + 2, base, base + 2, base + 3])


func _triangle(xform: Transform3D, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color, metal: float, rough: float) -> void:
	var g := _group(PROP)
	var base: int = g.verts.size()
	for p: Vector3 in [a, b, c]:
		_prop_vertex(g, xform, p, n, color, metal, rough)
	g.indices.append_array([base, base + 2, base + 1] if (b - a).cross(c - a).dot(n) > 0.0 else [base, base + 1, base + 2])


## Vertex layout of prop.gdshader: colour + metal, rest position, (shade, roughness, light, tintable).
func _prop_vertex(g: Dictionary, xform: Transform3D, p: Vector3, n: Vector3, color: Color, metal: float, rough: float) -> void:
	var x := at * xform
	var q := x * p
	g.verts.append(q)
	g.normals.append((x.basis * n).normalized())
	g.colors.append(Color(color.r, color.g, color.b, metal))
	g.uvs.append(Vector2(q.x, q.y))
	g.uvs2.append(Vector2(q.z, 0))
	g.custom.append_array([1.0, rough, 0.0, 0.0])
