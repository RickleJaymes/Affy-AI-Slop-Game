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
var gun := &""                       ## a gun in both hands, see arm()
var raised := 0.0                    ## the gun at the shoulder
var recoil := 0.0                    ## 1 right after a shot, springs back by itself
var kick := 0.3                      ## how hard the last one was, 0 to 1
var _recoil_v := 0.0
var _kick_way := Vector2.ZERO
var clip := &""                      ## what the hands are doing with it, see GunClips
var clip_u := 0.0                    ## how far that is, 0..1
var empty := false                   ## the slide stays back
var hang := 0.0                      ## by the hands from an edge
var _rig: Node3D
var _parts := {}
var _fresh: MeshInstance3D
var _slung: BoneAttachment3D
var _slung_id := &""
var _run := 0.0
var _g3 := Transform3D.IDENTITY      ## where the gun is, body space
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


## A gun for both hands; &"" puts it away.
var fits: Array = []                          ## parts on the gun: set before arm()
var _fits_on: Array = []

func arm(id: StringName) -> void:
	if id == &"mounted":
		id = &"baler"
	if gun == id and (id == &"" or fits == _fits_on):
		return
	_fits_on = fits.duplicate()
	gun = id
	clip = &""
	if _rig:
		_rig.queue_free()
		_rig = null
	_parts = {}
	if id == &"":
		return
	hold("")
	_rig = Node3D.new()
	add_child(_rig)
	var p := Guns.parts(id)
	for k: String in p:
		if p[k]:
			var m := MeshInstance3D.new()
			m.mesh = p[k]
			_rig.add_child(m)
			_parts[k] = m
	for part: StringName in _fits_on:
		var m := MeshInstance3D.new()
		m.mesh = Guns.part(id, part)
		_rig.add_child(m)
	_fresh = MeshInstance3D.new()
	_fresh.mesh = p.mag if p.mag and id not in [&"pump", &"lever"] else Props.get_mesh("shell", 0 if id == &"pump" else 1)
	_fresh.visible = false
	_rig.add_child(_fresh)


## What hangs on the back or at the hip while the other one is in the hands.
func sling(id: StringName) -> void:
	if _slung_id == id:
		return
	_slung_id = id
	if _slung:
		_slung.queue_free()
		_slung = null
	if id == &"":
		return
	_slung = BoneAttachment3D.new()
	sk.add_child(_slung)
	var m := MeshInstance3D.new()
	var small: bool = Arsenal.of(id).get("small", false)
	m.mesh = Guns.whole(id) if Arsenal.is_gun(id) else Props.get_mesh(String(id))
	_slung.bone_idx = HIPS if small else CHEST
	m.transform = Transform3D(Basis.from_euler(Vector3(-1.45, 0.0, 0.0)), Vector3(0.2, -0.02, 0.02)) if small else Transform3D(Basis.from_euler(Vector3(1.15, PI / 2, 0.0), EULER_ORDER_ZYX), Vector3(0.06, 0.12, 0.2))
	_slung.add_child(m)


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
	if name in ["tophat", "taco", "duck", "gnome", "antlers"]:
		m.mesh = Props.get_mesh({"tophat": "top_hat", "taco": "taco_hat", "duck": "hat_duck", "gnome": "hat_gnome", "antlers": "hat_antlers"}[name])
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
	if gun != &"" and _rig:
		return _rig.global_transform * (Guns.POINTS[gun].muzzle as Vector3)
	return _hand.global_transform * Vector3(0, 0.07, -0.33)


## Where empty cases fly out.
func port() -> Transform3D:
	return Transform3D(_rig.global_basis, _rig.global_transform * (Guns.POINTS[gun].port as Vector3)) if gun != &"" and _rig else _hand.global_transform


## How fast a blow (kinds 0 to 2) goes on, in shares a second: up in no time, through quicker still, and then it settles.
static func pace(kind: int, at: float) -> float:
	if kind == 2:
		return 1.2 if at < 0.4 else 2.0 if at < 0.66 else 0.8
	return 2.8 if at < 0.28 else 3.4 if at < 0.4 else 2.3 if at < 0.6 else 1.0


## A shot goes off in its hands.
func fire(much: float) -> void:
	recoil = 1.0
	_recoil_v = 0.0
	kick = much
	_kick_way = Vector2(randf_range(-1, 1), randf_range(-1, 1))


static func _damp(now: float, to: float, speed: float, delta: float) -> float:
	return lerpf(now, to, 1.0 - exp(-speed * delta))


