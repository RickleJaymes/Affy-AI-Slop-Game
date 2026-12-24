## A friend's skill at work, for everybody to see: a ring in their colour around the feet as long as it lasts,
## and dust or sparks off the heels when they run.
class_name SkillAura
extends Node3D

const TRAIL_EVERY := 0.14

var _mate: Teammate
var _ring := MeshInstance3D.new()
var _trail := 0.0
var _age := 0.0
var _left := 0.0


static func on(mate: Teammate, seconds: float) -> SkillAura:
	var a := SkillAura.new()
	a._mate = mate
	a._left = seconds + 1.0                  # in case the word that it is over gets lost
	mate.add_child(a)
	return a


func _ready() -> void:
	_ring.mesh = SkillFx.ring_mesh()
	_ring.rotation.x = -PI * 0.5
	_ring.position.y = 0.06
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.set_instance_shader_parameter("tint", _mate.role.data.color)
	add_child(_ring)


func _process(delta: float) -> void:
	_age += delta
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	visible = not _mate.downed and _mate.vehicle == null
	_ring.scale = Vector3.ONE * (1.9 + 0.18 * sin(_age * 6.0))
	_ring.set_instance_shader_parameter("fade", 0.55 + 0.2 * sin(_age * 6.0))
	_trail -= delta
	if _trail <= 0.0 and visible and _mate.get_horizontal_speed() > 4.5:
		_trail = TRAIL_EVERY
		SkillFx.dust(_mate.get_parent(), _mate.global_position, 0.45)
