## The player's body: a sculpted, skinned survivor with procedural animation. Walk, sprint, crouch
## and air motion come from joint angles; the arms then reach for the grips of the held gun (IK).
## Faces -Z like every Godot node.
class_name SurvivorModel
extends Node3D

signal footfall        ## a foot touches down
signal magazine_dropped(magazine: MeshInstance3D, grip: Vector3)

@export var hip_height := 0.95
## Walk cycles (two steps) per second: a slow base that rises gently with speed, so the legs take
## longer strides at a run instead of whirling.
@export var cadence_base := 0.72
@export var cadence_per_speed := 0.115

const MATERIAL := preload("res://assets/materials/character_player.tres")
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
var _pivots: Array[Node3D] = []       # nodes that drive bones
var _bones := PackedInt32Array()      # and which ones
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _hips_yaw := 0.0
var _sink := 0.0
var _phase := 0.0
var _time := 0.0
var _move_w := 0.0
var _air_w := 0.0
var _ready_w := 0.0                   # chest and head follow the view
var _dead := false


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
	_body.apply_rest(_skeleton)
	_mesh.mesh = _body.mesh
	_mesh.skin = _body.skin
	for i in _pivots.size():
		_pivots[i].position = _body.offset(CharacterBody.BONES[_bones[i]])
	looks.paint(_mesh)
	weapon.suit()


## Ghostly look while hidden from zombies.
func set_faded(faded: bool) -> void:
	_mesh.material_override = FADED if faded else MATERIAL
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if faded else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## 0..1, how much of the body gives way to the view behind it.
func see_through(amount: float) -> void:
	_mesh.set_instance_shader_parameter(&"see_through", amount)


## Recoil impulse for the held gun.
func kick(amount: float) -> void:
	weapon.kick(amount)


## Collapse on the spot; animation stops afterwards.
func die() -> void:
	_dead = true
	for m in weapon.mounts:
		m.visible = false
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:x", PI * 0.47, 0.9)
	tw.tween_property(self, "position:y", 0.15, 0.9)
	for i in 2:
		tw.tween_property(_arms.shoulders[i], "rotation", Vector3(0.6, 0, 0.9 * (1.0 if i else -1.0)), 0.7)
		tw.tween_property(_arms.elbows[i], "rotation:x", 0.3 + 0.4 * i, 0.7)
		tw.tween_property(_knees[i], "rotation:x", -0.5 - 0.3 * i, 0.7)
	tw.tween_method(func(_t: float) -> void: _sync_skeleton(), 0.0, 1.0, 0.95)


## Called by the player every frame.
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
	weapon.update(delta, p, combat)
	_animate_body(p, speed, combat, delta)
	_swing_arms(speed)
	var spine := _hips.basis * _spine.basis
	var bob := Vector2(sin(_phase) * 0.014, sin(_phase * 2.0) * 0.012) * _move_w * (1.0 - weapon.aim_weight() * 0.7)
	weapon.pose(p, spine, Transform3D(spine, Vector3.ZERO) * _head.transform, bob)
	_sync_skeleton()


func _animate_body(p: Player, speed: float, combat: bool, delta: float) -> void:
	var crouch := p.crouch_amount
	var pitch := p.camera_rig.pitch
	var aim := weapon.aim_weight()
	var busy := weapon.busy()
	_ready_w = lerpf(_ready_w, 1.0 if combat else 0.0, 1.0 - exp(-13.0 * delta))
	var breathe := sin(_time * 1.8) * 0.01 * (1.0 - aim * 0.6)
	_hips.position.y = hip_height - crouch * 0.38 - _sink + breathe - aim * 0.035
	var lean := 0.08 + crouch * 0.35 + (0.22 if p.is_sprinting else 0.0) * _move_w + aim * 0.13 + weapon.bow(p.weapons)
	# Side-on to the target while aiming; toward the camera while the hands work on the gun.
	var turn := weapon.chest_yaw(p.weapons)
	# Standing still the feet turn along; on the move they keep to their path.
	var feet := turn * lerpf(0.5, 0.15, _move_w)
	_hips.rotation.y = _hips_yaw - feet
	_spine.rotation = Vector3(-lean + pitch * 0.4 * _ready_w * (1.0 - busy), -_hips_yaw - turn + feet, 0.0)
	# Down the sights the head comes forward and tilts onto the stock.
	_head.rotation = Vector3(lean * 0.6 + pitch * 0.35 * _ready_w - busy * 0.22 - aim * 0.12, turn * lerpf(0.7, 1.0, aim), -aim * 0.2)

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


## Free arm swing, opposite to the legs. Whatever is held takes over from here.
func _swing_arms(speed: float) -> void:
	var swing := sin(_phase) * lerpf(0.25, 0.8, _move_w) * minf(speed * 0.6, 1.0)
	_arms.swing(0, Vector3(-swing * 0.8, -0.12, 0.25 + _move_w * 0.6))
	_arms.swing(1, Vector3(swing * 0.8, -0.12, 0.25 + _move_w * 0.6))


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
	_arms.fit(_body)
	weapon = WeaponRig.new(_spine, _arms, _skeleton)
	weapon.magazine_dropped.connect(magazine_dropped.emit)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _body.mesh
	_mesh.skin = _body.skin
	_mesh.material_override = MATERIAL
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
	_bones.append(CharacterBody.BONES.find(bone))
	return n


## The animation works on plain nodes; this copies the result to the skinned mesh.
func _sync_skeleton() -> void:
	_skeleton.set_bone_pose_position(0, _hips.position)
	for i in _pivots.size():
		_skeleton.set_bone_pose_rotation(_bones[i], _pivots[i].quaternion)
	for i in 2:                          # shoulders give a little when the arms reach far
		_skeleton.set_bone_pose_position(CharacterBody.BONES.find("arm_r" if i else "arm_l"), _arms.shoulders[i].position)
