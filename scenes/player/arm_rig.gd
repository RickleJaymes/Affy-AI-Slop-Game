## Arms and hands of the player: bends shoulder, elbow and wrist so a hand takes hold of something
## (two-bone IK), turns the forearm along and curls the fingers.
## Hand space, right hand: fingers -Y, thumb -Z, palm -X; the left hand is its mirror image.
class_name ArmRig
extends RefCounted

## How a hand meets what it holds, as seen from the left hand: [palm direction, finger direction,
## where the thing sits on the palm, how far the hand may turn on the thing to suit the forearm].
## Directions are in the space of the thing (forward -Z, up +Y).
const GRIPS := {
	&"grip": [Vector3(1, 0, 0), Vector3(0, -0.26, -1), Vector3(0.03, -0.074, -0.004), 0.0],    # around a pistol grip or handle
	&"under": [Vector3(0.12, 1, 0.1), Vector3(1, -0.05, -0.75), Vector3(0.017, -0.066, 0.0), 0.35],  # fore-end resting in the palm
	&"side": [Vector3(0.5, 0.85, -0.1), Vector3(1, -0.5, -0.8), Vector3(0.03, -0.078, 0.0), 0.8],                 # a magazine lying across the fingers
	&"cup": [Vector3(0.1, 1, 0), Vector3(1, 0, -0.6), Vector3(0.018, -0.07, 0.0), 1.0],          # heel of the hand from below
	&"over": [Vector3(0, -1, 0.05), Vector3(1, 0, -0.3), Vector3(0.022, -0.1, 0.0), 0.7],       # reaching over the top
	&"pinch": [Vector3(0.1, 0.85, -0.5), Vector3(1, 0.1, -0.5), Vector3(0.026, -0.13, -0.01), 0.8],   # finger tips
	&"top": [Vector3(0.0, 1, -0.3), Vector3(-1, 0.2, -0.4), Vector3(0.026, -0.13, -0.01), 0.8],        # the same on a gun lying on its back
	&"wrap": [Vector3(0.9, 0.3, 0.3), Vector3(0.45, -0.2, -1), Vector3(0.03, -0.074, -0.004), 0.4],    # around the other hand on a pistol
	&"feed": [Vector3(0.1, 0.0, -1), Vector3(1, 0.1, 0.0), Vector3(0.034, -0.118, -0.012), 0.9],      # pressing something in from behind
	&"slap": [Vector3(0.1, 0.0, 1), Vector3(1, 0.0, 0.0), Vector3(0.016, -0.06, 0.0), 0.9],            # flat hand on the front end
	&"down": [Vector3(1, 0, 0), Vector3(0, -1, -0.1), Vector3(0.03, -0.08, 0.0), 0.8],
}
## Finger curl in radians: [index base, index tip, others base, others tip, thumb].
const FINGERS := {
	&"grip": [1.1, 1.15, 1.2, 1.25, 0.55], &"trigger": [0.42, 0.75, 1.2, 1.25, 0.55], &"under": [0.75, 0.8, 0.8, 0.85, 0.25], &"side": [0.85, 0.9, 0.9, 0.95, 0.4],
	&"cup": [0.12, 0.15, 0.12, 0.15, -0.2], &"over": [0.95, 0.9, 1.0, 0.95, 0.35], &"pinch": [0.75, 0.5, 0.85, 0.7, 0.5], &"feed": [0.55, 0.5, 0.65, 0.6, 0.45], &"top": [0.75, 0.5, 0.85, 0.7, 0.5], &"wrap": [1.0, 1.05, 1.1, 1.15, 0.4],
	&"slap": [0.1, 0.12, 0.12, 0.15, -0.15], &"down": [0.55, 0.6, 0.6, 0.7, 0.2], &"loose": [0.22, 0.35, 0.32, 0.45, 0.1],
}

var shoulders: Array[Node3D] = []      # [left, right]
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []

## How far a wrist folds: [toward palm or back, toward thumb or little finger], radians.
const WRIST: Array[float] = [1.05, 0.62]
const FIRM := 1.4                       ## a fist around a handle may fold this much further
const PROTRACTION := 0.055              ## how far a shoulder comes along when the arm is too short

var torso: TorsoShape
var bent: Array[float] = [0.0, 0.0]       ## share of WRIST each wrist is folded by, for tests

var _rest: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _swivel: Array[float] = [0.0, 0.0]  # how far each elbow is held away from the body, 0..1
var _upper := 0.3
var _lower := 0.265
var _reach := Vector3.ZERO               # shoulder to wrist and direction of the upper arm, as solved last
var _up := Vector3.DOWN
var _curl: Array = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]


func fit(body: CharacterBody) -> void:
	torso = TorsoShape.of(body)
	_rest = [body.offset("arm_l"), body.offset("arm_r")]
	_upper = absf(body.joints.forearm.y)
	_lower = absf(body.joints.hand.y)
	_curl = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]      # the skeleton was reset too


func reach() -> float:
	return _upper + _lower - 0.006


func shoulder(i: int) -> Vector3:
	return _rest[i]


## How far a wrist position is out of reach of arm `i`, 0 if it isn't.
func missing(i: int, wrist: Vector3) -> float:
	return maxf(wrist.distance_to(_rest[i]) - reach() - PROTRACTION, 0.0)


