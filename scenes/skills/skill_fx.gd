## One-off effects of the skills. They are rare, so nodes are made when needed and free
## themselves; materials and meshes are shared.
class_name SkillFx

static var _ring_mesh: QuadMesh
static var _flame: ShaderMaterial
static var _glow_mesh: QuadMesh


static func explosion(parent: Node, at: Vector3, radius: float) -> void:
	var glow := MeshInstance3D.new()
	if _glow_mesh == null:
		_glow_mesh = Fx.soft_quad(1.0, BaseMaterial3D.BLEND_MODE_ADD, false)
		(_glow_mesh.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		(_glow_mesh.material as StandardMaterial3D).vertex_color_use_as_albedo = false
		(_glow_mesh.material as StandardMaterial3D).albedo_color = Color(5.0, 2.4, 0.8)
	_place(parent, glow, at + Vector3.UP * 0.5, _glow_mesh)
	glow.scale = Vector3.ONE * radius * 0.4
	var tw := glow.create_tween().set_parallel()
	tw.tween_property(glow, "scale", Vector3.ONE * radius * 1.5, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(glow, "transparency", 1.0, 0.26).set_delay(0.05)
	tw.chain().tween_callback(glow.queue_free)
	flash(parent, at + Vector3.UP * 0.8, Color(1.0, 0.7, 0.35), 14.0, radius * 3.0, 0.45)
	_burst(parent, at, Fx.make_cloud([Color(0.09, 0.085, 0.08, 0.75), 18, radius * 0.5, radius * 0.9], 1.9))
	_burst(parent, at, Fx.make_cloud([Color(1.0, 0.45, 0.12, 0.8), 10, radius * 0.35, radius * 0.8], 0.4))
	_burst(parent, at, Fx.make_chips([Color(1.0, 0.65, 0.25), 34, 15.0, 0.035], true))
	_burst(parent, at, Fx.make_chips([Color(0.16, 0.13, 0.1), 26, 9.0, 0.07], false))
	ring(parent, at + Vector3.UP * 0.1, radius, Color(1.0, 0.75, 0.45), 0.35)


## Green spray: acid hitting something, a gasbag bursting.
static func acid_burst(parent: Node, at: Vector3, radius: float) -> void:
	_burst(parent, at, Fx.make_cloud([Color(0.42, 0.55, 0.12, 0.6), 12, radius * 0.5, radius * 1.1], 1.1))
	_burst(parent, at, Fx.make_chips([Color(0.5, 0.75, 0.1), 22, 5.0 + radius, 0.05], false))
	flash(parent, at + Vector3.UP * 0.4, SpecialMoves.ACID, 2.5, radius * 2.0, 0.35)


static func vapour(radius: float, amount: int) -> GPUParticles3D:
	var p := Fx.make_cloud([Color(0.45, 0.6, 0.15, 0.22), amount, 0.8, 0.5], 1.6, 14.0)
	_steady(p, radius)
	return p


## Flat ring that races outwards over the ground.
static func ring(parent: Node, at: Vector3, radius: float, color: Color, seconds: float) -> void:
	var mi := MeshInstance3D.new()
	_place(parent, mi, at, ring_mesh())
	mi.rotation.x = -PI * 0.5
	mi.scale = Vector3.ONE * radius * 0.3
	mi.set_instance_shader_parameter("tint", color)
	mi.set_instance_shader_parameter("fade", 1.0)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * radius * 2.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(f: float) -> void: mi.set_instance_shader_parameter("fade", f), 1.0, 0.0, seconds)
	tw.chain().tween_callback(mi.queue_free)


## Flames licking up from a round patch, until `emitting` is turned off. `tall` in metres.
static func flames(radius: float, amount: int, tall := 1.25) -> GPUParticles3D:
	var p := Fx.make_cloud([Color.WHITE, amount, 0.62, 1.0], 0.7, 12.0)
	_steady(p, radius)
	p.draw_pass_1 = flame_card(tall)
	var mat := p.process_material as ParticleProcessMaterial
	mat.gravity = Vector3(0, 0.5, 0)
	mat.initial_velocity_min = 0.0
	mat.initial_velocity_max = 0.35
	mat.angle_min = 0.0
	mat.angle_max = 0.0
	mat.scale_min = 0.6
	mat.scale_max = 1.25
	mat.scale_curve = Fx._curve([Vector2(0, 0.55), Vector2(0.3, 1.0), Vector2(1, 0.75)] as Array[Vector2])
	return p


static func flame_card(tall: float) -> QuadMesh:
	if _flame == null:
		_flame = ShaderMaterial.new()
		_flame.shader = preload("res://assets/shaders/flame.gdshader")
		_flame.set_shader_parameter("detail_map", preload("res://assets/textures/detail.png"))
	var q := QuadMesh.new()
	q.size = Vector2(tall * 0.8, tall)
	q.center_offset = Vector3(0, tall * 0.42, 0)
	q.material = _flame
	return q


static func fire_smoke(radius: float, amount: int) -> GPUParticles3D:
	var p := Fx.make_cloud([Color(0.05, 0.05, 0.05, 0.4), amount, 1.6, 1.6], 2.4, 10.0)
	_steady(p, radius)
	p.position.y = 0.9
	(p.process_material as ParticleProcessMaterial).gravity = Vector3(0.3, 0.9, 0)
	return p


static func _steady(p: GPUParticles3D, radius: float) -> void:
	var mat := p.process_material as ParticleProcessMaterial
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat.emission_ring_axis = Vector3.UP
	mat.emission_ring_radius = radius
	mat.emission_ring_inner_radius = 0.0
	mat.emission_ring_height = 0.1
	p.one_shot = false
	p.explosiveness = 0.0
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 8, 12))


static func dust(parent: Node, at: Vector3, radius: float) -> void:
	_burst(parent, at + Vector3.UP * 0.15, Fx.make_cloud([Color(0.5, 0.46, 0.4, 0.4), 16, radius * 0.4, radius * 1.4], 1.1, 82.0))


## Jagged bolt between two points.
static func spark(parent: Node, from: Vector3, to: Vector3) -> void:
	var points: Array[Vector3] = [from]
	for i in 4:
		points.append(from.lerp(to, (i + 1) / 5.0) + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)))
	points.append(to)
	for i in 5:
		Fx.streak(points[i], points[i + 1], Color(0.5, 0.8, 1.0), 0.16)
	flash(parent, to, Color(0.5, 0.75, 1.0), 4.0, 5.0, 0.2)


static func flash(parent: Node, at: Vector3, color: Color, energy: float, reach: float, seconds: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	parent.add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(light.queue_free)


static func _burst(parent: Node, at: Vector3, p: GPUParticles3D) -> void:
	p.position = at
	p.visibility_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0)
	parent.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(p.lifetime * 1.3, false).timeout.connect(p.queue_free)


static func _place(parent: Node, mi: MeshInstance3D, at: Vector3, mesh: Mesh) -> void:
	mi.mesh = mesh
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func ring_mesh() -> QuadMesh:
	if _ring_mesh == null:
		_ring_mesh = _make_ring()
	return _ring_mesh


static func _make_ring() -> QuadMesh:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/shock_ring.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = mat
	return q
