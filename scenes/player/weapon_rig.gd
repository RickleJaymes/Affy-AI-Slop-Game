## The weapon in the player's hands: where it is held (low, from the hip, down the sights, swinging),
## its moving parts, and which hand goes where. Works in chest space, see WeaponClips and ArmRig.
class_name WeaponRig
extends RefCounted

signal magazine_dropped(magazine: MeshInstance3D, grip: Vector3)

const EYE := Vector3(0.022, 0.128, -0.1)       ## aiming eye, head space
const LEAN := 0.21                             ## forward bend of the chest while aiming
const BUTT := 0.06                             ## room a gun part needs in front of the body
const HEEL := -0.13                      ## lower end of a butt, from the bore
const POCKET := 0.055                   ## the butt sits this far inside the middle of the upper arm
## Ways to carry a long gun, tried in this order: across the front, higher, on top of the belly.
const CARRY: Array[Array] = [
	[Vector3(0.12, 0.3, -0.24), Vector3(-0.42, 0.78, 0.12)],
	[Vector3(0.15, 0.38, -0.24), Vector3(-0.22, 0.86, 0.1)],
	[Vector3(0.18, 0.47, -0.22), Vector3(0.02, 0.95, 0.08)],
	[Vector3(0.2, 0.52, -0.24), Vector3(0.12, 1.0, 0.08)],
]
const PORT := Vector3(0.018, 0.02, -0.05)      ## ejection port of the shotguns
const FRESH := {&"shells_port": "shell", &"quad_port": "shell", &"shells_load": "shell", &"quad_load": "two_shells", &"cylinder": "speedloader"}

var mounts: Array[Node3D] = []                 ## [right hand, left hand]; the second is for paired guns
var data: WeaponData

var _arms: ArmRig
var _skeleton: Skeleton3D
var _models: Array[Node3D] = []
var _mags: Array[MeshInstance3D] = []
var _bolts: Array[MeshInstance3D] = []
var _fresh: MeshInstance3D                     # full magazine or shells in the left hand
var _info := {}
var _dropped := false
var _last_clip := &""
var _cycle := 0.0                              # slide thrown back by a shot
var _drawn := 0.0                     # how far back the string of a bow is
var _kick := 0.0
var _kick_vel := 0.0
var _side := 0                                 # paired guns: which one fired last
var _low := 0.0                                # 0 = carried low, 1 = up and ready
var _aim := 0.0
var _busy := 0.0                               # hands on the gun for a reload
var _run := 0.0
var _delta := 1.0 / 60.0
var _turned := 0.0                             # chest yaw of this frame
var _blade := 0.46                             # how side-on this body has to stand to reach along this gun
var _carry: Transform3D                        # carried low
var _slide := 0.0                              # support hand moved back along the fore-end
var _change := 0.0                             # 1..0 while a reload flows from one clip into the next
var _gun_before: Transform3D
var _hand_before: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _hand_now: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var missed := [0.0, 0.0]                       # how far each hand is from where it should be, for tests
var _in_hand := [Transform3D.IDENTITY, Transform3D.IDENTITY]     # what a hand carries sits here, gun space of the moves


func _init(chest: Node3D, arms: ArmRig, skeleton: Skeleton3D) -> void:
	_arms = arms
	_skeleton = skeleton
	for i in 2:
		var m := Node3D.new()
		chest.add_child(m)
		mounts.append(m)


func attach(model: Node3D, weapon: WeaponData) -> void:
	clear()
	data = weapon
	_info = (model.get_node("Mesh") as MeshInstance3D).mesh.get_meta("info", {})
	_models = [model]
	mounts[0].add_child(model)
	if data.hold == WeaponData.Hold.DUAL:
		var twin := model.duplicate() as Node3D
		mounts[1].add_child(twin)
		_models.append(twin)
	for m in _models:
		_mags.append(m.get_node_or_null("Mag"))
		_bolts.append(m.get_node_or_null("Bolt"))
	_fresh = MeshInstance3D.new()
	_fresh.visible = false
	_fresh.material_override = (model.get_node("Mesh") as MeshInstance3D).material_override
	mounts[0].add_child(_fresh)
	suit()


