## The player's body: a sculpted, skinned survivor with procedural animation. Walk, sprint, crouch
## and air motion come from joint angles; the arms then reach for the grips of the held gun (IK).
## Faces -Z like every Godot node.
class_name SurvivorModel
extends Node3D

signal footfall        ## a foot touches down
signal magazine_dropped(magazine: MeshInstance3D, grip: Vector3)

@export var hip_height := 0.95
## Walk cycles (two steps) per second: a slow base that rises gently with speed, so the legs take
## longer strides at a run instead of whirling. Everybody's MotionStyle adds a little to it.

const FADED := preload("res://assets/materials/character_faded.tres")
const DEFAULT := preload("res://assets/models/npc_moist.res")

var weapon: WeaponRig                 ## the held weapon and what the hands do with it

var _body: CharacterBody = DEFAULT
var _arms := ArmRig.new()
var _hips: Node3D
var _spine: Node3D
var _head: Node3D
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _gait := Gait.new()
var _pivots: Array[Node3D] = []       # nodes that drive bones
var _bones := PackedInt32Array()      # and which ones
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _move_w := 0.0
var _crouch_w := 0.0
var _was_falling := 0.0
var _jolt := Vector4.ZERO             # chest knocked back by a blow: pitch, roll and their speeds
var _ready_w := 0.0                   # chest and head follow the view
var _dead := false
var _fall: Tween
var _faded := false
var _left_out := false


enum Hold { NONE, KILL, FEND, DRAG }

var _hold := Hold.NONE
var _held: Zombie
var _held_at := Vector3.ZERO
var _held_for := 1.0
var _held_since := 0.0
var _hold_w := 0.0
var _blade := false
var _prop: Node3D                     # a knife out of the pack, only for this


func _ready() -> void:
	_build()


func attach_weapon(model: Node3D, data: WeaponData) -> void:
	weapon.attach(model, data)


func clear_weapon() -> void:
	weapon.clear()


## Body, clothes and colours of the chosen character.
func dress(looks: NpcData) -> void:
	_body = looks.body
	_arms.fit(_body)
	_gait.fit(_body)
	_gait.style = looks.motion if looks.motion else MotionStyle.new()
	_body.apply_rest(_skeleton)
	_mesh.mesh = _body.mesh
	_mesh.skin = _body.skin
	for i in _pivots.size():
		_pivots[i].position = _body.offset(_skeleton.get_bone_name(_bones[i]))
	looks.paint(_mesh)
	set_faded(_faded)
	weapon.suit()


## Ghostly look while hidden from zombies.
func set_faded(faded: bool) -> void:
	_faded = faded
	leave_out(false)
	_mesh.material_override = FADED if faded else _body.material()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if faded else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Not in the picture, but it still throws its shadow.
func leave_out(on: bool) -> void:
	if on == _left_out:
		return
	_left_out = on
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for m in weapon.mounts:
		m.visible = not on


## Recoil impulse for the held gun.
func kick(amount: float) -> void:
	weapon.kick(amount)


## Collapse on the spot; animation stops afterwards.
func die() -> void:
	_dead = true
	for m in weapon.mounts:
		m.visible = false
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fall = tw
	tw.set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:x", PI * 0.47, 0.9)
	tw.tween_property(self, "position:y", 0.15, 0.9)
	for i in 2:
		tw.tween_property(_arms.shoulders[i], "rotation", Vector3(0.6, 0, 0.9 * (1.0 if i else -1.0)), 0.7)
		tw.tween_property(_arms.elbows[i], "rotation:x", 0.3 + 0.4 * i, 0.7)
		tw.tween_property(_knees[i], "rotation:x", -0.5 - 0.3 * i, 0.7)
	tw.tween_method(func(_t: float) -> void: _sync_skeleton(), 0.0, 1.0, 0.95)


## Back on the feet after die().
func stand_up() -> void:
	if not _dead:
		return
	_dead = false
	if _fall:
		_fall.kill()
	rotation.x = 0.0
	position.y = 0.0
	for m in weapon.mounts:
		m.visible = true


## Both hands are on one of the dead now: behind it with a blade, or face to face.
func take_hold(how: Hold, who: Zombie, seconds: float, blade: WeaponData) -> void:
	_hold = how
	_held = who
	_held_for = seconds
	_held_since = 0.0
	_blade = blade != null
	if blade and blade.model:
		for m in weapon.mounts:                 # whatever else is in the hands
			for c in m.get_children():
				c.visible = false
		_drop_prop()
		_prop = blade.model.instantiate()
		weapon.attach(_prop, blade)
	elif how != Hold.FEND:
		clear_weapon()


