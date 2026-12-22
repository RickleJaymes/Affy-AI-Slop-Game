## Procedural low-poly survivor built from primitive meshes, with procedural animation:
## walk/sprint/crouch/air locomotion plus weapon poses (low ready, aim, reload, melee swing).
## Placeholder until a CC0 rigged character is swapped in; faces -Z like every Godot node.
class_name SurvivorModel
extends Node3D

@export var skin_color := Color(0.85, 0.66, 0.52)
@export var jacket_color := Color(0.27, 0.33, 0.24)
@export var pants_color := Color(0.18, 0.2, 0.26)
@export var boots_color := Color(0.12, 0.1, 0.09)
@export var pack_color := Color(0.42, 0.3, 0.18)

@export var stride_frequency := 4.2   ## walk-cycle radians per meter travelled
@export var hip_height := 0.95

## Arm poses: [shoulder pitch (forward/up), inward swing, elbow bend], radians.
## Pitch-dependent poses add the camera pitch to the shoulder angle.
const POSES := {
	"rifle_low_r": Vector3(0.45, 0.1, 1.2), "rifle_low_l": Vector3(0.95, 0.6, 1.0),
	"rifle_aim_r": Vector3(1.25, 0.2, 0.55), "rifle_aim_l": Vector3(1.45, 0.75, 0.25),
	"pistol_low_r": Vector3(0.55, 0.35, 0.7), "pistol_low_l": Vector3(0.5, 0.45, 0.8),
	"pistol_aim_r": Vector3(1.5, 0.3, 0.05), "pistol_aim_l": Vector3(1.45, 0.5, 0.1),
	"melee_idle_r": Vector3(0.35, 0.0, 1.1),
	"melee_windup_r": Vector3(2.7, -0.4, 1.4), "melee_strike_r": Vector3(0.3, 0.7, 0.2),
	"reload_l": Vector3(0.5, 0.35, 1.5),
}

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
var _hold := -1                       # WeaponData.Hold or -1 for empty hands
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
	(hand_mount if hold == WeaponData.Hold.MELEE else gun_mount).add_child(model)


func clear_weapon() -> void:
	_hold = -1


## Recoil impulse for the held gun.
func kick(amount: float) -> void:
	_kick_vel += amount * 9.0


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
		tw.tween_property(_knees[i], "rotation:x", -0.5 - 0.3 * i, 0.7)


## Called by the player every physics tick.
func animate(delta: float, p: Player) -> void:
	if _dead:
		return
	_time += delta
	var speed := p.get_horizontal_speed()
	var w := p.weapons
	var smooth := 1.0 - exp(-10.0 * delta)
	_phase = fmod(_phase + speed * stride_frequency * delta, TAU)
	_move_w = lerpf(_move_w, clampf(speed / 6.0, 0.0, 1.0), smooth)
	_air_w = lerpf(_air_w, 0.0 if p.is_on_floor() else 1.0, smooth)
	var combat := p.is_aiming or (w != null and w.combat_timer > 0.0)
	_ready_w = lerpf(_ready_w, 1.0 if combat else 0.0, 1.0 - exp(-14.0 * delta))
	var reloading := w != null and w.reload_progress() >= 0.0
	_reload_w = lerpf(_reload_w, 1.0 if reloading else 0.0, smooth)
	# Damped spring for weapon recoil.
	var k := Spring.step(_kick, _kick_vel, 320.0, 26.0, delta)
	_kick = k.x
	_kick_vel = k.y

	var pitch := p.camera_rig.pitch
	_animate_body(p.crouch_amount, p.is_sprinting, pitch, speed)
	_animate_arms(pitch, speed, w)
	_animate_weapon(pitch, w)


func _animate_body(crouch: float, sprinting: bool, pitch: float, speed: float) -> void:
	var lift := absf(sin(_phase))
	var breathe := sin(_time * 1.8) * 0.01
	_hips.position.y = hip_height - crouch * 0.38 + lift * 0.05 * _move_w + breathe
	var lean := 0.08 + crouch * 0.35 + (0.22 if sprinting else 0.0) * _move_w
	_spine.rotation.x = -lean + pitch * 0.4 * _ready_w
	_head.rotation.x = lean * 0.6 + pitch * 0.35 * _ready_w

	var swing := sin(_phase) * lerpf(0.25, 0.85, _move_w) * minf(speed * 0.6, 1.0)
	for i in 2:
		var leg_swing := swing * (1.0 if i == 0 else -1.0)
		_thighs[i].rotation.x = leg_swing + crouch * 0.9 + _air_w * 0.5
		var knee_phase := _phase + (0.0 if i == 0 else PI)
		_knees[i].rotation.x = -maxf(0.0, -sin(knee_phase)) * 0.9 * _move_w - crouch * 1.5 - _air_w * 0.8


