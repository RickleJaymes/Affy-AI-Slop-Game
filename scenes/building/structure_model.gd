## Builds the look of a structure from boards and sheet metal. Also used for the placement ghost.
## Pieces marked as loose fall away as the structure loses health.
class_name StructureModel
extends Node3D

const PINE := Color(1.85, 1.75, 1.6)
const OLD := Color(1.35, 1.25, 1.15)
const DARK := Color(1.0, 0.95, 0.9)
const STEEL := Color(0.36, 0.37, 0.39)

var hinge: Node3D                          ## doors: the leaf rotates around this
var _loose: Array[MeshInstance3D] = []     # hidden one by one with damage
var _rng := RandomNumberGenerator.new()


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
	_rng.seed = 7
	match d.look:
		StructureData.Look.WOOD_WALL:
			_wood_wall(d.size)
		StructureData.Look.METAL_WALL:
			_metal_wall(d.size)
		StructureData.Look.BARRICADE:
			_barricade(d.size)
		StructureData.Look.DOOR:
			_door(d.size)
		StructureData.Look.SPIKES:
			_spikes(d.size)
		StructureData.Look.TURRET:
			add_child(SentryModel.create())


func _wood_wall(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 0.0, 1.0]:
		k.board(Vector3(0.11, s.y, 0.09), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.06), s.y * 0.5, -0.05)), OLD)
	k.board(Vector3(2.35, 0.1, 0.05), MeshKit.place(Vector3(0, s.y * 0.5, -0.11), Vector3(0, 0, 0.78)), OLD)
	var rows := 9
	var h := s.y / rows
	for i in rows:
		var x := MeshKit.place(Vector3(_rng.randf_range(-0.02, 0.02), h * (i + 0.5), 0.045 + _rng.randf_range(0, 0.012)), Vector3(0, 0, _rng.randf_range(-0.012, 0.012)))
		var part := MeshKit.new() if i in [7, 3, 5] else k
		part.board(Vector3(s.x + _rng.randf_range(-0.05, 0.03), h - _rng.randf_range(0.008, 0.022), 0.045), x, PINE * _rng.randf_range(0.72, 1.05))
		_nails(part, x, [-s.x * 0.5 + 0.07, 0.0, s.x * 0.5 - 0.07])
		if part != k:
			_loose.append(part.instance(self))
	k.instance(self)


func _nails(k: MeshKit, x: Transform3D, spots: Array) -> void:
	for at: float in spots:
		for y: float in [-0.06, 0.06]:
			k.block(Vector3(0.016, 0.016, 0.006), x * MeshKit.place(Vector3(at, y, 0.024)), STEEL, 0.9, 0.5, 0.004)


func _metal_wall(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 1.0]:
		k.sheet(Vector3(0.1, s.y, 0.12), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5, -0.02)), Color(0.6, 0.62, 0.66))
	k.corrugated(Vector2(s.x - 0.04, s.y - 0.06), 0.05, 26, MeshKit.place(Vector3(0, 0.03, 0.05)), Color(0.92, 0.95, 1.0))
	for y: float in [0.35, s.y * 0.5, s.y - 0.3]:
		k.sheet(Vector3(s.x, 0.09, 0.06), MeshKit.place(Vector3(0, y, -0.02)), Color(0.55, 0.57, 0.6))
		for i in 7:
			k.block(Vector3(0.035, 0.035, 0.02), MeshKit.place(Vector3((i - 3) * s.x * 0.15, y, 0.085)), STEEL, 0.9, 0.4, 0.008)
	k.instance(self)
	for i in 3:   # bolted-on patches that get torn off
		var p := MeshKit.new()
		var x := MeshKit.place(Vector3([-0.45, 0.42, -0.1][i], [0.75, 1.35, 1.95][i], 0.092), Vector3(0, 0, [0.08, -0.12, 0.05][i]))
		p.sheet(Vector3(0.62, 0.46, 0.012), x, [Color(0.95, 0.72, 0.6), Color(0.75, 0.8, 0.85), Color(0.7, 0.78, 0.7)][i])
		for cx: float in [-0.27, 0.27]:
			for cy: float in [-0.19, 0.19]:
				p.block(Vector3(0.03, 0.03, 0.02), x * MeshKit.place(Vector3(cx, cy, 0.01)), STEEL, 0.9, 0.4, 0.008)
		_loose.append(p.instance(self))


