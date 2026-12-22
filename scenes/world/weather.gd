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
	_make_birds()


func _process(delta: float) -> void:
	_time += delta
	_fall()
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
