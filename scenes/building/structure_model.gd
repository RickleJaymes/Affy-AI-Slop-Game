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
var _lit: Array[MeshInstance3D] = []       # shown while there is power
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


## Lamps and warning lights, once there is power.
func light_up(on: bool) -> void:
	for mi in _lit:
		mi.visible = on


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
		StructureData.Look.GENERATOR:
			_generator(d.size)
		StructureData.Look.FLOODLIGHT:
			_floodlight(d.size)
		StructureData.Look.FENCE:
			_fence(d.size)
		StructureData.Look.STAIRS:
			_stairs(d.size)
		StructureData.Look.FLOOR:
			_floor(d.size)
		StructureData.Look.CHEST:
			_chest()
		StructureData.Look.FIRE:
			_fire()
		StructureData.Look.BENCH:
			_bench(d.size, false)
		StructureData.Look.TOOLS:
			_bench(d.size, true)
		StructureData.Look.CANS:
			_cans(d.size)


func _fire() -> void:
	var k := MeshKit.new()
	for i in 9:
		var a := i * TAU / 9.0
		var r := _rng.randf_range(0.08, 0.12)
		k.lathe([Vector2(0, 0), Vector2(r, 0.01), Vector2(r * 1.05, r * 0.6), Vector2(r * 0.6, r * 1.2), Vector2(0, r * 1.25)], MeshKit.place(Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), Vector3(0, a, 0)), Color(0.2, 0.195, 0.19) * _rng.randf_range(0.7, 1.2), 0.0, 0.95, 8)
	for i in 6:
		var a := i * TAU / 6.0
		k.rod(Vector3(cos(a) * 0.32, 0.03, sin(a) * 0.32), Vector3(cos(a + 2.8) * 0.06, 0.24, sin(a + 2.8) * 0.06), 0.035, Color(0.07, 0.05, 0.04), 0.0, 0.95, 8)
	k.lathe([Vector2(0, 0.012), Vector2(0.3, 0.008)], Transform3D.IDENTITY, Color(0.05, 0.045, 0.04), 0.0, 1.0, 14)
	k.instance(self)


## Workbench; with `heavy` the one guns are made on.
func _bench(s: Vector3, heavy: bool) -> void:
	var k := MeshKit.new()
	var top := s.y
	for i in 4:
		k.board(Vector3(s.x, 0.055, s.z / 4.0 - 0.006), MeshKit.place(Vector3(0, top - 0.028, (i + 0.5) / 4.0 * s.z - s.z * 0.5)), OLD * _rng.randf_range(0.75, 0.95))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.board(Vector3(0.09, top - 0.055, 0.09), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.1), (top - 0.055) * 0.5, z * (s.z * 0.5 - 0.08))), OLD * 0.8)
	k.board(Vector3(s.x - 0.12, 0.03, s.z - 0.12), MeshKit.place(Vector3(0, 0.2, 0)), DARK * 0.8)
	k.block(Vector3(0.2, 0.09, 0.12), MeshKit.place(Vector3(-s.x * 0.36, top + 0.045, s.z * 0.3)), Color(0.12, 0.2, 0.26), 0.4, 0.5, 0.012)        # vise
	k.block(Vector3(0.2, 0.09, 0.045), MeshKit.place(Vector3(-s.x * 0.36, top + 0.045, s.z * 0.44)), Color(0.12, 0.2, 0.26), 0.4, 0.5, 0.012)
	k.rod(Vector3(-s.x * 0.36, top + 0.03, s.z * 0.44), Vector3(-s.x * 0.36, top + 0.03, s.z * 0.62), 0.012, STEEL, 0.9, 0.35, 8)
	k.rod(Vector3(-s.x * 0.36 - 0.08, top + 0.03, s.z * 0.6), Vector3(-s.x * 0.36 + 0.08, top + 0.03, s.z * 0.6), 0.007, STEEL, 0.9, 0.35, 6)
	k.rod(Vector3(0.0, top + 0.02, 0.05), Vector3(0.26, top + 0.02, 0.12), 0.013, Color(0.4, 0.25, 0.12), 0.0, 0.6, 8)                              # hammer
	k.block(Vector3(0.035, 0.035, 0.12), MeshKit.place(Vector3(0.27, top + 0.02, 0.122), Vector3(0, 0.26, 0)), STEEL, 0.9, 0.4, 0.006)
	k.block(Vector3(0.5, 0.004, 0.1), MeshKit.place(Vector3(0.36, top + 0.004, -0.14), Vector3(0, -0.2, 0)), Color(0.45, 0.46, 0.47), 0.8, 0.4, 0.001)
	if not heavy:
		for i in 3:
			k.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.11), Vector2(0.04, 0.11), Vector2(0.038, 0.01)], MeshKit.place(Vector3(0.5 + i * 0.11, top, -0.22)), Color(0.45, 0.4, 0.36), 0.6, 0.5, 12)
		k.instance(self)
		return
	k.sheet(Vector3(s.x, 0.012, s.z * 0.55), MeshKit.place(Vector3(0, top + 0.006, 0.06)), Color(0.55, 0.57, 0.6))
	for x: float in [-1.0, 1.0]:                                          # tool wall behind it
		k.board(Vector3(0.07, 0.95, 0.05), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.05), top + 0.45, -s.z * 0.5 + 0.04)), OLD * 0.8)
	for i in 4:
		k.board(Vector3(s.x - 0.06, 0.18, 0.025), MeshKit.place(Vector3(0, top + 0.2 + i * 0.2, -s.z * 0.5 + 0.07)), OLD * _rng.randf_range(0.6, 0.8))
	for i in 7:
		var at := Vector3((i - 3) * 0.23, top + 0.72, -s.z * 0.5 + 0.1)
		k.rod(at, at + Vector3(0, -0.12 - 0.03 * (i % 3), 0), 0.011, [Color(0.5, 0.1, 0.06), Color(0.35, 0.22, 0.1), Color(0.1, 0.1, 0.1)][i % 3], 0.0, 0.6, 8)
		k.rod(at + Vector3(0, -0.12 - 0.03 * (i % 3), 0), at + Vector3(0, -0.27, 0), 0.007, STEEL, 0.9, 0.35, 6)
	k.block(Vector3(0.22, 0.05, 0.24), MeshKit.place(Vector3(0.55, top + 0.03, 0.02)), Color(0.1, 0.24, 0.16), 0.5, 0.45, 0.01)          # drill press
	k.rod(Vector3(0.55, top, -0.08), Vector3(0.55, top + 0.56, -0.08), 0.025, STEEL, 0.9, 0.3, 10)
	k.block(Vector3(0.15, 0.18, 0.3), MeshKit.place(Vector3(0.55, top + 0.52, 0.0)), Color(0.1, 0.24, 0.16), 0.5, 0.45, 0.03)
	k.rod(Vector3(0.55, top + 0.42, 0.07), Vector3(0.55, top + 0.24, 0.07), 0.012, STEEL, 0.9, 0.3, 8)
	k.instance(self)