func animate(delta: float) -> void:
	_t += delta
	jolt = move_toward(jolt, 0.0, delta * 4.5)
	var left := minf(delta, 0.1)
	while left > 0.0:                                         # a spring: back hard, a little past it, and home
		var dt := minf(left, 0.012)
		left -= dt
		_recoil_v += (-recoil * lerpf(900.0, 420.0, kick) - _recoil_v * lerpf(34.0, 23.0, kick)) * dt
		recoil += _recoil_v * dt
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
	var long: bool = gun != &"" and not Guns.POINTS[gun].get("small", false)
	var up := maxf(raised, aim)
	_run = _damp(_run, run if up < 0.3 and clip == &"" else 0.0, 9.0, delta)
	var turned := lerpf(0.0, 0.62 if long else 0.12, up) + (0.22 * (1.0 - up) if long else 0.0) if gun != &"" else aim * 0.28
	_g[CHEST] = Basis(Vector3.UP, twist * (0.8 - up * 0.6) + s_yaw - turned + jolt * 0.75 - recoil * kick * 0.07) * Basis(Vector3.RIGHT, -fwd - s_fwd + pitch * 0.3 * (0.4 + aim * 0.6) + recoil * lerpf(0.02, 0.13, kick)) * Basis(Vector3.BACK, roll_side)
	var look := clampf(pitch, -0.9, 0.9)
	_g[HEAD] = Basis(Vector3.UP, s_yaw * 0.25 - aim * 0.05) * Basis(Vector3.BACK, -0.16 * aim if long else 0.0) * Basis(Vector3.RIGHT, look * 0.75 + talk * sin(_t * 9.0) * 0.05 - down * 0.1)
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
		if hang > 0.0:
			foot = foot.lerp(Vector3(0.1 * x + sin(_t * 1.6) * 0.05, 0.1 + 0.07 * x, 0.1 + sin(_t * 2.1 + x) * 0.07), hang)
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
		if hang > 0.0:
			relaxed = relaxed.lerp(Vector3(0.05 * x, 0.52, -0.14), hang)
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
	if _rig:
		_rig.visible = hang < 0.5 and (swing < 0.0 or swing_kind == 3) and roll < 0.0 or down > 0.5
		if _rig.visible:
			_gun_arms(delta, chest_at, at, long)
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
	if _rig:
		_rig.transform = whole * _g3
	if not dead:                                       # carried low and out to the side, so one sees it; straight for the blow
		_carry = _damp(_carry, 1.0 if swing < 0.0 and aim < 0.1 and held in ["pipe", "machete", "axe"] else 0.0, 14.0, delta)
		_item.basis = Basis.from_euler(Vector3(0.5, -0.75, -0.2) * _carry)


## How a hand lies against something: [palm, fingers], gun space, for the left one.
const GRIPS := {&"fore": [Vector3(0.25, 1, 0), Vector3(0.62, 0.05, -0.8)], &"side": [Vector3(1, 0, 0), Vector3(0, 0.45, -0.9)], &"cup": [Vector3(0, 1, 0), Vector3(0.85, 0.1, -0.5)], &"over": [Vector3(0, -1, 0), Vector3(0.9, 0, -0.45)],
	&"pinch": [Vector3(0.8, 0.5, 0), Vector3(0.2, 0.5, -0.8)], &"slap": [Vector3(0, 0, 1), Vector3(0.2, 1, 0)], &"feed": [Vector3(0.6, 0, -0.8), Vector3(0.3, -0.9, -0.3)], &"top": [Vector3(0, 1, 0), Vector3(0.3, 0, -1)], &"pistol": [Vector3(0.9, 0.35, 0), Vector3(0.5, -0.35, -0.8)]}