func let_go() -> void:
	_hold = Hold.NONE
	_held = null
	_drop_prop()


func _drop_prop() -> void:
	if is_instance_valid(_prop):
		_prop.queue_free()
		weapon.clear()
	_prop = null


func drags(z: Zombie) -> bool:
	return _hold == Hold.DRAG and _held == z


func holds() -> bool:
	return _hold != Hold.NONE


func _pose_hold() -> void:
	var neck := _held_at
	if is_instance_valid(_held) and _held.is_alive():
		neck = _held.global_position + Vector3.UP * 1.42 * _held.data.height_scale + _held.global_basis.z * (-0.12 if _hold == Hold.FEND else 0.06)
		_held_at = neck
	weapon.pose_hold(_hold != Hold.FEND, _blade, minf(_held_since / 1.5, 0.35) if _hold == Hold.DRAG else _held_since / maxf(_held_for, 0.1), _spine.global_transform.affine_inverse() * neck)


## Called by the player every frame.
func animate(delta: float, p: Player) -> void:
	if _dead:
		return
	var speed := p.get_horizontal_speed()
	var w := p.weapons
	var smooth := 1.0 - exp(-10.0 * delta)
	_move_w = lerpf(_move_w, clampf(speed / 6.0, 0.0, 1.0), smooth)
	var combat := p.is_aiming or (w != null and w.combat_timer > 0.0)
	weapon.update(delta, p, combat)
	_animate_body(p, speed, combat, delta)
	_swing_arms()
	var spine := _hips.basis * _spine.basis
	var bob := Vector2(sin(_gait.phase) * 0.014, sin(_gait.phase * 2.0) * 0.014) * _move_w * (1.0 - weapon.aim_weight() * 0.7)
	_hold_w = move_toward(_hold_w, 1.0 if holds() else 0.0, delta * 6.0)
	if holds():
		_held_since += delta
		if _held_since > _held_for + 1.0:           # a friend's, and the end of it got lost
			let_go()
		else:
			_pose_hold()
	else:
		weapon.pose(p, spine, Transform3D(spine, Vector3.ZERO) * _head.transform, bob)
	_sync_skeleton()


func _animate_body(p: Player, speed: float, combat: bool, delta: float) -> void:
	var crouch := p.crouch_amount * (1.0 - _hold_w)
	var pitch := p.camera_rig.pitch
	var aim := weapon.aim_weight()
	var busy := weapon.busy()
	_crouch_w = crouch
	_ready_w = lerpf(_ready_w, 1.0 if combat else 0.0, 1.0 - exp(-13.0 * delta))
	var on_floor := p.grounded()
	if on_floor and _was_falling > 2.0:
		_gait.land(_was_falling)
	_was_falling = 0.0 if on_floor else -p.velocity.y
	_gait.advance(delta, p.velocity.rotated(Vector3.UP, -rotation.y), rotation.y, Gait.cadence_for(speed, crouch), crouch, on_floor,
			(1.0 - aim) * (1.0 - busy * 0.8) * (1.0 - _ready_w * 0.6))
	if _gait.landed:
		footfall.emit()
	_jolt = _settled(_jolt, delta)
	var lean := 0.05 + crouch * 0.35 + _gait.jog * 0.06 + _gait.sprint * 0.1 + aim * 0.13 + weapon.bow(p.weapons)
	# Side-on to the target while aiming; toward the camera while the hands work on the gun.
	var turn := weapon.chest_yaw(p.weapons)
	# Standing still the hips turn along; on the move they keep to their path.
	var along := turn * lerpf(0.5, 0.15, _move_w)
	var hips := _gait.hips
	_hips.position = Vector3(0, hip_height, 0) + hips.origin + Vector3.DOWN * aim * 0.02
	_hips.quaternion = hips.basis.get_rotation_quaternion() * Quaternion(Vector3.UP, -along)
	_spine.rotation = Vector3(-lean + pitch * 0.4 * _ready_w * (1.0 - busy), -_gait.leg_yaw - turn + along, 0.0) + _gait.chest + Vector3(_jolt.x, 0, _jolt.y)
	if _hold_w > 0.0:
		var strain := sin(Time.get_ticks_msec() * 0.02) * 0.02
		_spine.rotation = _spine.rotation.lerp(Vector3(0.22 if _hold == Hold.FEND else 0.06, strain, strain), _hold_w)
	# Down the sights the head comes forward and tilts onto the stock.
	_head.rotation = Vector3(lean * 0.6 + pitch * 0.35 * _ready_w - busy * 0.22 - aim * 0.12, turn * lerpf(0.7, 1.0, aim), -aim * 0.2) + _gait.head - Vector3(_jolt.x, 0, _jolt.y) * 0.5
	var back := Quaternion(Vector3.UP, along)
	for i in 2:
		_thighs[i].position = back * _body.offset("thigh_r" if i else "thigh_l")
		_thighs[i].quaternion = back * _gait.thighs[i]
		_knees[i].quaternion = _gait.knees[i]
		_feet[i].quaternion = _gait.feet[i]