func _cans(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 1.0]:
		k.board(Vector3(0.05, s.y + 0.08, 0.05), MeshKit.place(Vector3(x * s.x * 0.5, (s.y + 0.08) * 0.5, 0), Vector3(0, 0, x * 0.08)), OLD * 0.8)
	k.rod(Vector3(-s.x * 0.5, s.y, 0), Vector3(0, s.y - 0.07, 0), 0.005, Color(0.4, 0.34, 0.22), 0.0, 0.9, 5)
	k.rod(Vector3(0, s.y - 0.07, 0), Vector3(s.x * 0.5, s.y, 0), 0.005, Color(0.4, 0.34, 0.22), 0.0, 0.9, 5)
	for i in 6:
		var x := (i - 2.5) * s.x * 0.15
		var y := s.y - 0.07 + absf(x) / (s.x * 0.5) * 0.07
		k.lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.036, 0.1), Vector2(0.03, 0.1), Vector2(0.03, 0.006)], MeshKit.place(Vector3(x, y - 0.13, 0), Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))), [Color(0.5, 0.16, 0.1), Color(0.55, 0.55, 0.55), Color(0.2, 0.32, 0.2)][i % 3], 0.6, 0.45, 12)
	k.instance(self)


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


func _stairs(s: Vector3) -> void:
	var k := MeshKit.new()
	var steps := 11
	var rise := s.y / steps
	var run := s.z / steps
	var slope := atan2(s.y, s.z)
	var long := Vector2(s.y, s.z).length()
	for x: float in [-1.0, 1.0]:                     # what carries the treads
		k.board(Vector3(0.07, 0.24, long - 0.12), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5 - 0.17, 0.02), Vector3(slope, 0, 0)), OLD)
		for z: float in [-s.z * 0.5 + 0.06, -0.1]:
			var tall := s.y * (0.5 - z / s.z) - 0.2
			k.board(Vector3(0.1, tall, 0.1), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.06), tall * 0.5, z)), OLD)
	k.board(Vector3(2.6, 0.12, 0.05), MeshKit.place(Vector3(0, s.y * 0.45, -s.z * 0.5 + 0.03), Vector3(0, 0, 0.75)), DARK)
	for i in steps:
		var x := MeshKit.place(Vector3(_rng.randf_range(-0.015, 0.015), rise * (i + 1) - 0.03, s.z * 0.5 - run * (i + 0.5)), Vector3(0, _rng.randf_range(-0.015, 0.015), 0))
		var part := MeshKit.new() if i in [8, 5, 2] else k
		part.board(Vector3(s.x + _rng.randf_range(-0.04, 0.02), 0.05, run + 0.05), x, PINE * _rng.randf_range(0.72, 1.05))
		for at: float in [-s.x * 0.5 + 0.06, s.x * 0.5 - 0.06]:
			part.block(Vector3(0.018, 0.006, 0.018), x * MeshKit.place(Vector3(at, 0.027, 0)), STEEL, 0.9, 0.5, 0.002)
		if part != k:
			_loose.append(part.instance(self))
	k.instance(self)


