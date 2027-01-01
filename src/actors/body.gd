## A person that moves: feet that stay where they are put, arms that do what is asked. Used by players, friends, the dead and the
## four in the Yard. Everything is worked out from how fast it goes and a few numbers from outside.
class_name Body
extends Node3D

enum {HIPS, CHEST, HEAD, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R}

const THIGH := 0.442
const SHIN := 0.412
const UPPER := 0.283
const FORE := 0.262
const ANKLE := 0.09

var dead := false                    ## walks like one
var style := 0.0                     ## 0..1, makes the dead differ
# What the owner sets every frame:
var velocity := Vector3.ZERO         ## in the body's own space
var grounded := true
var crouch := 0.0
var aim := 0.0                       ## the gun is up
var pitch := 0.0                     ## where the eyes look, up is positive
var reach := 0.0                     ## the dead: arms out
var lunge := 0.0
var grab := 0.0                      ## the dead: arms high and wide, about to take hold
var guard := 0.0                     ## the dead: arms up in front
var swing := -1.0                    ## 0..1 while a blow is under way
var swing_kind := 0                  ## 0 right to left, 1 back, 2 heavy overhead, 3 shove, 4 quiet, 5 throw
var stagger := 0.0
var jolt := 0.0                      ## a blow has just gone in: 1 and falling, the sign is the side
var fall := 0.0                      ## 0 standing, 1 lying
var down := 0.0                      ## knocked down, sitting on the ground
var roll := -1.0                     ## 0..1 during a dodge
var roll_way := Vector3.FORWARD
var sit := 0.0
var talk := 0.0
var held := ""
var _worn := ""
var _hat: BoneAttachment3D

var sk: Skeleton3D
var mesh: MeshInstance3D
var _hand: Node3D
var _item: MeshInstance3D
var _torch: MeshInstance3D
var _g: Array[Basis] = []            ## bone rotations in body space
var _phase := 0.0
var _speed := 0.0
var _lean := Vector2.ZERO
var _vel := Vector3.ZERO
var _t := 0.0
var _air := 0.0
var _carry := 0.0
var _step_side := 1
var _was := {}                       ## the blow a picture ago, to pass from one into the next without a jump
var _was_kind := -1
var _from := {}
var _mix := 0.0
var stepped := Callable()


func setup(m: Mesh, is_dead := false, p_style := 0.0) -> void:
	dead = is_dead
	style = p_style
	_t = p_style * 40.0
	_phase = p_style * TAU
	_g.resize(15)
	sk = People.skeleton()
	add_child(sk)
	mesh = MeshInstance3D.new()
	mesh.mesh = m
	mesh.skin = People.skin()
	sk.add_child(mesh)
	mesh.skeleton = mesh.get_path_to(sk)
	mesh.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 2.6, 2.4))
	_hand = Node3D.new()
	add_child(_hand)
	_item = MeshInstance3D.new()
	_hand.add_child(_item)
	animate(0.0)


func hold(name: String) -> void:
	if held == name:
		return
	held = name
	_item.mesh = Props.get_mesh(name) if name != "" else null


## Something on the head: "" takes it off.
func wear(name: String) -> void:
	if name == _worn:
		return
	_worn = name
	if _hat:
		_hat.queue_free()
		_hat = null
	if name == "":
		return
	_hat = BoneAttachment3D.new()
	sk.add_child(_hat)
	_hat.bone_idx = HEAD
	var m := MeshInstance3D.new()
	if name in ["tophat", "taco"]:
		m.mesh = Props.get_mesh("top_hat" if name == "tophat" else "taco_hat")
	else:
		m.mesh = Props.get_mesh("straw_hat" if name in ["straw", "cap"] else "hard_hat", 0 if name in ["straw", "hardhat"] else 1)
	m.position = Vector3(0, 0.205, 0.005)
	m.scale = Vector3.ONE * 1.12
	_hat.add_child(m)


func flash(much := 1.0) -> void:
	mesh.set_instance_shader_parameter("flash", much)
	create_tween().tween_method(func(v: float) -> void: mesh.set_instance_shader_parameter("flash", v), much, 0.0, 0.14)


func head_at() -> Vector3:
	return global_transform * (sk.get_bone_global_pose(HEAD) * Vector3(0, 0.15, 0))


func muzzle() -> Vector3:
	return _hand.global_transform * Vector3(0, 0.07, -0.33)


