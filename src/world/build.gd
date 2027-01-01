## Helpers all levels are put together with.
class_name Build

const WALLS := 1               ## stops everything, the camera too
const THINGS := 2              ## stops people only


static func solid(into: Node, size: Vector3, at: Transform3D, layer := WALLS) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.transform = at
	into.add_child(b)
	return b


static func prop(into: Node, name: String, k: int, at: Vector3, yaw := 0.0, scale := 1.0, collide := true, big := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh(name, k)
	m.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at)
	into.add_child(m)
	if collide:
		var box := m.mesh.get_aabb()
		solid(m, Vector3(box.size.x, box.size.y, box.size.z) * Vector3(0.94, 1, 0.94), Transform3D(Basis.IDENTITY, box.get_center()), WALLS if big else THINGS)
	return m


## Many of the same mesh. `at` holds Transform3Ds.
static func many(into: Node, mesh: Mesh, at: Array, far := 0.0, shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far > 0.0:
		node.visibility_range_end = far
		node.visibility_range_end_margin = 6.0
	into.add_child(node)
	return node


static func lamp_light(into: Node, at: Vector3, color: Color, energy := 2.2, reach := 10.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_specular = 0.2                          # wet ground catches it without glaring
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 32.0
	l.distance_fade_length = 10.0
	into.add_child(l)
	return l


static func label(into: Node, text: String, at: Transform3D, size := 0.2, color := Color(0.95, 0.93, 0.85)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.transform = at
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.modulate = color
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.visibility_range_end = 26.0
	into.add_child(l)
	return l