func clear() -> void:
	if _fresh:
		_fresh.queue_free()
	if _models.size() > 1 and is_instance_valid(_models[1]):
		_models[1].queue_free()
	_fresh = null
	data = null
	_models.clear()
	_mags.clear()
	_bolts.clear()


## Muzzle that fires next.
func muzzle(shot: int) -> Node3D:
	return _models[shot % _models.size()].get_node_or_null("Muzzle") if _models else null


func kick(amount: float) -> void:
	_kick_vel += amount * 9.0
	_cycle = 1.0
	_side = (_side + 1) % maxi(_models.size(), 1)


## How much the chest turns to the right: side-on while aiming, toward the camera while reloading.
func chest_yaw(w: WeaponHolder) -> float:
	if data == null:
		return 0.0
	if data.is_melee():
		var u := w.swing_progress()
		return -WeaponClips.swing_twist(w.swing_clip, u) if u >= 0.0 else 0.0
	var ready := _aim if data.hold != WeaponData.Hold.RIFLE else maxf(_aim, _low * 0.85)
	_turned = _blade * ready * (1.0 - _busy) + 0.8 * smoothstep(0.0, 1.0, _busy)
	return _turned


## Extra forward bend of a swing.
func bow(w: WeaponHolder) -> float:
	var u := w.swing_progress()
	if data == null or not data.is_melee() or u < 0.0:
		return 0.0
	return float(WeaponClips.SWINGS[w.swing_clip].get("bow", 0.15)) * sin(clampf((u - 0.2) / 0.6, 0.0, 1.0) * PI)


func aim_weight() -> float:
	return _aim * (1.0 - _busy)


func busy() -> float:
	return _busy


func update(delta: float, p: Player, combat: bool) -> void:
	var w := p.weapons
	_delta = delta
	_low = lerpf(_low, 1.0 if combat else 0.0, 1.0 - exp(-14.0 * delta))
	_aim = lerpf(_aim, 1.0 if p.is_aiming and (data and not data.is_melee()) else 0.0, 1.0 - exp(-13.0 * delta))
	_busy = move_toward(_busy, 1.0 if w.state == WeaponHolder.State.RELOADING else 0.0, delta * 7.0)
	_run = lerpf(_run, 1.0 if p.is_sprinting else 0.0, 1.0 - exp(-8.0 * delta))
	_cycle = move_toward(_cycle, 0.0, delta * 14.0)
	_change = move_toward(_change, 0.0, delta * 8.0)
	var k := Spring.step(_kick, _kick_vel, 320.0, 26.0, delta)
	_kick = k.x
	_kick_vel = k.y


## Places the weapon and the arms. `spine` is the chest and `head` the head, both in model space;
## `bob` a small sway from walking.
func pose(p: Player, spine: Basis, head: Transform3D, bob: Vector2) -> void:
	if data == null:
		_open_hands()
		return
	if data.is_melee():
		_pose_melee(p, bob)
		return
	var w := p.weapons
	var clip := w.clip
	var u := w.clip_progress() if clip else 0.0
	if clip != _last_clip or u < 0.05:
		_dropped = false
	if clip != _last_clip and clip and _last_clip and w.state == WeaponHolder.State.RELOADING:
		_change = 1.0
		_gun_before = mounts[0].transform
		_hand_before = _hand_now.duplicate()
	_last_clip = clip
	var gun := _held(p, spine, head)
	if _busy > 0.0:
		gun = gun.interpolate_with(_reload_base(spine), smoothstep(0.0, 1.0, _busy))
	var move: Array[Vector3] = WeaponClips.gun_offset(clip, u) if clip else ([Vector3.ZERO, Vector3.ZERO] as Array[Vector3])
	gun = _shifted(gun, move[0], move[1])
	if _change > 0.0:
		gun = gun.interpolate_with(_gun_before, smoothstep(0.0, 1.0, _change))
	var equip := w.equip_progress()
	gun.origin += Vector3(bob.x, bob.y - (1.0 - equip) * 0.25, 0.0)
	gun.basis = gun.basis * Basis(Vector3.RIGHT, -(1.0 - equip) * 0.8)
	gun = _thrust(gun, p.push_off.reach())
	var paired := data.hold == WeaponData.Hold.DUAL
	var back := _kick if not paired or _side == 0 else 0.0
	gun = _recoiled(gun, back)
	_move_bolts(w, clip, u)
	if paired:
		var left := _within_reach(0, _cleared(_recoiled(_mirrored(gun, spine), _kick - back)))
		mounts[1].transform = left
		gun = _within_reach(1, _cleared(gun))
	else:
		gun = _placed(gun, clip, u)
	mounts[0].transform = gun
	_twirl(clip, u)
	_place_hands(clip, u)
	_move_magazines(w, clip, u)


