## Short-lived bits: dust, blood, sparks.
class_name Fx

static var _chip: ArrayMesh


static func burst(into: Node, at: Vector3, color: Color, count := 14, speed := 3.0, size := 0.07, life := 0.7, way := Vector3.UP, gravity := -9.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _chip == null:
		var s := Shape.new()
		s.rock(Vector3.ZERO, Vector3.ONE, Color.WHITE)
		_chip = s.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		_chip.surface_set_material(0, m)
	var p := CPUParticles3D.new()
	p.mesh = _chip
	p.amount = count
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = life
	p.direction = way
	p.spread = 65.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size * 1.4
	p.color = color.srgb_to_linear()
	p.angular_velocity_max = 300.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.6, 0.9))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.position = at
	into.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func blood(into: Node, at: Vector3, way := Vector3.UP) -> void:
	burst(into, at, Color(0.5, 0.03, 0.03), 16, 3.6, 0.06, 0.6, way)


## Along the foot of a wall that starts to move.
static func dust(into: Node, xf: Transform3D) -> void:
	for x: float in [-2.0, 0.0, 2.0]:
		burst(into, xf * Vector3(x, 0.2, 0), Color(0.6, 0.55, 0.46), 12, 2.2, 0.28, 2.6, Vector3.UP, -0.8)