func _barricade(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 1.0]:
		for lean: float in [0.3, -0.3]:
			k.board(Vector3(0.09, s.y * 1.05, 0.07), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.15), s.y * 0.48, -0.02 - lean * 0.35), Vector3(lean, 0, 0)), OLD)
	for i in 4:
		var part := MeshKit.new() if i in [3, 1] else k
		var x := MeshKit.place(Vector3(0, 0.2 + i * 0.26, 0.1 - i * 0.02), Vector3(-0.25, 0, [0.05, -0.05, 0.03, -0.07][i]))
		part.board(Vector3(s.x + 0.06, 0.18, 0.04), x, PINE * _rng.randf_range(0.75, 1.0))
		_nails(part, x, [-s.x * 0.5 + 0.15, s.x * 0.5 - 0.15])
		if part != k:
			_loose.append(part.instance(self))
	# Sharpened stakes poking out towards the attackers
	for i in 5:
		var from := Vector3((i - 2) * s.x * 0.2, 0.15, -0.15)
		var to := from + Vector3(_rng.randf_range(-0.05, 0.05), 0.72, 0.6)
		k.rod(from, to, 0.028, Color(0.5, 0.38, 0.25), 0.0, 0.9, 7)
		k.lathe([Vector2(0.028, 0), Vector2(0, 0.16)], Transform3D(_up_basis(to - from), to), Color(0.78, 0.63, 0.44), 0.0, 0.9, 7)
	k.instance(self)


func _door(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 1.0]:
		k.board(Vector3(0.1, s.y, 0.17), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5, 0)), OLD)
	k.board(Vector3(s.x, 0.1, 0.17), MeshKit.place(Vector3(0, s.y - 0.05, 0)), OLD)
	k.instance(self)
	hinge = Node3D.new()
	hinge.position = Vector3(-s.x * 0.5 + 0.1, 0, 0)
	add_child(hinge)
	var w := s.x - 0.2
	var leaf := MeshKit.new()
	for i in 5:
		var part := MeshKit.new() if i in [1, 3] else leaf
		part.board(Vector3(w / 5 - 0.008, s.y - 0.14, 0.045), MeshKit.place(Vector3(w * (i + 0.5) / 5, (s.y - 0.1) * 0.5, 0)), PINE * _rng.randf_range(0.75, 1.0))
		if part != leaf:
			_loose.append(part.instance(hinge))
	for z: float in [-0.035, 0.035]:
		for y: float in [0.35, s.y - 0.45]:
			leaf.board(Vector3(w, 0.13, 0.03), MeshKit.place(Vector3(w * 0.5, y, z)), DARK)
		leaf.board(Vector3(1.62, 0.12, 0.028), MeshKit.place(Vector3(w * 0.5, s.y * 0.48, z), Vector3(0, 0, 1.02)), DARK)
	for y: float in [0.35, s.y - 0.45]:
		leaf.block(Vector3(0.4, 0.05, 0.012), MeshKit.place(Vector3(0.18, y, 0.055)), Color(0.14, 0.14, 0.15), 0.8, 0.6, 0.004)
	for z: float in [-0.07, 0.07]:
		leaf.rod(Vector3(w - 0.1, 0.98, z), Vector3(w - 0.1, 1.16, z), 0.012, STEEL, 0.9, 0.4)
	leaf.instance(hinge)


func _spikes(s: Vector3) -> void:
	var k := MeshKit.new()
	for z: float in [-1.0, 1.0]:
		k.board(Vector3(s.x, 0.09, 0.12), MeshKit.place(Vector3(0, 0.045, z * (s.z * 0.5 - 0.1))), OLD)
	for x: float in [-0.8, 0.8]:
		k.board(Vector3(0.12, 0.07, s.z - 0.1), MeshKit.place(Vector3(x * s.x * 0.5, 0.1, 0)), DARK)
	for i in 15:
		var part := MeshKit.new() if i % 3 == 1 else k
		var from := Vector3((i % 5 - 2) * s.x * 0.2, 0.02, (i / 5 - 1) * s.z * 0.32)
		var to := from + Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(0.38, 0.5), _rng.randf_range(-0.14, 0.14))
		part.rod(from, to, 0.032, Color(0.45, 0.33, 0.22), 0.0, 0.9, 7)
		part.lathe([Vector2(0.032, 0), Vector2(0, 0.18)], Transform3D(_up_basis(to - from), to), Color(0.75, 0.6, 0.42), 0.0, 0.85, 7)
		if part != k:
			_loose.append(part.instance(self))
	k.instance(self)


static func _up_basis(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	return Basis(x, y, x.cross(y))
