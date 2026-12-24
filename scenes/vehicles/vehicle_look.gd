## What a car looks and sounds like: body on its springs, wheels, lamps, smoke, engine.
class_name VehicleLook
extends Node3D

const ENGINE := preload("res://assets/audio/generated/engine_run.wav")
const SKID := preload("res://assets/audio/generated/tire_skid.wav")
const SIREN := preload("res://assets/audio/generated/siren.wav")
const FAR := 130.0

var car: Vehicle
var body := Node3D.new()

var _shell := MeshInstance3D.new()
var _wheels: Array[Node3D] = []            # steer; their only child spins
var _lamp: SpotLight3D
var _glow: MeshInstance3D
var _brake: MeshInstance3D
var _beacon: Array[OmniLight3D] = []
var _engine := AudioStreamPlayer3D.new()
var _skid := AudioStreamPlayer3D.new()
var _siren: AudioStreamPlayer3D
var _smoke: GPUParticles3D
var _dust: GPUParticles3D
var _fire: GPUParticles3D
var _lean := Vector2.ZERO                  # pitch, roll
var _lean_speed := Vector2.ZERO
var _ground := Vector2.ZERO                # the same from the ground
var _last := Vector3.ZERO
var _spin := 0.0
var _revs := 0.0
var _time := 0.0

static var _lamp_look: StandardMaterial3D
static var _brake_look: StandardMaterial3D


func _ready() -> void:
	var d := car.data
	add_child(body)
	_shell.mesh = d.model
	_shell.material_override = Vehicle.PAINT
	_shell.set_instance_shader_parameter("tint", car.paint)
	_shell.visibility_range_end = FAR
	_shell.visibility_range_end_margin = 5.0
	body.add_child(_shell)
	for i in 4:
		var steer := Node3D.new()
		steer.position = hub(i) + Vector3.UP * d.wheel_radius
		add_child(steer)
		var w := MeshInstance3D.new()
		w.mesh = Vehicle.WHEEL
		w.material_override = Vehicle.PAINT
		w.visibility_range_end = FAR
		w.scale = Vector3.ONE * (d.wheel_radius / Vehicle.WHEEL_RADIUS)
		steer.add_child(w)
		_wheels.append(steer)
	for p: AudioStreamPlayer3D in [_engine, _skid]:
		p.bus = AudioManager.EFFECTS
		p.position = Vector3(0, 0.6, -d.axle)
		p.max_distance = 90.0
		p.add_to_group(&"long_sound")
		add_child(p)
	_engine.stream = ENGINE
	_engine.unit_size = 7.0
	_skid.stream = SKID
	_skid.unit_size = 6.0


## Where wheel `i` stands: front left, front right, rear left, rear right.
func hub(i: int) -> Vector3:
	var d := car.data
	return Vector3(d.track * (-1.0 if i % 2 == 0 else 1.0), 0, d.axle * (-1.0 if i < 2 else 1.0))


## Heights of the ground at the wheels, relative to the car.
func lean_to(heights: PackedFloat32Array) -> void:
	var d := car.data
	var pitch := atan2((heights[0] + heights[1] - heights[2] - heights[3]) * 0.5, d.axle * 2.0)
	var roll := atan2((heights[1] + heights[3] - heights[0] - heights[2]) * 0.5, d.track * 2.0)
	_ground = Vector2(pitch, roll).clampf(-0.3, 0.3) if car._wheels_down > 0 else _ground


## A knock: x rolls it, z makes it nod.
func dip(push: Vector3) -> void:
	_lean_speed += Vector2(-push.z, -push.x) * 9.0


func tick(delta: float) -> void:
	_time += delta
	var speed := car.forward_speed()
	var local := car.global_basis.inverse() * car.velocity
	var pull := (local - _last) / delta
	_last = local
	# Squats when it speeds up, nods when it brakes, rolls out of corners.
	var target := Vector2(clampf(-pull.z * 0.0045, -0.05, 0.05), clampf(-car._steer * speed * 0.0125, -0.075, 0.075))
	for axis in 2:
		var s := _spring(axis, target[axis], delta)
		_lean[axis] = s.x
		_lean_speed[axis] = s.y
	rotation = Vector3(lerpf(rotation.x, _ground.x, 1.0 - exp(-10.0 * delta)), 0, lerpf(rotation.z, _ground.y, 1.0 - exp(-10.0 * delta)))
	body.rotation = Vector3(_lean.x, 0, _lean.y)
	_spin = fmod(_spin - speed / car.data.wheel_radius * delta, TAU)
	for i in 4:
		var left := i % 2 == 0
		_wheels[i].rotation.y = (car._steer if i < 2 else 0.0) + (PI if left else 0.0)
		(_wheels[i].get_child(0) as Node3D).rotation.x = (-_spin if left else _spin) if not (car.handbrake and i > 1) else 0.0
	_sound(delta, speed, local)
	if _brake:
		_brake.visible = car.driver != null and (car.throttle < 0.0 and speed > 0.5 or car.handbrake)
	if not _beacon.is_empty():
		var beat := fmod(_time * 2.2, 1.0) < 0.5
		_beacon[0].visible = car.siren_on and beat
		_beacon[1].visible = car.siren_on and not beat
	_stir_dust(speed, local)


