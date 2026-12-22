## A falling body: fifteen points held together by sticks (Verlet integration), turned into bone
## rotations. Far cheaper than physics bodies, and every kill comes down differently, because the
## points start with the pose, the momentum and the blow the zombie died with.
## Works in the space of the skeleton (metres before the zombie's own scale).
class_name ZombieRagdoll
extends RefCounted

enum { WAIST, HIP_L, HIP_R, NECK, SHOULDER_L, SHOULDER_R, HEAD, ELBOW_L, ELBOW_R, HAND_L, HAND_R, KNEE_L, KNEE_R, FOOT_L, FOOT_R, COUNT }

const RADII: Array[float] = [0.12, 0.11, 0.11, 0.1, 0.1, 0.1, 0.11, 0.05, 0.05, 0.05, 0.05, 0.075, 0.075, 0.06, 0.06]
const LIMIT := 10                 ## falling at the same time; the rest use a plain animation
const MAX_TIME := 3.2
const ITERATIONS := 4
const GRAVITY := 11.5

static var falling := 0

var finished := true

var _body: CharacterBody
var _at := PackedVector3Array()
var _was := PackedVector3Array()
var _sticks: Array[Vector3i] = []            # a, b, kind: 0 = fixed length, 1 = at least, 2 = holds only while the legs do
var _lengths := PackedFloat32Array()
var _time := 0.0
var _legs := 0.0                             # seconds the knees still hold
var _floor := Plane(Vector3.UP, 0.0)
var _wall := Plane()
var _has_wall := false
var _twitch := 0.0
var _hip_offset := Vector3.ZERO


## Takes over from the current pose. `joints` are bone transforms in skeleton space.
func start(body: CharacterBody, pose: Dictionary, momentum: Vector3) -> void:
	_body = body
	_at.resize(COUNT)
	_was.resize(COUNT)
	_hip_offset = (body.offset("thigh_l") + body.offset("thigh_r")) * 0.5
	_at[WAIST] = pose.spine.origin
	_at[NECK] = pose.head.origin
	_at[HEAD] = pose.head * Vector3(0, 0.17, 0)
	for s in 2:
		var side: String = ["_l", "_r"][s]
		_at[HIP_L + s] = pose["thigh" + side].origin
		_at[KNEE_L + s] = pose["shin" + side].origin
		_at[FOOT_L + s] = pose["shin" + side] * Vector3(0, -0.4, 0)
		_at[SHOULDER_L + s] = pose["arm" + side].origin
		_at[ELBOW_L + s] = pose["forearm" + side].origin
		_at[HAND_L + s] = pose["forearm" + side] * Vector3(0, -0.3, 0)
	_sticks.clear()
	_lengths.clear()
	for pair: Array in [[WAIST, HIP_L], [WAIST, HIP_R], [HIP_L, HIP_R], [WAIST, NECK], [WAIST, SHOULDER_L], [WAIST, SHOULDER_R], [NECK, SHOULDER_L], [NECK, SHOULDER_R], [SHOULDER_L, SHOULDER_R],
			[NECK, HEAD], [SHOULDER_L, ELBOW_L], [SHOULDER_R, ELBOW_R], [ELBOW_L, HAND_L], [ELBOW_R, HAND_R], [HIP_L, KNEE_L], [HIP_R, KNEE_R], [KNEE_L, FOOT_L], [KNEE_R, FOOT_R]]:
		_stick(pair[0], pair[1], 0, _at[pair[0]].distance_to(_at[pair[1]]))
	# The back bends only so far, limbs don't fold flat, and the head stays off the chest.
	var trunk := _at[HIP_L].distance_to(_at[SHOULDER_L])
	for pair: Array in [[HIP_L, SHOULDER_L, trunk * 0.72], [HIP_R, SHOULDER_R, trunk * 0.72], [HEAD, SHOULDER_L, 0.17], [HEAD, SHOULDER_R, 0.17], [HEAD, WAIST, 0.42], [HIP_L, FOOT_L, 0.3], [HIP_R, FOOT_R, 0.3],
			[SHOULDER_L, HAND_L, 0.2], [SHOULDER_R, HAND_R, 0.2], [KNEE_L, KNEE_R, 0.13], [FOOT_L, FOOT_R, 0.12]]:
		_stick(pair[0], pair[1], 1, pair[2])
	for s in 2:
		_stick(HIP_L + s, FOOT_L + s, 2, _at[HIP_L + s].distance_to(_at[FOOT_L + s]))
	for i in COUNT:
		_was[i] = _at[i] - momentum / 60.0
	_time = 0.0
	_legs = 0.0
	_has_wall = false
	finished = false
	falling += 1


func _stick(a: int, b: int, kind: int, length: float) -> void:
	_sticks.append(Vector3i(a, b, kind))
	_lengths.append(length)


## Speed added to some points, metres per second.
func push(points: Array, speed: Vector3) -> void:
	for p: int in points:
		_was[p] -= speed / 60.0


func push_all(speed: Vector3) -> void:
	for p in COUNT:
		_was[p] -= speed / 60.0


## Turns the whole body around its waist, radians per second.
func spin(axis: Vector3) -> void:
	for p in COUNT:
		_was[p] -= axis.cross(_at[p] - _at[WAIST]) / 60.0


