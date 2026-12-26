## Third-person orbit camera: right behind the player and a little above, so the crosshair is clear of the head.
## Aiming brings it down over a shoulder.
## Tree: CameraRig (yaw) → Pitch → CameraMount (moved by the arm) → Camera3D (bob/roll applied locally).
## Every frame a small ball is swept from the head to the shoulder, up, and back, so the camera
## never enters a wall. Where the shoulder has no room the view rises and looks over the head
## instead, and the body dissolves when it stands in the way: the crosshair is always free.
class_name CameraRig
extends Node3D

const CAR_ARM := 5.2                ## metres behind the roof of a car

@export_group("Follow")
@export var height_standing := 1.6
@export var height_crouched := 1.05
@export var follow_sharpness := 20.0      ## horizontal follow (lower = more lag)
@export var follow_sharpness_y := 12.0    ## vertical follow, softer for jumps/landing
@export var pitch_min_deg := -70.0
@export var pitch_max_deg := 60.0

@export_group("Arm")
@export var arm_length := 3.5
@export var arm_length_aim := 1.6
@export var shoulder_offset := 0.0
@export var shoulder_offset_aim := 0.72
@export var arm_sharpness := 10.0
@export var over_head := 0.6          ## how far above the head it turns when it isn't over a shoulder: behind the back, or where a wall takes the room
@export var ball := 0.2               ## size of the ball that feels for walls

@export_group("FOV")
@export var aim_fov_mult := 0.68
@export var sprint_fov_add := 6.0
@export var fov_sharpness := 9.0

@export_group("Feel")
@export var bob_frequency := 1.75   ## radians of bob phase per meter travelled
@export var bob_amount := 0.03
@export var roll_from_strafe := 0.012
@export var roll_from_look := 0.0006
@export var max_roll_deg := 2.5
@export var land_kick := 0.03       ## camera dip per m/s of landing speed

@onready var pitch_node: Node3D = $Pitch
@onready var mount: Node3D = $Pitch/CameraMount
@onready var camera: Camera3D = $Pitch/CameraMount/Camera3D

var yaw := 0.0
var pitch := 0.0
var shoulder_side := 1.0   ## +1 right shoulder, -1 left
var scope := 0.0           ## 0..1, eye at the scope of a sniper rifle

var _player: Player
var _shoulder := 0.0       ## signed, smoothed shoulder offset, as if there were no walls
var _back := 3.5           ## the same for the distance behind
var _side_share := 1.0     ## how much of that the walls leave, smoothed
var _back_share := 1.0
var _rise := 0.0
var _see_through := 0.0
var _feeler := PhysicsShapeQueryParameters3D.new()
var _bob_phase := 0.0
var _bob_weight := 0.0
var _land_offset := 0.0
var _land_velocity := 0.0
var _look_delta := Vector2.ZERO
var _roll := 0.0
var _recoil_vel := Vector2.ZERO     ## (pitch, yaw) rad/s still being applied from recent shots
var _recoil_to_recover := 0.0       ## pitch that will drift back down after firing stops
var _since_shot := 10.0
var _punch := 0.0                   ## camera pushed back on each shot (spring)
var _punch_vel := 0.0
var _since_look := 10.0             ## since the mouse was moved
var _car_yaw := 0.0
var _watched: Player                ## a friend to look at instead, while the player is out


func _ready() -> void:
	_player = get_parent() as Player
	top_level = true
	# Moved every rendered frame from the player's interpolated transform, so no interpolation here.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shape := SphereShape3D.new()
	shape.radius = ball
	_feeler.shape = shape
	_feeler.collision_mask = Layers.WORLD | Layers.STRUCTURE
	_feeler.exclude = [_player.get_rid()]
	if _player is Teammate:
		return
	yaw = _player.global_rotation.y
	global_position = _player.global_position + Vector3.UP * height_standing
	_shoulder = shoulder_offset
	camera.fov = Settings.get_value("fov")
	Events.player_landed.connect(_on_player_landed)


