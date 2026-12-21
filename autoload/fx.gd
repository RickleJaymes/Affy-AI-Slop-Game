## Pooled combat visual effects: impact particles, bullet-hole decals, tracers, damage numbers.
## Everything is pooled and recycled round-robin so sustained fire never allocates.
extends Node

const DECAL_POOL := 96
const PARTICLE_POOL := 10
const TRACER_POOL := 12
const NUMBER_POOL := 24

## Per-surface particle look: [color, count, speed, gravity scale, emissive]
const SURFACES := {
	&"concrete": [Color(0.62, 0.6, 0.55), 14, 3.5, 1.0, false],
	&"wood": [Color(0.45, 0.32, 0.18), 12, 3.0, 1.0, false],
	&"metal": [Color(1.0, 0.75, 0.35), 16, 6.0, 1.0, true],
	&"flesh": [Color(0.35, 0.03, 0.03), 16, 2.6, 1.4, false],
}

var _decals: Array[Decal] = []
var _particles := {}          # surface -> Array[GPUParticles3D]
var _particle_next := {}
var _tracers: Array[MeshInstance3D] = []
var _numbers: Array[Label3D] = []
var _next_decal := 0
var _next_tracer := 0
var _next_number := 0
var _impact_world: AudioStream = preload("res://assets/audio/generated/impact_world.wav")
var _impact_flesh: AudioStream = preload("res://assets/audio/generated/impact_flesh.wav")


func _ready() -> void:
	Events.hit_confirmed.connect(func(pos: Vector3, dmg: float, head: bool, killed: bool):
		damage_number(pos, dmg, head, killed))
	var hole := _make_hole_texture()
	for i in DECAL_POOL:
		var d := Decal.new()
		d.texture_albedo = hole
		d.size = Vector3(0.14, 0.12, 0.14)
		d.cull_mask = 1   # only the world render layer
		d.visible = false
		add_child(d)
		_decals.append(d)
	for surface in SURFACES:
		_particles[surface] = []
		_particle_next[surface] = 0
		for i in PARTICLE_POOL:
			var p := _make_particles(SURFACES[surface])
			add_child(p)
			_particles[surface].append(p)
	var tracer_mat := StandardMaterial3D.new()
	tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_mat.albedo_color = Color(1.0, 0.85, 0.55)
	tracer_mat.emission_enabled = true
	tracer_mat.emission = Color(1.0, 0.8, 0.45)
	tracer_mat.emission_energy_multiplier = 6.0
	var tracer_mesh := BoxMesh.new()
	tracer_mesh.size = Vector3(0.012, 0.012, 1.0)
	tracer_mesh.material = tracer_mat
	for i in TRACER_POOL:
		var t := MeshInstance3D.new()
		t.mesh = tracer_mesh
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visible = false
		add_child(t)
		_tracers.append(t)
	for i in NUMBER_POOL:
		var l := Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.pixel_size = 0.0009
		l.font_size = 30
		l.outline_size = 8
		l.outline_modulate = Color(0, 0, 0, 0.8)
		l.visible = false
		add_child(l)
		_numbers.append(l)


## Bullet / melee impact at a surface. Decals only on static surfaces.
func impact(position: Vector3, normal: Vector3, surface: StringName, with_decal := true) -> void:
	if not SURFACES.has(surface):
		surface = &"concrete"
	var list: Array = _particles[surface]
	var idx: int = _particle_next[surface]
	_particle_next[surface] = (idx + 1) % list.size()
	var p: GPUParticles3D = list[idx]
	p.global_position = position + normal * 0.03
	p.global_basis = _basis_from_normal(normal)
	p.restart()
	if surface == &"flesh":
		AudioManager.play_3d(_impact_flesh, position, -4.0, 0.1, 4.0, 40.0)
	else:
		AudioManager.play_3d(_impact_world, position, -8.0, 0.15, 4.0, 40.0)
		if with_decal:
			_place_decal(position, normal)


func tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 1.5:
		return
	var t := _tracers[_next_tracer]
	_next_tracer = (_next_tracer + 1) % TRACER_POOL
	# Draw only a segment that starts a little ahead of the muzzle, like a fast-moving streak.
	var dir := (to - from) / length
	var seg := minf(length * 0.6, 12.0)
	var start := from + dir * randf_range(0.5, maxf(length - seg, 0.6))
	t.global_position = start + dir * seg * 0.5
	t.look_at(start + dir * seg + Vector3(0.0001, 0, 0), Vector3.UP)
	t.scale = Vector3(1, 1, seg)
	t.visible = true
	var tw := create_tween()
	tw.tween_property(t, "scale", Vector3(0.1, 0.1, seg), 0.06)
	tw.tween_callback(t.hide)


func damage_number(position: Vector3, amount: float, headshot: bool, killed: bool) -> void:
	if not Settings.get_value("damage_numbers"):
		return
	var l := _numbers[_next_number]
	_next_number = (_next_number + 1) % NUMBER_POOL
	l.text = str(roundi(amount))
	l.modulate = Color(1.0, 0.25, 0.2) if killed else (Color(1.0, 0.8, 0.2) if headshot else Color(1, 1, 1))
	l.font_size = 38 if headshot or killed else 30
	var start := position + Vector3(randf_range(-0.15, 0.15), 0.25, randf_range(-0.15, 0.15))
	l.global_position = start
	l.visible = true
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "global_position", start + Vector3(0, 0.7, 0), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.hide)


func _place_decal(position: Vector3, normal: Vector3) -> void:
	var d := _decals[_next_decal]
	_next_decal = (_next_decal + 1) % DECAL_POOL
	d.global_position = position
	d.global_basis = _basis_from_normal(normal).rotated(normal, randf() * TAU)
	var s := randf_range(0.8, 1.2)
	d.scale = Vector3(s, 1, s)
	d.visible = true


## Basis whose +Y points along `normal` (decals project along -Y, particles emit along +Y).
static func _basis_from_normal(normal: Vector3) -> Basis:
	var y := normal.normalized()
	var ref := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var z := x.cross(y)
	return Basis(x, y, z)


func _make_particles(cfg: Array) -> GPUParticles3D:
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 35.0
	mat.initial_velocity_min = cfg[2] * 0.4
	mat.initial_velocity_max = cfg[2]
	mat.gravity = Vector3(0, -9.8 * cfg[3], 0)
	mat.scale_min = 0.5
	mat.scale_max = 1.2
	mat.damping_min = 1.0
	mat.damping_max = 3.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	mat.scale_curve = fade_tex

	var draw_mat := StandardMaterial3D.new()
	draw_mat.albedo_color = cfg[0]
	draw_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	draw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if cfg[4] else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if cfg[4]:
		draw_mat.emission_enabled = true
		draw_mat.emission = cfg[0]
		draw_mat.emission_energy_multiplier = 4.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.material = draw_mat

	var p := GPUParticles3D.new()
	p.process_material = mat
	p.draw_pass_1 = quad
	p.amount = cfg[1]
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	return p


func _make_hole_texture() -> ImageTexture:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x, y).distance_to(c) / (size * 0.5)
			var core := clampf(1.0 - d / 0.35, 0.0, 1.0)
			var scorch := clampf(1.0 - d, 0.0, 1.0) * 0.55
			var a := clampf(core + scorch, 0.0, 1.0)
			var shade := lerpf(0.12, 0.02, core)
			img.set_pixel(x, y, Color(shade, shade * 0.95, shade * 0.9, a))
	return ImageTexture.create_from_image(img)
