## Pooled combat visual effects: impact chips, dust, sparks and blood, decals, tracers, gun smoke,
## damage numbers.
## Everything is pooled and recycled round-robin so sustained fire never allocates.
extends Node

const DECAL_POOL := 96
const BLOOD_POOL := 48
const PARTICLE_POOL := 8
const SMOKE_POOL := 6
const TRACER_POOL := 12
const NUMBER_POOL := 24
const CASING_POOL := 28
const BLOOD_SHEET := preload("res://assets/textures/blood.png")     # 2 x 2 splats

## Per-surface look: chips [color, count, speed, size], cloud [color, count, size, speed] and whether chips glow.
const SURFACES := {
	&"concrete": {"chips": [Color(0.5, 0.48, 0.44), 9, 4.0, 0.035], "cloud": [Color(0.62, 0.6, 0.55, 0.42), 5, 0.5, 1.1]},
	&"wood": {"chips": [Color(0.5, 0.36, 0.2), 10, 3.4, 0.045], "cloud": [Color(0.5, 0.42, 0.32, 0.25), 3, 0.35, 0.8]},
	&"metal": {"chips": [Color(1.0, 0.72, 0.32), 14, 7.0, 0.022], "cloud": [Color(0.6, 0.6, 0.6, 0.18), 2, 0.25, 0.7], "glow": true},
	&"grass": {"chips": [Color(0.2, 0.25, 0.1), 9, 3.6, 0.04], "cloud": [Color(0.32, 0.27, 0.19, 0.4), 4, 0.45, 1.2]},
	&"dirt": {"chips": [Color(0.24, 0.17, 0.11), 10, 3.6, 0.04], "cloud": [Color(0.42, 0.33, 0.24, 0.5), 6, 0.6, 1.3]},
	&"flesh": {"chips": [Color(0.24, 0.012, 0.01), 16, 3.2, 0.035], "cloud": [Color(0.32, 0.015, 0.012, 0.55), 4, 0.32, 0.9]},
}

var _decals: Array[Decal] = []
var _blood: Array[Decal] = []
var _splats: Array[ImageTexture] = []
var _next_blood := 0
var _smoke: Array[GPUParticles3D] = []
var _next_smoke := 0
var _particles := {}          # surface -> Array of [chips, cloud]
var _particle_next := {}
var _tracers: Array[MeshInstance3D] = []
var _numbers: Array[Label3D] = []
static var _casing_meshes: Array[Mesh] = []
var _casings: Array[MeshInstance3D] = []
var _casing_speed: Array[Vector3] = []
var _casing_left := PackedFloat32Array()
var _next_casing := 0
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
		d.cull_mask = 3   # the world, indoors and out
		d.visible = false
		add_child(d)
		_decals.append(d)
	_make_blood()
	for surface: StringName in SURFACES:
		var look: Dictionary = SURFACES[surface]
		_particles[surface] = []
		_particle_next[surface] = 0
		var chips := make_chips(look.chips, look.get("glow", false))
		var cloud := make_cloud(look.cloud)
		for i in PARTICLE_POOL:
			_particles[surface].append([_copy(chips), _copy(cloud)])
		chips.free()
		cloud.free()
	var smoke := make_cloud([Color(0.75, 0.75, 0.75, 0.22), 5, 0.3, 0.9])
	for i in SMOKE_POOL:
		_smoke.append(_copy(smoke))
	smoke.free()
	Events.zombie_killed.connect(func(_data: ZombieData, _head: bool, pos: Vector3) -> void:
		_splat(pos + Vector3.UP * 0.5, Vector3.DOWN, 1.5, 2.2, true))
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
	for p: GPUParticles3D in list[idx]:
		p.global_position = position + normal * 0.04
		p.global_basis = _basis_from_normal(normal)
		p.restart()
	if surface == &"flesh":
		AudioManager.play_3d(_impact_flesh, position, -4.0, 0.1, 4.0, 40.0)
		# Blood flies out behind the wound and onto whatever is there.
		_splat(position, (-normal + Vector3.DOWN * randf_range(0.5, 1.4)).normalized(), 0.45, 0.95)
	else:
		AudioManager.play_3d(_impact_world, position, -8.0, 0.15, 4.0, 40.0)
		if with_decal and surface != &"grass":
			_place_decal(position, normal)