func _spring(axis: int, target: float, delta: float) -> Vector2:
	var s := Spring.step(_lean[axis] - target, _lean_speed[axis], 90.0, 9.0, delta)
	return Vector2(s.x + target, s.y)


func _sound(delta: float, speed: float, local: Vector3) -> void:
	var on := car.running()
	if on != _engine.playing:
		_engine.playing = on
	if on:
		# Four gears, so it doesn't just whine higher and higher.
		var share := absf(speed) / car.data.top_speed
		var gear := fmod(clampf(share, 0.0, 0.999) * 4.0, 1.0) * (0.5 if share > 0.25 else 1.0) + (0.35 if share > 0.25 else 0.0)
		_revs = lerpf(_revs, clampf(gear * 0.8 + absf(car.throttle) * 0.35, 0.0, 1.2), 1.0 - exp(-6.0 * delta))
		_engine.pitch_scale = (0.62 + _revs * 0.85) / pow(car.data.mass, 0.25)
		_engine.volume_db = lerpf(-9.0, -1.0, clampf(_revs, 0.0, 1.0))
	var sliding := absf(local.x) > 2.6 and car._wheels_down > 1
	if sliding != _skid.playing:
		_skid.playing = sliding
	if sliding:
		_skid.volume_db = lerpf(-16.0, -4.0, clampf((absf(local.x) - 2.6) / 6.0, 0.0, 1.0))


func _stir_dust(speed: float, local: Vector3) -> void:
	var want := absf(speed) > 9.0 or absf(local.x) > 2.6
	if want and _dust == null:
		_dust = SkillFx.fire_smoke(0.7, 14)
		_dust.position = Vector3(0, 0.15, car.data.axle + 0.5)
		_dust.local_coords = false
		_dust.draw_pass_1 = Fx.soft_quad(0.8, BaseMaterial3D.BLEND_MODE_MIX, true)
		add_child(_dust)
		var mat := _dust.process_material as ParticleProcessMaterial
		mat.color = Color(0.42, 0.37, 0.3, 0.16)
		mat.gravity = Vector3(0, 0.25, 0)
	if _dust and _dust.emitting != want:
		_dust.emitting = want


# ---------------------------------------------------------------- lamps

func update_lights() -> void:
	if car.lights_on and _lamp == null:
		_make_lamps()
	if _lamp:
		_lamp.visible = car.lights_on
		_glow.visible = car.lights_on
	if car.siren_on and _beacon.is_empty():
		for x: float in [-0.35, 0.35]:
			var l := OmniLight3D.new()
			l.position = Vector3(x, 1.75, 0.1)
			l.light_color = Color(1.0, 0.08, 0.05) if x < 0 else Color(0.1, 0.25, 1.0)
			l.light_energy = 2.2
			l.omni_range = 11.0
			l.light_specular = 0.1
			l.light_volumetric_fog_energy = 0.4
			body.add_child(l)
			_beacon.append(l)
		_siren = AudioStreamPlayer3D.new()
		_siren.stream = SIREN
		_siren.bus = AudioManager.EFFECTS
		_siren.unit_size = 14.0
		_siren.max_distance = 170.0
		_siren.volume_db = -2.0
		_siren.position.y = 1.7
		_siren.add_to_group(&"long_sound")
		add_child(_siren)
	for l in _beacon:
		l.visible = false
	if _siren and _siren.playing != car.siren_on:
		_siren.playing = car.siren_on


func _make_lamps() -> void:
	var at := car.data.lamp
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0, at.y + 0.2, at.z - (0.7 if car.plow else 0.15))      # past the ram, or that is all it lights
	_lamp.rotation.x = -0.12
	_lamp.light_color = Color(1.0, 0.92, 0.76)
	_lamp.light_energy = 24.0
	_lamp.spot_range = 42.0
	_lamp.spot_angle = 42.0
	_lamp.spot_angle_attenuation = 0.8
	_lamp.spot_attenuation = 0.6
	_lamp.light_specular = 0.2
	_lamp.light_volumetric_fog_energy = 0.5
	_lamp.shadow_enabled = true
	_lamp.shadow_blur = 1.5
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 90.0
	_lamp.distance_fade_length = 20.0
	body.add_child(_lamp)
	var pool := OmniLight3D.new()                 # what the road throws back: a beam this flat hardly shows on asphalt
	pool.position = Vector3(0, 0.9, -6.5)
	pool.light_color = _lamp.light_color
	pool.light_energy = 5.0
	pool.omni_range = 13.0
	pool.omni_attenuation = 0.8
	pool.light_specular = 0.0
	pool.light_volumetric_fog_energy = 0.0
	pool.distance_fade_enabled = true
	pool.distance_fade_begin = 50.0
	pool.distance_fade_length = 15.0
	_lamp.add_child(pool)
	if _lamp_look == null:
		_lamp_look = _shine(Color(1.0, 0.88, 0.66))
		_brake_look = _shine(Color(0.75, 0.03, 0.02))
	var s := car.data.size
	_glow = _pair(at, _lamp_look, Vector3(0.2, 0.1, 0.02))
	_brake = _pair(Vector3(s.x * 0.5 - 0.17, at.y + 0.06, s.z * 0.5 - 0.02), _brake_look, Vector3(0.16, 0.09, 0.02))
	_brake.visible = false


