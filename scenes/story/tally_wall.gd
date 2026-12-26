## The count on the back wall of the hardware store: hundreds of old marks, and the ones that matter in front.
class_name TallyWall
extends Node3D

const OLD := 340

var _marks := MultiMeshInstance3D.new()


func _ready() -> void:
	var stroke := QuadMesh.new()
	stroke.size = Vector2(0.014, 0.12)
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.roughness = 1.0
	stroke.material = look
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = stroke
	_marks.multimesh = mm
	_marks.visibility_range_end = 30.0
	_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marks)


func show_count(count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4700
	var mm := _marks.multimesh
	mm.instance_count = OLD + count
	for i in OLD:
		_stroke(mm, i, i, Vector2(rng.randf_range(-4.6, 6.6), rng.randf_range(-1.1, 1.2)).snapped(Vector2(0.24, 0.17)), rng, Color(0.55, 0.52, 0.47) * rng.randf_range(0.45, 0.8), 0.85)
	for i in count:
		_stroke(mm, OLD + i, i, Vector2(-0.95 + (i / 5) % 8 * 0.27, 0.36 - (i / 40) * 0.24), rng, Color(0.93, 0.9, 0.84), 1.25)


## Four upright and one across.
func _stroke(mm: MultiMesh, at: int, i: int, corner: Vector2, rng: RandomNumberGenerator, color: Color, tall: float) -> void:
	var n := i % 5
	var b := Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08) if n < 4 else 1.1).scaled(Vector3(1, tall * (1.0 if n < 4 else 1.35), 1))
	var p := corner + (Vector2(n * 0.04, 0) if n < 4 else Vector2(0.06, 0))
	mm.set_instance_transform(at, Transform3D(b, Vector3(p.x, p.y, 0.002 if tall < 1.0 else 0.004)))
	mm.set_instance_color(at, color)
