## The player's body: a sculpted, skinned survivor with procedural animation. Walk, sprint, crouch
## and air motion come from joint angles; the arms then reach for the grips of the held gun (IK).
## Faces -Z like every Godot node.
class_name SurvivorModel
extends Node3D

signal footfall        ## a foot touches down
signal magazine_dropped(magazine: MeshInstance3D)

@export var skin_color := Color(0.72, 0.52, 0.4)
@export var jacket_color := Color(0.27, 0.31, 0.22)
@export var pants_color := Color(0.2, 0.21, 0.24)

@export var hip_height := 0.95
## Walk cycles (two steps) per second: a slow base that rises gently with speed, so the legs take
## longer strides at a run instead of whirling.
@export var cadence_base := 0.72
@export var cadence_per_speed := 0.115

## Arm poses: [shoulder pitch (forward/up), inward swing, elbow bend], radians.
const POSES := {
	"melee_idle_r": Vector3(0.35, 0.0, 1.1),
	"melee_windup_r": Vector3(2.7, -0.4, 1.4), "melee_strike_r": Vector3(0.3, 0.7, 0.2),
}

const BODY := preload("res://assets/models/survivor.res")
const MATERIAL := preload("res://assets/materials/character_alive.tres")
const FADED := preload("res://assets/materials/character_faded.tres")

## Attachment points for weapon models.
var gun_mount: Node3D
var hand_mount: Node3D

var _hips: Node3D
var _spine: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []   # [left, right]
var _elbows: Array[Node3D] = []
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _pivots: Array[Node3D] = []       # one per skeleton bone, in CharacterBody.BONES order
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _grip_r := Vector3.ZERO           # where the hands go on the held gun
var _grip_l := Vector3.ZERO
var _hold := -1                       # WeaponData.Hold or -1 for empty hands
var _mag: MeshInstance3D              # moving parts of the held gun
var _bolt: MeshInstance3D
var _reload := -1.0                   # progress of the reload being shown, -1 when none
var _dropped := false
var _cycle := 0.0                     # bolt thrown back by a shot
var _hips_yaw := 0.0
var _sink := 0.0
var _phase := 0.0
var _time := 0.0
var _move_w := 0.0
var _ready_w := 0.0                   # 0 = low ready, 1 = aiming
var _reload_w := 0.0
var _air_w := 0.0
var _kick := 0.0
var _kick_vel := 0.0
var _dead := false


func _ready() -> void:
	_build()


func attach_weapon(model: Node3D, hold: WeaponData.Hold) -> void:
	_hold = hold
	_mag = model.get_node_or_null("Mag")
	_bolt = model.get_node_or_null("Bolt")
	(hand_mount if hold == WeaponData.Hold.MELEE else gun_mount).add_child(model)
	var info: Dictionary = (model.get_node("Mesh") as MeshInstance3D).mesh.get_meta("info", {})
	if info.has("right"):
		_grip_r = Vector3(info.right[0], info.right[1], info.right[2])
		_grip_l = Vector3(info.left[0], info.left[1], info.left[2])


func clear_weapon() -> void:
	_hold = -1
	_mag = null
	_bolt = null


## Colours of the chosen class.
func dress(skin: Color, jacket: Color, pants: Color, accent: Color) -> void:
	_mesh.set_instance_shader_parameter("skin_color", skin)
	_mesh.set_instance_shader_parameter("top_color", jacket)
	_mesh.set_instance_shader_parameter("bottom_color", pants)
	_mesh.set_instance_shader_parameter("accent_color", accent)


## Ghostly look while hidden from zombies.
func set_faded(faded: bool) -> void:
	_mesh.material_override = FADED if faded else MATERIAL
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if faded else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Recoil impulse for the held gun.
func kick(amount: float) -> void:
	_kick_vel += amount * 9.0
	_cycle = 1.0


## Collapse on the spot; animation stops afterwards.
func die() -> void:
	_dead = true
	gun_mount.visible = false
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:x", PI * 0.47, 0.9)
	tw.tween_property(self, "position:y", 0.15, 0.9)
	for i in 2:
		tw.tween_property(_shoulders[i], "rotation", Vector3(0.6, 0, 0.9 * (1.0 if i else -1.0)), 0.7)
		tw.tween_property(_elbows[i], "rotation:x", 0.3 + 0.4 * i, 0.7)
		tw.tween_property(_knees[i], "rotation:x", -0.5 - 0.3 * i, 0.7)
	tw.tween_method(func(_t: float) -> void: _sync_skeleton(), 0.0, 1.0, 0.95)