# ---------------------------------------------------------------- fitting gun, body and arms

## Finds the stance in which this body holds this gun with both hands. Called when either changes.
func suit() -> void:
	if data == null or data.is_melee() or _arms.torso == null:
		return
	_slide = 0.0
	_blade = 0.0 if data.hold == WeaponData.Hold.DUAL else 0.22
	if data.hold == WeaponData.Hold.RIFLE:
		_blade = 0.46
		while _blade < 0.76 and _aim_gap(_blade) > 0.004:
			_blade += 0.04
	_carry = _at(CARRY[0][0], CARRY[0][1])
	var least := INF
	for c in CARRY:
		var gun := _at(c[0], c[1])
		var fitted := _placed(gun, &"", 0.0)
		var gap := _left_gap(fitted) + maxf(_depth(fitted) - 0.02, 0.0) + fitted.origin.distance_to(gun.origin) * 0.25
		if gap < least - 0.015:
			least = gap
			_carry = gun


## Left hand's shortfall while aiming, for a chest turned this far.
func _aim_gap(yaw: float) -> float:
	var chest := Basis.from_euler(Vector3(-LEAN, -yaw, 0))
	var head := Transform3D(chest * Basis.from_euler(Vector3(LEAN * 0.6 - 0.12, yaw, -0.2)), chest * Vector3(0, 0.62, 0))
	return _left_gap(_within_reach(1, _at_eye(chest.inverse(), head, 0.0)))


func _left_gap(gun: Transform3D) -> float:
	_slide = _needed_slide(gun)
	return _arms.missing(0, _grip_wrist(0, gun).origin)


## Out of the body and within reach of both arms. The right hand never lets go; the left one may give up.
func _placed(gun: Transform3D, clip: StringName, u: float) -> Transform3D:
	gun = _cleared(gun)
	var keys: Array = WeaponClips.GUN[clip].get("left", []) if clip else []
	var on_gun := 1.0
	var k := 0
	var t := 0.0
	if keys:
		k = WeaponClips.segment(keys, u)
		t = WeaponClips.blend(keys, k, u)
		on_gun = lerpf(0.0 if keys[k][1] == &"belt" else 1.0, 0.0 if keys[k + 1][1] == &"belt" else 1.0, t)
	for turn in 3:
		_slide = _needed_slide(gun)
		var wrist := _grip_wrist(0, gun).origin
		if keys:
			wrist = _wrist(0, keys[k], gun).origin.lerp(_wrist(0, keys[k + 1], gun).origin, t)
		gun.origin += _arms.pull(0, wrist) * on_gun
		gun = _within_reach(1, gun)
		if clip and WeaponClips.GUN[clip].has("right"):
			var way: Array = WeaponClips.GUN[clip].right
			var n := WeaponClips.segment(way, u)
			gun.origin += _arms.pull(1, _wrist(1, way[n], gun).origin.lerp(_wrist(1, way[n + 1], gun).origin, WeaponClips.blend(way, n, u)))
	return gun


func _within_reach(i: int, gun: Transform3D) -> Transform3D:
	gun.origin += _arms.pull(i, ArmRig.hold(i, gun.basis, gun * _point("right"), &"grip").origin)
	return gun


func _grip_wrist(i: int, gun: Transform3D) -> Transform3D:
	return _wrist(i, [0.0, &"grip"], gun)


## The fore-end is long: an arm that is too short takes hold of it further back.
func _needed_slide(gun: Transform3D) -> float:
	var most := data.grip_slack
	if most <= 0.0:
		return 0.0
	_slide = most
	if _arms.missing(0, _grip_wrist(0, gun).origin) > 0.0:
		return most
	var near := 0.0
	var far := most
	for turn in 5:
		_slide = (near + far) * 0.5
		if _arms.missing(0, _grip_wrist(0, gun).origin) > 0.0:
			near = _slide
		else:
			far = _slide
	return far if far < most * 0.999 or near > 0.0 else 0.0


