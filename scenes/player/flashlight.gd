## Shoulder lamp that points where the camera looks. Makes the player easier to see at night.
class_name Flashlight
extends Node3D

const CLICK := preload("res://assets/audio/generated/mag_out.wav")

const FAR := 22.0                 ## energy when it lights something far away
const NEAR := 6.0                 ## and right in front, where full power would bleach everything

var on := false

var _player: Player
var _lamp: SpotLight3D
var _spill: SpotLight3D
var _reach := 14.0                # distance to what the beam falls on


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_lamp = _beam(34.0, 22.0, FAR)
	_lamp.shadow_enabled = not _player is Teammate       # one more shadow for every friend would cost too much
	_lamp.shadow_blur = 1.5
	_lamp.light_volumetric_fog_energy = 0.7
	_spill = _beam(13.0, 52.0, 5.0)
	_spill.light_volumetric_fog_energy = 0.0
	# Light coming back from walls and ground, so the surroundings aren't pitch black.
	var bounce := OmniLight3D.new()
	bounce.light_color = Color(1.0, 0.93, 0.82)
	bounce.light_energy = 0.55
	bounce.omni_range = 9.0
	bounce.omni_attenuation = 0.7
	bounce.light_specular = 0.0
	bounce.light_volumetric_fog_energy = 0.0
	bounce.position = Vector3(0, 0.9, 1.2)
	add_child(bounce)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight") and _player.has_control():
		set_on(not on)
		AudioManager.play_2d(CLICK, -14.0, 0.1)


func set_on(value: bool) -> void:
	on = value
	visible = value


func _process(delta: float) -> void:
	if not on:
		return
	var rig := _player.camera_rig
	var look := Basis.from_euler(Vector3(rig.pitch, rig.yaw, 0.0))
	var chest := _player.get_global_transform_interpolated().origin + Vector3.UP * lerpf(1.5, 1.05, _player.crouch_amount)
	# In front of the body, so the player's own shadow doesn't fill the beam.
	global_transform = Transform3D(look, chest + look * Vector3(0.16 * rig.shoulder_side, 0.05, -0.42))
	# Aim at what the crosshair is on rather than parallel to it.
	var target := rig.camera.global_position - rig.camera.global_basis.z * 14.0
	if target.distance_squared_to(global_position) > 1.0:
		global_basis = Basis.looking_at(target - global_position)
	_adapt(delta)


## Less light on what is close, like eyes getting used to it.
func _adapt(delta: float) -> void:
	var ahead := PhysicsRayQueryParameters3D.create(global_position, global_position - global_basis.z * 16.0,
			Layers.WORLD | Layers.STRUCTURE)
	var hit := get_world_3d().direct_space_state.intersect_ray(ahead)
	_reach = lerpf(_reach, 16.0 if hit.is_empty() else global_position.distance_to(hit.position), 1.0 - exp(-10.0 * delta))
	_lamp.light_energy = lerpf(NEAR, FAR, smoothstep(1.5, 15.0, _reach))
	_spill.light_energy = lerpf(1.6, 4.5, smoothstep(1.5, 10.0, _reach))


func _beam(reach: float, angle: float, energy: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.95, 0.84)
	l.light_energy = energy
	l.spot_range = reach
	l.light_specular = 0.25
	l.spot_angle = angle
	l.spot_angle_attenuation = 0.7
	l.spot_attenuation = 0.55
	add_child(l)
	return l