## A head coming apart.
func gore(position: Vector3) -> void:
	for n: Vector3 in [Vector3.UP, Vector3(0.7, 0.7, 0.2), Vector3(-0.6, 0.6, -0.4)]:
		var list: Array = _particles[&"flesh"]
		var idx: int = _particle_next[&"flesh"]
		_particle_next[&"flesh"] = (idx + 1) % list.size()
		for p: GPUParticles3D in list[idx]:
			p.global_position = position
			p.global_basis = _basis_from_normal(n.normalized())
			p.restart()
	for i in 3:
		_splat(position, Vector3(randf_range(-1, 1), -1.1, randf_range(-1, 1)).normalized(), 0.5, 1.1)
	AudioManager.play_3d(_impact_flesh, position, 3.0, 0.1, 6.0, 50.0)


## Wisp of smoke from a muzzle.
func gun_smoke(position: Vector3, direction: Vector3) -> void:
	var p := _smoke[_next_smoke]
	_next_smoke = (_next_smoke + 1) % SMOKE_POOL
	p.global_position = position
	p.global_basis = _basis_from_normal(direction)
	p.restart()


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


## Short glowing line that fades: electric sparks.
func streak(from: Vector3, to: Vector3, color: Color, seconds: float) -> void:
	if from.distance_to(to) < 0.02:
		return
	var line := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.022, 0.022, from.distance_to(to))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color * 3.0
	box.material = mat
	line.mesh = box
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	line.look_at_from_position((from + to) * 0.5, to + Vector3(0.0001, 0, 0))
	var tw := create_tween()
	tw.tween_property(line, "scale", Vector3(0.05, 0.05, 1.0), seconds)
	tw.tween_callback(line.queue_free)


func damage_number(position: Vector3, amount: float, headshot: bool, killed: bool) -> void:
	if Net.ghost:
		return
	if not Settings.get_value("damage_numbers") or not Settings.get_value("full_hud"):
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


