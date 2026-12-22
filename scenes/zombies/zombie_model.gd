## A zombie's body and procedural animation: one skinned mesh on a 23-bone skeleton (11 limbs that move, hands that keep their claw), dressed at
## random from its ZombieData. Far away it switches to a cheap unskinned stand-in.
class_name ZombieModel
extends Node3D

enum Lod { FULL, REDUCED, FAR }

const MATERIAL := preload("res://assets/materials/character.tres")


## Pose of one bone. Poses are worked out here and handed to the skeleton in one go.
class Joint:
	var position := Vector3.ZERO
	var rotation := Vector3.ZERO

	func transform() -> Transform3D:
		return Transform3D(Basis.from_euler(rotation), position)


var hitboxes: Array[Hitbox] = []

var _data: ZombieData
var _body: CharacterBody
var _joints := {}         # bone name -> Joint
var _order: Array[Joint] = []
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D
var _far_mesh: MeshInstance3D
## Physics ticks per walking pose: 1 close up, more when far away or behind the camera.
var pose_every := 1

var _held := 0.0
var _skipped := randi() % 3        # so the horde doesn't pose all at once
var _lod := Lod.FULL
var _phase := 0.0
var _seed := 0.0
var _scale := 1.0
var _look := Vector4.ZERO
var _reach := 0.0         # arms raised toward prey
var _fall_dir := Vector3.BACK
var _fall_side := 1.0
var _flames: GPUParticles3D

static var _flame_count := 0


## Creates nodes once; `setup` then restyles them for whichever zombie type is spawned.
func build(health: HealthComponent) -> void:
	_skeleton = Skeleton3D.new()
	for b in CharacterBody.BONES:
		_skeleton.add_bone(b)
	for b in CharacterBody.BONES.slice(0, CharacterBody.LIMBS):
		var j := Joint.new()
		_joints[b] = j
		_order.append(j)
	add_child(_skeleton)
	_mesh = MeshInstance3D.new()
	_mesh.material_override = MATERIAL
	_mesh.extra_cull_margin = 0.6
	_skeleton.add_child(_mesh)
	_mesh.skeleton = NodePath("..")
	_far_mesh = MeshInstance3D.new()
	_far_mesh.material_override = MATERIAL
	_far_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_far_mesh.visible = false
	add_child(_far_mesh)
	_add_hitbox(health, SphereShape3D.new(), 1.0, true)
	_add_hitbox(health, CapsuleShape3D.new(), 1.0, false)
	_add_hitbox(health, CapsuleShape3D.new(), 0.6, false)   # legs


func setup(data: ZombieData) -> void:
	_data = data
	_phase = randf() * TAU
	_seed = randf() * 100.0
	_reach = 0.0
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	_scale = data.height_scale * randf_range(0.96, 1.04)
	_body = data.bodies.pick_random()
	_body.apply_rest(_skeleton)
	for b: String in _joints:
		_joints[b].position = _body.offset(b)
		_joints[b].rotation = Vector3.ZERO
	CharacterBody.pose_fingers(_skeleton, 0, randf_range(0.25, 0.6), 0.1)
	CharacterBody.pose_fingers(_skeleton, 1, randf_range(0.25, 0.6), 0.1)
	_mesh.mesh = _body.mesh
	_mesh.skin = _body.skin
	_far_mesh.mesh = _body.far_mesh
	_skeleton.scale = Vector3.ONE * _scale
	_far_mesh.scale = Vector3.ONE * _scale
	_dress()
	set_burning(false)

	var s := _scale
	var w := data.width_scale
	(_shape(0) as SphereShape3D).radius = 0.17 * s
	var torso := _shape(1) as CapsuleShape3D
	torso.radius = 0.23 * w
	torso.height = maxf(0.72 * s, torso.radius * 2.0)
	var legs := _shape(2) as CapsuleShape3D
	legs.radius = 0.2 * w
	legs.height = maxf(0.9 * s, legs.radius * 2.0)
	_apply_pose()
	set_lod(Lod.FULL, true)


## Bloodier the more hurt it is.
func set_wounds(damage_ratio: float) -> void:
	_look.y = maxf(_look.y, 0.4 + damage_ratio * 0.6)
	for mi: MeshInstance3D in [_mesh, _far_mesh]:
		mi.set_instance_shader_parameter("look", _look)


