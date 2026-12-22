## The weapon in the player's hands: where it is held (low, from the hip, down the sights, swinging),
## its moving parts, and which hand goes where. Works in chest space, see WeaponClips and ArmRig.
class_name WeaponRig
extends RefCounted

signal magazine_dropped(magazine: MeshInstance3D, grip: Vector3)

const EYE := Vector3(0.022, 0.128, -0.1)       ## aiming eye, head space
const FRESH := {&"shells_load": "shell", &"quad_load": "two_shells", &"cylinder": "speedloader"}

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
var _kick := 0.0
var _kick_vel := 0.0
var _side := 0                                 # paired guns: which one fired last
var _low := 0.0                                # 0 = carried low, 1 = up and ready
var _aim := 0.0
var _busy := 0.0                               # hands on the gun for a reload
var _run := 0.0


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
	var bladed := 0.0 if data.hold == WeaponData.Hold.DUAL else (0.22 if data.hold == WeaponData.Hold.PISTOL else 0.46)
	return bladed * _aim * (1.0 - _busy) + 0.8 * smoothstep(0.0, 1.0, _busy)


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
	_low = lerpf(_low, 1.0 if combat else 0.0, 1.0 - exp(-14.0 * delta))
	_aim = lerpf(_aim, 1.0 if p.is_aiming and (data and not data.is_melee()) else 0.0, 1.0 - exp(-13.0 * delta))
	_busy = move_toward(_busy, 1.0 if w.state == WeaponHolder.State.RELOADING else 0.0, delta * 7.0)
	_run = lerpf(_run, 1.0 if p.is_sprinting else 0.0, 1.0 - exp(-8.0 * delta))
	_cycle = move_toward(_cycle, 0.0, delta * 14.0)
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
		_pose_melee(p.weapons, bob)
		return
	var w := p.weapons
	var clip := w.clip
	var u := w.clip_progress() if clip else 0.0
	if clip != _last_clip or u < 0.05:
		_dropped = false
	_last_clip = clip
	var gun := _held(p, spine, head)
	if _busy > 0.0:
		gun = gun.interpolate_with(_reload_base(spine), smoothstep(0.0, 1.0, _busy))
	var move: Array[Vector3] = WeaponClips.gun_offset(clip, u) if clip else ([Vector3.ZERO, Vector3.ZERO] as Array[Vector3])
	gun = _shifted(gun, move[0], move[1])
	var equip := w.equip_progress()
	gun.origin += Vector3(bob.x, bob.y - (1.0 - equip) * 0.25, 0.0)
	gun.basis = gun.basis * Basis(Vector3.RIGHT, -(1.0 - equip) * 0.8)
	var paired := data.hold == WeaponData.Hold.DUAL
	var back := _kick if not paired or _side == 0 else 0.0
	var right := _recoiled(gun, back)
	right.origin += _shortfall(1, ArmRig.hold(1, right.basis, right * _point("right"), &"grip").origin)
	mounts[0].transform = right
	_twirl(clip, u)
	if paired:
		var left := _recoiled(_mirrored(gun, spine), _kick - back)
		left.origin += _shortfall(0, ArmRig.hold(0, left.basis, left * _point("right"), &"grip").origin)
		mounts[1].transform = left
	_move_parts(w, clip, u)
	_place_hands(clip, u)


# ---------------------------------------------------------------- holding