## Deepest part of the gun inside the body.
func _depth(gun: Transform3D) -> float:
	var worst := -1.0
	for p in _outline():
		worst = maxf(worst, _arms.torso.depth(gun * p) + BUTT)
	return worst


## Pushes the gun forward and up until no part of it is inside the body.
func _cleared(gun: Transform3D) -> Transform3D:
	var stock := float(_info.get("stock", 0.0))
	if stock > 0.0:
		gun.origin.x -= _pocket(gun, stock)
	for turn in 4:
		var worst := 0.002
		var push := Vector3.ZERO
		for p in _outline():
			var at := gun * p
			var deep := _arms.torso.depth(at) + BUTT
			if deep > worst:
				worst = deep
				push = (TorsoShape.outward(at) * Vector3(0.5, 1, 1) + Vector3.UP * 0.55).normalized() * deep
		if push == Vector3.ZERO:
			break
		gun.origin += push
	if stock > 0.0:
		# It rests against the front of the shoulder, never behind it.
		var out := TorsoShape.outward(gun * Vector3(0, -0.03, stock))
		var along := -gun.basis.z.normalized()
		var deep := _arms.torso.depth(gun * Vector3(0, -0.03, stock)) + 0.01
		if deep > 0.0:
			gun.origin += along * minf(deep / maxf(along.dot(out), 0.45), 0.2)
	return gun


## How far the butt has to come in to sit in the pocket of the shoulder, beside the upper arm: further out
## it would show through the sleeve.
func _pocket(gun: Transform3D, stock: float) -> float:
	var arm := _arms.shoulder(1)
	var out := 0.0
	for y in [-0.02, HEEL]:
		var at := gun * Vector3(0, y, stock)
		var near := smoothstep(0.26, 0.14, absf(at.y - arm.y + 0.04)) * smoothstep(-0.32, -0.18, at.z)
		out = maxf(out, clampf(at.x - arm.x + POCKET, 0.0, 0.13) * near)
	return out


func _outline() -> Array[Vector3]:
	var out: Array[Vector3] = [_point("right") + Vector3(0, -0.02, 0), _point("left"), Vector3(0, -0.03, -0.1)]
	if _mags and _mags[0] and data.hold == WeaponData.Hold.RIFLE:
		out.append(_point("mag"))
	return out


# ---------------------------------------------------------------- holding

## Pose without any reload: low, ready at the hip or at the eye.
func _held(p: Player, spine: Basis, head: Transform3D) -> Transform3D:
	var pitch := p.camera_rig.pitch
	var chest := spine.inverse()
	var level := chest * Basis(Vector3.RIGHT, pitch)
	var low: Transform3D
	var ready: Transform3D
	match data.hold:
		WeaponData.Hold.PISTOL:
			low = _at(Vector3(0.1, 0.2, -0.3), Vector3(-0.7, 0.1, 0.0))
			ready = Transform3D(level, Vector3(0.08, 0.36, -0.42))
		WeaponData.Hold.DUAL:
			low = _at(Vector3(0.2, 0.12, -0.3), Vector3(-0.8, -0.1, 0.1))
			ready = Transform3D(level, Vector3(0.15, 0.4, -0.45))
		_:
			low = _carry
			ready = Transform3D(level, Vector3(0.17, 0.39, -0.25))
	# Running with the gun up across the chest.
	var run := _at(Vector3(0.1, 0.34, -0.25), Vector3(0.75, 0.55, 0.35)) if data.hold == WeaponData.Hold.RIFLE else low
	var t := low.interpolate_with(run, _run).interpolate_with(ready, _low)
	if _aim > 0.01:
		var aimed: Transform3D
		if data.hold == WeaponData.Hold.DUAL:
			aimed = Transform3D(level * Basis(Vector3.BACK, 0.12), Vector3(0.105, 0.56, -0.5))
		else:
			aimed = _at_eye(chest, head, pitch)
		t = t.interpolate_with(aimed, _aim)
	return t