func _unhandled_input(event: InputEvent) -> void:
	if not _player.can_look() and _watched == null:
		return
	if event is InputEventMouseMotion:
		_since_look = 0.0
		var sens: float = Settings.get_value("mouse_sensitivity") * 0.01
		if _player.is_aiming:
			sens *= Settings.get_value("ads_sensitivity") * lerpf(1.0, 0.42, scope)
		var invert := -1.0 if Settings.get_value("invert_y") else 1.0
		yaw = wrapf(yaw - event.relative.x * sens, -PI, PI)
		var pitch_delta: float = -event.relative.y * sens * invert
		pitch = clampf(pitch + pitch_delta, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))
		# Pulling down against recoil counts as recovery, so the view never over-corrects.
		if pitch_delta < 0.0:
			_recoil_to_recover = maxf(_recoil_to_recover + pitch_delta, 0.0)
		_look_delta += event.relative
	elif event.is_action_pressed("shoulder_swap") or (_player.is_aiming and event.is_action_pressed("aim_shoulder")):
		shoulder_side = -shoulder_side


func _process(delta: float) -> void:
	_update_scope(delta)
	if _player.vehicle:
		_chase(delta)
		return
	_follow(delta)
	_update_recoil(delta)
	rotation = Vector3(0.0, yaw, 0.0)
	pitch_node.rotation.x = pitch
	_update_arm(delta)
	_update_fov(delta)
	_update_feel(delta)
	_clear_view(delta)


# ---------------------------------------------------------------- behind a car

func board(car: Vehicle) -> void:
	_feeler.exclude = [_player.get_rid(), car.get_rid()]
	_car_yaw = car.global_rotation.y
	_back = _back * _back_share
	_since_look = 1.0
	_roll = 0.0
	_player.model.see_through(0.0)


func unboard() -> void:
	_feeler.exclude = [_player.get_rid()]
	_back = CAR_ARM * 0.6
	_back_share = 1.0
	pitch = clampf(pitch, -0.35, 0.2)


## A knock that isn't recoil: the view jumps and settles again.
func jolt(strength: float) -> void:
	_land_velocity -= strength
	_punch_vel += strength * 1.5


## Hangs behind the car. Turns with it, unless the mouse was moved a moment ago.
func _chase(delta: float) -> void:
	var car := _player.vehicle
	var seat := car.get_global_transform_interpolated()
	var target := seat.origin + Vector3.UP * (car.data.size.y + 0.35)
	global_position = global_position.lerp(target, 1.0 - exp(-(26.0 if _back > CAR_ARM * 0.7 else 9.0) * delta))
	var speed := car.forward_speed()
	var turned := angle_difference(_car_yaw, seat.basis.get_euler().y)
	_car_yaw = seat.basis.get_euler().y
	_since_look += delta
	var pull := smoothstep(0.7, 1.8, _since_look) * clampf(absf(speed) / 5.0, 0.0, 1.0)
	yaw = wrapf(yaw + turned * 0.6 * pull, -PI, PI)
	if speed > -2.0:
		yaw = lerp_angle(yaw, _car_yaw, 1.0 - exp(-2.8 * pull * delta))
		pitch = lerpf(pitch, -0.17, 1.0 - exp(-2.0 * pull * delta))
	_update_recoil(delta)
	rotation = Vector3(0.0, yaw, 0.0)
	pitch_node.rotation.x = pitch
	var pace := clampf(absf(speed) / 24.0, 0.0, 1.0)
	_back = lerpf(_back, CAR_ARM + car.data.size.z * 0.2 + pace * 0.9, 1.0 - exp(-5.0 * delta))
	_shoulder = lerpf(_shoulder, 0.0, 1.0 - exp(-6.0 * delta))
	var axes := pitch_node.global_basis
	var at := global_position + axes.x * _shoulder
	_back_share = _ease_out(_back_share, _free(at, axes.z * _back), delta)
	mount.global_position = at + axes.z * _back * _back_share
	camera.fov = lerpf(camera.fov, float(Settings.get_value("fov")) + pace * pace * 12.0, 1.0 - exp(-4.0 * delta))
	var land := Spring.step(_land_offset, _land_velocity, 140.0, 13.0, delta)
	_land_offset = land.x
	_land_velocity = land.y
	camera.position = Vector3(0.0, _land_offset, _punch * 0.06)
	_roll = lerpf(_roll, clampf(-turned / maxf(delta, 0.001) * pace * 0.02, -0.04, 0.04), 1.0 - exp(-4.0 * delta))
	camera.rotation.z = _roll if Settings.get_value("head_bob") else 0.0