## Pose without any reload: low, ready at the hip or at the eye.
func _held(p: Player, spine: Basis, head: Transform3D) -> Transform3D:
	var pitch := p.camera_rig.pitch
	var chest := spine.inverse()
	var level := chest * Basis(Vector3.RIGHT, pitch)
	var low: Transform3D
	var ready: Transform3D
	var distance := 0.27
	match data.hold:
		WeaponData.Hold.PISTOL:
			low = _at(Vector3(0.1, 0.2, -0.3), Vector3(-0.7, 0.1, 0.0))
			ready = Transform3D(level, Vector3(0.08, 0.36, -0.42))
			distance = 0.46
		WeaponData.Hold.DUAL:
			low = _at(Vector3(0.2, 0.12, -0.3), Vector3(-0.8, -0.1, 0.1))
			ready = Transform3D(level, Vector3(0.15, 0.4, -0.45))
		_:
			low = _at(Vector3(0.09, 0.28, -0.27), Vector3(-0.5, 0.42, 0.12))
			ready = Transform3D(level, Vector3(0.15, 0.37, -0.28))
	# Running with the gun up across the chest.
	var run := _at(Vector3(0.1, 0.34, -0.25), Vector3(0.75, 0.55, 0.35)) if data.hold == WeaponData.Hold.RIFLE else low
	var t := low.interpolate_with(run, _run).interpolate_with(ready, _low)
	if _aim > 0.01:
		var aimed: Transform3D
		if data.hold == WeaponData.Hold.DUAL:
			aimed = Transform3D(level * Basis(Vector3.BACK, 0.12), Vector3(0.105, 0.56, -0.5))
		else:
			var eye := chest * (head * EYE)
			aimed = Transform3D(level, eye + level * Vector3(0, -float(_info.get("sight", 0.06)) - 0.022, -distance))
		t = t.interpolate_with(aimed, _aim)
	return t


func _reload_base(spine: Basis) -> Transform3D:
	var tilt := spine.get_euler().x
	match data.hold:
		WeaponData.Hold.PISTOL: return _at(Vector3(0.08, 0.42, -0.36), Vector3(-tilt * 0.5 - 0.1, 0.25, 0.0))
		WeaponData.Hold.DUAL: return _at(Vector3(0.14, 0.42, -0.38), Vector3(-tilt * 0.5, 0.0, 0.0))
	return _at(Vector3(0.1, 0.42, -0.27), Vector3(-tilt * 0.5 - 0.1, 0.25, 0.0))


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


## If the arm is too short for a pose, the weapon comes along rather than leaving the hand.
func _shortfall(i: int, wrist: Vector3) -> Vector3:
	var to := wrist - _arms.shoulders[i].position
	var over := to.length() - _arms.reach()
	return -to.normalized() * over if over > 0.0 else Vector3.ZERO


func _point(id: String) -> Vector3:
	var a: Array = _info.get(id, [0, 0, 0])
	return Vector3(a[0], a[1], a[2])


# ---------------------------------------------------------------- moving parts

func _move_parts(w: WeaponHolder, clip: StringName, u: float) -> void:
	var c: Dictionary = WeaponClips.GUN[clip] if clip else {}
	var travel := float(_info.get("travel", 0.0))
	var back := WeaponClips.bolt(clip, u) if clip else 0.0
	for i in _models.size():
		var shot := _cycle if (_models.size() == 1 or i == _side) and data.cycle == &"" else 0.0
		var bolt := _bolts[i]
		if bolt and data.reload == WeaponData.Reload.CROSSBOW:
			_draw_string(bolt, w, clip, u)
		elif bolt:
			bolt.position.z = maxf(back, shot) * travel
			if data.cycle == &"bolt_action":            # handle up before it slides
				var lift := smoothstep(0.0, 0.25, back) * 0.95
				var hub := Vector3(0, 0.02, 0)
				bolt.transform = Transform3D(Basis(Vector3.BACK, lift), hub - Basis(Vector3.BACK, lift) * hub + Vector3(0, 0, back * travel))
		_place_mag(i, w, clip, c, u)
	_fresh.visible = false
	if c.has("fresh") and not c.has("both") and u >= c.fresh[0] and u < c.fresh[1]:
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
		mag.position = _hand_spot(clip, u) - _point("mag")


func _show_fresh(clip: StringName, c: Dictionary, u: float) -> void:
	_fresh.visible = true
	var spot := _hand_spot(clip, u)
	if FRESH.has(clip):
		_fresh.mesh = load("res://assets/models/%s.res" % FRESH[clip])
		_fresh.transform = Transform3D(Basis.IDENTITY, spot)
		return
	_fresh.mesh = _mags[0].mesh
	# A little askew until it finds the well.
	var grip := _point("mag")
	var askew := Basis(Vector3.RIGHT, -minf(spot.distance_to(grip) * 1.6, 0.7) * (1.0 - smoothstep(c.fresh[1] - 0.08, c.fresh[1], u)))
	_fresh.transform = Transform3D(askew, spot - askew * grip)