## Sights in line with the eye.
func _at_eye(chest: Basis, head: Transform3D, pitch: float) -> Transform3D:
	var level := chest * Basis(Vector3.RIGHT, pitch)
	var distance := 0.46 if data.hold == WeaponData.Hold.PISTOL else 0.27
	return Transform3D(level, chest * (head * EYE) + level * Vector3(0, -float(_info.get("sight", 0.06)) - 0.022, -distance))


func _reload_base(spine: Basis) -> Transform3D:
	var tilt := spine.get_euler().x
	match data.hold:
		WeaponData.Hold.PISTOL: return _at(Vector3(0.08, 0.42, -0.36), Vector3(-tilt * 0.5 - 0.1, 0.25, 0.0))
		WeaponData.Hold.DUAL: return _at(Vector3(0.14, 0.42, -0.38), Vector3(-tilt * 0.5, 0.0, 0.0))
	return _at(Vector3(0.13, 0.42, -0.27), Vector3(-tilt * 0.5 - 0.1, 0.5, 0.0))


static func _at(pos: Vector3, euler: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(euler), pos)


static func _shifted(gun: Transform3D, offset: Vector3, turn: Vector3) -> Transform3D:
	var e := gun.basis.orthonormalized().get_euler() + turn
	return Transform3D(Basis.from_euler(e), gun.origin + offset)


static func _recoiled(gun: Transform3D, amount: float) -> Transform3D:
	return gun * Transform3D(Basis(Vector3.RIGHT, amount * 0.08), Vector3(0, 0, amount * 0.05))


## The left gun of a pair: mirror image of the right one, both level.
static func _mirrored(gun: Transform3D, _spine: Basis) -> Transform3D:
	var e := gun.basis.get_euler()
	return Transform3D(Basis.from_euler(Vector3(e.x, -e.y, -e.z)), gun.origin * Vector3(-1, 1, 1))


func _point(id: String) -> Vector3:
	var a: Array = _info.get(id, [0, 0, 0])
	return Vector3(a[0], a[1], a[2])


# ---------------------------------------------------------------- moving parts

func _move_bolts(w: WeaponHolder, clip: StringName, u: float) -> void:
	var travel := float(_info.get("travel", 0.0))
	var back := WeaponClips.bolt(clip, u) if clip else 0.0
	for i in _models.size():
		var shot := _cycle if (_models.size() == 1 or i == _side) and data.cycle == &"" else 0.0
		var bolt := _bolts[i]
		if bolt and data.reload in [WeaponData.Reload.CROSSBOW, WeaponData.Reload.BOW]:
			_draw_string(bolt, w, clip, u)
		elif bolt:
			bolt.position.z = maxf(back, shot) * travel
			if data.cycle == &"bolt_action":            # handle up before it slides
				var lift := smoothstep(0.0, 0.25, back) * 0.95
				var hub := Vector3(0, 0.02, 0)
				bolt.transform = Transform3D(Basis(Vector3.BACK, lift), hub - Basis(Vector3.BACK, lift) * hub + Vector3(0, 0, back * travel))


func _move_magazines(w: WeaponHolder, clip: StringName, u: float) -> void:
	var c: Dictionary = WeaponClips.GUN[clip] if clip else {}
	for i in _models.size():
		_place_mag(i, w, clip, c, u)
	_fresh.visible = false
	if not c.has("both") and clip and WeaponClips.carries(clip, u):
		_show_fresh(clip, c, u)


func _place_mag(i: int, w: WeaponHolder, clip: StringName, c: Dictionary, u: float) -> void:
	var mag := _mags[i]
	if mag == null:
		return
	mag.transform = Transform3D.IDENTITY
	mag.visible = true
	if data.reload == WeaponData.Reload.CROSSBOW:
		mag.visible = w.get_mag() > 0 if not clip else u >= c.fresh[1]
		return
	if data.reload == WeaponData.Reload.BOW:            # the arrow comes back with the string
		mag.visible = w.get_mag() > 0 if not clip else u >= c.nocked
		mag.position.z = -float(_info.nock) * (1.0 - _drawn)
		return
	if c.has("open"):                                   # cylinder on its crane
		var out := smoothstep(c.open[0], c.open[0] + 0.05, u) * (1.0 - smoothstep(c.open[1] - 0.03, c.open[1], u))
		mag.transform = Transform3D(Basis(Vector3.BACK, u * 9.0 * out), Vector3.ZERO)
		var hub := _point("mag")
		mag.position = hub - mag.basis * hub + Vector3(-0.034, -0.012, 0.0) * out
		return
	if not c.has("old"):
		return
	if u >= c.old and u < c.fresh[1]:
		mag.visible = false
		if not _dropped and (i == _models.size() - 1):
			_dropped = true
			for m in _mags:
				magazine_dropped.emit(m, _point("mag"))
	elif c.has("old_in_hand") and u >= c.old_in_hand and u < c.old:
		mag.transform = _from_hand(_point("mag"))


