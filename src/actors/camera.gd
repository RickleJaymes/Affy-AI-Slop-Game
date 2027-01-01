## Third person: close over the right shoulder, always clear of the walls. Two sweeps: from the head out to the shoulder, then back.
## Coming in is immediate, going out again takes a moment, so a corner never makes the picture jump.
class_name Follow
extends Camera3D

const SHOULDER := Vector3(0.62, 0.16, 0.0)       ## from the neck
const BACK := 2.45
const NECK := 1.5
const AIM_SHOULDER := Vector3(0.52, 0.12, 0.0)
const AIM_BACK := 1.3
const RADIUS := 0.22

var yaw := 0.0
var pitch := -0.08
var aim := 0.0                    ## 0..1
var run := 0.0
var zoom := 0.74                  ## how much smaller the picture gets while aiming
var hand := 1.0                   ## 1 over the right shoulder, -1 over the left
var _hand := 1.0
var _spin := 0.0
var _climb := 0.0
var low := 0.0                    ## crouching
var body: Node3D
var _back := BACK
var _side := 1.0
var _at := Vector3.ZERO
var _shape := SphereShape3D.new()
var _kick := 0.0
var _shake := 0.0
var _t := 0.0
var _up := 0.0
var skip: Array[RID] = []
var _punch := 0.0                 ## a shot pushes the picture back and tilts it; a spring brings it home
var _punch_v := 0.0
var _tilt := 0.0
var _tilt_v := 0.0
var _fov := 60.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shape.radius = RADIUS
	near = 0.06
	far = 900.0
	fov = Settings.vertical_fov()
	_fov = fov


func reset(p: Vector3, p_yaw: float) -> void:
	yaw = p_yaw
	pitch = -0.08
	_at = p
	_back = BACK
	_side = 1.0


func turn(by: Vector2) -> void:
	var k := float(Settings.get_value("mouse_sensitivity")) * 0.01 * lerpf(1.0, float(Settings.get_value("aim_sensitivity")), aim)
	yaw = wrapf(yaw - by.x * k, -PI, PI)
	pitch = clampf(pitch - by.y * k * (-1.0 if Settings.get_value("invert_y") else 1.0), -1.2, 1.1)


func kick(much: float) -> void:
	_kick += much


func swap() -> void:
	hand = -hand


## A shot: up a little and to the side. Most of it comes back by itself.
func recoil(up: float, side: float) -> void:
	_climb = minf(_climb + up, 0.16)
	_kick = minf(_kick + up * 0.35, 0.05)
	yaw = wrapf(yaw + side * 0.5, -PI, PI)
	_spin += side * 0.5


## What a shot does to the picture besides moving the aim. The middle stays where it is.
func punch(much: float) -> void:
	much *= float(Settings.get_value("camera_shake"))
	_punch_v = minf(_punch_v + much * 24.0, 34.0)
	_tilt_v = clampf(_tilt_v + much * randf_range(0.35, 1.0) * (1.0 if randf() < 0.5 else -1.0) * 0.85, -1.2, 1.2)


func _spring(delta: float) -> void:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 0.012)
		left -= dt
		_punch_v += (-_punch * 620.0 - _punch_v * 30.0) * dt
		_punch += _punch_v * dt
		_tilt_v += (-_tilt * 520.0 - _tilt_v * 24.0) * dt
		_tilt += _tilt_v * dt


## The right stick of a controller.
func pad(delta: float, slow: bool) -> void:
	var s := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if s == Vector2.ZERO:
		return
	s *= s.length()                                # fine in the middle, quick at the rim
	var k := float(Settings.get_value("pad_sensitivity")) * lerpf(1.0, 0.45, aim) * (0.6 if slow else 1.0) * delta
	yaw = wrapf(yaw - s.x * 3.6 * k, -PI, PI)
	pitch = clampf(pitch - s.y * 2.3 * k * (-1.0 if Settings.get_value("invert_y") else 1.0), -1.2, 1.1)


func shake(much: float) -> void:
	_shake = maxf(_shake, much * float(Settings.get_value("camera_shake")))


func _sweep(from: Vector3, by: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = by
	q.collision_mask = Build.WALLS
	q.exclude = skip
	return get_world_3d().direct_space_state.cast_motion(q)[0]


## `p` is where the feet are drawn this frame.
func follow(p: Vector3, delta: float) -> void:
	_t += delta
	_spring(delta)
	# Feet are exact sideways; steps up and down are smoothed.
	_at = Vector3(p.x, lerpf(_at.y, p.y, 1.0 - exp(-16.0 * delta)), p.z)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-11.0 * delta))
	var back_down := _climb * (1.0 - exp(-6.5 * delta))
	_climb -= back_down
	_hand = move_toward(_hand, hand, delta * 7.0)
	_shake = maxf(_shake - delta * 1.6, 0.0)
	var turn_ := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(pitch + _kick + _climb, -1.3, 1.25))
	var neck := _at + Vector3(0, NECK - low * 0.45, 0)
	var shoulder := SHOULDER.lerp(AIM_SHOULDER, aim)
	var side := turn_ * Vector3(shoulder.x * _hand, 0, 0) + Vector3(0, shoulder.y, 0)
	var free := _sweep(neck, side)
	_side = free if free < _side else lerpf(_side, free, 1.0 - exp(-7.0 * delta))
	var pivot := neck + side * _side
	var want := lerpf(BACK, AIM_BACK, aim) + run * 0.25 - low * 0.2
	# Looking up from below brings the ground into the way: a little closer then.
	want *= 1.0 - 0.3 * smoothstep(0.1, 0.9, pitch)
	var back := turn_ * Vector3(0, 0, want)
	var share := _sweep(pivot, back)
	# Little room behind: over the head rather than into it.
	var up := maxf(smoothstep(1.35, 0.5, want * share) * 0.5, (1.0 - _side) * 0.42 * (1.0 - aim))
	_up = up if up > _up else lerpf(_up, up, 1.0 - exp(-6.0 * delta))
	if _up > 0.01:
		var lift := Vector3(0, _up, 0)
		pivot += lift * _sweep(pivot, lift)
		share = _sweep(pivot, back)
	var dist := want * share
	_back = dist if dist < _back else lerpf(_back, dist, 1.0 - exp(-6.5 * delta))
	var pos := pivot + turn_ * Vector3(0, 0, maxf(_back + clampf(_punch, -0.5, 1.0) * 0.075 * minf(share * 1.2, 1.0), 0.05))
	var s := _shake * _shake
	var jitter := Basis.from_euler(Vector3(sin(_t * 47.0), cos(_t * 39.0), sin(_t * 31.0)) * s * 0.03)
	global_transform = Transform3D(turn_ * jitter * Basis(Vector3.BACK, _tilt), pos)
	_fov = lerpf(_fov, Settings.vertical_fov() * lerpf(1.0, zoom, aim) * (1.0 + run * 0.05), 1.0 - exp(-10.0 * delta))
	fov = _fov * (1.0 + _punch * 0.045)


## What the middle of the picture points at.
func target(reach := 60.0) -> Vector3:
	var from := global_position
	var to := from - global_basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, Build.WALLS | Build.THINGS, skip)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else to
