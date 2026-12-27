## Turns the Blender models in tools/art/blender/*.glb into the props the town uses, assets/models/<name>.res, with
## simpler versions for the distance. Run after tools/art/blender/props.py:
## godot --headless --path . --script tools/bake_glb.gd [-- name ...]
extends SceneTree

const SRC := "res://tools/art/blender/"


func _initialize() -> void:
	var wanted := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(SRC)):
		if file.ends_with(".glb") and (wanted.is_empty() or file.get_basename() in wanted):
			_bake(file.get_basename())
	quit()


func _bake(id: String) -> void:
	var state := GLTFState.new()
	var err := GLTFDocument.new().append_from_file(ProjectSettings.globalize_path(SRC + id + ".glb"), state)
	assert(err == OK)
	var from: ImporterMesh = state.meshes[0].mesh
	var given := from.get_surface_arrays(0)
	var verts: PackedVector3Array = given[Mesh.ARRAY_VERTEX]
	var first: PackedVector2Array = given[Mesh.ARRAY_TEX_UV]
	var second: PackedVector2Array = given[Mesh.ARRAY_TEX_UV2]
	if given[Mesh.ARRAY_COLOR] == null:
		push_error("%s came without its colours" % id)
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = given[Mesh.ARRAY_NORMAL]
	a[Mesh.ARRAY_COLOR] = given[Mesh.ARRAY_COLOR]
	a[Mesh.ARRAY_INDEX] = given[Mesh.ARRAY_INDEX]
	# As in bake_models.gd: where a point is, for the textures, and what is baked into it. Blender counts V from below.
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var baked := PackedByteArray()
	for i in verts.size():
		uv.append(Vector2(verts[i].x, verts[i].y))
		uv2.append(Vector2(verts[i].z, 0.0))
		for v: float in [first[i].x, 1.0 - first[i].y, second[i].x, 1.0 - second[i].y]:
			baked.append(clampi(roundi(v * 255.0), 0, 255))
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = baked
	var flags := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "body", flags)
	im.generate_lods(55.0, 0.0, [])
	var mesh := im.get_mesh()
	mesh.set_meta("info", {})
	var steps := []
	for i in im.get_surface_lod_count(0):
		steps.append(im.get_surface_lod_indices(0, i).size() / 3)
	print("%s: %s, %d corners, %d triangles, from afar %s: %s" % [id, mesh.get_aabb(), verts.size(), a[Mesh.ARRAY_INDEX].size() / 3, steps,
			error_string(ResourceSaver.save(mesh, "res://assets/models/%s.res" % id, ResourceSaver.FLAG_COMPRESS))])