func _show_fresh(clip: StringName, c: Dictionary, u: float) -> void:
	_fresh.visible = true
	if FRESH.has(clip):
		_fresh.mesh = load("res://assets/models/%s.res" % FRESH[clip])
		_fresh.transform = _from_hand(Vector3.ZERO)
		return
	_fresh.mesh = _mags[0].mesh
	# A little askew until it finds the well.
	var grip := _point("mag")
	var there := _from_hand(grip)
	var askew := Basis(Vector3.RIGHT, -minf((there * grip).distance_to(grip) * 1.6, 0.4) * (1.0 - smoothstep(c.fresh[1] - 0.08, c.fresh[1], u)))
	_fresh.transform = there * Transform3D(askew, grip - askew * grip)


## Gun space transform of something the left hand carries by its point `grip`.
func _from_hand(grip: Vector3) -> Transform3D:
	var t: Transform3D = mounts[0].transform.affine_inverse() * (_in_hand[0] as Transform3D)
	return Transform3D(t.basis, t.origin - t.basis * grip)


## String forward after the shot, drawn when loaded.
func _draw_string(string: MeshInstance3D, w: WeaponHolder, clip: StringName, u: float) -> void:
	var drawn := 1.0 if w.get_mag() > 0 else 0.0
	if clip:
		var t: Array = WeaponClips.GUN[clip].string
		drawn = smoothstep(t[0], t[1], u)
	_drawn = drawn
	const TIPS := -0.275
	var depth := lerpf(0.02, 1.0, drawn)
	string.transform = Transform3D(Basis.from_scale(Vector3(1, 1, depth)), Vector3(0, 0, TIPS * (1.0 - depth)))


## Revolver tricks: the gun rolls around the trigger finger.
func _twirl(clip: StringName, u: float) -> void:
	var t := WeaponClips.window(clip, "spin", u) if clip else 0.0
	for i in _models.size():
		var hub := _point("right") + Vector3(0, 0.02, -0.04)
		var turn := Basis(Vector3.RIGHT, smoothstep(0.0, 1.0, t) * TAU)
		_models[i].transform = Transform3D(turn, hub - turn * hub)


# ---------------------------------------------------------------- hands

func _place_hands(clip: StringName, u: float) -> void:
	var c: Dictionary = WeaponClips.GUN[clip] if clip else {}
	_hand(1, c.get("right", []), u)
	if data.hold == WeaponData.Hold.DUAL:
		var m := mounts[1].transform
		_arms.take(0, ArmRig.hold(0, m.basis, m * _point("right"), &"grip"), _soon(20.0))
		_arms.curl(0, &"trigger", _soon(40.0), _skeleton)
	else:
		_hand(0, c.get("left", []), u)