## Throws a blood stain onto the first solid surface in a direction. A pool spreads slowly.
func _splat(from: Vector3, dir: Vector3, small: float, large: float, pool := false) -> void:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 3.2, Layers.WORLD | Layers.STRUCTURE)
	var hit := get_viewport().world_3d.direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider is Structure:
		return
	var d := _blood[_next_blood]
	_next_blood = (_next_blood + 1) % BLOOD_POOL
	if d.has_meta("tween"):
		(d.get_meta("tween") as Tween).kill()
	d.texture_albedo = _splats.pick_random()
	d.global_position = hit.position
	d.global_basis = _basis_from_normal(hit.normal).rotated(hit.normal, randf() * TAU)
	var size := randf_range(small, large)
	d.visible = true
	d.size = Vector3(size, 0.35, size)
	if pool:
		d.size = Vector3(size * 0.25, 0.35, size * 0.25)
		var tw := create_tween()
		tw.tween_property(d, "size", Vector3(size, 0.35, size), 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		d.set_meta("tween", tw)


func _make_blood() -> void:
	var sheet := BLOOD_SHEET.get_image()
	if sheet != null:
		if sheet.is_compressed():
			sheet.decompress()
		var half := sheet.get_size() / 2
		for i in 4:
			var part := sheet.get_region(Rect2i(Vector2i(i % 2, i / 2) * half, half))
			part.generate_mipmaps()
			_splats.append(ImageTexture.create_from_image(part))
	for i in BLOOD_POOL:
		var d := Decal.new()
		d.cull_mask = 3
		d.upper_fade = 0.4
		d.lower_fade = 0.4
		d.normal_fade = 0.4
		d.distance_fade_enabled = true
		d.distance_fade_begin = 32.0
		d.distance_fade_length = 10.0
		d.visible = false
		add_child(d)
		_blood.append(d)


func _copy(p: GPUParticles3D) -> GPUParticles3D:
	var c := p.duplicate() as GPUParticles3D
	add_child(c)
	return c


## Solid bits that fly off and fall.
func make_chips(cfg: Array, glow: bool) -> GPUParticles3D:
	var mat := _process_material(cfg[2], 38.0)
	mat.gravity = Vector3(0, -9.8, 0)
	mat.angle_min = -180.0
	mat.angle_max = 180.0
	mat.damping_max = 1.5
	mat.scale_curve = _curve([Vector2(0, 1), Vector2(0.7, 0.9), Vector2(1, 0)])
	var draw := StandardMaterial3D.new()
	draw.albedo_color = cfg[0]
	draw.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if glow:
		draw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		draw.emission_enabled = true
		draw.emission = cfg[0]
		draw.emission_energy_multiplier = 5.0
	var quad := QuadMesh.new()
	quad.size = Vector2(cfg[3], cfg[3] * (3.0 if glow else 1.0))
	quad.material = draw
	return _emitter(mat, quad, cfg[1], 0.45 if glow else 0.7)


## Dust, mist or smoke that swells and thins out.
func make_cloud(cfg: Array, lifetime := 0.75, spread := 26.0) -> GPUParticles3D:
	var mat := _process_material(cfg[3], spread)
	mat.gravity = Vector3(0, 0.15, 0)
	mat.damping_min = 1.5
	mat.damping_max = 2.5
	mat.scale_curve = _curve([Vector2(0, 0.25), Vector2(0.3, 0.75), Vector2(1, 1)])
	var fade := Gradient.new()
	fade.set_color(0, cfg[0])
	fade.set_color(1, Color(cfg[0], 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	mat.color_ramp = ramp
	return _emitter(mat, soft_quad(cfg[2], BaseMaterial3D.BLEND_MODE_MIX, true), cfg[1], lifetime)


static func _process_material(speed: float, spread: float) -> ParticleProcessMaterial:
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3.UP
	mat.spread = spread
	mat.initial_velocity_min = speed * 0.35
	mat.initial_velocity_max = speed
	mat.scale_min = 0.5
	mat.scale_max = 1.3
	return mat


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var c := Curve.new()
	for p in points:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t


static func _emitter(mat: ParticleProcessMaterial, mesh: Mesh, amount: int, lifetime: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.process_material = mat
	p.draw_pass_1 = mesh
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	return p


## Empty case thrown out of a gun: 0 = small brass, 1 = rifle brass, 2 = shotgun shell.
func casing(at: Vector3, speed: Vector3, kind: int) -> void:
	var i := _next_casing
	_next_casing = (i + 1) % CASING_POOL
	if _casings.size() <= i:
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_casings.append(mi)
		_casing_speed.append(Vector3.ZERO)
		_casing_left.append(0.0)
	_casings[i].mesh = _casing_mesh(kind)
	_casings[i].global_position = at
	_casings[i].rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	_casings[i].visible = true
	_casing_speed[i] = speed
	_casing_left[i] = 1.1


func _process(delta: float) -> void:
	for i in _casings.size():
		if _casing_left[i] <= 0.0:
			continue
		_casing_left[i] -= delta
		_casing_speed[i].y -= 9.8 * delta
		_casings[i].global_position += _casing_speed[i] * delta
		_casings[i].rotate_object_local(Vector3.RIGHT, 22.0 * delta)
		_casings[i].visible = _casing_left[i] > 0.0


static func _casing_mesh(kind: int) -> Mesh:
	if _casing_meshes.is_empty():
		for e: Array in [[0.0055, 0.022, Color(0.75, 0.55, 0.22), 0.9], [0.006, 0.048, Color(0.75, 0.55, 0.22), 0.9], [0.0105, 0.06, Color(0.5, 0.06, 0.04), 0.0]]:
			var c := CylinderMesh.new()
			c.top_radius = e[0]
			c.bottom_radius = e[0]
			c.height = e[1]
			c.radial_segments = 8
			c.rings = 1
			var m := StandardMaterial3D.new()
			m.albedo_color = e[2]
			m.metallic = e[3]
			m.roughness = 0.35
			c.material = m
			_casing_meshes.append(c)
	return _casing_meshes[kind]


## Camera-facing quad with a soft round spot, for smoke, fire and dust.
static func soft_quad(size: float, blend: BaseMaterial3D.BlendMode, lit: bool) -> QuadMesh:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = blend
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.4
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	return q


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
