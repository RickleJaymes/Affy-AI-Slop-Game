## Merges primitive meshes into one vertex-colored mesh, so a character needs one draw per
## limb and every character can share a single material.
class_name MeshMerger
extends RefCounted

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func add(mesh: PrimitiveMesh, xform: Transform3D, color: Color) -> MeshMerger:
	var arrays := mesh.get_mesh_arrays()
	var base := _verts.size()
	var normal_basis := xform.basis.inverse().transposed()
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_verts.append(xform * v)
		_colors.append(color)
	for n: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((normal_basis * n).normalized())
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(base + i)
	return self


func box(size: Vector3, pos: Vector3, color: Color) -> MeshMerger:
	var m := BoxMesh.new()
	m.size = size
	return add(m, Transform3D(Basis.IDENTITY, pos), color)


func capsule(radius: float, height: float, pos: Vector3, color: Color, scl := Vector3.ONE) -> MeshMerger:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = maxf(height, radius * 2.0)
	m.radial_segments = 8
	m.rings = 2
	return add(m, Transform3D(Basis.from_scale(scl), pos), color)


func sphere(radius: float, pos: Vector3, color: Color, scl := Vector3.ONE) -> MeshMerger:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 6
	return add(m, Transform3D(Basis.from_scale(scl), pos), color)


func commit(material: Material) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh
