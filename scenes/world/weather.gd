## Rain, lightning, crows and far-off gunfire: everything that keeps the town from standing still.
class_name Weather
extends Node3D

const THUNDER: Array[AudioStream] = [preload("res://assets/audio/generated/thunder_1.wav"), preload("res://assets/audio/generated/thunder_2.wav")]
const SHOT := preload("res://assets/audio/generated/rifle_shot.wav")
const CROW := preload("res://assets/audio/generated/crow.wav")
const RAIN := preload("res://assets/audio/generated/rain.wav")
const CROWS := 16
const AREA := 17.0            ## rain falls this far around the camera

var clock: DayNight

var _drops: GPUParticles3D
var _roofs: GPUParticlesCollisionHeightField3D
var _drop_look: StandardMaterial3D
var _mist: GPUParticles3D
var _mist_look: StandardMaterial3D
var _sound: AudioStreamPlayer
var _birds: MultiMeshInstance3D
var _flock := Vector3(30, 34, -20)
var _next_flash := 12.0
var _next_shots := 25.0
var _next_crow := 9.0
var _time := randf() * 50.0


func _ready() -> void:
	_sound = AudioStreamPlayer.new()
	_sound.stream = RAIN
	_sound.bus = &"Ambience" if AudioServer.get_bus_index("Ambience") >= 0 else &"Master"
	_sound.volume_db = -60.0
	_sound.finished.connect(_sound.play)
	add_child(_sound)
	if DisplayServer.get_name() == "headless":
		return
	_make_rain()
	_make_mist()
	_make_birds()


func _process(delta: float) -> void:
	_time += delta
	_fall()
	_roll_in()
	_strike(delta)
	_far_away(delta)
	if _birds:
		_fly(delta)


func _fall() -> void:
	var wet := clock.rain > 0.03
	if wet and not _sound.playing:
		_sound.play()
	_sound.volume_db = linear_to_db(maxf(clock.rain * 0.5, 0.001))
	if _drops == null:
		return
	_drops.emitting = wet
	_drops.visible = wet
	var cam := get_viewport().get_camera_3d()
	if not wet or cam == null:
		return
	_drops.amount_ratio = clock.rain
	_drops.global_position = cam.global_position + Vector3.UP * 9.0 - cam.global_basis.z * 5.0
	# Moves in steps: every move draws the roofs again.
	var at := (cam.global_position / 8.0).round() * 8.0
	at.y = 6.0
	if _roofs.global_position != at:
		_roofs.global_position = at
	var light := lerpf(0.9, 0.2, clock.darkness) + clock.flash * 0.6
	_drop_look.albedo_color = Color(light, light * 1.04, light * 1.1, 0.3)


## Banks of ground mist drift through at dawn, in the rain and at night.
func _roll_in() -> void:
	if _mist == null:
		return
	var cam := get_viewport().get_camera_3d()
	var dawn := clampf(1.0 - absf(clock.hour - 6.5) / 2.5, 0.0, 1.0)
	var amount := maxf(maxf(clock.darkness * 0.75, dawn), clock.rain * 0.6)
	_mist.emitting = amount > 0.08 and Graphics.level() > 0
	if cam == null or not _mist.emitting:
		return
	_mist.global_position = Vector3(cam.global_position.x, 0.9, cam.global_position.z)
	var tone := clock.environment.fog_light_color.lerp(Color.WHITE, 0.12) * lerpf(1.3, 1.9, clock.darkness)
	_mist_look.albedo_color = Color(tone, 0.2 * amount)


## Lightning in rain or at night: a double flash, and thunder after it.
func _strike(delta: float) -> void:
	_next_flash -= delta * (1.0 if clock.rain > 0.4 else (0.35 if clock.is_night else 0.0))
	if _next_flash > 0.0:
		return
	_next_flash = randf_range(14.0, 38.0)
	var far := randf()
	clock.flash = lerpf(1.0, 0.45, far)
	var tw := create_tween()
	tw.tween_interval(0.16)
	tw.tween_callback(func() -> void: clock.flash = lerpf(0.9, 0.35, far))
	tw.tween_interval(lerpf(0.3, 2.4, far))
	tw.tween_callback(func() -> void: AudioManager.play_2d(THUNDER[int(far > 0.5)], lerpf(-3.0, -11.0, far), 0.12))


