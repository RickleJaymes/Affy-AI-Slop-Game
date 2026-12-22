## Player controller: camera-relative movement with smooth acceleration, sprint (stamina),
## crouch (with ceiling check), jump (coyote time + input buffer).
class_name Player
extends CharacterBody3D

@export_group("Speeds")
@export var walk_speed := 3.6
@export var sprint_speed := 6.4
@export var crouch_speed := 1.9
@export var aim_speed := 2.5

@export_group("Acceleration")
@export var ground_accel := 10.0     ## higher = snappier start
@export var ground_decel := 13.0     ## higher = snappier stop
@export var air_accel := 2.0
@export var turn_sharpness := 12.0   ## how fast the body turns to face movement/aim

@export_group("Jump & Gravity")
@export var jump_velocity := 4.8
@export var fall_gravity_mult := 1.7 ## heavier fall = less floaty jumps
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.12

@export_group("Stamina Costs")
@export var sprint_cost := 16.0      ## per second
@export var jump_cost := 10.0

@export_group("Noise")
@export var sprint_noise := 11.0     ## radius zombies hear running footsteps in
@export var walk_noise := 4.0        ## crouch-walking is silent

@export_group("Crouch")
@export var stand_height := 1.8
@export var crouch_height := 1.15
@export var crouch_sharpness := 12.0

@onready var camera_rig: CameraRig = $CameraRig
@onready var model: SurvivorModel = $Model
@onready var stats: PlayerStats = $Stats
@onready var health: HealthComponent = $Health
@onready var weapons: WeaponHolder = $WeaponHolder
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var ceiling_check: ShapeCast3D = $CeilingCheck

## Lets automated tests drive the player without a captured mouse.
var input_override := false
var input_dir := Vector2.ZERO
var is_sprinting := false
var is_aiming := false
var crouching := false
## 0 = standing, 1 = fully crouched (smoothed, drives collider, camera and model).
var crouch_amount := 0.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _coyote := 0.0
var _jump_buffer := 0.0
var _was_on_floor := true
var _noise_timer := 0.0
var _last_vertical_speed := 0.0
var _capsule: CapsuleShape3D


func _ready() -> void:
	# Each player gets its own capsule so resizing it never touches a shared resource.
	_capsule = (collision.shape as CapsuleShape3D).duplicate()
	collision.shape = _capsule


func _physics_process(delta: float) -> void:
	_read_input()
	_update_crouch(delta)
	_apply_gravity(delta)
	_handle_jump(delta)
	_apply_movement(delta)
	_last_vertical_speed = velocity.y
	move_and_slide()
	_check_landing()
	_update_facing(delta)
	_emit_footstep_noise(delta)
	model.animate(delta, self)


## True when gameplay input should be read (mouse captured, or tests driving input).
func has_control() -> bool:
	if health.is_dead():
		return false
	return input_override or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Where shots are traced from (roughly the right shoulder height).
func get_shoulder_position() -> Vector3:
	return global_position + Vector3.UP * lerpf(1.45, 0.95, crouch_amount)


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _read_input() -> void:
	var captured := has_control()
	input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if captured else Vector2.ZERO
	is_aiming = captured and Input.is_action_pressed("aim")

	if captured and Input.is_action_just_pressed("crouch"):
		if crouching:
			_try_stand()
		else:
			crouching = true

	var wants_sprint := Input.is_action_pressed("sprint") and input_dir.length() > 0.2 and not is_aiming \
			and not weapons.blocks_sprint()
	is_sprinting = wants_sprint and not stats.exhausted and is_on_floor()
	if is_sprinting and crouching and not _try_stand():
		is_sprinting = false
	if is_sprinting and not stats.drain(sprint_cost * get_physics_process_delta_time()):
		is_sprinting = false


func _try_stand() -> bool:
	ceiling_check.force_shapecast_update()
	if ceiling_check.is_colliding():
		return false
	crouching = false
	return true


func _update_crouch(delta: float) -> void:
	var target := 1.0 if crouching else 0.0
	crouch_amount = lerpf(crouch_amount, target, 1.0 - exp(-crouch_sharpness * delta))
	_capsule.height = lerpf(stand_height, crouch_height, crouch_amount)
	collision.position.y = _capsule.height * 0.5


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		_coyote = coyote_time
		return
	_coyote -= delta
	var mult := fall_gravity_mult if velocity.y < 0.0 else 1.0
	velocity.y -= _gravity * mult * delta


func _handle_jump(delta: float) -> void:
	_jump_buffer -= delta
	if has_control() and Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	if _jump_buffer <= 0.0 or _coyote <= 0.0:
		return
	_jump_buffer = 0.0
	if crouching:
		_try_stand()   # jump while crouched = stand up
		return
	if stats.try_spend(jump_cost):
		velocity.y = jump_velocity
		_coyote = 0.0


func _apply_movement(delta: float) -> void:
	var speed := walk_speed
	if crouch_amount > 0.5:
		speed = crouch_speed
	elif is_aiming:
		speed = aim_speed * (weapons.current.aim_move_speed_mult if weapons.current else 1.0)
	elif is_sprinting:
		speed = sprint_speed

	# Movement is relative to where the camera looks (yaw only).
	var dir := (Basis(Vector3.UP, camera_rig.yaw) * Vector3(input_dir.x, 0.0, input_dir.y))
	var target := dir * speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate := air_accel
	if is_on_floor():
		rate = ground_accel if target.length() > horizontal.length() else ground_decel
	horizontal = horizontal.lerp(target, 1.0 - exp(-rate * delta))
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _check_landing() -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and _last_vertical_speed < -2.0:
		Events.player_landed.emit(-_last_vertical_speed)
	_was_on_floor = on_floor


## Body faces the camera while aiming or attacking, otherwise the direction of travel.
func _update_facing(delta: float) -> void:
	var target_yaw := model.rotation.y
	if is_aiming or weapons.combat_timer > 0.0:
		target_yaw = camera_rig.yaw
	elif get_horizontal_speed() > 0.4:
		target_yaw = atan2(-velocity.x, -velocity.z)
	model.rotation.y = lerp_angle(model.rotation.y, target_yaw, 1.0 - exp(-turn_sharpness * delta))


func _emit_footstep_noise(delta: float) -> void:
	_noise_timer -= delta
	if _noise_timer > 0.0 or not is_on_floor() or crouching or get_horizontal_speed() < 1.0:
		return
	_noise_timer = 0.4
	Events.noise_emitted.emit(global_position, sprint_noise if is_sprinting else walk_noise, self)