func _floor(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 0.0, 1.0]:
		k.board(Vector3(0.09, 0.09, s.z), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.06), 0.045, 0)), OLD)
	var rows := 10
	var wide := s.z / rows
	for i in rows:
		var x := MeshKit.place(Vector3(_rng.randf_range(-0.01, 0.01), s.y - 0.028, -s.z * 0.5 + wide * (i + 0.5)), Vector3(0, _rng.randf_range(-0.006, 0.006), 0))
		var part := MeshKit.new() if i in [7, 2, 5] else k
		part.board(Vector3(s.x, 0.05, wide - _rng.randf_range(0.006, 0.016)), x, PINE * _rng.randf_range(0.7, 1.02))
		for at: float in [-s.x * 0.5 + 0.06, 0.0, s.x * 0.5 - 0.06]:
			part.block(Vector3(0.018, 0.006, 0.018), x * MeshKit.place(Vector3(at, 0.027, 0)), STEEL, 0.9, 0.5, 0.002)
		if part != k:
			_loose.append(part.instance(self))
	k.instance(self)


func _chest() -> void:
	var looks := LootContainer.looks_of(ChestStructure.DATA)
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = looks[i]
		if i == 1:
			mi.position = LootContainer.hinge_of(ChestStructure.DATA)
		add_child(mi)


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


## Engine and tank in a frame of pipes.
func _generator(s: Vector3) -> void:
	var k := MeshKit.new()
	var pipe := Color(0.14, 0.14, 0.15)
	var red := Color(0.46, 0.07, 0.04)
	var x := s.x * 0.5 - 0.03
	var z := s.z * 0.5 - 0.03
	for sx: float in [-x, x]:
		for sz: float in [-z, z]:
			k.rod(Vector3(sx, 0, sz), Vector3(sx, s.y - 0.03, sz), 0.022, pipe, 0.7, 0.5, 10)
		for y: float in [0.12, s.y - 0.03]:
			k.rod(Vector3(sx, y, -z), Vector3(sx, y, z), 0.022, pipe, 0.7, 0.5, 10)
	for sz: float in [-z, z]:
		for y: float in [0.12, s.y - 0.03]:
			k.rod(Vector3(-x, y, sz), Vector3(x, y, sz), 0.022, pipe, 0.7, 0.5, 10)
	k.block(Vector3(s.x - 0.16, 0.24, s.z - 0.16), MeshKit.place(Vector3(0, s.y - 0.17, 0)), red, 0.25, 0.4, 0.06)          # tank
	k.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.03), Vector2(0, 0.035)], MeshKit.place(Vector3(0.18, s.y - 0.05, 0)), Color(0.1, 0.1, 0.1), 0.3, 0.5, 14)
	k.block(Vector3(0.36, 0.34, 0.34), MeshKit.place(Vector3(-0.22, 0.32, 0)), Color(0.2, 0.2, 0.21), 0.6, 0.55, 0.03)      # engine
	for i in 5:
		k.block(Vector3(0.38, 0.012, 0.37), MeshKit.place(Vector3(-0.22, 0.22 + i * 0.05, 0)), Color(0.3, 0.3, 0.31), 0.7, 0.5, 0.004)
	k.lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.18, 0.02), Vector2(0.18, 0.36), Vector2(0.17, 0.38), Vector2(0, 0.38)], MeshKit.place(Vector3(0.04, 0.32, 0), Vector3(0, 0, -PI * 0.5)), Color(0.33, 0.33, 0.34), 0.6, 0.5, 20)
	k.block(Vector3(0.44, 0.24, 0.05), MeshKit.place(Vector3(0.16, 0.38, z - 0.03)), Color(0.08, 0.08, 0.085), 0.2, 0.6, 0.01)     # panel
	for i in 2:
		k.lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.012), Vector2(0, 0.012)], MeshKit.place(Vector3(0.06 + i * 0.14, 0.37, z - 0.004), Vector3(PI * 0.5, 0, 0)), Color(0.62, 0.6, 0.55), 0.1, 0.5, 14)
	k.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.06, 0.24), Vector2(0.03, 0.26), Vector2(0.03, 0.3)], MeshKit.place(Vector3(-0.3, 0.42, -z + 0.06), Vector3(0, 0, 0.5)), Color(0.3, 0.2, 0.14), 0.6, 0.8, 14)
	k.instance(self)
	_small_light(Vector3(0.34, 0.43, z + 0.002), Vector3(0.03, 0.03, 0.01), Color(0.25, 0.9, 0.3))