## Called by the player every physics tick.
func animate(delta: float, p: Player) -> void:
	if _dead:
		return
	_time += delta
	var speed := p.get_horizontal_speed()
	var w := p.weapons
	var smooth := 1.0 - exp(-10.0 * delta)
	_step_forward(speed, p, delta)
	_move_w = lerpf(_move_w, clampf(speed / 6.0, 0.0, 1.0), smooth)
	_air_w = lerpf(_air_w, 0.0 if p.is_on_floor() else 1.0, smooth)
	var combat := p.is_aiming or (w != null and w.combat_timer > 0.0)
	_ready_w = lerpf(_ready_w, 1.0 if combat else 0.0, 1.0 - exp(-14.0 * delta))
	var reloading := w != null and w.reload_progress() >= 0.0
	_reload = w.reload_progress() if reloading else -1.0
	_reload_w = move_toward(_reload_w, 1.0 if reloading else 0.0, delta * 7.0)
	_cycle = move_toward(_cycle, 0.0, delta * 14.0)
	# Damped spring for weapon recoil.
	var k := Spring.step(_kick, _kick_vel, 320.0, 26.0, delta)
	_kick = k.x
	_kick_vel = k.y

	var pitch := p.camera_rig.pitch
	_animate_body(p.crouch_amount, p.is_sprinting, pitch, speed)
	_animate_arms(speed, w)
	_animate_weapon(pitch, w)
	if _hold == WeaponData.Hold.RIFLE or _hold == WeaponData.Hold.PISTOL:
		_reach_for(1, gun_mount.transform * _grip_r, 1.0)
		_animate_reload(gun_mount.transform)
	_sync_skeleton()


func _animate_body(crouch: float, sprinting: bool, pitch: float, speed: float) -> void:
	var breathe := sin(_time * 1.8) * 0.01
	_hips.position.y = hip_height - crouch * 0.38 - _sink + breathe
	var lean := 0.08 + crouch * 0.35 + (0.22 if sprinting else 0.0) * _move_w
	# The chest turns toward the camera side while the hands work on the gun.
	var show := smoothstep(0.0, 1.0, _reload_w) * 0.95
	_hips.rotation.y = _hips_yaw
	_spine.rotation = Vector3(-lean + pitch * 0.4 * _ready_w * (1.0 - _reload_w), -_hips_yaw - show, 0.0)
	_head.rotation = Vector3(lean * 0.6 + pitch * 0.35 * _ready_w - _reload_w * 0.22, show * 0.7, 0.0)

	# Longer reach and higher heels the faster it goes.
	var going := clampf(speed / 1.2, 0.0, 1.0)
	var reach := lerpf(0.3, 0.8, _move_w * _move_w) * going
	# Spread legs reach less far down, so the hips dip with every step; a run keeps some float.
	_sink = (1.0 - cos(sin(_phase) * reach)) * lerpf(0.85, 0.5, _move_w) * (1.0 - crouch) * (1.0 - _air_w)
	var tuck := lerpf(0.55, 1.5, _move_w * _move_w) * going
	for i in 2:
		var at := _phase + (0.0 if i == 0 else PI)
		_thighs[i].rotation.x = sin(at) * reach + 0.12 * _move_w + crouch * 0.9 + _air_w * 0.5
		# The knee folds while the leg swings through and gives a little when it takes the weight.
		var through := pow(maxf(0.0, cos(at + 0.45)), 1.4)
		var weight := maxf(0.0, cos(at - 2.2)) * 0.22 * _move_w
		_knees[i].rotation.x = -through * tuck - weight - 0.06 - crouch * 1.5 - _air_w * 0.8


func _animate_arms(speed: float, w: WeaponHolder) -> void:
	# Free arm swing (opposite to the legs) is the base layer.
	var swing := sin(_phase) * lerpf(0.25, 0.8, _move_w) * minf(speed * 0.6, 1.0)
	var free_l := Vector3(-swing * 0.8, 0.0, 0.25 + _move_w * 0.6)
	var free_r := Vector3(swing * 0.8, 0.0, 0.25 + _move_w * 0.6)
	var pose_l := free_l
	var pose_r := free_r
	if _hold == WeaponData.Hold.MELEE:
		pose_r = _melee_pose(w.swing_progress() if w else -1.0) + Vector3(swing * 0.2, 0, 0)
	# Small bob of the gun arms while walking so they don't look glued on.
	var bob := Vector3(sin(_phase * 2.0) * 0.04 * _move_w, 0, 0)
	_set_arm(0, pose_l + bob, -1.0)
	_set_arm(1, pose_r + bob, 1.0)


