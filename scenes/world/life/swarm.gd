## A cloud of flies, fireflies or falling leaves. All of them share one mesh and one material.
class_name Swarm
extends MultiMeshInstance3D

## half size, colour, size, pace, falling, shine, seen from
const FLIES := [Vector3(0.55, 0.3, 0.55), Color(0.015, 0.015, 0.02), 0.014, 3.4, 0.0, 0.0, 16.0]
const FIREFLIES := [Vector3(7.0, 1.0, 7.0), Color(0.62, 0.8, 0.22), 0.045, 0.42, 0.0, 0.9, 45.0]
const LEAVES := [Vector3(4.5, 2.6, 4.5), Color(0.34, 0.19, 0.07), 0.075, 0.62, 1.0, 0.0, 40.0]
const COUNT := 18

static var _shared: MultiMesh


static func create(kind: Array) -> Swarm:
	var s := Swarm.new()
	if _shared == null:
		_shared = _make()
	s.multimesh = _shared
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.custom_aabb = AABB(-kind[0] - Vector3.ONE, (kind[0] + Vector3.ONE) * 2.0)
	s.visibility_range_end = kind[6]
	var names := ["room", "tint", "size", "pace", "fall", "shine"]
	for i in names.size():
		s.set_instance_shader_parameter(names[i], kind[i])
	return s


static func _make() -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/swarm.gdshader")
	quad.material = look
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in COUNT:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	return mm