func _floodlight(s: Vector3) -> void:
	var k := MeshKit.new()
	var steel := Color(0.17, 0.17, 0.18)
	var yellow := Color(0.72, 0.5, 0.06)
	var hub := Vector3(0, 0.75, 0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		k.rod(hub, Vector3(cos(a) * s.x * 0.48, 0.02, sin(a) * s.z * 0.48), 0.022, yellow, 0.3, 0.5, 10)
	k.rod(Vector3(0, 0.4, 0), Vector3(0, s.y - 0.1, 0), 0.028, steel, 0.8, 0.45, 12)
	k.rod(Vector3(-0.42, s.y - 0.12, 0), Vector3(0.42, s.y - 0.12, 0), 0.022, steel, 0.8, 0.45, 10)
	for x: float in [-0.23, 0.23]:
		var at := MeshKit.place(Vector3(x, s.y - 0.12, -0.07), Vector3(-0.2, 0, 0))
		k.block(Vector3(0.38, 0.28, 0.12), at, yellow, 0.3, 0.45, 0.02)
		k.block(Vector3(0.32, 0.22, 0.02), at * MeshKit.place(Vector3(0, 0, -0.056)), Color(0.55, 0.56, 0.58), 0.1, 0.25, 0.006)
		for i in 3:
			k.rod(at * Vector3(-0.17, (i - 1) * 0.07, -0.075), at * Vector3(0.17, (i - 1) * 0.07, -0.075), 0.005, steel, 0.8, 0.5, 6)
	k.instance(self)
	for x: float in [-0.23, 0.23]:
		_small_light(Vector3(x, s.y - 0.133, -0.134), Vector3(0.3, 0.2, 0.004), Color(0.95, 0.97, 1.0)).rotation.x = -0.2


## Posts with insulators and five wires.
func _fence(s: Vector3) -> void:
	var k := MeshKit.new()
	for x: float in [-1.0, 0.0, 1.0]:
		var px := x * (s.x * 0.5 - 0.05)
		k.board(Vector3(0.08, s.y, 0.08), MeshKit.place(Vector3(px, s.y * 0.5, 0)), OLD)
		for i in 5:
			k.lathe([Vector2(0.018, 0), Vector2(0.03, 0.01), Vector2(0.03, 0.03), Vector2(0.018, 0.04)], MeshKit.place(Vector3(px, _wire(s, i), 0.04), Vector3(PI * 0.5, 0, 0)), Color(0.82, 0.8, 0.72), 0.0, 0.3, 10)
	for i in 5:
		var part := MeshKit.new() if i in [1, 3] else k
		var y := _wire(s, i)
		part.rod(Vector3(-s.x * 0.5, y, 0.07), Vector3(s.x * 0.5, y, 0.07), 0.006, Color(0.6, 0.6, 0.62), 0.9, 0.4, 6)
		for b in 9:                       # barbs
			var bx := (b - 4) * s.x * 0.11
			part.rod(Vector3(bx - 0.02, y - 0.025, 0.055), Vector3(bx + 0.02, y + 0.025, 0.085), 0.004, Color(0.55, 0.55, 0.57), 0.9, 0.4, 5)
		if part != k:
			_loose.append(part.instance(self))
	k.sheet(Vector3(0.34, 0.24, 0.008), MeshKit.place(Vector3(0.45, s.y * 0.62, 0.085)), Color(1.5, 1.1, 0.15))
	k.instance(self)
	var bolt := MeshKit.new()
	bolt.block(Vector3(0.035, 0.12, 0.004), MeshKit.place(Vector3(0.44, s.y * 0.62 + 0.03, 0.092), Vector3(0, 0, -0.4)), Color(0.03, 0.03, 0.03), 0.0, 0.8, 0.001)
	bolt.block(Vector3(0.035, 0.12, 0.004), MeshKit.place(Vector3(0.46, s.y * 0.62 - 0.04, 0.092), Vector3(0, 0, -0.4)), Color(0.03, 0.03, 0.03), 0.0, 0.8, 0.001)
	bolt.instance(self)
	_small_light(Vector3(-s.x * 0.5 + 0.05, s.y + 0.02, 0), Vector3(0.04, 0.03, 0.04), Color(1.0, 0.5, 0.1))


static func _wire(s: Vector3, i: int) -> float:
	return 0.25 + i * (s.y - 0.4) / 4.0


func _small_light(at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = color
	box.material = look
	mi.mesh = box
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	_lit.append(mi)
	return mi


static func _up_basis(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.BACK).normalized()
	return Basis(x, y, x.cross(y))
