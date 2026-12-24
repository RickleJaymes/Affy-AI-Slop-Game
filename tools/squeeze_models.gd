## Rounds what nobody can see in the models of the copy that gets exported, so that they compress better: positions to an eighth of a
## millimetre, directions to 1/2048, texture coordinates to a fraction of a texel. Run by tools/squeeze.py, never in the project itself.
## Also writes the triangles of the painted people's texture sheets, so that the unused parts of those can be emptied.
extends SceneTree

const PLACES := ["res://assets", "res://scenes", "res://resources"]

var _seen := {}
var _out := OS.get_cmdline_user_args()[0]


func _init() -> void:
	_all.call_deferred()                     # by then the autoloads that scripts refer to are there


func _all() -> void:
	if DirAccess.dir_exists_absolute("res://.git"):
		quit(1)
		return
	for place: String in PLACES:
		_folder(place)
	quit()


func _folder(path: String) -> void:
	for dir in DirAccess.get_directories_at(path):
		_folder(path.path_join(dir))
	for file in DirAccess.get_files_at(path):
		if file.get_extension() in ["res", "scn"]:
			_file(path.path_join(file))


func _file(path: String) -> void:
	var resource := load(path)
	_seen.clear()
	_dig(resource, path)
	if _seen.values().has(true):
		var error := ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
		assert(error == OK)
	if resource is CharacterBody and resource.albedo:
		var arrays: Array = resource.mesh.surface_get_arrays(0)
		var f := FileAccess.open(_out.path_join(resource.albedo.resource_path.get_file().trim_suffix("_albedo.jpg") + ".uv"), FileAccess.WRITE)
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		f.store_32(uv.size())
		f.store_32(index.size())
		f.store_buffer(uv.to_byte_array())
		f.store_buffer(index.to_byte_array())


## Finds the meshes that are stored inside this file.
func _dig(value: Variant, path: String) -> void:
	if value is Array:
		for v: Variant in value:
			_dig(v, path)
	elif value is Dictionary:
		for v: Variant in value.values():
			_dig(v, path)
	elif value is Resource:
		if _seen.has(value) or not (value.resource_path.is_empty() or value.resource_path.begins_with(path)):
			return
		_seen[value] = value is ArrayMesh
		if value is ArrayMesh:
			var before: Array[Array] = []
			for s: int in value.get_surface_count():
				before.append(value.surface_get_arrays(s))
			_round(value)
			for s in before.size():
				_compare(before[s], value.surface_get_arrays(s), path)
			return
		for p in value.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and p.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
				_dig(value.get(p.name), path)


func _round(mesh: ArrayMesh) -> void:
	var surfaces: Array = mesh.get("_surfaces")
	for s: Dictionary in surfaces:
		var format: int = s.format
		if format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES or format & Mesh.ARRAY_FLAG_USE_2D_VERTICES:
			continue
		var n: int = s.vertex_count
		var data: PackedByteArray = s.vertex_data
		var rest := data.slice(n * 12)
		var places := data.slice(0, n * 12).to_float32_array()
		for i in places.size():
			places[i] = snappedf(places[i], 1.0 / 8192.0)
		if format & Mesh.ARRAY_FORMAT_NORMAL:
			var step := rest.size() / n
			for i in n:
				for k in 2:
					# The highest value means "straight up" (or front, or side), so it has to stay reachable
					rest.encode_u16(i * step + k * 2, mini((rest.decode_u16(i * step + k * 2) + 16) / 32 * 32, 65535))
				if step == 8:                    # tangents; the upper half of the range means "mirrored", so stay on the same side
					for k in [4, 6]:
						rest.encode_u16(i * step + k, (rest.decode_u16(i * step + k) & 0xffe0) | 16)
		data = places.to_byte_array()
		data.append_array(rest)
		s.vertex_data = data
		if format & Mesh.ARRAY_FORMAT_TEX_UV:
			var all: PackedByteArray = s.attribute_data
			var step := all.size() / n
			var at := 4 if format & Mesh.ARRAY_FORMAT_COLOR else 0
			# Shapes that are coloured by place keep that place (in metres) in both sets of coordinates
			var count := 4 if format & Mesh.ARRAY_FORMAT_TEX_UV2 else 2
			for i in n:
				for k in count:
					var o := i * step + at + k * 4
					all.encode_float(o, snappedf(all.decode_float(o), 1.0 / 16384.0))
			s.attribute_data = all
	mesh.set("_surfaces", surfaces)


## An error here stops the export: a picture would show it, the play tests would not.
func _compare(before: Array, after: Array, path: String) -> void:
	var a: PackedVector3Array = before[Mesh.ARRAY_VERTEX]
	var b: PackedVector3Array = after[Mesh.ARRAY_VERTEX]
	var far := 0.0
	for i in a.size():
		far = maxf(far, a[i].distance_squared_to(b[i]))
	var turned := 1.0
	if before[Mesh.ARRAY_NORMAL]:
		a = before[Mesh.ARRAY_NORMAL]
		b = after[Mesh.ARRAY_NORMAL]
		for i in a.size():
			turned = minf(turned, a[i].dot(b[i]))
	var bent := 1.0
	if before[Mesh.ARRAY_TANGENT]:
		var c: PackedFloat32Array = before[Mesh.ARRAY_TANGENT]
		var d: PackedFloat32Array = after[Mesh.ARRAY_TANGENT]
		for i in range(0, c.size(), 4):
			bent = minf(bent, c[i] * d[i] + c[i + 1] * d[i + 1] + c[i + 2] * d[i + 2] if c[i + 3] == d[i + 3] else -1.0)
	if far > 1e-7 or turned < 0.999 or bent < 0.999:
		push_error("%s changed too much: moved %.5f m, normals %.4f, tangents %.4f" % [path, sqrt(far), turned, bent])