## How fast a blow (kinds 0 to 2) goes on, in shares a second: up in no time, through quicker still, and then it settles.
static func pace(kind: int, at: float) -> float:
	if kind == 2:
		return 1.2 if at < 0.4 else 2.0 if at < 0.66 else 0.8
	return 2.8 if at < 0.28 else 3.4 if at < 0.4 else 2.3 if at < 0.6 else 1.0


static func _damp(now: float, to: float, speed: float, delta: float) -> float:
	return lerpf(now, to, 1.0 - exp(-speed * delta))


func animate(delta: float) -> void:
	_t += delta
	jolt = move_toward(jolt, 0.0, delta * 4.5)
	_vel = _vel.lerp(velocity * Vector3(1, 0, 1), 1.0 - exp(-14.0 * delta)) if delta > 0.0 else velocity
	_speed = _vel.length()
	_air = _damp(_air, 0.0 if grounded else 1.0, 12.0, delta)
	var way := _vel / _speed if _speed > 0.05 else Vector3.FORWARD
	var moving := smoothstep(0.08, 0.9, _speed)
	var run := smoothstep(3.6, 6.0, _speed) if not dead else 0.0
	var limp := style if dead else 0.0

	# Steps: a stride gets longer with speed, so the feet never slide.
	var stride := lerpf(0.62, 1.12, clampf(_speed / 4.4, 0.0, 1.0)) + run * 0.55
	stride *= 1.0 - crouch * 0.3
	if dead:
		stride = lerpf(0.4, 0.72, clampf(_speed / 2.0, 0.0, 1.0)) + maxf(_speed - 2.0, 0.0) * 0.18
	var before := _phase
	_phase = fposmod(_phase + _speed * delta / (stride * 2.0) * TAU, TAU)
	if moving > 0.3 and grounded and (before < PI) != (_phase < PI):
		_step_side = -_step_side
		if stepped.is_valid():
			stepped.call(_speed)

	# Hips.
	var breath := sin(_t * 1.7) * 0.004
	var bob := -absf(sin(_phase)) * lerpf(0.018, 0.06, run) * moving + (0.03 * run)
	var low := crouch * 0.4 + down * 0.62 + sit * 0.46
	var hips := Vector3(sin(_phase) * 0.018 * moving * (1.0 - run), 0.955 + bob - low + breath, 0.0)
	if dead:
		hips.y += -0.035 - 0.03 * limp * maxf(sin(_phase), 0.0) * moving
		hips.x += sin(_phase) * 0.035 * moving + sin(_t * 0.6 + style * 9.0) * 0.02
	hips.y -= stagger * 0.1
	hips.z -= lunge * 0.12

	# Trunk: leans into where it goes.
	var want := Vector2(way.x, way.z) * minf(_speed / 6.0, 1.0)
	_lean = _lean.lerp(want, 1.0 - exp(-8.0 * delta))
	var fwd := -_lean.y * lerpf(0.1, 0.3, run) + crouch * 0.5 + down * 0.25
	var twist := sin(_phase) * lerpf(0.09, 0.2, run) * moving * -signf(way.z + 0.001 if absf(way.z) > 0.3 else -1.0) * -1.0
	var hips_yaw := 0.0
	if not dead and _speed > 0.3:                          # walking sideways: hips turn towards it, the chest stays
		var side := clampf(way.x, -1.0, 1.0)
		hips_yaw = -side * 0.6 * moving * (1.0 if way.z <= 0.15 else -1.0)
	var roll_side := -_lean.x * 0.08
	if dead:
		fwd = 0.2 + 0.12 * style - grab * 0.3 + lunge * 0.35 - stagger * 0.6 - absf(jolt) * 0.45 + sin(_t * 0.9 + style * 5.0) * 0.03
		roll_side = sin(_phase + 0.6) * 0.09 * moving + (style - 0.5) * 0.24 + stagger * sin(_t * 5.0) * 0.22
	_g[HIPS] = Basis(Vector3.UP, hips_yaw - twist * 0.4) * Basis(Vector3.RIGHT, -fwd * 0.35 + sit * 0.1) * Basis(Vector3.BACK, sin(_phase) * 0.03 * moving)

	var s_yaw := 0.0
	var s_fwd := 0.0
	var arm := _swing_pose()
	if swing >= 0.0:
		if swing_kind != _was_kind:
			_was_kind = swing_kind
			_mix = 1.0 if not _was.is_empty() else 0.0
			_from = _was
		_mix = maxf(_mix - delta / 0.09, 0.0)
		if _mix > 0.0:
			for k: String in arm:
				arm[k] = lerp(arm[k], _from[k], _mix)
		_was = arm
	else:
		_was = {}
		_was_kind = -1
	if swing >= 0.0:
		s_yaw = arm.yaw
		s_fwd = arm.bend
	_g[CHEST] = Basis(Vector3.UP, twist * 0.8 + s_yaw - aim * 0.28 + jolt * 0.75) * Basis(Vector3.RIGHT, -fwd - s_fwd + pitch * 0.3 * (0.4 + aim * 0.6)) * Basis(Vector3.BACK, roll_side)
	var look := clampf(pitch, -0.9, 0.9)
	_g[HEAD] = Basis(Vector3.UP, s_yaw * 0.25 - aim * 0.05) * Basis(Vector3.RIGHT, look * 0.75 + talk * sin(_t * 9.0) * 0.05 - down * 0.1)
	if dead:
		_g[HEAD] = _g[CHEST] * Basis(Vector3.UP, jolt * 0.7) * Basis(Vector3.BACK, (style - 0.5) * 0.7 + sin(_t * 0.7 + style * 20.0) * 0.12) * Basis(Vector3.RIGHT, 0.1 + sin(_t * 1.1) * 0.05 - stagger * 0.5 + reach * 0.15)

	# Where everything hangs from.
	var chest_at := hips + _g[HIPS] * (People.JOINT[CHEST] - People.JOINT[HIPS])
	var at := func(joint: int) -> Vector3: return chest_at + _g[CHEST] * (People.JOINT[joint] - People.JOINT[CHEST])

	# Legs.
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var p := fposmod(_phase / TAU + (0.0 if i == 0 else 0.5), 1.0)
		var stance := lerpf(0.6, 0.42, run)
		var along := 0.0
		var lift := 0.0
		var toe := 0.0
		if p < stance:
			along = lerpf(0.5, -0.5, p / stance)
			toe = -maxf(0.0, p / stance - 0.6) * 1.1
		else:
			var q := (p - stance) / (1.0 - stance)
			along = lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, q))
			lift = sin(q * PI)
			toe = lerpf(-0.75, 0.3, q)
		var reach_ := stride * stance * 2.0 * 0.5 * (1.0 if stance > 0.5 else 1.15)
		var height := lerpf(0.09, 0.24, run)
		if dead:
			height = 0.045 if (i == 0) == (style < 0.5) else 0.08
		var wide := 0.1 + crouch * 0.045 + aim * 0.04
		var foot := Vector3(wide * x, ANKLE + lift * height * moving, 0.0) + way * along * reach_ * 2.0 * moving
		if moving < 0.9:                                       # standing: one foot a little ahead
			foot += Vector3(0.02 * x, 0, (-0.07 if i == 0 else 0.09) * (1.0 + aim + crouch)) * (1.0 - moving)
		foot.x += hips.x * 0.3
		if _air > 0.01:
			foot = foot.lerp(Vector3(0.12 * x, 0.3 if i == 0 else 0.16, -0.18 if i == 0 else 0.22), _air)
		if down > 0.0:
			foot = foot.lerp(Vector3(0.17 * x, 0.1, -0.62 if i == 0 else -0.35), down)
		if sit > 0.0:
			foot = foot.lerp(Vector3(0.13 * x, ANKLE, -0.42), sit)
		var hip := hips + _g[HIPS] * (People.JOINT[THIGH_L if i == 0 else THIGH_R] - People.JOINT[HIPS])
		var knee_way := Vector3(x * 0.12, 0, -1).normalized() if way.z <= 0.3 or dead else Vector3(x * 0.1, 0, -1)
		_limb(THIGH_L + i * 3, hip, foot, THIGH, SHIN, (_g[HIPS] * knee_way).normalized(), knee_way)
		_g[FOOT_L + i * 3] = Basis(Vector3.UP, hips_yaw * 0.8 - x * 0.12) * Basis(Vector3.RIGHT, toe * moving - _air * 0.5 + (0.9 if i == 0 else 0.5) * down * 0.6)

	# Arms.
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		var sh: Vector3 = at.call(ARM_L + i * 3)
		var go := sin(_phase + (0.0 if i == 0 else PI)) * moving
		var relaxed := Vector3(0.06 * x, -0.5, -0.05 - go * lerpf(0.13, 0.26, run))
		relaxed.y += absf(go) * 0.05 + run * 0.16
		if run > 0.0:
			relaxed = relaxed.lerp(Vector3(-0.02 * x, -0.27 + go * 0.1, -0.2 - go * 0.3), run)
		if held != "" and i == 1 and held != "revolver":           # a weapon is carried, not dangled
			relaxed = relaxed.lerp(Vector3(0.09, -0.36, -0.24 - go * 0.08), 0.75)
		if crouch > 0.0:
			relaxed = relaxed.lerp(Vector3(0.07 * x, -0.34, -0.26), crouch * 0.7)
		if talk > 0.0 and i == 0:
			relaxed = relaxed.lerp(Vector3(-0.08, -0.22 + sin(_t * 5.0) * 0.06, -0.3), talk)
		if down > 0.0:
			relaxed = relaxed.lerp(Vector3(0.22 * x, -0.42, 0.12), down)
		if sit > 0.0:
			relaxed = relaxed.lerp(Vector3(0.0, -0.33, -0.32), sit)
		if dead:
			relaxed = Vector3(0.05 * x + sin(_t * 1.3 + i) * 0.02, -0.52, -0.06 - go * 0.09)
			var out := Vector3(-0.06 * x, -0.08 - 0.16 * absf(style - (0.0 if i == 0 else 1.0)) + sin(_t * 2.3 + i * 2.0) * 0.035, -0.47)
			relaxed = relaxed.lerp(out, clampf(reach * (1.0 if i == int(style > 0.5) else 0.75) + lunge, 0.0, 1.0))
			relaxed = relaxed.lerp(Vector3(-0.12 * x, 0.06 + sin(_t * 3.0 + i) * 0.02, -0.3), guard * (1.0 - lunge))
			relaxed = relaxed.lerp(Vector3(0.3 * x, 0.4, -0.16), grab)
		var body_way := _g[CHEST] if (dead or crouch > 0.2 or down > 0.1) else _g[CHEST].slerp(Basis.IDENTITY, 0.5)
		var target := sh + body_way * relaxed
		var pole := _g[CHEST] * Vector3(0.45 * x, -0.4, 0.8)
		if aim > 0.0:
			var eye := Basis(Vector3.RIGHT, pitch)
			var gun: Vector3 = at.call(HEAD) + eye * Vector3(0.13, 0.06, -0.47)
			target = target.lerp(gun if i == 1 else gun + eye * Vector3(-0.07, -0.05, 0.06), aim)
			pole = pole.lerp(Vector3(0.5 * x, -0.9, 0.1), aim)
		if swing >= 0.0:
			var a: Vector3 = arm.right if i == 1 else arm.left
			var share: float = arm.share if i == 1 else arm.left_share
			target = target.lerp(chest_at + _g[CHEST] * a, share)
			pole = pole.lerp(_g[CHEST] * Vector3(0.7 * x, -0.5, 0.35), share)
		_limb(ARM_L + i * 3, sh, target, UPPER, FORE, pole.normalized(), Vector3(0, 0, 1))
		_g[HAND_L + i * 3] = _g[FORE_L + i * 3]
	# The wrist decides where a weapon points.
	var wrist := 0.0
	if held != "":
		wrist = lerpf(-0.75, -PI / 2, aim)
		if swing >= 0.0:
			wrist = lerpf(wrist, arm.wrist, arm.share)
	_g[HAND_R] = _g[FORE_R] * Basis(Vector3.RIGHT, wrist)
	if held != "" and swing >= 0.0 and (arm.points as Vector3).length_squared() > 0.1:
		var points := (arm.points as Vector3).normalized()
		_g[HAND_R] = _g[HAND_R].orthonormalized().slerp(Basis.looking_at(points, Vector3.UP if absf(points.y) < 0.9 else Vector3.BACK), arm.share)

	# To the skeleton: each against its parent.
	for b in 15:
		var parent: int = People.PARENT[b]
		var local := _g[b] if parent < 0 else _g[parent].inverse() * _g[b]
		sk.set_bone_pose_rotation(b, local.orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_position(HIPS, hips)
	_hand.transform = Transform3D(_g[HAND_R], _joint(HAND_R) + _g[HAND_R] * Vector3(0, -0.075, -0.012))

	# The whole of it: falling over, rolling, stagger.
	var whole := Transform3D.IDENTITY
	if fall > 0.0:
		var side := -1.0 if style < 0.5 else 1.0
		whole = Transform3D(Basis(Vector3(side, 0, 0.25 * side).normalized(), fall * (PI / 2 - 0.02)), Vector3(0, 0.14 * fall, 0))
	if roll >= 0.0:
		var axis := Vector3.UP.cross(roll_way).normalized()
		var turn := Basis(axis, smoothstep(0.0, 1.0, roll) * TAU)
		var mid := Vector3(0, 0.62, 0)
		var k := sin(roll * PI)
		whole = Transform3D(turn, mid - turn * mid + Vector3(0, -0.28 * k, 0))
	sk.transform = whole
	_hand.transform = whole * _hand.transform
	if not dead:                                       # carried low and out to the side, so one sees it; straight for the blow
		_carry = _damp(_carry, 1.0 if swing < 0.0 and aim < 0.1 and held in ["board", "pipe", "machete", "axe", "corn_knife"] else 0.0, 14.0, delta)
		_item.basis = Basis.from_euler(Vector3(0.5, -0.75, -0.2) * _carry)


func _joint(b: int) -> Vector3:
	return (sk.get_bone_global_pose(b)).origin


## Two bones from `from` to `to`; `pole` is where knee or elbow goes. Rest bones hang along -Y.
func _limb(first: int, from: Vector3, to: Vector3, a: float, b: float, pole: Vector3, front: Vector3) -> void:
	var d := to - from
	var len := clampf(d.length(), 0.08, a + b - 0.004)
	var dir := d.normalized() if d.length_squared() > 1e-6 else Vector3.DOWN
	var bend := acos(clampf((a * a + len * len - b * b) / (2.0 * a * len), -1.0, 1.0))
	var side := (pole - dir * pole.dot(dir))
	side = side.normalized() if side.length_squared() > 1e-6 else Vector3.FORWARD
	var mid := from + (dir * cos(bend) + side * sin(bend)) * a
	var end := from + dir * len
	# Knees bend forward (-Z side), elbows back (+Z side).
	var knee := front.z < 0.0
	_g[first] = _aim((mid - from).normalized(), side if knee else -side)
	_g[first + 1] = _aim((end - mid).normalized(), side if knee else -side)


## Rotation whose -Y runs along `down_` and whose -Z looks as much as possible to `ahead`.
static func _aim(down_: Vector3, ahead: Vector3) -> Basis:
	var y := -down_
	var z := -(ahead - y * ahead.dot(y))
	if z.length_squared() < 1e-6:
		z = Vector3.BACK - y * y.z
	z = z.normalized()
	return Basis(y.cross(z), y, z)

# --- Blows --------------------------------------------------------------------------------------------------------------------

## Hand places against the chest at times: [time, hand, chest yaw, bend, wrist], and where the weapon points against the body.
## With a direction the weapon goes exactly there: that way a blow passes in front of one while it counts (player.gd, _timers).
const BLOWS := [
	[[0.0, Vector3(0.3, 0.1, -0.3), 0.0, 0.0, -0.8, Vector3(0.3, 0.6, -0.7)], [0.28, Vector3(0.44, 0.36, 0.05), -0.65, -0.08, 0.1, Vector3(0.75, 0.6, 0.35)], [0.4, Vector3(0.32, 0.26, -0.36), -0.15, 0.08, -1.0, Vector3(0.8, 0.2, -0.6)], [0.5, Vector3(0.02, 0.16, -0.52), 0.35, 0.18, -1.7, Vector3(0.0, -0.05, -1.0)], [0.6, Vector3(-0.26, 0.04, -0.36), 0.7, 0.2, -1.6, Vector3(-0.8, -0.2, -0.6)], [0.72, Vector3(-0.3, -0.02, -0.3), 0.8, 0.18, -1.6, Vector3(-0.92, -0.3, -0.15)], [1.0, Vector3(0.3, 0.1, -0.3), 0.0, 0.0, -0.8, Vector3(0.3, 0.6, -0.7)]],
	[[0.0, Vector3(0.1, 0.1, -0.35), 0.0, 0.0, -0.8, Vector3(-0.3, 0.6, -0.7)], [0.28, Vector3(-0.22, 0.24, -0.26), 0.7, 0.0, -0.5, Vector3(-0.85, 0.5, 0.15)], [0.4, Vector3(-0.1, 0.2, -0.42), 0.3, 0.1, -1.0, Vector3(-0.8, 0.2, -0.6)], [0.5, Vector3(0.16, 0.14, -0.52), -0.15, 0.15, -1.6, Vector3(0.0, 0.0, -1.0)], [0.6, Vector3(0.38, 0.08, -0.38), -0.5, 0.12, -1.5, Vector3(0.8, -0.1, -0.6)], [0.72, Vector3(0.48, 0.05, -0.2), -0.7, 0.1, -1.5, Vector3(0.95, -0.15, -0.1)], [1.0, Vector3(0.3, 0.1, -0.3), 0.0, 0.0, -0.8, Vector3(0.3, 0.6, -0.7)]],
	[[0.0, Vector3(0.25, 0.1, -0.3), 0.0, 0.0, -0.8, Vector3(0.2, 0.7, -0.7)], [0.4, Vector3(0.16, 0.6, 0.02), -0.2, -0.3, 0.5, Vector3(0.12, 0.6, 0.8)], [0.5, Vector3(0.1, 0.5, -0.32), 0.0, 0.05, -0.5, Vector3(0.05, 0.75, -0.65)], [0.58, Vector3(0.05, 0.22, -0.52), 0.1, 0.35, -1.5, Vector3(0.0, 0.05, -1.0)], [0.68, Vector3(0.0, -0.14, -0.42), 0.15, 0.58, -1.7, Vector3(0.0, -0.55, -0.85)], [0.8, Vector3(0.0, -0.16, -0.4), 0.15, 0.55, -1.7, Vector3(0.0, -0.6, -0.8)], [1.0, Vector3(0.3, 0.1, -0.3), 0.0, 0.0, -0.8, Vector3(0.3, 0.6, -0.7)]],
	[[0.0, Vector3(0.16, 0.15, -0.2), 0.0, 0.0, -0.6], [0.14, Vector3(0.17, 0.2, -0.14), 0.0, -0.12, -0.4], [0.28, Vector3(0.14, 0.24, -0.55), 0.0, 0.34, -0.4], [0.5, Vector3(0.14, 0.24, -0.53), 0.0, 0.3, -0.4], [1.0, Vector3(0.2, 0.1, -0.25), 0.0, 0.0, -0.6]],
	[[0.0, Vector3(0.2, 0.1, -0.3), 0.0, 0.1, -0.8, Vector3(0.2, 0.7, -0.7)], [0.35, Vector3(0.2, 0.52, -0.1), -0.3, -0.1, 0.0, Vector3(0.15, 0.85, 0.5)], [0.55, Vector3(0.04, 0.22, -0.48), 0.1, 0.35, -2.2, Vector3(0.0, 0.1, -1.0)], [0.85, Vector3(0.0, 0.05, -0.42), 0.1, 0.45, -2.2, Vector3(0.0, -0.45, -0.9)], [1.0, Vector3(0.2, 0.1, -0.3), 0.0, 0.0, -0.8, Vector3(0.2, 0.6, -0.7)]],
	[[0.0, Vector3(0.25, 0.1, -0.2), 0.0, 0.0, -0.8], [0.4, Vector3(0.38, 0.5, 0.25), -0.5, -0.2, 0.0], [0.6, Vector3(0.1, 0.45, -0.5), 0.35, 0.2, -1.2], [1.0, Vector3(0.2, 0.0, -0.3), 0.0, 0.0, -0.8]],
]

func _swing_pose() -> Dictionary:
	if swing < 0.0:
		return {}
	var keys: Array = BLOWS[swing_kind]
	var i := 0
	while i < keys.size() - 2 and swing > keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var t := clampf((swing - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	t = smoothstep(0.0, 1.0, t) if i == 0 or i >= keys.size() - 2 else t * t if i == 1 else t       # winds up, comes down without a halt, settles
	var points := (a[5] as Vector3).normalized().slerp((b[5] as Vector3).normalized(), t) if a.size() > 5 else Vector3.ZERO
	var right: Vector3 = (a[1] as Vector3).lerp(b[1], t)
	var share := smoothstep(0.0, 0.12, swing) * (1.0 - smoothstep(0.82, 1.0, swing))
	var both := swing_kind in [2, 3, 4]
	return {"right": right, "left": Vector3(-right.x, right.y, right.z) if swing_kind == 3 else right + Vector3(-0.1, -0.06, 0.04), "yaw": lerpf(a[2], b[2], t), "bend": lerpf(a[3], b[3], t),
			"wrist": lerpf(a[4], b[4], t), "share": share, "left_share": share if both else 0.0, "points": points}