## Kicks the view by the given radians over a few frames. `recovery` (0..1) is the share of
## the vertical kick that drifts back once firing stops.
func add_recoil(pitch_kick: float, yaw_kick: float, recovery := 0.6) -> void:
	_recoil_vel += Vector2(pitch_kick, yaw_kick) * 20.0
	_recoil_to_recover += maxf(pitch_kick, 0.0) * recovery
	_since_shot = 0.0
	_punch_vel += 0.9 * clampf(absf(pitch_kick) * 60.0, 0.3, 1.5)


func _update_recoil(delta: float) -> void:
	var step := _recoil_vel * delta
	pitch = clampf(pitch + step.x, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))
	yaw = wrapf(yaw + step.y, -PI, PI)
	_recoil_vel *= exp(-20.0 * delta)
	_since_shot += delta
	if _since_shot > 0.12 and _recoil_to_recover > 0.0:
		var back := _recoil_to_recover * (1.0 - exp(-7.0 * delta))
		pitch -= back
		_recoil_to_recover -= back
	var punch := Spring.step(_punch, _punch_vel, 260.0, 22.0, delta)
	_punch = punch.x
	_punch_vel = punch.y


## How hard the last shot is still pushing, for the scope's shadow.
func punch() -> float:
	return _punch


## Ray from the screen center. Used for aiming weapons (M2).
func get_aim_ray() -> Dictionary:
	var origin := camera.global_position
	var dir := -camera.global_basis.z
	return {"origin": origin, "direction": dir}


## Looks over a friend's shoulder; null = back to the player.
func watch(friend: Player) -> void:
	_watched = friend


func _subject() -> Player:
	return _watched if is_instance_valid(_watched) else _player


func _follow(delta: float) -> void:
	var height := lerpf(height_standing, height_crouched, _subject().crouch_amount)
	var target := _subject().get_global_transform_interpolated().origin + Vector3.UP * height
	var pos := global_position
	var t_xz := 1.0 - exp(-follow_sharpness * delta)
	var t_y := 1.0 - exp(-follow_sharpness_y * delta)
	pos.x = lerpf(pos.x, target.x, t_xz)
	pos.z = lerpf(pos.z, target.z, t_xz)
	pos.y = lerpf(pos.y, target.y, t_y)
	global_position = pos


## The view moves up to the eye before the scope opens, then the body is out of the way.
func _update_scope(delta: float) -> void:
	var w := _player.weapons
	var on := _player.is_aiming and w.current != null and w.current.scope and w.state == WeaponHolder.State.READY
	scope = move_toward(scope, 1.0 if on else 0.0, delta * (5.0 if on else 9.0))
	_player.model.visible = scope < 0.75 and not _player.model_hidden


func _update_arm(delta: float) -> void:
	var t := 1.0 - exp(-arm_sharpness * (1.0 + scope) * delta)
	var aiming := _player.is_aiming
	_shoulder = lerpf(_shoulder, (shoulder_offset_aim if aiming else shoulder_offset) * shoulder_side * lerpf(1.0, 0.25, scope), t)
	_back = lerpf(_back, (arm_length_aim if aiming else arm_length) * (1.0 - scope), t)
	var axes := pitch_node.global_basis
	if _player.hidden_in and not is_instance_valid(_watched):         # one's own eyes, through the gap
		_shoulder = 0.0
		_back = 0.0
		_back_share = 0.0
		mount.global_position = _player.global_position + Vector3.UP * _player.hidden_in.eyes - Vector3(sin(yaw), 0, cos(yaw)) * 0.1
		return

	# The rig trails behind the player, so it may be cutting a corner: start from the head itself.
	var head := _subject().get_global_transform_interpolated().origin
	head.y = global_position.y
	var start := head + (global_position - head) * _free(head, global_position - head)
	var wide := absf(_shoulder)
	_side_share = _ease_out(_side_share, _free(start, axes.x * _shoulder), delta)
	var at := start + axes.x * _shoulder * _side_share
	var tight := (1.0 - smoothstep(0.15, 0.6, wide * _side_share)) * (1.0 - scope)
	_rise = lerpf(_rise, over_head * tight, 1.0 - exp(-9.0 * delta))
	at += Vector3.UP * _rise * _free(at, Vector3.UP * _rise)
	_back_share = _ease_out(_back_share, _free(at, axes.z * _back), delta)
	mount.global_position = at + axes.z * _back * _back_share


