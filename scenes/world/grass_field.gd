## Grass around the camera: a grid of tiles that follows the view. Every tile draws the same
## tufts (one shared MultiMesh), turned so the repetition doesn't show; the shader hides tufts
## where the painted ground mask says there is a road or a house.
class_name GrassField
extends Node3D

const TILE := 8.0
const TUFTS := 520                 # per tile at full density
const WORLD_HALF := Town.GROUND * 0.5 - 2.0

var _near: MultiMesh
var _far: MultiMesh
var _tiles: Array[MultiMeshInstance3D] = []
var _material: ShaderMaterial
var _distance := 40.0
var _center := Vector2i(9999, 9999)
var _bare := {}                    # tiles without a blade, by cell


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material = ShaderMaterial.new()
	_material.shader = preload("res://assets/shaders/grass.gdshader")
	_material.set_shader_parameter("density_map", preload("res://assets/town/ground_mask.png"))
	_material.set_shader_parameter("world_size", Town.GROUND)
	_material.set_shader_parameter("clouds", preload("res://assets/textures/detail.png"))
	_find_bare()
	Graphics.changed.connect(_rebuild)
	_rebuild()


## Tiles that are all road or house would draw hundreds of tufts for nothing.
func _find_bare() -> void:
	var mask := (preload("res://assets/town/ground_mask.png") as Texture2D).get_image()
	if mask.is_compressed():
		mask.decompress()
	var half := ceili(Town.GROUND * 0.5 / TILE)
	var scale_ := mask.get_width() / Town.GROUND
	for x in range(-half, half):
		for z in range(-half, half):
			var grows := false
			for i in 121:           # every 0.8 m
				var p := Vector2(x + (i % 11) * 0.1, z + (i / 11) * 0.1) * TILE + Vector2.ONE * Town.GROUND * 0.5
				var at := Vector2i(p * scale_).clamp(Vector2i.ZERO, mask.get_size() - Vector2i.ONE)
				if mask.get_pixelv(at).g > 0.18:
					grows = true
					break
			if not grows:
				_bare[Vector2i(x, z)] = true


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := Vector2i(floori(cam.global_position.x / TILE), floori(cam.global_position.z / TILE))
	if c != _center:
		_center = c
		_arrange()


func _rebuild() -> void:
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	_distance = Graphics.preset.grass_distance
	_material.set_shader_parameter("fade_start", _distance * 0.62)
	_material.set_shader_parameter("fade_end", _distance)
	var count := int(TUFTS * Graphics.preset.grass_density)
	_near = _make_tile(_make_tuft(8, 2), count)
	_far = _make_tile(_make_tuft(4, 1), count)
	var reach := ceili(_distance / TILE)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var gap := Vector2(maxf(absf(x) - 1.0, 0.0), maxf(absf(z) - 1.0, 0.0)) * TILE
			if gap.length() > _distance:
				continue
			var mi := MultiMeshInstance3D.new()
			mi.set_meta("cell", Vector2i(x, z))
			mi.multimesh = _near if maxi(absi(x), absi(z)) <= 1 else _far
			mi.material_override = _material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-TILE * 0.55, -0.1, -TILE * 0.55), Vector3(TILE * 1.1, 1.2, TILE * 1.1))
			add_child(mi)
			_tiles.append(mi)
	_center = Vector2i(9999, 9999)


func _arrange() -> void:
	for mi in _tiles:
		var cell: Vector2i = _center + mi.get_meta("cell")
		mi.position = Vector3((cell.x + 0.5) * TILE, 0.0, (cell.y + 0.5) * TILE)
		mi.rotation.y = (absi(cell.x * 7 + cell.y * 13) % 4) * PI * 0.5
		mi.visible = maxf(absf(mi.position.x), absf(mi.position.z)) < WORLD_HALF and not _bare.has(cell)


func _make_tile(mesh: Mesh, count: int) -> MultiMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var s := rng.randf_range(0.75, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)),
				Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.5, 0.5)) * TILE))
	return mm


## A handful of bent blades. UV.y = height along the blade.
func _make_tuft(blades: int, segments: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for b in blades:
		var a := TAU * b / blades + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP)
		var root := out * rng.randf_range(0.02, 0.13)
		var tall := rng.randf_range(0.16, 0.38)
		var width := rng.randf_range(0.009, 0.015) * (1.0 if segments > 1 else 2.0)
		var bend := rng.randf_range(0.05, 0.2)
		var tint := Color(0.05, 0.085, 0.018).lerp(Color(0.105, 0.12, 0.035), rng.randf())
		for s in segments + 1:
			var t := float(s) / segments
			var p := root + Vector3.UP * tall * t + out * bend * t * t
			var w := width * (1.0 - t * 0.55)
			st.set_color(tint)
			st.set_normal(out)
			st.set_uv(Vector2(0, t * 0.9))
			st.add_vertex(p - side * w)
			st.set_color(tint)
			st.set_normal(out)
			st.set_uv(Vector2(1, t * 0.9))
			st.add_vertex(p + side * w)
		st.set_color(tint)
		st.set_normal(out)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(root + Vector3.UP * tall * 1.12 + out * bend * 1.2)
		for s in segments:
			var q := base + s * 2
			for i: int in [q, q + 1, q + 2, q + 1, q + 3, q + 2]:
				st.add_index(i)
		var last := base + segments * 2
		for i: int in [last, last + 1, last + 2]:
			st.add_index(i)
		base += segments * 2 + 3
	return st.commit()
