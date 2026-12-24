## Washing on a line, a flag on a pole, a tarp over a gap. Hung up once and never taken down.
class_name Cloth

const TONES: Array[Color] = [Color(0.72, 0.7, 0.64), Color(0.36, 0.13, 0.12), Color(0.17, 0.24, 0.36), Color(0.52, 0.44, 0.26), Color(0.22, 0.32, 0.24), Color(0.6, 0.58, 0.55)]
const FAR := 60.0

static var _look: ShaderMaterial
static var _meshes := {}


## `kind`: "line" (along X, `length` metres), "flag" (from the origin along +X) or "tarp" (hangs from the origin).
static func create(kind: String, length: float) -> MeshInstance3D:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://assets/shaders/cloth.gdshader")
	var key := "%s%.1f" % [kind, length]
	if not _meshes.has(key):
		_meshes[key] = _make(kind, length)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.visibility_range_end = FAR
	return mi


static func _make(kind: String, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + int(length * 10.0)
	match kind:
		"flag":
			_piece(st, Vector2(0, 0), Vector2(length, length * 0.6), Color(0.5, 0.42, 0.2), Color(0.16, 0.24, 0.18), true)
		"tarp":
			_piece(st, Vector2(-length * 0.5, 0), Vector2(length, 1.9), Color(0.1, 0.2, 0.32), Color(0.1, 0.18, 0.28), false)
		_:
			var x := -length * 0.5 + 0.2
			var i := rng.randi() % 5
			while x < length * 0.5 - 0.7:
				var tone := TONES[(i * 5 + 1) % TONES.size()]
				var y := -length * 0.03 * (1.0 - pow(2.0 * x / length, 2.0))       # the line sags
				match i % 5:
					0:                 # sheet
						_piece(st, Vector2(x, y), Vector2(1.25, 1.15), tone, tone, false)
						x += 1.4
					1:                 # shirt with its sleeves
						_piece(st, Vector2(x + 0.14, y), Vector2(0.44, 0.66), tone, tone, false)
						_piece(st, Vector2(x, y - 0.03), Vector2(0.16, 0.42), tone, tone, false)
						_piece(st, Vector2(x + 0.56, y - 0.03), Vector2(0.16, 0.42), tone, tone, false)
						x += 0.88
					2:                 # trousers
						_piece(st, Vector2(x, y), Vector2(0.4, 0.3), tone, tone, false)
						_piece(st, Vector2(x, y - 0.3), Vector2(0.185, 0.72), tone, tone, false)
						_piece(st, Vector2(x + 0.215, y - 0.3), Vector2(0.185, 0.72), tone, tone, false)
						x += 0.6
					3:                 # towel
						_piece(st, Vector2(x, y), Vector2(0.5, 0.85), tone, tone * 0.8, false)
						x += 0.66
					_:                 # two socks
						_piece(st, Vector2(x, y), Vector2(0.1, 0.3), tone, tone, false)
						_piece(st, Vector2(x + 0.18, y), Vector2(0.1, 0.27), tone, tone, false)
						x += 0.46
				i += 1
				if rng.randf() < 0.22:
					x += 0.7           # somebody took this one with them
	st.set_material(_look)
	return st.commit()


## A piece of cloth hanging from its top edge (or its left one), fine enough to ripple.
static func _piece(st: SurfaceTool, at: Vector2, size: Vector2, a: Color, b: Color, by_side: bool) -> void:
	var nx := clampi(ceili(size.x / 0.16), 1, 8)
	var ny := clampi(ceili(size.y / 0.2), 1, 7)
	for i in nx:
		for j in ny:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := Vector2(float(i + c.x) / nx, float(j + c.y) / ny)
				var tone := a if u.x < 0.5 or not by_side else b
				st.set_color(Color(tone, u.x if by_side else u.y))
				st.set_uv(u)
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(at.x + u.x * size.x, at.y - u.y * size.y, 0.0))