## Where the left hand is, in the gun's space.
func _hand_spot(clip: StringName, u: float) -> Vector3:
	var keys: Array = WeaponClips.GUN[clip].left
	var i := WeaponClips.segment(keys, u)
	return mounts[0].transform.affine_inverse() * _spot(keys[i], 0).lerp(_spot(keys[i + 1], 0), WeaponClips.blend(keys, i, u))


## String forward after the shot, drawn when loaded.
func _draw_string(string: MeshInstance3D, w: WeaponHolder, clip: StringName, u: float) -> void:
	var drawn := 1.0 if w.get_mag() > 0 else 0.0
	if clip:
		var t: Array = WeaponClips.GUN[clip].string
		drawn = smoothstep(t[0], t[1], u)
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
		_arms.take(0, ArmRig.hold(0, m.basis, m * _point("right"), &"grip"), 1.0)
		_arms.curl(0, &"trigger", 0.5, _skeleton)
	else:
		_hand(0, c.get("left", []), u)


func _hand(i: int, keys: Array, u: float) -> void:
	if keys.is_empty():
		keys = [[0.0, &"grip"], [1.0, &"grip"]]
	var k := WeaponClips.segment(keys, u)
	var t := WeaponClips.blend(keys, k, u)
	var from := _wrist(i, keys[k])
	_arms.take(i, from.interpolate_with(_wrist(i, keys[k + 1]), t) if keys[k] != keys[k + 1] else from, 1.0)
	_arms.curl(i, _finger_pose(i, keys[k if t < 0.6 else k + 1]), 0.45, _skeleton)


func _wrist(i: int, key: Array) -> Transform3D:
	var gun := mounts[0].transform
	if key[1] == &"belt":
		return ArmRig.hold(i, Basis.IDENTITY, _spot(key, i), &"down")
	return ArmRig.hold(i, gun.basis, _spot(key, i), _grip_name(i, key))


func _grip_name(i: int, key: Array) -> StringName:
	if key[1] != &"grip":
		return key[3]
	return &"grip" if i == 1 or data.hold == WeaponData.Hold.PISTOL else &"under"


func _finger_pose(i: int, key: Array) -> StringName:
	if key[1] == &"belt":
		return &"down"
	return &"trigger" if i == 1 and key[1] == &"grip" else _grip_name(i, key)


## Point a key of a hand refers to, chest space.
func _spot(key: Array, i: int) -> Vector3:
	var offset: Vector3 = key[2] if key.size() > 2 else Vector3.ZERO
	var gun := mounts[0].transform
	match key[1]:
		&"grip":
			var at := _point("right" if i == 1 else "left")
			if i == 0 and _info.has("pump") and _bolts[0]:
				at.z += _bolts[0].position.z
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
	return WeaponClips.BELT + offset


func _pose_melee(w: WeaponHolder, bob: Vector2) -> void:
	var u := w.swing_progress()
	var both := data.hold == WeaponData.Hold.TWO_HANDED
	var t := WeaponClips.swing_pose(w.swing_clip if u >= 0.0 else (&"swing" if both else &"slash"), maxf(u, 0.0))
	t.origin += Vector3(bob.x, bob.y - (1.0 - w.equip_progress()) * 0.3, 0.0)
	var grip := _point("right")
	t.origin += _shortfall(1, ArmRig.hold(1, t.basis, t.origin, &"grip").origin)
	mounts[0].transform = t * Transform3D(Basis.IDENTITY, -grip)
	_arms.take(1, ArmRig.hold(1, t.basis, t.origin, &"grip"), 1.0)
	_arms.curl(1, &"grip", 0.5, _skeleton)
	if both:
		_arms.take(0, ArmRig.hold(0, t.basis, mounts[0].transform * _point("left"), &"grip"), 1.0)
	_arms.curl(0, &"grip" if both else &"loose", 0.4, _skeleton)


func _open_hands() -> void:
	for i in 2:
		_arms.curl(i, &"loose", 0.3, _skeleton)
