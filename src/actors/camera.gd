## Third person: close over the right shoulder, always clear of the walls. Two sweeps: from the head out to the shoulder, then back.
## Coming in is immediate, going out again takes a moment, so a corner never makes the picture jump.
class_name Follow
extends Camera3D

const SHOULDER := Vector3(0.62, 0.16, 0.0)       ## from the neck
const BACK := 2.75
const NECK := 1.5
const AIM_SHOULDER := Vector3(0.52, 0.12, 0.0)
const AIM_BACK := 1.45
const RADIUS := 0.22

var yaw := 0.0
var pitch := -0.08
var aim := 0.0                    ## 0..1
var run := 0.0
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


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shape.radius = RADIUS
	near = 0.06
	far = 900.0
	fov = Settings.vertical_fov()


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
	# Feet are exact sideways; steps up and down are smoothed.
	_at = Vector3(p.x, lerpf(_at.y, p.y, 1.0 - exp(-16.0 * delta)), p.z)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-9.0 * delta))
	_shake = maxf(_shake - delta * 1.6, 0.0)
	var turn_ := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch + _kick)
	var neck := _at + Vector3(0, NECK - low * 0.45, 0)
	var shoulder := SHOULDER.lerp(AIM_SHOULDER, aim)
	var side := turn_ * Vector3(shoulder.x, 0, 0) + Vector3(0, shoulder.y, 0)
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
	var pos := pivot + turn_ * Vector3(0, 0, _back)
	var s := _shake * _shake
	var jitter := Basis.from_euler(Vector3(sin(_t * 47.0), cos(_t * 39.0), sin(_t * 31.0)) * s * 0.03)
	global_transform = Transform3D(turn_ * jitter, pos)
	fov = lerpf(fov, Settings.vertical_fov() * lerpf(1.0, 0.76, aim) * (1.0 + run * 0.05), 1.0 - exp(-10.0 * delta))


## What the middle of the picture points at.
func target(reach := 60.0) -> Vector3:
	var from := global_position
	var to := from - global_basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to, Build.WALLS | Build.THINGS, skip)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else to
