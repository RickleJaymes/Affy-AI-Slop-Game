## A crate that has come down where the story wants it: lid off, and in the hardware store half the ceiling with it.
class_name FallenCrate
extends Node3D

var through_roof := false


func _ready() -> void:
	var data := OddTown.CRATE
	var tilt := Node3D.new()
	tilt.rotation = Vector3(0.09, 0.5, -0.12) if through_roof else Vector3(0.03, -0.35, 0.05)
	add_child(tilt)
	var looks := LootContainer.looks_of(data)
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = looks[i]
		mi.visibility_range_end = 120.0
		if i == 1:
			mi.position = LootContainer.hinge_of(data)
		tilt.add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.set_meta(&"surface", &"wood")
	var shape := BoxShape3D.new()
	shape.size = data.size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = data.size.y * 0.5
	body.add_child(cs)
	tilt.add_child(body)
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	if through_roof:
		for i in 26:                     # ceiling, and what held it up
			var at := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.5, 1.9)
			k.block(Vector3(rng.randf_range(0.12, 0.5), 0.05, rng.randf_range(0.1, 0.4)), MeshKit.place(at + Vector3.UP * 0.05, Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)), Color(0.42, 0.4, 0.37) * rng.randf_range(0.6, 1.1), 0.0, 0.95)
		for q: Array in [[Vector3(-0.7, 1.5, 0.3), 0.35], [Vector3(0.8, 1.6, -0.2), -0.42], [Vector3(0.2, 1.7, 0.75), 0.2]]:
			k.board(Vector3(0.09, 3.0, 0.14), MeshKit.place(q[0], Vector3(q[1] * 0.6, 0, q[1])), Color(0.62, 0.5, 0.36))
		k.block(Vector3(2.1, 0.02, 1.7), MeshKit.place(Vector3(0, 3.02, 0)), Color(0.008, 0.007, 0.006), 0.0, 1.0, 0.001)     # the hole
	else:
		for i in 14:
			var at := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.7, 1.6)
			k.block(Vector3(rng.randf_range(0.1, 0.35), 0.06, rng.randf_range(0.1, 0.3)), MeshKit.place(at + Vector3.UP * 0.03, Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)), Color(0.1, 0.1, 0.1) * rng.randf_range(0.7, 1.4), 0.0, 0.95)
	k.instance(self, Vector3.ZERO, 60.0)
