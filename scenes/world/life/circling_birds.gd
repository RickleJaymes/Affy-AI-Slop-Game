## Big birds high over the places where many people died. By day only.
class_name CirclingBirds
extends Node3D

const COUNT := 5

var _birds := MultiMeshInstance3D.new()
var _clock: DayNight


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = CrowFlock.winged()
	mm.instance_count = COUNT
	for i in COUNT:
		var a := TAU * i / COUNT + sin(i * 4.0)
		var at := Vector3(cos(a) * (9.0 + i * 2.2), i * 1.7, sin(a) * (9.0 + i * 2.2))
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(Vector3(sin(a), 0, -cos(a))).rotated(Vector3(sin(a), 0, -cos(a)), 0.25).scaled(Vector3.ONE * 2.6), at))
	_birds.multimesh = mm
	_birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_birds.visibility_range_end = 150.0
	add_child(_birds)


func _process(delta: float) -> void:
	if _clock == null:
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
		return
	_birds.visible = _clock.darkness < 0.6
	rotation.y -= delta * 0.16