func _hand(i: int, keys: Array, u: float) -> void:
	if keys.is_empty():
		keys = [[0.0, &"grip"], [1.0, &"grip"]]
	var gun := mounts[0].transform
	var k := WeaponClips.segment(keys, u)
	var t := WeaponClips.blend(keys, k, u)
	var from := _wrist(i, keys[k], gun)
	var to := _wrist(i, keys[k + 1], gun)
	var target := from.interpolate_with(to, t)
	var a := _grip_of(i, keys[k])
	var b := _grip_of(i, keys[k + 1])
	# Between two places the hand goes around the body, not through it.
	var deep := _arms.torso.depth(ArmRig.palm(i, target, a).lerp(ArmRig.palm(i, target, b), t)) + 0.05
	if deep > 0.0 and _moving(keys, k):
		target.origin += TorsoShape.outward(target.origin) * deep
	if _change > 0.0:
		target = target.interpolate_with(_hand_before[i], smoothstep(0.0, 1.0, _change))
	_hand_now[i] = target
	var hold := _palm_of(i, a).lerp(_palm_of(i, b), t)
	var wrist := _arms.take(i, target, _soon(20.0), hold, lerpf(ArmRig.GRIPS[a][3], ArmRig.GRIPS[b][3], t),
			lerpf(_firm(a), _firm(b), t))
	missed[i] = (wrist * hold).distance_to(target * hold)
	_arms.curl(i, _finger_pose(i, keys[k if t < 0.6 else k + 1]), _soon(36.0), _skeleton)
	# Something in this hand sits in the palm, and turns from lying along the arm to lying along the gun.
	var lies := _space(i, keys[k], gun).get_rotation_quaternion().slerp(_space(i, keys[k + 1], gun).get_rotation_quaternion(), t)
	_in_hand[i] = Transform3D(Basis(lies), wrist * hold)


static func _firm(grip: StringName) -> float:
	return ArmRig.FIRM if grip == &"grip" else 1.0


static func _palm_of(i: int, grip: StringName) -> Vector3:
	return ArmRig.palm(i, Transform3D.IDENTITY, grip)


static func _moving(keys: Array, k: int) -> bool:
	return keys[k][1] != &"grip" or keys[k + 1][1] != &"grip"


func _soon(speed: float) -> float:
	return 1.0 - exp(-speed * _delta)


## Axes a key of a hand is meant in: the gun's, or those of the pouch on the hip.
func _space(i: int, key: Array, gun: Transform3D) -> Basis:
	return Basis(Vector3.UP, (-1.0 if i == 0 else 1.0) * (PI * 0.5 - WeaponClips.POUCH_ANGLE)) if key[1] == &"belt" else gun.basis.orthonormalized()


func _wrist(i: int, key: Array, gun: Transform3D) -> Transform3D:
	return ArmRig.hold(i, _space(i, key, gun), _spot(key, i, gun), _grip_of(i, key))


func _grip_of(i: int, key: Array) -> StringName:
	return &"down" if key[1] == &"belt" else _grip_name(i, key)


func _grip_name(i: int, key: Array) -> StringName:
	if key[1] != &"grip":
		return key[3]
	return &"grip" if i == 1 else (&"wrap" if data.hold == WeaponData.Hold.PISTOL else &"under")


func _finger_pose(i: int, key: Array) -> StringName:
	if key[1] == &"belt":
		return &"down"
	return &"trigger" if i == 1 and key[1] == &"grip" else _grip_name(i, key)


## Point a key of a hand refers to, chest space.
func _spot(key: Array, i: int, gun: Transform3D) -> Vector3:
	var offset: Vector3 = key[2] if key.size() > 2 else Vector3.ZERO
	match key[1]:
		&"grip":
			var at := _point("right" if i == 1 else "left")
			if i == 0:
				at.z += _slide + (_bolts[0].position.z if _info.has("pump") and _bolts[0] else 0.0)
			return gun * (at + offset)
		&"mag":
			return gun * (_point("mag") + offset)
		&"bolt":
			var bolt := _point("bolt")
			if _bolts[0]:
				bolt = _bolts[0].transform * bolt
			return gun * (bolt + offset)
		&"gun":
			return gun * offset
		&"port":                                             # where the empties come out
			return gun * (PORT + offset)
		&"front":                                            # tip of the rod under a revolver's barrel
			return gun * (_point("mag") + Vector3(0, 0, -0.06) + offset)
	return _arms.torso.skin(WeaponClips.POUCH_HEIGHT, (-1.0 if i == 0 else 1.0) * WeaponClips.POUCH_ANGLE, 0.05) + offset