## Share of the way the ball can go before it touches something.
func _free(from: Vector3, way: Vector3) -> float:
	if way.length_squared() < 1e-6:
		return 1.0
	_feeler.transform = Transform3D(Basis.IDENTITY, from)
	_feeler.motion = way
	return get_world_3d().direct_space_state.cast_motion(_feeler)[0]


## In at once, a wall can't wait; out again gently, so posts and door frames don't make it jump.
func _ease_out(now: float, share: float, delta: float) -> float:
	return share if share <= now else minf(move_toward(lerpf(now, share, 1.0 - exp(-7.0 * delta)), 1.0, delta * 0.2), share)


## The body gives way while the middle of the picture would only show its back.
func _clear_view(delta: float) -> void:
	var eye := camera.global_position
	var feet := _player.get_global_transform_interpolated().origin
	var tall := lerpf(1.8, 1.25, _player.crouch_amount)
	var near := Geometry3D.get_closest_points_between_segments(eye, eye - camera.global_basis.z * 5.0, feet, feet + Vector3.UP * tall)
	var gap := near[0].distance_to(near[1])
	if not _player.is_aiming:            # right behind the player is where it belongs; only a wall pushes it into their back
		gap = Vector2(eye.x - feet.x, eye.z - feet.z).length() if eye.y < feet.y + tall + 0.3 else 1.0
	var target := 0.0 if scope > 0.0 else 0.92 * (1.0 - smoothstep(0.35, 0.6, gap))
	_see_through = lerpf(_see_through, target, 1.0 - exp(-12.0 * delta))
	_player.model.see_through(_see_through if _see_through > 0.01 else 0.0)


func _update_fov(delta: float) -> void:
	var target: float = Settings.get_value("fov")
	if _player.is_aiming:
		var w := _player.weapons.current
		target *= lerpf(aim_fov_mult, w.zoom, scope) if w and w.scope else aim_fov_mult
	elif _player.is_sprinting:
		target += sprint_fov_add
	camera.fov = lerpf(camera.fov, target, 1.0 - exp(-fov_sharpness * delta))


## Subtle head bob, strafe/look roll, landing dip and recoil recovery.
func _update_feel(delta: float) -> void:
	var speed := _player.get_horizontal_speed()
	var bob_enabled: bool = Settings.get_value("head_bob")
	var target_weight := 0.0
	if bob_enabled and _player.is_on_floor():
		target_weight = clampf(speed / _player.sprint_speed, 0.0, 1.0) * (0.35 if _player.is_aiming else 1.0)
	_bob_weight = lerpf(_bob_weight, target_weight, 1.0 - exp(-8.0 * delta))
	_bob_phase = fmod(_bob_phase + speed * bob_frequency * delta, TAU * 2.0)
	var bob := Vector3(cos(_bob_phase) * 0.6, sin(_bob_phase * 2.0), 0.0) * bob_amount * _bob_weight

	# Damped spring for the landing dip.
	var land := Spring.step(_land_offset, _land_velocity, 140.0, 16.0, delta)
	_land_offset = land.x
	_land_velocity = land.y

	camera.position = bob + Vector3(0.0, _land_offset, _punch * 0.06)

	# Roll from strafing and from horizontal mouse movement.
	var local_vel := _player.velocity.rotated(Vector3.UP, -yaw)
	var target_roll := -local_vel.x * roll_from_strafe - _look_delta.x * roll_from_look
	if not bob_enabled:
		target_roll = 0.0
	var max_roll := deg_to_rad(max_roll_deg)
	_roll = lerpf(_roll, clampf(target_roll, -max_roll, max_roll), 1.0 - exp(-6.0 * delta))
	camera.rotation.z = _roll
	_look_delta = Vector2.ZERO


func _on_player_landed(fall_speed: float) -> void:
	_land_velocity -= minf(fall_speed * land_kick, 0.35) * 8.0
