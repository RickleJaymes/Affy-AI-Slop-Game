## Builds the look of a structure from boxes. Also used for the placement ghost.
## Boards marked as loose fall away as the structure loses health.
class_name StructureModel
extends Node3D

var hinge: Node3D                          ## doors: the leaf rotates around this
var _loose: Array[MeshInstance3D] = []     # hidden one by one with damage


static func create(data: StructureData) -> StructureModel:
	var m := StructureModel.new()
	m._build(data)
	return m


## `ratio` is health left, 0..1.
func show_damage(ratio: float) -> void:
	var gone := floori((1.0 - ratio) * (_loose.size() + 1))
	for i in _loose.size():
		_loose[i].visible = i >= gone


## Paints everything with one material (the ghost).
func override_material(mat: Material) -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func shake() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "position:z", 0.04 * (1 if i % 2 else -1) * (1.0 - i * 0.25), 0.04)
	tw.tween_property(self, "position:z", 0.0, 0.04)


func _build(d: StructureData) -> void:
	var s := d.size
	var main := _mat(d.color, 0.0)
	var dark := _mat(d.color.darkened(0.35), 0.0)
	var pale := _mat(d.color.lightened(0.12), 0.0)
	var steel := _mat(Color(0.42, 0.43, 0.45), 0.6)
	match d.look:
		StructureData.Look.WOOD_WALL:
			for x in [-1.0, 0.0, 1.0]:
				_box(self, Vector3(0.12, s.y, 0.1), Vector3(x * (s.x * 0.5 - 0.06), s.y * 0.5, -0.05), dark)
			var rows := 8
			var h := s.y / rows
			for i in rows:
				var b := _box(self, Vector3(s.x, h - 0.02, 0.07), Vector3(0, h * (i + 0.5), 0.05),
						[main, pale, dark][(i * 5) % 3])
				b.rotation.z = [0.0, 0.008, -0.006][i % 3]
				if i in [6, 3, 5]:
					_loose.append(b)
		StructureData.Look.METAL_WALL:
			var sheet := _mat(d.color, 0.55)
			for x in [-1.0, 1.0]:
				_box(self, Vector3(0.1, s.y, 0.16), Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5, 0), steel)
			for i in 10:   # corrugation
				var w := s.x / 10.0
				_box(self, Vector3(w, s.y - 0.04, 0.05), Vector3((i - 4.5) * w, s.y * 0.5, 0.05 if i % 2 else 0.02), sheet)
			for y in [0.35, s.y - 0.35]:
				_box(self, Vector3(s.x, 0.1, 0.08), Vector3(0, y, -0.04), steel)
			for i in 2:   # bolted-on patches that get torn off
				_loose.append(_box(self, Vector3(0.55, 0.5, 0.04), Vector3(-0.4 + i * 0.85, 0.8 + i * 0.6, 0.1), dark))
		StructureData.Look.BARRICADE:
			for x in [-1.0, 1.0]:
				var leg := _box(self, Vector3(0.1, s.y, 0.1), Vector3(x * (s.x * 0.5 - 0.1), s.y * 0.5, -0.08), dark)
				leg.rotation.x = 0.12
			for i in 4:
				var b := _box(self, Vector3(s.x, 0.2, 0.06), Vector3(0, 0.18 + i * 0.27, 0.06), [main, pale][i % 2])
				b.rotation.z = [0.05, -0.04, 0.03, -0.06][i]
				if i in [3, 1]:
					_loose.append(b)
		StructureData.Look.DOOR:
			for x in [-1.0, 1.0]:
				_box(self, Vector3(0.1, s.y, 0.18), Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5, 0), dark)
			_box(self, Vector3(s.x, 0.1, 0.18), Vector3(0, s.y - 0.05, 0), dark)
			hinge = Node3D.new()
			hinge.position = Vector3(-s.x * 0.5 + 0.1, 0, 0)
			add_child(hinge)
			var w := s.x - 0.2
			for i in 4:
				var b := _box(hinge, Vector3(w / 4 - 0.01, s.y - 0.14, 0.06), Vector3(w * (i + 0.5) / 4, (s.y - 0.1) * 0.5, 0),
						[main, pale][i % 2])
				if i == 2:
					_loose.append(b)
			for y in [0.4, s.y - 0.5]:
				_box(hinge, Vector3(w, 0.14, 0.1), Vector3(w * 0.5, y, 0), dark)
			_box(hinge, Vector3(0.05, 0.16, 0.16), Vector3(w - 0.12, 1.05, 0), steel)
		StructureData.Look.SPIKES:
			for z in [-1.0, 1.0]:
				_box(self, Vector3(s.x, 0.1, 0.12), Vector3(0, 0.05, z * (s.z * 0.5 - 0.1)), dark)
			for i in 15:
				var spike := MeshInstance3D.new()
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.055
				cone.height = 0.6
				cone.radial_segments = 6
				cone.material = pale
				spike.mesh = cone
				spike.position = Vector3((i % 5 - 2) * s.x * 0.2, 0.26, (i / 5 - 1) * s.z * 0.32)
				spike.rotation = Vector3([0.35, -0.2, 0.3][i % 3], i * 1.7, 0.18)
				spike.visibility_range_end = 60.0
				add_child(spike)
				if i % 3 == 1:
					_loose.append(spike)


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _mat(color: Color, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.5 if metal > 0.0 else 0.85
	return m