## Holds the gun, aims it, and does to it what the clip says.
func _gun_arms(delta: float, chest_at: Vector3, at: Callable, long: bool) -> void:
	var pts: Dictionary = Guns.POINTS[gun]
	var level := Basis(Vector3.RIGHT, pitch)
	var tilt := Basis(Vector3.RIGHT, -crouch * 0.15)
	var breathe := Vector3(0, sin(_t * 1.7) * 0.004, 0)
	var low: Transform3D
	var ahead: Transform3D
	var aimed: Transform3D
	var eye: Vector3 = at.call(HEAD) + _g[HEAD] * Vector3(0, 0.1, -0.06)
	if long:
		low = Transform3D(tilt * Basis.from_euler(Vector3(-0.5, 0.62, 0.0)), chest_at + Vector3(0.13, 0.06, -0.24))
		ahead = Transform3D(level, chest_at + Vector3(0.155, 0.2, 0.02) + level * Vector3(0, 0, -0.22))
		aimed = Transform3D(level, eye + Vector3(0.045, 0, 0) + level * Vector3(0, -float(pts.sight) - 0.015, -0.2))
	else:
		low = Transform3D(Basis.from_euler(Vector3(-0.75, 0.25, 0.0)), chest_at + Vector3(0.1, 0.05, -0.3))
		ahead = Transform3D(level, chest_at + Vector3(0.07, 0.26, 0) + level * Vector3(0, 0, -0.42))
		aimed = Transform3D(level, eye + Vector3(0.02, 0, 0) + level * Vector3(0, -float(pts.sight) - 0.01, -0.44))
	var across := Transform3D(Basis.from_euler(Vector3(0.55, 0.85, 0.2)), chest_at + Vector3(0.12 + sin(_phase) * 0.02, 0.08 + absf(sin(_phase)) * 0.025, -0.24)) if long else low
	var g := low.interpolate_with(across, _run).interpolate_with(ahead, raised * (1.0 - _run)).interpolate_with(aimed, aim)
	g.origin += breathe
	var busy := 0.0
	if clip != &"" and GunClips.GUN.has(clip):
		var add := GunClips.offset(clip, clip_u)
		var base := g
		if GunClips.GUN[clip].get("sounds", []).size() > 0 and clip not in [&"pump", &"lever", &"bolt_action"]:       # a reload is done in front of the chest
			busy = smoothstep(0.0, 0.1, clip_u) * (1.0 - smoothstep(0.88, 1.0, clip_u))
			if clip in [&"shells_load", &"shells_port"]:
				busy = 1.0
			elif clip == &"shells_start":
				busy = smoothstep(0.0, 0.9, clip_u)
			elif clip == &"shells_end":
				busy = 1.0 - smoothstep(0.6, 1.0, clip_u)
			var mid := Transform3D(Basis.from_euler(Vector3(-0.1, 0.42, 0.0)), chest_at + (Vector3(0.12, 0.17, -0.27) if long else Vector3(0.07, 0.2, -0.35)))
			base = g.interpolate_with(mid, busy)
		g = Transform3D(Basis.from_euler(base.basis.orthonormalized().get_euler() + add[1]), base.origin + add[0])
	var hard := recoil * lerpf(0.75, 1.0, 1.0 - aim)                    # steadier against the shoulder
	g = g * Transform3D(Basis.from_euler(Vector3(hard * (lerpf(0.05, 0.3, kick) if long else lerpf(0.14, 0.5, kick)), _kick_way.x * hard * 0.05, _kick_way.y * hard * lerpf(0.04, 0.12, kick))),
			Vector3(_kick_way.x * hard * 0.006, hard * lerpf(0.004, 0.02, kick), hard * (lerpf(0.05, 0.13, kick) if long else lerpf(0.03, 0.07, kick))))
	_g3 = g
	_work(pts)
	for i in [1, 0]:
		var x := -1.0 if i == 0 else 1.0
		var sh: Vector3 = at.call(ARM_L + i * 3)
		var hand := _hand_on(i, pts, g, chest_at, sh, long)
		if i == 0 and swing >= 0.0:                                   # the shove: that hand goes out on its own
			hand = Transform3D(_g[CHEST], sh + Vector3(0.1, -0.02, -0.5 * sin(clampf(swing * 1.6, 0.0, 1.0) * PI)))
		if i == 0 and down > 0.5 and clip == &"":                       # propped up on the other arm
			hand = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-0.34, 0.1, 0.22))
		var wrist := hand.origin - hand.basis * Vector3(0, -0.075, -0.012)
		_limb(ARM_L + i * 3, sh, wrist, UPPER, FORE, Vector3(0.55 * x, -0.85, 0.25).normalized(), Vector3(0, 0, 1))
		_g[HAND_L + i * 3] = hand.basis.orthonormalized()


func _hand_on(i: int, pts: Dictionary, g: Transform3D, chest_at: Vector3, sh: Vector3, long: bool) -> Transform3D:
	var keys := GunClips.hand(clip, "right" if i == 1 else "left", clip_u) if clip != &"" and GunClips.GUN.has(clip) else []
	if keys.is_empty():
		return _spot([0.0, &"grip"], i, pts, g, chest_at, sh, long)
	var a := _spot(keys[0], i, pts, g, chest_at, sh, long)
	var b := _spot(keys[1], i, pts, g, chest_at, sh, long)
	return a.interpolate_with(b, keys[2])


