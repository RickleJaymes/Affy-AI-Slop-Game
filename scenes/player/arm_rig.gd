## Arms and hands of the player: bends shoulder, elbow and wrist so a hand takes hold of something
## (two-bone IK), turns the forearm along and curls the fingers.
## Hand space, right hand: fingers -Y, thumb -Z, palm -X; the left hand is its mirror image.
class_name ArmRig
extends RefCounted

## How a hand meets what it holds, as seen from the left hand: [palm direction, finger direction,
## where the thing sits on the palm]. Directions are in the space of the thing (forward -Z, up +Y).
const GRIPS := {
	&"grip": [Vector3(1, 0, 0), Vector3(0, -0.26, -1), Vector3(0.03, -0.074, -0.004)],         # around a pistol grip or handle
	&"under": [Vector3(0.12, 1, 0.1), Vector3(1, -0.05, -0.75), Vector3(0.017, -0.066, 0.0)],  # fore-end resting in the palm
	&"side": [Vector3(1, 0.1, 0), Vector3(0.1, 0, -1), Vector3(0.03, -0.078, 0.0)],
	&"cup": [Vector3(0.1, 1, 0), Vector3(0.35, 0, -1), Vector3(0.018, -0.07, 0.0)],            # heel of the hand from below
	&"over": [Vector3(0, -1, 0.05), Vector3(1, 0, -0.15), Vector3(0.022, -0.1, 0.0)],          # reaching over the top
	&"pinch": [Vector3(0.6, 0.8, 0), Vector3(0.45, 0.1, -1), Vector3(0.026, -0.13, -0.01)],     # finger tips
	&"down": [Vector3(1, 0, 0), Vector3(0, -1, -0.1), Vector3(0.03, -0.08, 0.0)],
}
## Finger curl in radians: [index base, index tip, others base, others tip, thumb].
const FINGERS := {
	&"grip": [1.1, 1.15, 1.2, 1.25, 0.55], &"trigger": [0.42, 0.75, 1.2, 1.25, 0.55], &"under": [0.75, 0.8, 0.8, 0.85, 0.25], &"side": [0.85, 0.9, 0.9, 0.95, 0.4],
	&"cup": [0.12, 0.15, 0.12, 0.15, -0.2], &"over": [0.95, 0.9, 1.0, 0.95, 0.35], &"pinch": [0.75, 0.5, 0.85, 0.7, 0.5], &"down": [0.55, 0.6, 0.6, 0.7, 0.2], &"loose": [0.22, 0.35, 0.32, 0.45, 0.1],
}

var shoulders: Array[Node3D] = []      # [left, right]
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []

var _upper := 0.3
var _lower := 0.265
var _curl: Array = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]


func fit(body: CharacterBody) -> void:
	_upper = absf(body.joints.forearm.y)
	_lower = absf(body.joints.hand.y)
	_curl = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]      # the skeleton was reset too


func reach() -> float:
	return _upper + _lower - 0.006


## Wrist transform that puts hand `i` on `at` (point) of something oriented like `space`.
static func hold(i: int, space: Basis, at: Vector3, grip: StringName) -> Transform3D:
	var g: Array = GRIPS[grip]
	var side := 1.0 if i == 0 else -1.0
	var flip := Vector3(side, 1, 1)
	var palm := ((g[0] as Vector3) * flip).normalized()
	var fingers := (g[1] as Vector3) * flip
	fingers = (fingers - palm * palm.dot(fingers)).normalized()
	var x := palm * side
	var y := -fingers
	var b := space * Basis(x, y, x.cross(y))
	return Transform3D(b, at - b * ((g[2] as Vector3) * flip))


## Bends arm `i` so its wrist takes `target` (chest space). `weight` blends with the loose pose.
func take(i: int, target: Transform3D, weight: float) -> void:
	if weight <= 0.01:
		return
	var side := -1.0 if i == 0 else 1.0
	var to := target.origin - shoulders[i].position
	var far := clampf(to.length(), absf(_upper - _lower) + 0.02, reach())
	var dir := to.normalized()
	var bend := acos(clampf((_upper * _upper + far * far - _lower * _lower) / (2.0 * _upper * far), -1.0, 1.0))
	# Elbows point down and outward, and follow the back of the hand a little.
	var pole := Vector3(side * 0.6, -1.0, 0.25) + target.basis.y * 0.35
	pole = (pole - dir * pole.dot(dir)).normalized()
	var u := (dir * cos(bend) + pole * sin(bend)).normalized()
	var f := (dir * far - u * _upper).normalized()
	var x := u.cross(f).normalized()
	var upper := Basis(x, -u, x.cross(-u)).get_rotation_quaternion()
	var hinge := Quaternion(Vector3.RIGHT, u.angle_to(f))
	# The forearm takes half of the turn of the hand, as real ones do.
	var local := (upper * hinge).inverse() * target.basis.get_rotation_quaternion()
	var twist := Quaternion(0, local.y, 0, local.w).normalized() if absf(local.y) + absf(local.w) > 0.001 else Quaternion.IDENTITY
	if twist.w < 0.0:
		twist = -twist
	var half := Quaternion.IDENTITY.slerp(twist, 0.5)
	shoulders[i].quaternion = shoulders[i].quaternion.slerp(upper, weight)
	elbows[i].quaternion = elbows[i].quaternion.slerp(hinge * half, weight)
	wrists[i].quaternion = wrists[i].quaternion.slerp((half.inverse() * local).normalized(), weight)


## Loose pose: [pitch, swing toward the middle, elbow].
func swing(i: int, pose: Vector3) -> void:
	var side := -1.0 if i == 0 else 1.0
	shoulders[i].rotation = Vector3(pose.x, 0.0, -side * pose.y)
	elbows[i].rotation = Vector3(pose.z, 0.0, 0.0)
	wrists[i].rotation = Vector3(0.1, 0.0, 0.0)


## Closes the fingers of hand `i` toward a named pose and writes them to the skeleton.
func curl(i: int, pose: StringName, amount: float, sk: Skeleton3D) -> void:
	var goal: Array = FINGERS[pose]
	var now: Array = _curl[i]
	var moved := false
	for k in 5:
		if absf(now[k] - goal[k]) > 0.004:
			now[k] = lerpf(now[k], goal[k], amount)
			moved = true
	if not moved:
		return
	var s := 1.0 if i == 0 else -1.0
	var first := CharacterBody.LIMBS + 1 + i * 6
	for k in 4:
		sk.set_bone_pose_rotation(first + k, Quaternion(Vector3.BACK, s * now[k]))
	sk.set_bone_pose_rotation(first + 4, Quaternion(Vector3.UP, -s * now[4]))