func _pose_melee(p: Player, bob: Vector2) -> void:
	var w := p.weapons
	var u := w.swing_progress()
	var both := data.hold == WeaponData.Hold.TWO_HANDED
	var t := WeaponClips.swing_pose(w.swing_clip if u >= 0.0 else data.swings[0], maxf(u, 0.0))
	t.origin += Vector3(bob.x, bob.y - (1.0 - w.equip_progress()) * 0.3, 0.0)
	t = _thrust(t, p.push_off.reach())
	var grip := _point("right")
	# Out of the belly first, then no further than the arms go.
	for hand in 2 if both else 1:
		var at: Vector3 = t * ((_point("left") if hand else grip) - grip)
		t.origin += TorsoShape.outward(at) * maxf(_arms.torso.depth(at) + 0.07, 0.0)
	for turn in 2:
		if both:
			t.origin += _arms.pull(0, ArmRig.hold(0, t.basis, t * (_point("left") - grip), &"grip").origin)
		t.origin += _arms.pull(1, ArmRig.hold(1, t.basis, t.origin, &"grip").origin)
	mounts[0].transform = t * Transform3D(Basis.IDENTITY, -grip)
	_arms.take(1, ArmRig.hold(1, t.basis, t.origin, &"grip"), _soon(20.0))
	_arms.curl(1, &"grip", _soon(40.0), _skeleton)
	if both:
		_arms.take(0, ArmRig.hold(0, t.basis, mounts[0].transform * _point("left"), &"grip"), _soon(20.0))
	_arms.curl(0, &"grip" if both else &"loose", _soon(30.0), _skeleton)


## Shoved out in front of the chest, held across it.
func _thrust(t: Transform3D, out: float) -> Transform3D:
	if out <= 0.0:
		return t
	var across := Transform3D(t.basis.rotated(Vector3.UP, 0.75).rotated(Vector3.FORWARD, -0.35), Vector3(lerpf(t.origin.x, 0.04, 0.6), maxf(t.origin.y, 0.3), minf(t.origin.z, -0.3) - 0.24))
	return t.interpolate_with(across, out)


## Both arms around somebody, or against them. `at` is where their neck is, in the space of the chest.
func pose_hold(kill: bool, blade: bool, u: float, at: Vector3) -> void:
	var on := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.82, 1.0, u) if kill else 1.0)
	var rest := Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -0.25))
	if kill:
		# The left arm goes around the neck, the hand over the mouth.
		var mouth := ArmRig.hold(0, Basis(Vector3.UP, 0.7), at + Vector3(0.02, 0.12, -0.13), &"slap")
		_arms.take(0, _from_rest(0, rest, mouth, on), 1.0)
		_arms.curl(0, &"side", 0.3, _skeleton)
		if blade:
			var t := WeaponClips.swing_pose(&"quiet", u)
			t.origin += _arms.pull(1, ArmRig.hold(1, t.basis, t.origin, &"grip").origin)
			mounts[0].transform = t * Transform3D(Basis.IDENTITY, -_point("right"))
			_arms.take(1, ArmRig.hold(1, t.basis, t.origin, &"grip"), 1.0)
			_arms.curl(1, &"grip", 0.4, _skeleton)
		else:
			var jerk := smoothstep(0.5, 0.58, u) * 0.1
			_arms.take(1, _from_rest(1, rest, ArmRig.hold(1, Basis(Vector3.UP, -0.9), at + Vector3(0.09 - jerk, 0.16, -0.05 + jerk), &"slap"), on), 1.0)
			_arms.curl(1, &"side", 0.3, _skeleton)
		return
	mounts[0].transform = Transform3D(Basis(Vector3.RIGHT, -1.2), Vector3(0.3, -0.2, 0.1))
	var shake := Vector3(sin(u * 61.0), sin(u * 47.0), 0) * 0.012
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms.take(i, _from_rest(i, rest, ArmRig.hold(i, Basis.IDENTITY, at + Vector3(side * 0.13, -0.1, 0.1) + shake * side, &"feed"), on), 1.0)
		_arms.curl(i, &"cup", 0.3, _skeleton)


func _from_rest(i: int, rest: Transform3D, to: Transform3D, on: float) -> Transform3D:
	var from := ArmRig.hold(i, rest.basis, rest.origin + Vector3(-0.2 if i == 0 else 0.2, 0, 0), &"feed")
	var t := from.interpolate_with(to, on)
	t.origin += _arms.pull(i, t.origin)
	return t


func _open_hands() -> void:
	for i in 2:
		_arms.curl(i, &"loose", 0.3, _skeleton)