## Flames around the body. Only a dozen zombies get visible ones, the rest burn unseen in the crowd.
func set_burning(on: bool) -> void:
	if on and _flames == null and _flame_count < 12:
		_flame_count += 1
		_flames = SkillFx.flames(0.2, 14)
		add_child(_flames)
	if _flames:
		_flames.position.y = 0.8 * _scale
		_flames.emitting = on


func set_lod(lod: Lod, force := false) -> void:
	if lod == _lod and not force:
		return
	_lod = lod
	_far_mesh.visible = lod == Lod.FAR
	_mesh.visible = lod != Lod.FAR
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod == Lod.FULL \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_hitboxes_active(active: bool) -> void:
	for hb in hitboxes:
		hb.set_active(active)


## Locomotion pose. `aggression` 0 = shambling, 1 = reaching for prey.
func animate(delta: float, speed: float, aggression: float) -> void:
	_phase = fmod(_phase + TAU * (0.5 + 0.2 * speed) * minf(speed * 1.5, 1.0) / _data.height_scale * delta, TAU)
	if _lod == Lod.FAR:
		_far_mesh.position.y = absf(sin(_phase)) * 0.05
		_far_mesh.rotation.z = sin(_phase) * 0.05
		return
	# Full poses only as often as anyone could tell.
	_held += delta
	_skipped += 1
	if _skipped < pose_every:
		return
	delta = _held
	_held = 0.0
	_skipped = 0
	_reach = lerpf(_reach, aggression, 1.0 - exp(-6.0 * delta))
	var t := Time.get_ticks_msec() * 0.001 + _seed
	var stride := clampf(speed / 3.0, 0.0, 1.0)
	var swing := sin(_phase) * lerpf(0.0, 0.75, minf(speed * 1.2, 1.0)) * lerpf(0.7, 1.1, stride)
	var limp := _data.limp
	_joints.hips.position.y = _body.joints.hips.y - maxf(0.0, sin(_phase)) * 0.07 * limp * minf(speed, 1.0)
	_joints.hips.rotation = Vector3(0, sin(_phase) * 0.12, sin(_phase) * 0.1 * limp)
	_joints.spine.rotation = Vector3(-0.18 - 0.22 * _reach - 0.15 * stride, -sin(_phase) * 0.14 * stride, sin(t * 1.1) * 0.06 + 0.08 * limp)
	_joints.head.rotation = Vector3(0.15 + 0.15 * _reach, sin(t * 0.7) * 0.25 * (1.0 - _reach), 0.25 * limp * sin(t * 0.5))
	_joints.thigh_l.rotation.x = swing * (1.0 - 0.45 * limp)
	_joints.thigh_r.rotation.x = -swing
	_joints.shin_l.rotation.x = -maxf(0.0, -sin(_phase)) * 0.8 * (1.0 - 0.6 * limp) * minf(speed, 1.0)
	_joints.shin_r.rotation.x = -maxf(0.0, sin(_phase)) * 0.8 * minf(speed, 1.0)
	var sway := sin(t * 2.3) * 0.08
	_arm("l", lerpf(-swing * 0.5, 1.35 + sway, _reach), 0.12, lerpf(0.2, 0.15, _reach))
	_arm("r", lerpf(swing * 0.5, 1.2 - sway, _reach), 0.12, lerpf(0.3, 0.35, _reach))
	_apply_pose()


## u: 0..1 through the attack, `hit` = the moment the blow lands.
func pose_attack(u: float, hit: float) -> void:
	if _lod == Lod.FAR:
		return
	var raise := smoothstep(0.0, hit * 0.75, u) * (1.0 - smoothstep(hit * 0.75, hit, u))
	var slam := smoothstep(hit * 0.75, hit, u) * (1.0 - smoothstep(hit, 1.0, u))
	_arm("l", 1.3 + raise * 1.1 - slam * 0.5, 0.2 + slam * 0.3, 0.3 + raise * 0.6)
	_arm("r", 1.3 + raise * 1.3 - slam * 0.6, 0.2 + slam * 0.3, 0.3 + raise * 0.8)
	_joints.spine.rotation.x = -0.25 + raise * 0.35 - slam * 0.45
	_apply_pose()