## Melee arm pose over a swing: wind up, strike across the body, recover.
func _melee_pose(u: float) -> Vector3:
	var idle: Vector3 = POSES.melee_idle_r
	if u < 0.0:
		return idle
	var windup: Vector3 = POSES.melee_windup_r
	var strike: Vector3 = POSES.melee_strike_r
	if u < 0.3:
		return idle.lerp(windup, ease(u / 0.3, 0.5))
	if u < 0.55:
		return windup.lerp(strike, ease((u - 0.3) / 0.25, 2.2))
	return strike.lerp(idle, ease((u - 0.55) / 0.45, 0.6))


## side: -1 left, +1 right. Positive `inward` swings the arm toward the body's center line.
func _set_arm(i: int, pose: Vector3, side: float) -> void:
	_shoulders[i].rotation = Vector3(pose.x, 0.0, -side * pose.y)
	_elbows[i].rotation.x = pose.z


## Bends arm `i` so the palm lands on `target` (chest space). `weight` blends with the loose pose.
func _reach_for(i: int, target: Vector3, weight: float) -> void:
	if weight <= 0.01:
		return
	var side := -1.0 if i == 0 else 1.0
	var from := _shoulders[i].position
	var upper := absf(BODY.joints.forearm.y)
	var lower := absf(BODY.joints.hand.y) - upper
	var to := target - from
	var reach := clampf(to.length(), absf(upper - lower) + 0.01, upper + lower - 0.004)
	var dir := to.normalized()
	var bend := acos(clampf((upper * upper + reach * reach - lower * lower) / (2.0 * upper * reach), -1.0, 1.0))
	# Elbows point down and outward.
	var pole := Vector3(side * 0.55, -1.0, 0.25)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var u := (dir * cos(bend) + pole * sin(bend)).normalized()
	var f := (dir * reach - u * upper).normalized()
	var x := u.cross(f).normalized()
	var b := Basis(x, -u, x.cross(-u))
	_shoulders[i].quaternion = _shoulders[i].quaternion.slerp(b.get_rotation_quaternion(), weight)
	_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, u.angle_to(f), weight)


func _animate_weapon(pitch: float, w: WeaponHolder) -> void:
	var equip := w.equip_progress() if w and w.current else 1.0
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	# The chest leans; undo that so an aimed gun points where the camera does.
	var level := -_spine.rotation.x
	match _hold:
		WeaponData.Hold.RIFLE:
			pos = Vector3(0.09, 0.3, -0.27).lerp(Vector3(0.13, 0.5, -0.3), _ready_w)
			rot = Vector3(-0.5, 0.42, 0.12).lerp(Vector3(pitch + level, 0.0, 0.0), _ready_w)
		WeaponData.Hold.PISTOL:
			pos = Vector3(0.1, 0.2, -0.3).lerp(Vector3(0.05, 0.5, -0.5), _ready_w)
			rot = Vector3(-0.7, 0.1, 0.0).lerp(Vector3(pitch + level, 0.0, 0.0), _ready_w)
	pos.z += _kick * 0.05
	rot.x += _kick * 0.08
	if _reload_w > 0.0:
		var pistol := _hold == WeaponData.Hold.PISTOL
		var held := Vector3(0.08, 0.42, -0.36) if pistol else Vector3(0.1, 0.42, -0.27)
		var move := ReloadMotion.gun_offset(_hold as WeaponData.Hold, maxf(_reload, 0.0) if _reload >= 0.0 else 1.0)
		pos = pos.lerp(held + move[0], _reload_w)
		rot = rot.lerp(Vector3(level * 0.5 - 0.1, 0.25, 0.0) + move[1], _reload_w)
	pos.y -= (1.0 - equip) * 0.25 - sin(_phase * 2.0) * 0.012 * _move_w
	rot.x -= (1.0 - equip) * 0.8
	gun_mount.position = pos
	gun_mount.rotation = rot


