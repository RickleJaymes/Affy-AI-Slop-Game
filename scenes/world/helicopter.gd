## The way out. Flies in along an arc, sits down with its rotor turning, and leaves again.
class_name Helicopter
extends Node3D

signal landed

const ROTOR_HEIGHT := 3.42
const APPROACH := Vector3(-150, 60, 60)

var _rotor: MeshInstance3D
var _tail: MeshInstance3D
var _sound := AudioStreamPlayer3D.new()
var _light := SpotLight3D.new()
var _pad := Vector3.ZERO
var _t := 0.0
var _seconds := 0.0
var _mode := 0                    # 0 waiting, 1 arriving, 2 on the ground, 3 leaving


func _ready() -> void:
	var body := MeshInstance3D.new()
	body.mesh = preload("res://assets/models/helicopter.res")
	body.material_override = preload("res://assets/materials/vehicle.tres")
	body.set_instance_shader_parameter("tint", Color(0.16, 0.19, 0.12))
	add_child(body)
	_rotor = _blades(5.6, 0.34, 4)
	_rotor.position = Vector3(0, ROTOR_HEIGHT, 0.35)
	_tail = _blades(0.95, 0.13, 3)
	_tail.position = Vector3(0.2, 3.3, 7.1)
	_tail.rotation.z = PI * 0.5
	_sound.stream = preload("res://assets/audio/generated/rotor.wav")
	_sound.bus = AudioManager.EFFECTS
	_sound.unit_size = 26.0
	_sound.max_distance = 420.0
	_sound.finished.connect(_sound.play)
	add_child(_sound)
	_light.position = Vector3(0, 0.8, -2.4)
	_light.rotation.x = -1.0
	_light.light_energy = 26.0
	_light.light_color = Color(0.86, 0.92, 1.0)
	_light.spot_range = 70.0
	_light.spot_angle = 20.0
	_light.light_volumetric_fog_energy = 3.0
	add_child(_light)
	visible = false


func arrive(pad: Vector3, seconds: float) -> void:
	_pad = pad
	_seconds = seconds
	_t = 0.0
	_mode = 1
	visible = true
	_sound.play()


func leave(seconds: float) -> void:
	_seconds = seconds
	_t = 0.0
	_mode = 3


func _physics_process(delta: float) -> void:
	if _mode == 0:
		return
	_rotor.rotation.y += delta * 27.0
	_tail.rotate_object_local(Vector3.UP, delta * 41.0)
	if _mode == 2:
		return
	_t = minf(_t + delta / _seconds, 1.0)
	var u := 1.0 - _t if _mode == 1 else _t
	# Along the arc: far out and high at u = 1, on the pad at 0; the last metres straight down.
	var out := smoothstep(0.12, 1.0, u)
	var from := APPROACH if _mode == 1 else APPROACH * Vector3(-1, 1.2, -1)
	global_position = _pad + Vector3(from.x * out, 9.0 * smoothstep(0.0, 0.18, u) + from.y * out * out, from.z * out)
	var heading := atan2(from.x, from.z) if _mode == 1 else atan2(-from.x, -from.z)
	rotation = Vector3(lerpf(0.0, -0.2, out) if _mode == 3 else lerpf(0.0, 0.16, sin(out * PI)), lerp_angle(0.0, heading, smoothstep(0.05, 0.4, u)), sin(_t * 9.0) * 0.03 * minf(u * 4.0, 1.0))
	if _t >= 1.0:
		if _mode == 1:
			_mode = 2
			landed.emit()
		else:
			_mode = 0
			visible = false
			_sound.stop()


func _blades(length: float, width: float, count: int) -> MeshInstance3D:
	var k := MeshKit.new()
	var dark := Color(0.05, 0.052, 0.055)
	for i in count:
		var turn := Basis(Vector3.UP, TAU * i / count)
		k.block(Vector3(length, 0.03, width), Transform3D(turn, turn * Vector3(length * 0.5, 0, 0)), dark, 0.3, 0.5, 0.008)
		k.block(Vector3(length * 0.09, 0.034, width), Transform3D(turn, turn * Vector3(length * 0.94, 0, 0)), Color(0.75, 0.55, 0.1), 0.0, 0.6, 0.008)
	k.rod(Vector3(0, -0.35, 0), Vector3(0, 0.12, 0), width * 0.45, dark, 0.7, 0.4, 10)
	return k.instance(self, Vector3.ZERO, 400.0)
