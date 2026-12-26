## Puts everything breakable in its place when the map loads, and remembers what is gone.
class_name Breakables
extends Node3D

const GROUP := "breakables"
const FAR := 45.0

var all: Array[Breakable] = []

static var _meshes := {}


static func of(tree: SceneTree) -> Breakables:
	return tree.get_first_node_in_group(GROUP) as Breakables


func _ready() -> void:
	add_to_group(GROUP)
	for m: Node3D in get_tree().get_nodes_in_group("breakable"):
		var b := put(m.get_meta(&"kind"), m.global_transform, m.get_meta(&"size", Vector3.ZERO), m.get_meta(&"tint", Color.WHITE))
		if m.has_meta(&"fixed"):
			b.keep()
	Events.day_started.connect(func(_day: int) -> void:
		for b in all:
			if b.kind in Breakable.GROWS and b.index % 3 != 0:
				b.grow_back())


func put(kind: StringName, at: Transform3D, size := Vector3.ZERO, tint := Color.WHITE) -> Breakable:
	var made := look(kind, size, tint)
	var b := Breakable.create(kind, made[1], made[0])
	b.index = all.size()
	all.append(b)
	add_child(b)
	b.global_transform = at
	return b


func take(index: int, live: bool) -> void:
	if index >= 0 and index < all.size():
		all[index].vanish(live)


func save_state() -> PackedInt32Array:
	var list := PackedInt32Array()
	for b in all:
		if b.gone:
			list.append(b.index)
	return list


func load_state(list: PackedInt32Array) -> void:
	for i in list:
		take(i, false)


## [what it looks like, how big it is]
static func look(kind: StringName, size: Vector3, tint: Color) -> Array:
	match kind:
		&"chair", &"sofa", &"bed":
			var mi := MeshInstance3D.new()
			mi.mesh = load("res://assets/models/%s.res" % kind)
			mi.material_override = preload("res://assets/materials/prop.tres")
			mi.set_instance_shader_parameter("tint", tint)
			mi.visibility_range_end = FAR
			mi.layers = Graphics.INDOORS
			var fits: Vector3 = {&"chair": Vector3(0.45, 0.9, 0.45), &"sofa": Vector3(1.9, 0.75, 0.85), &"bed": Vector3(1.5, 0.6, 2.1)}[kind]
			return [mi, size if size != Vector3.ZERO else fits]
	if size == Vector3.ZERO:
		size = {&"table": Vector3(1.4, 0.76, 0.85), &"pallet": Vector3(1.2, 0.5, 1.0), &"log": Vector3(1.9, 0.4, 0.6), &"junk": Vector3(0.9, 0.35, 0.8)}.get(kind, Vector3(0.7, 0.5, 0.7))
	var key := [kind, size]
	if not _meshes.has(key):
		var k := MeshKit.new()
		_shape(k, kind, size)
		_meshes[key] = k.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key]
	mi.visibility_range_end = FAR
	if kind == &"table":
		mi.layers = Graphics.INDOORS
	return [mi, size]