## Two little lit panes. Dim on purpose: they mark the lamps, the light comes from the spot.
func _pair(at: Vector3, look: Material, size: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	var box := BoxMesh.new()
	box.size = size
	for x: float in [-at.x, at.x]:
		st.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(x, at.y, at.z)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 90.0
	body.add_child(mi)
	return mi


static func _shine(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m


# ---------------------------------------------------------------- damage and extras

func show_damage(share: float) -> void:
	var smoking := share < Vehicle.SMOKES and not car.wrecked
	if smoking and _smoke == null:
		_smoke = SkillFx.fire_smoke(0.35, 16)
		_smoke.position = Vector3(0, car.data.size.y * 0.6, -car.data.axle - 0.1)
		_smoke.local_coords = false
		add_child(_smoke)
	if _smoke:
		_smoke.emitting = smoking
		_smoke.amount_ratio = clampf(1.4 - share * 2.5, 0.3, 1.0)


func burn() -> void:
	if _fire == null:
		_fire = SkillFx.flames(0.55, 22, 1.1)
		_fire.position = Vector3(0, car.data.size.y * 0.58, -car.data.axle)
		body.add_child(_fire)
	_fire.emitting = true


## Blood up the hood.
func splash() -> void:
	var at := Vector3(randf_range(-0.6, 0.6), car.data.size.y * 0.55, -car.data.size.z * 0.48)
	Fx.impact(car.global_transform * at, Vector3.UP, &"flesh", false)


func scorch() -> void:
	_shell.set_instance_shader_parameter("tint", Color(0.02, 0.02, 0.02))
	_shell.material_override = _burnt()
	for w in _wheels:
		(w.get_child(0) as MeshInstance3D).material_override = _burnt()
	for p in [_smoke, _dust]:
		if p:
			p.emitting = false
	if _fire:
		get_tree().create_timer(14.0, false).timeout.connect(func() -> void: _fire.emitting = false)
	for l: Node3D in [_lamp, _glow, _brake] + _beacon:
		if l:
			l.visible = false
	for p: AudioStreamPlayer3D in [_engine, _skid, _siren]:
		if p:
			p.stop()
	position.y = -0.09                         # tyres gone


static var _burnt_look: StandardMaterial3D


static func _burnt() -> StandardMaterial3D:
	if _burnt_look == null:
		_burnt_look = StandardMaterial3D.new()
		_burnt_look.albedo_color = Color(0.035, 0.03, 0.028)
		_burnt_look.roughness = 0.95
		_burnt_look.metallic = 0.2
	return _burnt_look


## A wedge of welded plate and pipe over the bumper.
func add_plow() -> void:
	if _lamp:
		_lamp.position.z = car.data.lamp.z - 0.7
	var k := MeshKit.new()
	var s := car.data.size
	var z := -s.z * 0.5 - 0.05
	var w := s.x * 0.5 + 0.06
	var rust := Color(0.75, 0.68, 0.62)
	for side: float in [-1.0, 1.0]:
		k.sheet(Vector3(w * 1.08, 0.58, 0.03), MeshKit.place(Vector3(side * w * 0.5, 0.52, z - 0.26), Vector3(-0.18, side * -0.42, 0)), rust)
		k.rod(Vector3(side * w * 0.55, 0.45, z - 0.3), Vector3(side * w * 0.55, 0.45, z + 0.15), 0.035, Color(0.16, 0.15, 0.14), 0.7, 0.6)
		k.rod(Vector3(side * w * 0.6, 0.86, z - 0.2), Vector3(side * w * 0.6, 0.62, z + 0.2), 0.03, Color(0.16, 0.15, 0.14), 0.7, 0.6)
		for i in 4:                               # spikes along the edge
			var x := side * (0.14 + i * w * 0.24)
			var at := Vector3(x, 0.36 + (i % 2) * 0.3, z - 0.5 + absf(x) * 0.44)
			k.lathe([Vector2(0.032, 0), Vector2(0, 0.2)], MeshKit.place(at, Vector3(-PI * 0.5, side * -0.25, 0)), Color(0.5, 0.5, 0.5), 0.9, 0.4, 8)
	k.rod(Vector3(-w, 0.84, z - 0.03), Vector3(0, 0.84, z - 0.5), 0.032, Color(0.2, 0.19, 0.18), 0.8, 0.5)
	k.rod(Vector3(w, 0.84, z - 0.03), Vector3(0, 0.84, z - 0.5), 0.032, Color(0.2, 0.19, 0.18), 0.8, 0.5)
	k.instance(body, Vector3.ZERO, 90.0)