## The knees hold for a while, so the body topples instead of folding up.
func stiffen(seconds: float) -> void:
	_legs = seconds


func set_ground(plane: Plane) -> void:
	_floor = plane


func set_wall(plane: Plane) -> void:
	_wall = plane
	_has_wall = true


func twitch(seconds: float) -> void:
	_twitch = seconds


func step(delta: float) -> void:
	_time += delta
	var drop := Vector3(0, -GRAVITY / 3600.0, 0)
	var moved := 0.0
	for i in COUNT:
		var v := (_at[i] - _was[i]) * 0.988
		moved = maxf(moved, v.length_squared())
		_was[i] = _at[i]
		_at[i] += v + drop
	if _time < _twitch and randf() < 0.12:
		push([[HAND_L, HAND_R, KNEE_L, HEAD].pick_random()], Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)))
	for k in ITERATIONS:
		_solve()
	_bend_knees()
	if _time > 0.7 and moved < 0.000004 or _time > MAX_TIME:
		stop()


func stop() -> void:
	if not finished:
		finished = true
		falling -= 1


func _solve() -> void:
	for i in _sticks.size():
		var s := _sticks[i]
		if s.z == 2 and _time > _legs:
			break                          # those come last
		var a := _at[s.x]
		var b := _at[s.y]
		var d := b - a
		var length := d.length()
		var goal := _lengths[i]
		if length < 0.0001 or (s.z == 1 and length >= goal):
			continue
		var fix := d * ((length - goal) / length * (0.5 if s.z < 2 else 0.2))
		_at[s.x] = a + fix
		_at[s.y] = b - fix
	for i in COUNT:
		var p := _at[i]
		var depth := RADII[i] - _floor.distance_to(p)
		if depth > 0.0:
			p += _floor.normal * depth
			_was[i] += (p - _was[i]) * 0.3         # rubs along the ground
			_at[i] = p
		if _has_wall:
			depth = RADII[i] - _wall.distance_to(p)
			if depth > 0.0:
				_at[i] = p + _wall.normal * depth


## Knees point forward and elbows back, however the body rolls.
func _bend_knees() -> void:
	var forward := (_at[HIP_R] - _at[HIP_L]).cross(_at[WAIST] - (_at[HIP_L] + _at[HIP_R]) * 0.5).normalized() * -1.0
	var chest := (_at[SHOULDER_R] - _at[SHOULDER_L]).cross(_at[NECK] - _at[WAIST]).normalized() * -1.0
	for s in 2:
		_hinge(HIP_L + s, KNEE_L + s, FOOT_L + s, forward)
		_hinge(SHOULDER_L + s, ELBOW_L + s, HAND_L + s, -chest)


func _hinge(a: int, joint: int, b: int, toward: Vector3) -> void:
	var out := (_at[joint] - (_at[a] + _at[b]) * 0.5).dot(toward)
	if out < 0.01:
		var fix := toward * minf(0.01 - out, 0.06)
		_at[joint] += fix
		_was[joint] += fix
		_at[b] -= fix * 0.5
		_was[b] -= fix * 0.5


# ---------------------------------------------------------------- to bones

func apply(sk: Skeleton3D) -> void:
	var hips := _frame(_at[HIP_R] - _at[HIP_L], _at[WAIST] - (_at[HIP_L] + _at[HIP_R]) * 0.5)
	var chest := _frame(_at[SHOULDER_R] - _at[SHOULDER_L], _at[NECK] - _at[WAIST])
	sk.set_bone_pose_position(0, (_at[HIP_L] + _at[HIP_R]) * 0.5 - hips * _hip_offset)
	sk.set_bone_pose_rotation(0, hips)
	sk.set_bone_pose_rotation(1, hips.inverse() * chest)
	sk.set_bone_pose_rotation(2, Quaternion(Vector3.UP, _along(chest, _at[HEAD] - _at[NECK])))
	_limb(sk, 3, chest, SHOULDER_L, ELBOW_L, HAND_L)
	_limb(sk, 5, hips, HIP_L, KNEE_L, FOOT_L)
	_limb(sk, 7, chest, SHOULDER_R, ELBOW_R, HAND_R)
	_limb(sk, 9, hips, HIP_R, KNEE_R, FOOT_R)


## Upper and lower bone of an arm or leg; at rest both hang straight down.
func _limb(sk: Skeleton3D, bone: int, parent: Quaternion, a: int, joint: int, b: int) -> void:
	var upper := Quaternion(Vector3.DOWN, _along(parent, _at[joint] - _at[a]))
	sk.set_bone_pose_rotation(bone, upper)
	sk.set_bone_pose_rotation(bone + 1, Quaternion(Vector3.DOWN, _along(parent * upper, _at[b] - _at[joint])))


## Direction in the parent's space, kept off the exact opposite, where the shortest turn is undefined.
static func _along(parent: Quaternion, d: Vector3) -> Vector3:
	var v := (parent.inverse() * d).normalized()
	return v if absf(v.x) + absf(v.z) > 0.002 else (v + Vector3(0.003, 0, 0.003)).normalized()


static func _frame(right: Vector3, up: Vector3) -> Quaternion:
	var x := right.normalized()
	var y := (up - x * x.dot(up)).normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()