## Somebody else is still out there. Or was.
func _far_away(delta: float) -> void:
	_next_shots -= delta
	if _next_shots <= 0.0:
		_next_shots = randf_range(35.0, 90.0)
		var tw := create_tween()
		for i in randi_range(2, 6):
			tw.tween_callback(func() -> void: AudioManager.play_2d(SHOT, -33.0, 0.04))
			tw.tween_interval(randf_range(0.14, 0.7))
	_next_crow -= delta
	if _next_crow <= 0.0:
		_next_crow = randf_range(14.0, 40.0)
		if clock.darkness < 0.5:
			AudioManager.play_3d(CROW, _flock, -4.0, 0.12, 14.0, 110.0)


func _make_rain() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(AREA, 2.0, AREA)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.spread = 1.5
	pm.initial_velocity_min = 15.0
	pm.initial_velocity_max = 19.0
	pm.gravity = Vector3.ZERO
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	var quad := QuadMesh.new()
	quad.size = Vector2(0.011, 0.5)
	_drop_look = StandardMaterial3D.new()
	_drop_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drop_look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_drop_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = _drop_look
	_drops = GPUParticles3D.new()
	_drops.amount = 3200
	_drops.lifetime = 0.85
	_drops.process_material = pm
	_drops.draw_pass_1 = quad
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.visibility_aabb = AABB(Vector3(-AREA - 4, -22, -AREA - 4), Vector3(AREA * 2 + 8, 30, AREA * 2 + 8))
	_drops.collision_base_size = 0.02
	_drops.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_drops.emitting = false
	add_child(_drops)
	_roofs = GPUParticlesCollisionHeightField3D.new()
	_roofs.size = Vector3(60, 26, 60)
	_roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	_roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	_roofs.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_roofs)


func _make_mist() -> void:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 34.0
	pm.emission_ring_inner_radius = 9.0
	pm.emission_ring_height = 0.6
	pm.direction = Vector3(0.8, 0.0, 0.6)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.25, 0.75, 1.0]
	fade.colors = [Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	puff.gradient = Gradient.new()
	puff.gradient.offsets = [0.0, 0.45, 1.0]
	puff.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)]
	var quad := QuadMesh.new()
	quad.size = Vector2(15.0, 2.8)
	_mist_look = StandardMaterial3D.new()
	_mist_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mist_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist_look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_mist_look.billboard_keep_scale = true
	_mist_look.vertex_color_use_as_albedo = true
	_mist_look.albedo_texture = puff
	_mist_look.proximity_fade_enabled = true         # no hard line where it touches the ground
	_mist_look.proximity_fade_distance = 1.4
	_mist_look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mist_look.distance_fade_min_distance = 3.0
	_mist_look.distance_fade_max_distance = 11.0
	quad.material = _mist_look
	_mist = GPUParticles3D.new()
	_mist.amount = 22
	_mist.lifetime = 16.0
	_mist.preprocess = 10.0
	_mist.process_material = pm
	_mist.draw_pass_1 = quad
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist.visibility_aabb = AABB(Vector3(-50, -3, -50), Vector3(100, 8, 100))
	_mist.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mist.emitting = false
	add_child(_mist)


func _make_birds() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0, -0.28), Vector3(0.62, 0.0, 0.06), Vector3(0, 0, 0.2), Vector3(0, 0, -0.28), Vector3(0, 0, 0.2), Vector3(-0.62, 0.0, 0.06), Vector3(-0.05, 0, 0.1), Vector3(0.05, 0, 0.1), Vector3(0, 0, 0.42)]:
		st.add_vertex(v)
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/crow.gdshader")
	st.set_material(look)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = CROWS
	_birds = MultiMeshInstance3D.new()
	_birds.multimesh = mm
	_birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_birds.custom_aabb = AABB(Vector3(-400, 0, -400), Vector3(800, 90, 800))
	_birds.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_birds)


## Loose circles that drift after the player. They roost at night.
func _fly(delta: float) -> void:
	_birds.visible = clock.darkness < 0.7
	var cam := get_viewport().get_camera_3d()
	if not _birds.visible or cam == null:
		return
	var goal := cam.global_position + Vector3(sin(_time * 0.05), 0, cos(_time * 0.037)) * 38.0
	_flock = _flock.lerp(Vector3(goal.x, 31.0 + sin(_time * 0.11) * 8.0, goal.z), delta * 0.12)
	for i in CROWS:
		var speed := 0.32 + 0.07 * sin(i * 2.7)
		var a := _time * speed + i * 1.9
		var r := 9.0 + 7.0 * sin(i * 4.1) + 3.0 * sin(_time * 0.3 + i)
		var at := _flock + Vector3(cos(a) * r, sin(_time * 0.5 + i * 1.3) * 2.6 + i * 0.35, sin(a) * r)
		_birds.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a + PI) * Basis(Vector3.BACK, -0.35), at))
