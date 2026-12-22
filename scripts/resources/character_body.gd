## A baked character: skinned mesh, bind pose, joint layout and a cheap stand-in for far away.
## Made by tools/bake_models.gd from the sculpts in tools/art/characters.py.
class_name CharacterBody
extends Resource

const BONES: Array[String] = ["hips", "spine", "head", "arm_l", "forearm_l", "thigh_l", "shin_l",
		"arm_r", "forearm_r", "thigh_r", "shin_r"]
const PARENTS := {"spine": "hips", "head": "spine", "arm_l": "spine", "forearm_l": "arm_l", "arm_r": "spine",
		"forearm_r": "arm_r", "thigh_l": "hips", "shin_l": "thigh_l", "thigh_r": "hips", "shin_r": "thigh_r"}

@export var mesh: ArrayMesh
@export var far_mesh: ArrayMesh
@export var skin: Skin
## Joint name (without side) -> offset from its parent, right side.
@export var joints := {}


## Offset of a bone from its parent, mirrored for the left side.
func offset(bone: String) -> Vector3:
	var o: Vector3 = joints[bone.trim_suffix("_l").trim_suffix("_r")]
	return o * Vector3(-1, 1, 1) if bone.ends_with("_l") else o


## Skeleton at rest: limbs hang straight down, which is what the animation code expects.
func make_skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	for b in BONES:
		sk.add_bone(b)
	apply_rest(sk)
	return sk


func apply_rest(sk: Skeleton3D) -> void:
	for i in BONES.size():
		var b := BONES[i]
		if PARENTS.has(b):
			sk.set_bone_parent(i, BONES.find(PARENTS[b]))
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, offset(b)))
	sk.reset_bone_poses()