func _spot(key: Array, i: int, pts: Dictionary, g: Transform3D, chest_at: Vector3, sh: Vector3, long: bool) -> Transform3D:
	var place: StringName = key[1]
	var off: Vector3 = key[2] if key.size() > 2 else Vector3.ZERO
	if place == &"belt":
		return Transform3D(Basis.from_euler(Vector3(0.3, 0, 0.0)), chest_at + _g[CHEST] * Vector3(-0.19 if i == 0 else 0.19, -0.2, -0.09))
	if i == 1 and place == &"grip":
		return g * Transform3D(Basis.IDENTITY, off)
	var grip: StringName = key[3] if key.size() > 3 else &"fore" if long else &"pistol"
	var how: Array = GRIPS[grip]
	var palm: Vector3 = (how[0] as Vector3).normalized()
	var out: Vector3 = how[1]
	if i == 1:
		palm.x = -palm.x
		out.x = -out.x
	out = (out - palm * out.dot(palm)).normalized()
	var x := palm if i == 0 else -palm
	var b := Basis(x, -out, x.cross(-out))
	var p: Vector3 = pts.fore if place == &"grip" else pts.mag + Vector3(0, 0, -0.05) if place == &"front" else Vector3.ZERO if place == &"gun" else pts.get(String(place), Vector3.ZERO)
	p += off
	if place == &"grip":
		if gun == &"pump":
			p.z += _back() * float(pts.travel)
		var spot := g * (p - palm * 0.028)
		for k in 6:                                                      # no further out than the arm is long
			if spot.distance_to(sh) < 0.56:
				break
			p.z += 0.045
			spot = g * (p - palm * 0.028)
		return Transform3D(g.basis * b, spot)
	return g * Transform3D(b, p - palm * 0.02)


func _back() -> float:
	return GunClips.bolt(clip, clip_u) if clip != &"" and GunClips.GUN.has(clip) else 0.0


## Moves what moves on the gun.
func _work(pts: Dictionary) -> void:
	var c: Dictionary = GunClips.GUN.get(clip, {})
	var mag: MeshInstance3D = _parts.get("mag")
	var bolt: MeshInstance3D = _parts.get("bolt")
	var at: Vector3 = pts.mag
	_fresh.visible = false
	if bolt:
		var back := maxf(_back(), clampf(recoil * 1.6, 0.0, 1.0) if clip == &"" and gun not in [&"pump", &"lever", &"goodbye"] else 0.0)
		if empty and clip == &"" and gun == &"nine":
			back = 1.0
		bolt.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, back * float(pts.travel)))
		if gun == &"goodbye":
			var lift := smoothstep(0.0, 0.25, back) * 0.95
			var hub := Vector3(0, 0.065, 0)
			bolt.transform = Transform3D(Basis(Vector3.BACK, lift), hub - Basis(Vector3.BACK, lift) * hub + Vector3(0, 0, back * float(pts.travel)))
	if c.has("open"):
		var out := smoothstep(c.open[0], c.open[0] + 0.05, clip_u) * (1.0 - smoothstep(c.open[1] - 0.03, c.open[1], clip_u))
		if gun == &"potato":
			var hinge := Vector3(0, 0.03, -0.12)
			var turn := Basis(Vector3.RIGHT, -out * 0.7)
			bolt.transform = Transform3D(turn, hinge - turn * hinge)
		elif mag:
			mag.transform = Transform3D(Basis(Vector3.BACK, clip_u * 9.0 * out), Vector3.ZERO)
			mag.position = at - mag.basis * at + Vector3(-0.034, -0.012, 0.0) * out
	elif mag:
		mag.transform = Transform3D.IDENTITY
		mag.visible = not (c.has("old") and clip_u >= c.old and clip_u < c.fresh[1])
	if gun == &"potato":
		mag.visible = clip == &"tube" and clip_u > 0.66
		mag.transform = bolt.transform
	if clip != &"" and GunClips.carries(clip, clip_u):                     # in the left hand: it goes where the hand goes
		_fresh.visible = true
		var keys := GunClips.hand(clip, "left", clip_u)
		var a := _free(keys[0], at, pts)
		var b := _free(keys[1], at, pts)
		_fresh.transform = a.interpolate_with(b, keys[2])


func _free(key: Array, at: Vector3, pts: Dictionary) -> Transform3D:
	if key[1] == &"belt":
		return Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(-0.3, -0.28, 0.1))
	var p: Vector3 = (pts.get(String(key[1]), at) as Vector3) + (key[2] if key.size() > 2 else Vector3.ZERO)
	return Transform3D(Basis.IDENTITY, p - at if Guns.parts(gun).mag and gun != &"sixer" else p)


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
