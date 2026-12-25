## Shows whose side a hacked zombie is on: a prompt over its head and a ring around its feet, on every
## computer. Goes out with a spark when the zombie does.
class_name HackMark
extends Node3D

const COLOR := Color(0.3, 0.95, 0.72)
const PICTURE := preload("res://assets/ui/glyphs/terminal.png")
const CRASH := preload("res://assets/audio/generated/hack_crash.wav")

var _z: Zombie
var _sign := Sprite3D.new()
var _ring := MeshInstance3D.new()
var _age := 0.0


static func put(z: Zombie) -> void:
	for n in z.get_children():
		if n is HackMark:
			return
	var m := HackMark.new()
	m._z = z
	z.add_child(m)


func _ready() -> void:
	_sign.texture = PICTURE
	_sign.pixel_size = 0.34 / PICTURE.get_width()
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.modulate = COLOR
	_sign.shaded = false
	_sign.position.y = 2.15 * _z.data.height_scale
	add_child(_sign)
	_ring.mesh = SkillFx.ring_mesh()
	_ring.rotation.x = -PI * 0.5
	_ring.position.y = 0.07
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.scale = Vector3.ONE * 1.5
	_ring.set_instance_shader_parameter("tint", COLOR)
	add_child(_ring)


func _process(delta: float) -> void:
	_age += delta
	_sign.visible = fmod(_age, 0.9) < 0.72           # like a cursor
	_ring.set_instance_shader_parameter("fade", 0.45 + 0.15 * sin(_age * 7.0))
	if _z.state_id == &"hacked":
		return
	var at := _z.global_position + Vector3.UP * 1.2
	var stage := _z.get_parent()
	SkillFx.ring(stage, _z.global_position + Vector3.UP * 0.12, Zombie.CRASH_REACH, COLOR, 0.4)
	for i in 3:
		SkillFx.spark(stage, at, at + Vector3(randf_range(-1.6, 1.6), randf_range(-0.9, 1.0), randf_range(-1.6, 1.6)))
	AudioManager.play_3d(CRASH, at, -2.0, 0.08, 9.0, 60.0)
	set_process(false)
	queue_free()
