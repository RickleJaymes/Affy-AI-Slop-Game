## Body of a townsperson: stands, breathes, shifts its weight, follows someone with its head and
## can point at things. Same skeleton as everybody else (see CharacterBody).
class_name NpcModel
extends Node3D

const ARM_DOWN := {"arm_l": Vector3(0.12, 0, -0.13), "arm_r": Vector3(0.12, 0, 0.13)}

var look_at_point := Vector3.ZERO      ## world position the eyes are on
var watching := false
var point_at := Vector3.ZERO
var pointing := false

var _data: NpcData
var _skeleton: Skeleton3D
var _bones := {}
var _time := randf() * 20.0
var _head := Vector2.ZERO              # yaw, pitch
var _point := 0.0
var _talk := 0.0
var _twitch := 0.0
var _tilt := 0.0
var _held: MeshInstance3D
var _gun: Node3D
var _gait := Gait.new()


func setup(data: NpcData) -> void:
	_data = data
	_skeleton = data.body.make_skeleton()
	add_child(_skeleton)
	for b in data.body.bones():
		_bones[b] = _skeleton.find_bone(b)
	for i in 2:
		CharacterBody.pose_fingers(_skeleton, i, 0.3, 0.15)
	_gait.fit(data.body)
	_gait.style = data.motion if data.motion else MotionStyle.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = data.body.mesh
	mesh.skin = data.body.skin
	mesh.material_override = data.body.material(false)
	mesh.visibility_range_end = 90.0
	data.paint(mesh)
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	if data.manner == NpcData.Manner.HOST:
		_hand_over(data.holds)


## A coffee that is always full, or a sausage on a long fork.
func _hand_over(what: StringName) -> void:
	CharacterBody.pose_fingers(_skeleton, 1, 0.95, 0.5)
	var k := MeshKit.new()
	if what == &"fork":
		var steel := Color(0.55, 0.55, 0.56)
		k.rod(Vector3(0, -0.09, 0), Vector3(0, 0.08, 0), 0.013, Color(0.16, 0.07, 0.03), 0.0, 0.5, 10)
		k.rod(Vector3(0, 0.08, 0), Vector3(0, 0.34, -0.03), 0.005, steel, 1.0, 0.35, 6)
		for x: float in [-0.014, 0.014]:
			k.rod(Vector3(0, 0.34, -0.03), Vector3(x, 0.46, -0.04), 0.004, steel, 1.0, 0.35, 6)
		for i in 5:
			var a := Vector3(-0.08 + i * 0.032, 0.405 - absf(i - 2.0) * 0.006, -0.038)
			k.rod(a, a + Vector3(0.034, -0.003 if i > 1 else 0.004, 0), 0.021, Color(0.2, 0.055, 0.02) * (1.0 if i % 2 else 0.75), 0.0, 0.35, 12)
	else:
		k.rod(Vector3(0, -0.05, 0), Vector3(0, 0.05, 0), 0.038, Color(0.62, 0.58, 0.52), 0.0, 0.35, 16)
		k.rod(Vector3(0, 0.045, 0), Vector3(0, 0.0515, 0), 0.032, Color(0.05, 0.025, 0.012), 0.0, 0.15, 14)
	_held = k.instance(self, Vector3.ZERO, 40.0)


## Nods along while speaking.
func talk(seconds: float) -> void:
	_talk = seconds


## A gun in the right hand, which points at `point_at` while `pointing`.
func arm(weapon: WeaponData) -> void:
	CharacterBody.pose_fingers(_skeleton, 1, 1.0, 0.7)
	if _held:
		_held.queue_free()
		_held = null
	_gun = weapon.model.instantiate()
	add_child(_gun)


func muzzle() -> Vector3:
	var m := _gun.get_node_or_null("Muzzle") as Node3D
	return m.global_position if m else _gun.global_position


func _hold_gun() -> void:
	var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones.grip_a_r)
	var dir := (point_at - hand.origin).normalized() if pointing else (-global_basis.z + Vector3.DOWN * 1.2).normalized()
	_gun.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), hand.origin)


func eye_height() -> float:
	return _data.body.joints.hips.y + _data.body.joints.spine.y + _data.body.joints.head.y + 0.13


