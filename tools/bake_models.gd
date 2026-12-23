## Turns the sculpts in tools/art/out/ into game resources in assets/models/.
## Run after tools/art/sculpt.py:  godot --headless --path . --script tools/bake_models.gd [-- name ...]
extends SceneTree

const SRC := "res://tools/art/out/"
const DST := "res://assets/models/"
const ANKLE := Gait.ANKLE

var _bytes: PackedByteArray
var _base := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST))
	var wanted := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at(ProjectSettings.globalize_path(SRC)):
		var id := file.get_basename()
		if file.ends_with(".mesh") and (wanted.is_empty() or Array(wanted).any(func(w: String) -> bool: return id.begins_with(w))):
			_bake(id)
	quit()


func _bake(id: String) -> void:
	_bytes = FileAccess.get_file_as_bytes(SRC + id + ".mesh")
	var head_size := _bytes.decode_u32(0)
	var head: Dictionary = JSON.parse_string(_bytes.slice(4, 4 + head_size).get_string_from_utf8())
	_base = 4 + head_size
	var res: Resource
	if head.meta.has("joints"):
		res = _character(id, head)
	else:
		var mesh := ArrayMesh.new()
		for s: Dictionary in head.surfaces:
			_add_surface(mesh, s)
		mesh.set_meta("info", head.meta)
		res = mesh
	print("%s: %s" % [id, error_string(ResourceSaver.save(res, DST + id + ".res", ResourceSaver.FLAG_COMPRESS))])


func _character(id: String, head: Dictionary) -> CharacterBody:
	var body := CharacterBody.new()
	for j: String in head.meta.joints:
		var a: Array = head.meta.joints[j]
		body.joints[j] = Vector3(a[0], a[1], a[2])
	var person := id.begins_with("npc_")
	if person:
		body.joints["foot"] = Vector3(0, -(_ground(body, "shin") - ANKLE) / cos(head.meta.leg_out), 0)
	body.mesh = ArrayMesh.new()
	_add_surface(body.mesh, head.surfaces[0], person)
	if head.surfaces.size() > 1:
		body.far_mesh = ArrayMesh.new()
		_add_surface(body.far_mesh, head.surfaces[1])
	if head.meta.has("textures"):
		var path := "res://assets/textures/characters/%s_%%s.jpg" % head.meta.textures
		body.albedo = load(path % "albedo")
		body.normal_map = load(path % "normal")
		body.surface_map = load(path % "surface")
	# Bind pose = rest pose with the arms and legs swung outward.
	var world := {}
	body.skin = Skin.new()
	for b in body.bones():
		var local := Transform3D(Basis.IDENTITY, body.offset(b))
		var out: float = head.meta.arm_out if b.begins_with("arm") else (head.meta.leg_out if b.begins_with("thigh") else 0.0)
		local.basis = Basis(Vector3.BACK, out * (-1.0 if b.ends_with("_l") else 1.0))
		world[b] = world[CharacterBody.PARENTS[b]] * local if CharacterBody.PARENTS.has(b) else local
		body.skin.add_named_bind(b, world[b].affine_inverse())
	return body


## Height of a joint above the ground in the bind pose.
func _ground(body: CharacterBody, joint: String) -> float:
	return body.joints.hips.y + body.joints.thigh.y - absf(body.joints.shin.y)


## Everything of the shins from the ankle down goes with the foot.
func _add_ankles(verts: PackedVector3Array, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var each := bones.size() / verts.size()
	for i in verts.size():
		var share := 1.0 - smoothstep(ANKLE - 0.015, ANKLE + 0.04, verts[i].y)
		for side in 2:
			var shin := CharacterBody.BONES.find("shin_r" if side else "shin_l")
			for k in each:
				var at := i * each + k
				if share == 0.0 or bones[at] != shin or weights[at] == 0.0:
					continue
				var free := -1                 # an unused place, or all of it
				for n in each:
					if weights[i * each + n] < 0.004 and n != k:
						free = i * each + n
				if free < 0 or share > 0.99:
					free = at
					share = 1.0
				var given := weights[at] * share
				weights[at] -= given
				bones[free] = CharacterBody.BONES.size() + side
				weights[free] = given if free != at else weights[at] + given


func _add_surface(mesh: ArrayMesh, s: Dictionary, ankles := false) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _vec3(s.verts)
	a[Mesh.ARRAY_NORMAL] = _vec3(s.normals)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var given := _floats(s.uvs) if s.has("uvs") else PackedFloat32Array()
	var uv := PackedVector2Array()
	for i in verts.size():
		uv.append(Vector2(given[i * 2], given[i * 2 + 1]) if given else Vector2(verts[i].x, verts[i].y))
	a[Mesh.ARRAY_TEX_UV] = uv
	var flags := 0
	if s.has("tangents"):                 # painted with textures
		a[Mesh.ARRAY_TANGENT] = _floats(s.tangents)
	else:
		flags = _add_regions(a, s, verts)
	if s.has("bones"):
		a[Mesh.ARRAY_BONES] = _ints(s.bones)
		a[Mesh.ARRAY_WEIGHTS] = _floats(s.weights)
		if ankles:
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			_add_ankles(verts, bones, weights)
			a[Mesh.ARRAY_BONES] = bones
			a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = _ints(s.indices)
	var lods := {}
	var edge := 0.012 * maxf(1.0, _size_of(verts))
	for l: Dictionary in s.lods:
		lods[edge] = _ints(l)
		edge *= 2.6
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, flags)
	mesh.surface_set_name(mesh.get_surface_count() - 1, s.name)


## Colour regions and baked values per vertex. Shaders get the sculpted position (before skinning) for
## texturing, in UV and UV2.x.
func _add_regions(a: Array, s: Dictionary, verts: PackedVector3Array) -> int:
	var c := _floats(s.colors)
	var colors := PackedColorArray()
	for i in range(0, c.size(), 4):
		colors.append(Color(c[i], c[i + 1], c[i + 2], c[i + 3]))
	a[Mesh.ARRAY_COLOR] = colors
	var custom := _floats(s.custom)
	var uv2 := PackedVector2Array()
	var packed := PackedByteArray()
	for i in verts.size():
		uv2.append(Vector2(verts[i].z, 0))
		for k in 4:
			packed.append(clampi(int(custom[i * 4 + k] * 255.0 + 0.5), 0, 255))
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_CUSTOM0] = packed
	return Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT


func _size_of(verts: PackedVector3Array) -> float:
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	return box.size.length() * 0.5


func _slice(at: Dictionary) -> PackedByteArray:
	return _bytes.slice(_base + int(at.offset), _base + int(at.offset) + int(at.bytes))


func _floats(at: Dictionary) -> PackedFloat32Array:
	return _slice(at).to_float32_array()


func _ints(at: Dictionary) -> PackedInt32Array:
	return _slice(at).to_int32_array()


func _vec3(at: Dictionary) -> PackedVector3Array:
	return _slice(at).to_vector3_array()