func _animate_arms(pitch: float, speed: float, w: WeaponHolder) -> void:
	# Free arm swing (opposite to the legs) is the base layer.
	var swing := sin(_phase) * lerpf(0.25, 0.85, _move_w) * minf(speed * 0.6, 1.0)
	var free_l := Vector3(-swing * 0.8, 0.0, 0.25 + _move_w * 0.6)
	var free_r := Vector3(swing * 0.8, 0.0, 0.25 + _move_w * 0.6)
	var pose_l := free_l
	var pose_r := free_r
	var aim_pitch := Vector3(pitch, 0, 0)
	match _hold:
		WeaponData.Hold.RIFLE:
			pose_r = POSES.rifle_low_r.lerp(POSES.rifle_aim_r + aim_pitch, _ready_w)
			pose_l = POSES.rifle_low_l.lerp(POSES.rifle_aim_l + aim_pitch, _ready_w)
		WeaponData.Hold.PISTOL:
			pose_r = POSES.pistol_low_r.lerp(POSES.pistol_aim_r + aim_pitch, _ready_w)
			pose_l = POSES.pistol_low_l.lerp(POSES.pistol_aim_l + aim_pitch, _ready_w)
		WeaponData.Hold.MELEE:
			pose_r = _melee_pose(w.swing_progress() if w else -1.0) + Vector3(swing * 0.2, 0, 0)
	pose_l = pose_l.lerp(POSES.reload_l, _reload_w)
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


func _animate_weapon(pitch: float, w: WeaponHolder) -> void:
	var equip := w.equip_progress() if w and w.current else 1.0
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	match _hold:
		WeaponData.Hold.RIFLE:
			pos = Vector3(0.12, 0.32, -0.25).lerp(Vector3(0.15, 0.44, -0.28), _ready_w)
			rot = Vector3(-0.55, 0.25, 0.0).lerp(Vector3(pitch * 0.6, 0.0, 0.0), _ready_w)
		WeaponData.Hold.PISTOL:
			pos = Vector3(0.12, 0.25, -0.3).lerp(Vector3(0.05, 0.46, -0.55), _ready_w)
			rot = Vector3(-0.9, 0.0, 0.0).lerp(Vector3(pitch * 0.6, 0.0, 0.0), _ready_w)
	pos.z += _kick * 0.05
	rot.x += _kick * 0.08 + _reload_w * 0.3
	rot.z += _reload_w * 0.5
	pos.y -= (1.0 - equip) * 0.25
	rot.x -= (1.0 - equip) * 0.8
	gun_mount.position = pos
	gun_mount.rotation = rot


func _build() -> void:
	var jacket := _mat(jacket_color)
	var skin := _mat(skin_color)
	var pants := _mat(pants_color)
	var boots := _mat(boots_color)

	_hips = _pivot(self, Vector3(0, hip_height, 0))
	_part(_hips, _box(Vector3(0.36, 0.18, 0.22)), pants, Vector3(0, 0, 0))

	_spine = _pivot(_hips, Vector3(0, 0.08, 0))
	_part(_spine, _capsule(0.2, 0.62), jacket, Vector3(0, 0.3, 0), Vector3(1.0, 1.0, 0.7))
	_part(_spine, _box(Vector3(0.32, 0.4, 0.16)), _mat(pack_color), Vector3(0, 0.34, 0.17))  # backpack
	gun_mount = _pivot(_spine, Vector3(0.15, 0.44, -0.28))

	_head = _pivot(_spine, Vector3(0, 0.62, 0))
	_part(_head, _sphere(0.13), skin, Vector3(0, 0.13, 0))
	_part(_head, _sphere(0.135), _mat(Color(0.2, 0.17, 0.14)), Vector3(0, 0.17, 0.02), Vector3(1, 0.7, 1))  # hair

	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var shoulder := _pivot(_spine, Vector3(0.26 * s, 0.52, 0))
		_part(shoulder, _capsule(0.065, 0.32), jacket, Vector3(0, -0.15, 0))
		var elbow := _pivot(shoulder, Vector3(0, -0.3, 0))
		_part(elbow, _capsule(0.055, 0.3), jacket, Vector3(0, -0.14, 0))
		_part(elbow, _sphere(0.055), skin, Vector3(0, -0.31, 0))
		_shoulders.append(shoulder)
		_elbows.append(elbow)
		if i == 1:
			hand_mount = _pivot(elbow, Vector3(0, -0.31, 0))
			hand_mount.rotation.x = -1.0

		var thigh := _pivot(_hips, Vector3(0.11 * s, -0.05, 0))
		_part(thigh, _capsule(0.085, 0.46), pants, Vector3(0, -0.22, 0))
		var knee := _pivot(thigh, Vector3(0, -0.44, 0))
		_part(knee, _capsule(0.07, 0.44), pants, Vector3(0, -0.2, 0))
		_part(knee, _box(Vector3(0.12, 0.08, 0.24)), boots, Vector3(0, -0.42, -0.05))
		_thighs.append(thigh)
		_knees.append(knee)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 4
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m