func _process(delta: float) -> void:
	_time += delta
	_talk = maxf(_talk - delta, 0.0)
	var smooth := 1.0 - exp(-6.0 * delta)
	var staring := _data.manner == NpcData.Manner.STARE
	# --- head
	var goal := Vector2.ZERO
	if watching:
		var to := global_transform.affine_inverse() * look_at_point - Vector3.UP * eye_height()
		goal = Vector2(clampf(atan2(-to.x, -to.z), -1.25, 1.25), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.5, 0.5))
	else:
		goal = Vector2(sin(_time * 0.31) * 0.4 + sin(_time * 0.73) * 0.2, sin(_time * 0.5) * 0.08)
	_head = _head.lerp(goal, 1.0 - exp(-14.0 * delta) if staring else smooth)
	if staring:                        # never blinks, just tilts and twitches
		_twitch -= delta
		if _twitch <= 0.0:
			_twitch = randf_range(1.2, 4.5)
			_tilt = randf_range(-0.38, 0.38)
	var jaw := absf(sin(_time * 9.0)) * 0.07 * float(_talk > 0.0)
	var lean := 0.0 if not staring else 0.12
	var roll := lerpf(_skeleton.get_bone_pose_rotation(_bones.head).get_euler().z, _tilt, 1.0 - exp(-16.0 * delta))
	_pose("head", Vector3(_head.y + jaw + lean + _gait.style.hunch * 0.8 - _gait.style.chin * 0.5, _head.x * 0.75, roll))
	# --- body
	_gait.advance(delta, Vector3.ZERO, 0.0, 1.0, 0.0, true, 0.25 if staring else 1.0)
	var hips := _gait.hips
	_skeleton.set_bone_pose_position(_bones.hips, _data.body.offset("hips") + hips.origin)
	_skeleton.set_bone_pose_rotation(_bones.hips, hips.basis.get_rotation_quaternion())
	_pose("spine", _gait.chest + Vector3(-lean - 0.03, _head.x * 0.25, 0))
	for i in 2:
		_skeleton.set_bone_pose_rotation(_bones["thigh_r" if i else "thigh_l"], _gait.thighs[i])
		_skeleton.set_bone_pose_rotation(_bones["shin_r" if i else "shin_l"], _gait.knees[i])
		_skeleton.set_bone_pose_rotation(_bones["foot_r" if i else "foot_l"], _gait.feet[i])
	for side in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		_pose("arm_" + side, ARM_DOWN["arm_" + side] + Vector3(sin(_time * 0.9 + s) * 0.03 + _gait.style.hunch * 0.7, 0, s * _gait.style.arms_out))
		_pose("forearm_" + side, Vector3(0.3, 0, 0))
	if _data.manner == NpcData.Manner.LOITER and _gun == null:       # thumbs behind the straps
		_pose("arm_l", Vector3(0.3, 0.35, -0.42))
		_pose("forearm_l", Vector3(2.05, 0.0, 0))
		_pose("arm_r", Vector3(0.45 + 0.5 * float(_talk > 0.0) * absf(sin(_time * 3.0)), -0.2, 0.25))
		_pose("forearm_r", Vector3(0.7 + 0.6 * float(_talk > 0.0), 0, 0))
	if _held:                                       # one hand on the counter, the other goes up with every point made
		var lift := float(_talk > 0.0) * (0.5 + 0.5 * sin(_time * 3.4))
		_pose("arm_l", Vector3(0.42 + lift * 0.1, 0.1, -0.16 - _data.girth))
		_pose("forearm_l", Vector3(0.75 + lift * 0.35, 0, 0))
		_pose("arm_r", Vector3(0.3 + lift * 0.2, 0.15, 0.1 + _data.girth))
		_pose("forearm_r", Vector3(1.42 + lift * 0.25, 0, 0))
		var grip := _skeleton.transform * _skeleton.get_bone_global_pose(_bones.grip_a_r)
		var arm := _skeleton.transform * _skeleton.get_bone_global_pose(_bones.forearm_r)
		_held.position = grip.origin - arm.basis.x * 0.045
	_point = lerpf(_point, float(pointing), smooth)
	if _point > 0.01:
		_raise_arm()
	if _gun:
		_hold_gun()


## The right arm swings up until the hand points at `point_at`.
func _raise_arm() -> void:
	var spine := _skeleton.global_transform * _skeleton.get_bone_global_pose(_bones.spine)
	var dir := (spine.affine_inverse() * point_at - _data.body.offset("arm_r")).normalized()
	var arm := Quaternion(Vector3.DOWN, dir)
	var i: int = _bones.arm_r
	_skeleton.set_bone_pose_rotation(i, _skeleton.get_bone_pose_rotation(i).slerp(arm, _point))
	var wobble := sin(_time * 7.0) * 0.03
	_pose("forearm_r", Vector3(lerpf(0.3, 0.06 + wobble, _point), 0, 0))
	if _gun:
		return
	# Index finger out, the others closed.
	for bone: String in ["index_a_r", "index_b_r", "grip_a_r", "grip_b_r"]:
		_skeleton.set_bone_pose_rotation(_bones[bone], Quaternion(Vector3.FORWARD, lerpf(0.3, 0.05 if bone.begins_with("index") else 1.3, _point)))


func _pose(bone: String, euler: Vector3) -> void:
	_skeleton.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(euler))
