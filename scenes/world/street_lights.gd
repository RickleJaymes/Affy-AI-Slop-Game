## The few street lamps that still work, a camp fire, and drifting motes around the camera.
## Lamps come on at dusk; some flicker. Only the closest ones cost anything.
class_name StreetLights
extends Node3D

const WORKING := 0.55

var _clock: DayNight
var _lamps: Array[SpotLight3D] = []
var _flicker: Array[SpotLight3D] = []
var _fires: Array[OmniLight3D] = []
var _bulb: StandardMaterial3D
var _broken: Array[Node3D] = []
var _out := {}                  # lamp -> when it comes back on
var _time := 0.0


func _ready() -> void:
	add_to_group("street_lights")
	_clock = get_tree().get_first_node_in_group("day_night") as DayNight
	_bulb = StandardMaterial3D.new()
	_bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bulb.albedo_color = Color(1.0, 0.72, 0.4) * 1.6
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for m: Node3D in get_tree().get_nodes_in_group("street_lamp"):
		if rng.randf() < WORKING:
			_add_lamp(m, rng.randf() < 0.3)
		else:
			_broken.append(m)
	for m: Node3D in get_tree().get_nodes_in_group("campfire"):
		_add_fire(m)
	Graphics.changed.connect(_apply_quality)
	_apply_quality()


## The substation runs again: every lamp works, and none of them flicker.
func restore_power() -> void:
	for m in _broken:
		_add_lamp(m, false)
	_broken.clear()
	for l in _flicker:
		l.light_energy = 5.0
	_flicker.clear()
	_apply_quality()


func lit_lamps() -> Array[SpotLight3D]:
	return _lamps.filter(func(l: SpotLight3D) -> bool: return l.visible and not _out.has(l))


## The lamp somebody is standing below, if it is on.
func lamp_over(at: Vector3) -> SpotLight3D:
	for l in lit_lamps():
		if Vector2(l.position.x - at.x, l.position.z - at.z).length() < 3.5:
			return l
	return null


func black_out(lamp: SpotLight3D, seconds: float) -> void:
	_out[lamp] = _time + seconds
	lamp.visible = false


func _process(delta: float) -> void:
	_time += delta
	for l: SpotLight3D in _out.keys():
		if _out[l] < _time:
			_out.erase(l)
	var on := _clock != null and _clock.darkness > 0.35
	for l in _lamps:
		if l.visible != (on and not _out.has(l)):
			l.visible = on and not _out.has(l)
	if on:
		for l in _flicker:
			var buzz := sin(_time * 21.0 + l.position.x) * sin(_time * 3.7 + l.position.z) * sin(_time * 0.9)
			l.light_energy = 5.0 if buzz < 0.32 else 0.4
	for f in _fires:
		f.light_energy = 2.0 + sin(_time * 11.0) * 0.25 + sin(_time * 17.3) * 0.2


func _add_lamp(at: Node3D, flickers: bool) -> void:
	var l := SpotLight3D.new()
	l.rotation.x = -PI * 0.5
	l.position = at.global_position
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 5.0
	l.spot_range = 11.0
	l.spot_angle = 58.0
	l.spot_attenuation = 0.8
	l.light_volumetric_fog_energy = 2.5
	l.light_specular = 0.08
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	l.visible = false
	add_child(l)
	var glow := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.22, 0.6, 0.03)
	mesh.material = _bulb
	glow.mesh = mesh
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.basis = Basis(Vector3.RIGHT, 0) 
	l.add_child(glow)
	_lamps.append(l)
	if flickers:
		_flicker.append(l)


func _add_fire(at: Node3D) -> void:
	var l := OmniLight3D.new()
	l.position = at.global_position + Vector3.UP * 0.5
	l.light_color = Color(1.0, 0.55, 0.22)
	l.omni_range = 9.0
	l.distance_fade_enabled = true
	add_child(l)
	_fires.append(l)
	var p := GPUParticles3D.new()
	p.position = at.global_position + Vector3.UP * 0.1
	p.amount = 26
	p.lifetime = 0.8
	p.visibility_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 3, 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.7
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.75, 0.35, 0.9))
	ramp.set_color(1, Color(0.8, 0.12, 0.02, 0.0))
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	pm.color_ramp = tex
	p.process_material = pm
	p.draw_pass_1 = Fx.soft_quad(0.32, BaseMaterial3D.BLEND_MODE_ADD, false)
	add_child(p)
	var crackle := AudioStreamPlayer3D.new()
	crackle.stream = preload("res://assets/audio/loops/fire.ogg")
	crackle.bus = AudioManager.EFFECTS
	crackle.position = l.position
	crackle.unit_size = 3.0
	crackle.max_distance = 26.0
	crackle.autoplay = true
	crackle.add_to_group(&"long_sound")
	add_child(crackle)


func _apply_quality() -> void:
	for i in _lamps.size():
		_lamps[i].light_volumetric_fog_energy = 2.5 if Graphics.preset.volumetric else 0.0