## Knocked back by a blow from `direction` (world space).
func flinch(direction: Vector3, strength: float) -> void:
	var local := direction.rotated(Vector3.UP, -global_rotation.y).normalized() * strength
	_jolt.z -= local.z * 3.2
	_jolt.w -= local.x * 3.2


static func _settled(j: Vector4, delta: float) -> Vector4:
	var a := Spring.step(j.x, j.z, 190.0, 15.0, delta)
	var b := Spring.step(j.y, j.w, 190.0, 15.0, delta)
	return Vector4(a.x, b.x, a.y, b.y)


## Free arm swing, opposite to the legs. Whatever is held takes over from here.
func _swing_arms() -> void:
	var style := _gait.style
	var jog := _gait.jog
	var going := minf(_move_w * 5.0, 1.0)
	var low := _crouch_w
	# Walking they hang and swing by themselves, running they are folded and driven from the shoulder.
	var wide := lerpf(lerpf(0.36, 0.46, jog), 0.8, _gait.sprint) * lerpf(1.0, 0.45, low) * going * style.arm_swing
	var middle := lerpf(0.02, lerpf(-0.24, -0.18, _gait.sprint), jog) + 0.3 * low + style.hunch * 0.6
	var fold := lerpf(0.2 + 0.12 * going, lerpf(1.4, 1.7, _gait.sprint), jog) + 0.6 * low
	for i in 2:
		var ahead := cos(_gait.phase - 0.2) * (-1.0 if i == 0 else 1.0)
		var late := cos(_gait.phase - 0.65) * (-1.0 if i == 0 else 1.0)       # the forearm trails the elbow
		var bend := fold + late * lerpf(0.16, 0.24, jog) * going
		_arms.swing(i, Vector3(middle + ahead * wide, -0.1 - style.arms_out * (1.0 - 0.5 * jog) + maxf(ahead, 0.0) * 0.16 * jog, maxf(bend, 0.08)))


# ---------------------------------------------------------------- construction

func _build() -> void:
	_skeleton = _body.make_skeleton()
	add_child(_skeleton)
	_hips = _drive("hips", self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # set anew every frame, on top of the player's own
	_spine = _drive("spine", _hips)
	_head = _drive("head", _spine)
	for side: String in ["_l", "_r"]:
		var shoulder := _drive("arm" + side, _spine)
		var elbow := _drive("forearm" + side, shoulder)
		_arms.shoulders.append(shoulder)
		_arms.elbows.append(elbow)
		_arms.wrists.append(_drive("hand" + side, elbow))
		_thighs.append(_drive("thigh" + side, _hips))
		_knees.append(_drive("shin" + side, _thighs[-1]))
		_feet.append(_drive("foot" + side, _knees[-1]))
	_arms.fit(_body)
	_gait.fit(_body)
	weapon = WeaponRig.new(_spine, _arms, _skeleton)
	weapon.magazine_dropped.connect(magazine_dropped.emit)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _body.mesh
	_mesh.skin = _body.skin
	_mesh.material_override = _body.material()
	_mesh.extra_cull_margin = 0.5
	_skeleton.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	_sync_skeleton()


## A node that moves one bone.
func _drive(bone: String, parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = _body.offset(bone)
	parent.add_child(n)
	_pivots.append(n)
	_bones.append(_skeleton.find_bone(bone))
	return n


## The animation works on plain nodes; this copies the result to the skinned mesh.
func _sync_skeleton() -> void:
	_skeleton.set_bone_pose_position(0, _hips.position)
	for i in 2:
		_skeleton.set_bone_pose_position(CharacterBody.BONES.find("thigh_r" if i else "thigh_l"), _thighs[i].position)
	for i in _pivots.size():
		_skeleton.set_bone_pose_rotation(_bones[i], _pivots[i].quaternion)
	for i in 2:                          # shoulders give a little when the arms reach far
		_skeleton.set_bone_pose_position(CharacterBody.BONES.find("arm_r" if i else "arm_l"), _arms.shoulders[i].position)