## u: 0..1. Recoils along `local_dir` (direction the hit pushed, in zombie space).
func pose_stagger(u: float, local_dir: Vector3) -> void:
	var k := sin(PI * minf(u * 1.15, 1.0))
	rotation = Vector3(local_dir.z * 0.18, 0, -local_dir.x * 0.18) * k
	if _lod == Lod.FAR:
		return
	_joints.spine.rotation = Vector3(-0.2 + local_dir.z * 0.6 * k, 0, -local_dir.x * 0.6 * k)
	_joints.head.rotation.x = 0.5 * k
	_arm("l", 0.6 + k * 0.6, -0.5 * k, 0.6)
	_arm("r", 0.4 + k * 0.4, -0.6 * k, 0.5)
	_apply_pose()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _flames:
		_flame_count -= 1


func begin_death(local_dir: Vector3) -> void:
	_fall_dir = local_dir
	_fall_side = 1.0 if randf() < 0.5 else -1.0
	set_wounds(1.0)
	set_lod(Lod.REDUCED if _lod == Lod.FAR else _lod)


## u: 0..1 collapse. Knees buckle first, then the body topples along the killing blow.
func pose_death(u: float) -> void:
	var buckle := smoothstep(0.0, 0.45, u)
	var fall := pow(clampf((u - 0.1) / 0.9, 0.0, 1.0), 2.2)
	rotation = Vector3(_fall_dir.z, 0, -_fall_dir.x) * (PI * 0.48) * fall
	position.y = 0.12 * _data.width_scale * fall
	var bend := buckle * (1.0 - fall * 0.7)
	_joints.hips.position.y = _body.joints.hips.y - 0.3 * bend
	_joints.thigh_l.rotation.x = bend * 1.0 + 0.2 * _fall_side * fall
	_joints.thigh_r.rotation.x = bend * 0.8 - 0.25 * _fall_side * fall
	_joints.shin_l.rotation.x = -bend * 1.7 - 0.3 * fall
	_joints.shin_r.rotation.x = -bend * 1.5
	_joints.spine.rotation = Vector3(-0.25 * bend, 0.3 * _fall_side * fall, 0.15 * _fall_side * fall)
	_joints.head.rotation = Vector3(0.4 * buckle, 0.6 * _fall_side * fall, 0)
	_arm("l", 1.0 * bend + 0.5 * fall, -0.9 * fall, 0.4)
	_arm("r", 0.7 * bend + 0.2 * fall, -1.1 * fall, 0.7)
	_apply_pose()


# ---------------------------------------------------------------- internals

func _arm(side: String, pitch: float, inward: float, elbow: float) -> void:
	_joints["arm_" + side].rotation = Vector3(pitch, 0, inward if side == "l" else -inward)
	_joints["forearm_" + side].rotation.x = elbow


## Copies the joints to the skeleton and moves the hitboxes along.
func _apply_pose() -> void:
	_skeleton.set_bone_pose_position(0, _joints.hips.position)
	for i in _order.size():
		_skeleton.set_bone_pose_rotation(i, Quaternion.from_euler(_order[i].rotation))
	var hips: Transform3D = _joints.hips.transform()
	var spine: Transform3D = hips * _joints.spine.transform()
	var head: Transform3D = spine * _joints.head.transform()
	_place_hitbox(0, head, 0.13)
	_place_hitbox(1, spine, 0.28)
	_place_hitbox(2, hips, -0.45)


func _place_hitbox(i: int, bone: Transform3D, up: float) -> void:
	hitboxes[i].transform = Transform3D(bone.basis, (bone * Vector3(0, up, 0)) * _scale)


## Random clothes, skin, hair and amount of old blood.
func _dress() -> void:
	_look = Vector4(_seed, randf_range(0.25, 0.7), randf(), 0.0)
	var shade := randf_range(0.75, 1.1)
	for mi: MeshInstance3D in [_mesh, _far_mesh]:
		mi.set_instance_shader_parameter("look", _look)
	for e: Array in [["skin_color", _data.skins], ["top_color", _data.tops], ["bottom_color", _data.bottoms]]:
		var c: Color = e[1].pick_random() * shade
		_mesh.set_instance_shader_parameter(e[0], c)
		_far_mesh.set_instance_shader_parameter(e[0], c)


func _add_hitbox(health: HealthComponent, shape: Shape3D, mult: float, head: bool) -> void:
	var hb := Hitbox.new()
	hb.health = health
	hb.damage_multiplier = mult
	hb.is_head = head
	var cs := CollisionShape3D.new()
	cs.shape = shape
	hb.add_child(cs)
	add_child(hb)
	hitboxes.append(hb)


func _shape(i: int) -> Shape3D:
	return (hitboxes[i].get_child(0) as CollisionShape3D).shape
