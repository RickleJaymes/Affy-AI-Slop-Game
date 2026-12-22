## A group of identical trees or bushes drawn in one go. Transforms are stored as plain numbers
## (12 per plant) and uploaded when the map loads.
class_name PlantPatch
extends MultiMeshInstance3D

@export var mesh: Mesh
@export var transforms := PackedFloat32Array()


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size() / 12
	mm.buffer = transforms
	multimesh = mm


static func pack(list: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for t: Transform3D in list:
		for row in 3:
			out.append_array([t.basis.x[row], t.basis.y[row], t.basis.z[row], t.origin[row]])
	return out