func pull(i: int, wrist: Vector3) -> Vector3:
	return wrist.direction_to(_rest[i]) * missing(i, wrist)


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


## Where the middle of the palm is for a wrist transform and a grip.
static func palm(i: int, wrist: Transform3D, grip: StringName) -> Vector3:
	return wrist * ((GRIPS[grip][2] as Vector3) * Vector3(1.0 if i == 0 else -1.0, 1, 1))


## Bends arm `i` so its wrist takes `target` (chest space) and returns where the wrist really is.
## The shoulder follows a little, and the elbow keeps out of the body. A hand that would have to fold
## further than a wrist can turns around `pivot` instead, the point of the hand that has to stay put.
func take(i: int, target: Transform3D, ease_in := 0.3, pivot := Vector3.ZERO, spin := 0.0, give := 1.0) -> Transform3D:
	var stay := target * pivot
	if spin > 0.0:
		var f := _solve(i, target, 0.0)
		var palm_out := target.basis.x
		var flat := f - palm_out * palm_out.dot(f)
		var off := (-target.basis.y).signed_angle_to(flat, palm_out) * smoothstep(0.15, 0.5, flat.length())
		target.basis = Basis(palm_out, clampf(off, -spin, spin)) * target.basis
		target.origin = stay - target.basis * pivot
	bent[i] = 0.0
	for turn in 4:
		var f := _solve(i, target, ease_in if turn == 0 else 0.0)
		var inside := target.basis.inverse() * f               # forearm as the hand sees it
		var off := Vector2(inside.x, inside.z)
		var angle := Vector3.DOWN.angle_to(inside)
		if angle < 0.01:
			break
		off = off.normalized()
		var most := 1.0 / Vector2(off.x / WRIST[0], off.y / WRIST[1]).length() * give
		bent[i] = angle / most * give
		if angle <= most + 0.01:
			break
		var axis := (-target.basis.y).cross(f).normalized()
		target.basis = Basis(axis, angle - most) * target.basis
		target.origin = stay - target.basis * pivot
	return _bend(i, target)


## Finds shoulder and elbow for a wrist at `target` and returns the direction of the forearm.
func _solve(i: int, target: Transform3D, ease_in: float) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	var full := target.origin - _rest[i]
	shoulders[i].position = _rest[i] + full.normalized() * clampf(full.length() - reach() * 0.97, 0.0, PROTRACTION)
	var to := target.origin - shoulders[i].position
	var far := clampf(to.length(), absf(_upper - _lower) + 0.02, reach())
	var dir := to.normalized()
	var bend := acos(clampf((_upper * _upper + far * far - _lower * _lower) / (2.0 * _upper * far), -1.0, 1.0))
	# Elbows point down and outward, and follow the back of the hand a little.
	var pole := Vector3(side * 0.6, -1.0, 0.25) + target.basis.y * 1.6
	pole.y = minf(pole.y, -1.5)
	pole.z -= 4.0 * maxf(dir.y, 0.0) * smoothstep(1.0, 0.7, far / reach())        # a hand near the face: elbow in front, not behind the ear
	var away := Vector3(side, -0.15, -0.15)
	var wanted := 0.0
	var least := 1.0
	for step in 6:
		var u_try := _upper_arm(dir, pole.normalized().lerp(away, step * 0.2), bend)
		var elbow := shoulders[i].position + u_try * _upper
		var deep := maxf(torso.depth(elbow), torso.depth(elbow.lerp(target.origin, 0.4))) + 0.025
		if deep < least - 0.004:
			least = deep
			wanted = step * 0.2
		if deep <= 0.0:
			break
	_swivel[i] = lerpf(_swivel[i], wanted, ease_in)
	_reach = dir * far
	_up = _upper_arm(dir, pole.normalized().lerp(away, _swivel[i]), bend)
	return (_reach - _up * _upper).normalized()


## Writes the solved arm to the joints.
func _bend(i: int, target: Transform3D) -> Transform3D:
	var u := _up
	var f := (_reach - u * _upper).normalized()
	var x := u.cross(f).normalized()
	var upper := Basis(x, -u, x.cross(-u)).get_rotation_quaternion()
	var hinge := Quaternion(Vector3.RIGHT, u.angle_to(f))
	# The forearm takes half of the turn of the hand, as real ones do.
	var local := (upper * hinge).inverse() * target.basis.get_rotation_quaternion()
	var twist := Quaternion(0, local.y, 0, local.w).normalized() if absf(local.y) + absf(local.w) > 0.001 else Quaternion.IDENTITY
	if twist.w < 0.0:
		twist = -twist
	var half := Quaternion.IDENTITY.slerp(twist, 0.5)
	shoulders[i].quaternion = upper
	elbows[i].quaternion = hinge * half
	wrists[i].quaternion = (half.inverse() * local).normalized()
	return Transform3D(target.basis, shoulders[i].position + _reach)


static func _upper_arm(dir: Vector3, pole: Vector3, bend: float) -> Vector3:
	var across := (pole - dir * pole.dot(dir)).normalized()
	return (dir * cos(bend) + across * sin(bend)).normalized()


## Loose pose: [pitch, swing toward the middle, elbow].
func swing(i: int, pose: Vector3) -> void:
	var side := -1.0 if i == 0 else 1.0
	shoulders[i].position = _rest[i]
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
