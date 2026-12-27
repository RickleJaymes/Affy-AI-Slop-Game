## A baked character: skinned mesh, bind pose, joint layout and a cheap stand-in for far away.
## Made by tools/bake_models.gd from the sculpts in tools/art/characters.py and tools/art/heroes.
class_name CharacterBody
extends Resource

const BONES: Array[String] = ["hips", "spine", "head", "arm_l", "forearm_l", "thigh_l", "shin_l",
		"arm_r", "forearm_r", "thigh_r", "shin_r",
		"hand_l", "index_a_l", "index_b_l", "grip_a_l", "grip_b_l", "thumb_l",
		"hand_r", "index_a_r", "index_b_r", "grip_a_r", "grip_b_r", "thumb_r"]
## Only people who are looked at closely have ankles.
const FEET: Array[String] = ["foot_l", "foot_r"]
## The first bones move with every step; the hands behind them only get a new pose now and then.
const LIMBS := 11
const PARENTS := {"spine": "hips", "head": "spine", "arm_l": "spine", "forearm_l": "arm_l", "arm_r": "spine",
		"forearm_r": "arm_r", "thigh_l": "hips", "shin_l": "thigh_l", "thigh_r": "hips", "shin_r": "thigh_r",
		"hand_l": "forearm_l", "index_a_l": "hand_l", "index_b_l": "index_a_l", "grip_a_l": "hand_l", "grip_b_l": "grip_a_l", "thumb_l": "hand_l",
		"hand_r": "forearm_r", "index_a_r": "hand_r", "index_b_r": "index_a_r", "grip_a_r": "hand_r", "grip_b_r": "grip_a_r", "thumb_r": "hand_r", "foot_l": "shin_l", "foot_r": "shin_r"}

@export var mesh: ArrayMesh
@export var far_mesh: ArrayMesh
@export var skin: Skin
## Joint name (without side) -> offset from its parent, right side.
@export var joints := {}
## Painted textures, only for bodies from tools/art/heroes. Everybody else is coloured by region.
@export var albedo: Texture2D
@export var normal_map: Texture2D
@export var surface_map: Texture2D

var _materials := {}


func bones() -> Array[String]:
	return BONES + FEET if joints.has("foot") else BONES


## Offset of a bone from its parent, mirrored for the left side.
func offset(bone: String) -> Vector3:
	var o: Vector3 = joints[bone.trim_suffix("_l").trim_suffix("_r")]
	return o * Vector3(-1, 1, 1) if bone.ends_with("_l") else o


## What to dress the mesh in. The player's own body gives way to the camera, everyone else's doesn't.
func material(own: bool) -> Material:
	if albedo == null:
		return load("res://assets/materials/%s.tres" % ("character_player" if own else "character_alive"))
	if not _materials.has(own):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/%s.gdshader" % ("hero_player" if own else "hero"))
		m.set_shader_parameter(&"albedo_map", albedo)
		m.set_shader_parameter(&"normal_map", normal_map)
		m.set_shader_parameter(&"surface_map", surface_map)
		m.set_shader_parameter(&"clouds", load("res://assets/textures/detail.png"))
		m.set_shader_parameter(&"dirt", 0.6)
		_materials[own] = m
	return _materials[own]


## Skeleton at rest: limbs hang straight down, which is what the animation code expects.
func make_skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	for b in bones():
		sk.add_bone(b)
	apply_rest(sk)
	return sk


func apply_rest(sk: Skeleton3D) -> void:
	var all := bones()
	for i in all.size():
		var b := all[i]
		if PARENTS.has(b):
			sk.set_bone_parent(i, BONES.find(PARENTS[b]))
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, offset(b)))
	sk.reset_bone_poses()


## A fixed curl for hands that aren't animated. Hand 0 is the left one.
static func pose_fingers(sk: Skeleton3D, hand: int, curl: float, thumb: float) -> void:
	var s := 1.0 if hand == 0 else -1.0
	var first := LIMBS + 1 + hand * 6
	for k in 4:
		sk.set_bone_pose_rotation(first + k, Quaternion(Vector3.BACK, s * (curl + 0.12 * (k % 2))))
	sk.set_bone_pose_rotation(first + 4, Quaternion(Vector3.UP, -s * thumb))