static func _shape(k: MeshKit, kind: StringName, s: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	match kind:
		&"table":
			var n := maxi(3, roundi(s.z / 0.2))
			for i in n:
				k.board(Vector3(s.x, 0.035, s.z / n - 0.006), MeshKit.place(Vector3(0, s.y - 0.018, (i + 0.5) / n * s.z - s.z * 0.5)), Color(1.25, 1.1, 0.95) * rng.randf_range(0.8, 1.0))
			for x: float in [-1.0, 1.0]:
				k.board(Vector3(0.03, 0.09, s.z - 0.16), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.08), s.y - 0.08, 0)), Color(1.0, 0.9, 0.78))
				k.board(Vector3(s.x - 0.16, 0.09, 0.03), MeshKit.place(Vector3(0, s.y - 0.08, x * (s.z * 0.5 - 0.08))), Color(1.0, 0.9, 0.78))
				for z: float in [-1.0, 1.0]:
					k.board(Vector3(0.065, s.y - 0.035, 0.065), MeshKit.place(Vector3(x * (s.x * 0.5 - 0.08), (s.y - 0.035) * 0.5, z * (s.z * 0.5 - 0.08))), Color(1.05, 0.95, 0.8))
			k.lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.042, 0.1), Vector2(0.036, 0.1), Vector2(0.034, 0.01), Vector2(0, 0.01)], MeshKit.place(Vector3(-s.x * 0.2, s.y, 0.1)), Color(0.5, 0.52, 0.52), 0.2, 0.4, 12)
			k.block(Vector3(0.24, 0.006, 0.18), MeshKit.place(Vector3(s.x * 0.16, s.y + 0.004, -0.05), Vector3(0, 0.4, 0)), Color(0.72, 0.7, 0.62), 0.0, 0.95, 0.001)
		&"pallet":
			for stack in 2:
				var y := stack * 0.16
				for z: float in [-0.44, 0.0, 0.44]:
					k.board(Vector3(1.18, 0.09, 0.09), MeshKit.place(Vector3(0, y + 0.06, z), Vector3(0, stack * 0.12, 0)), Color(1.0, 0.92, 0.8))
				for i in 6:
					k.board(Vector3(0.15, 0.022, 1.0), MeshKit.place(Vector3((i - 2.5) * 0.205, y + 0.12, 0).rotated(Vector3.UP, stack * 0.12), Vector3(0, stack * 0.12, rng.randf_range(-0.03, 0.03))), Color(1.25, 1.15, 1.0) * rng.randf_range(0.7, 1.0))
		&"log":
			var bark := Color(0.16, 0.115, 0.08)
			for i in 5:
				var a := Vector3(-0.92 + rng.randf() * 0.2, 0.09 + 0.05 * (i % 2), -0.2 + i * 0.1)
				var b := Vector3(0.75 + rng.randf() * 0.25, 0.09 + rng.randf() * 0.14, -0.24 + rng.randf() * 0.5)
				k.rod(a, b, 0.075 - i * 0.009, bark * rng.randf_range(0.8, 1.3), 0.0, 0.95, 9)
				k.rod(a.lerp(b, 0.6), a.lerp(b, 0.6) + Vector3(0.2, 0.26 + rng.randf() * 0.12, rng.randf_range(-0.25, 0.25)), 0.02, bark, 0.0, 0.95, 6)
			k.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.004)], MeshKit.place(Vector3(-0.93, 0.1, -0.2), Vector3(0, 0, PI * 0.5)), Color(0.5, 0.38, 0.24), 0.0, 0.9, 9)
		&"junk":
			k.sheet(Vector3(0.62, 0.01, 0.42), MeshKit.place(Vector3(0, 0.12, 0), Vector3(0.25, 0.4, 0.15)), Color(0.75, 0.72, 0.7))
			k.sheet(Vector3(0.4, 0.01, 0.34), MeshKit.place(Vector3(0.18, 0.2, 0.08), Vector3(-0.3, -0.5, 0.3)), Color(0.8, 0.6, 0.45))
			k.rod(Vector3(-0.42, 0.08, 0.2), Vector3(0.4, 0.22, -0.2), 0.022, Color(0.35, 0.3, 0.27), 0.8, 0.6, 9)
			k.rod(Vector3(-0.3, 0.05, -0.3), Vector3(0.3, 0.09, 0.28), 0.03, Color(0.3, 0.2, 0.14), 0.7, 0.7, 9)
			k.lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.14, 0.24), Vector2(0.12, 0.24), Vector2(0.11, 0.02)], MeshKit.place(Vector3(-0.22, 0.13, -0.05), Vector3(1.3, 0.3, 0.2)), Color(0.4, 0.42, 0.43), 0.6, 0.6, 14)
		&"herbs", &"hips":
			var red := kind == &"hips"
			for i in 15 if red else 11:
				var turn := i * 2.4
				var out := Vector3(cos(turn), 0, sin(turn)) * rng.randf_range(0.08, 0.32)
				var tall := rng.randf_range(0.35, 0.7) if red else rng.randf_range(0.3, 0.5)
				var top := out * 1.35 + Vector3.UP * tall
				k.rod(out * 0.4, top, 0.006, Color(0.15, 0.19, 0.08) if not red else Color(0.16, 0.1, 0.06), 0.0, 0.9, 4)
				for leaf in 4:
					var at := (out * 0.4).lerp(top, 0.3 + leaf * 0.17)
					k.block(Vector3(0.09, 0.003, 0.025), MeshKit.place(at, Vector3(0.3, turn + leaf * 1.9, 0.5)), Color(0.13, 0.19, 0.07) * rng.randf_range(0.8, 1.3), 0.0, 0.9, 0.001)
				if red:
					k.lathe([Vector2(0, 0), Vector2(0.013, 0.006), Vector2(0.015, 0.018), Vector2(0.006, 0.03), Vector2(0, 0.032)], MeshKit.place(top), Color(0.45, 0.05, 0.025), 0.0, 0.4, 7)
				else:
					k.lathe([Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.055, 0.03), Vector2(0, 0.036)], MeshKit.place(top - Vector3.UP * 0.02), Color(0.74, 0.72, 0.62), 0.0, 0.95, 8)
		&"stones":
			for i in 5:
				var r := rng.randf_range(0.05, 0.1)
				k.lathe([Vector2(0, 0), Vector2(r * 0.8, r * 0.1), Vector2(r, r * 0.5), Vector2(r * 0.7, r * 0.95), Vector2(0, r * 1.1)], MeshKit.place(Vector3(rng.randf_range(-0.22, 0.22), 0, rng.randf_range(-0.2, 0.2)), Vector3(0, rng.randf() * 6.0, 0.15)), Color(0.3, 0.3, 0.29) * rng.randf_range(0.8, 1.2), 0.0, 0.95, 7)