## Left hand, magazine and bolt.
func _animate_reload(gun: Transform3D) -> void:
	var hold := _hold as WeaponData.Hold
	var grip := gun * _grip_l
	if _reload < 0.0:
		_dropped = false
		_reach_for(0, grip, 1.0)
		if _mag:
			_mag.transform = Transform3D.IDENTITY
			_mag.visible = true
			_bolt.position.z = _cycle * (0.03 if hold == WeaponData.Hold.PISTOL else 0.05)
		return
	var palm := grip.lerp(ReloadMotion.hand(hold, _reload, gun, _grip_l), smoothstep(0.0, 1.0, _reload_w))
	_reach_for(0, palm, 1.0)
	_bolt.position.z = ReloadMotion.bolt(hold, _reload)
	if not _dropped and _reload >= ReloadMotion.drop_time(hold):
		_dropped = true
		_mag.visible = true
		magazine_dropped.emit(_mag)
	var state := ReloadMotion.mag_state(hold, _reload)
	_mag.visible = state != ReloadMotion.Mag.GONE
	# In the hand it moves with the palm, a little askew until it finds the well.
	var offset := gun.affine_inverse() * palm - ReloadMotion.mag_grip(hold)
	var askew := Basis(Vector3.RIGHT, -minf(offset.length() * 1.6, 0.7))
	_mag.transform = Transform3D(askew, ReloadMotion.mag_grip(hold) + offset - askew * ReloadMotion.mag_grip(hold)) if state == ReloadMotion.Mag.IN_HAND else Transform3D.IDENTITY


## Advances the walk cycle. Legs point where the body travels, stepping backwards if need be.
func _step_forward(speed: float, p: Player, delta: float) -> void:
	var way := p.velocity.rotated(Vector3.UP, -rotation.y)
	var turn := atan2(-way.x, -way.z) if speed > 0.4 else 0.0
	var direction := 1.0
	if absf(turn) > PI * 0.55:
		turn = wrapf(turn - PI, -PI, PI)
		direction = -1.0
	_hips_yaw = lerp_angle(_hips_yaw, clampf(turn, -1.0, 1.0), 1.0 - exp(-9.0 * delta))
	var before := _phase
	var cadence := (cadence_base + cadence_per_speed * speed) * minf(speed, 1.0)
	_phase = wrapf(_phase + direction * TAU * cadence * delta, 0.0, TAU)
	# A foot lands when a thigh is furthest forward.
	if speed > 0.5 and p.is_on_floor() and signf(cos(before)) != signf(cos(_phase)):
		footfall.emit()


# ---------------------------------------------------------------- construction

func _build() -> void:
	_hips = _pivot(self, BODY.offset("hips"))
	_spine = _pivot(_hips, BODY.offset("spine"))
	gun_mount = _pivot(_spine, Vector3(0.13, 0.5, -0.3))
	_head = _pivot(_spine, BODY.offset("head"))
	var by_bone := {"hips": _hips, "spine": _spine, "head": _head}
	for side: String in ["l", "r"]:
		var shoulder := _pivot(_spine, BODY.offset("arm_" + side))
		var elbow := _pivot(shoulder, BODY.offset("forearm_" + side))
		var thigh := _pivot(_hips, BODY.offset("thigh_" + side))
		var knee := _pivot(thigh, BODY.offset("shin_" + side))
		_shoulders.append(shoulder)
		_elbows.append(elbow)
		_thighs.append(thigh)
		_knees.append(knee)
		by_bone["arm_" + side] = shoulder
		by_bone["forearm_" + side] = elbow
		by_bone["thigh_" + side] = thigh
		by_bone["shin_" + side] = knee
	hand_mount = _pivot(_elbows[1], Vector3(0, BODY.joints.hand.y - BODY.joints.forearm.y, 0))
	hand_mount.rotation.x = -1.35
	for b in CharacterBody.BONES:
		_pivots.append(by_bone[b])

	_skeleton = BODY.make_skeleton()
	add_child(_skeleton)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = BODY.mesh
	_mesh.skin = BODY.skin
	_mesh.material_override = MATERIAL
	_mesh.extra_cull_margin = 0.5
	_mesh.set_instance_shader_parameter("skin_color", skin_color)
	_mesh.set_instance_shader_parameter("top_color", jacket_color)
	_mesh.set_instance_shader_parameter("bottom_color", pants_color)
	_mesh.set_instance_shader_parameter("look", Vector4(3.0, 0.12, 0.25, 0.0))
	_skeleton.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	_sync_skeleton()


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## The animation works on plain nodes; this copies the result to the skinned mesh.
func _sync_skeleton() -> void:
	_skeleton.set_bone_pose_position(0, _hips.position)
	for i in _pivots.size():
		_skeleton.set_bone_pose_rotation(i, _pivots[i].quaternion)
