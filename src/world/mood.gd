## Light, fog and the sounds around one, by where in a hand-made zone one stands, whether there's a roof, and what time it thinks it is.
## Everybody has their own; it only listens to `night` and `hush`.
class_name Mood
extends Node3D

const SOUNDS := ["wind", "crickets", "birds", "place_creak", "place_hum", "flies"]
const MOON := Color(0.55, 0.66, 1.0)

var world: World
var night := 0.0                 ## 0 day, 1 night; follows st.night
var out := false                  ## dark for another reason
var hush := 0.0                  ## seconds of silence, before it happens
var part := -1
var _env: Environment
var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _loops := {}
var _now := {}
var _sky_in := 0.0
var _mist: CPUParticles3D
var _day: Dictionary
var _dark: Dictionary               ## what night does here

const NIGHT := [{"fog": Color(0.1, 0.14, 0.27), "thick": 0.016, "ambient": Color(0.42, 0.54, 0.86), "light": 0.62, "energy": 1.0, "top": Color(0.02, 0.03, 0.09), "low": Color(0.1, 0.15, 0.3), "cloud": Color(0.12, 0.16, 0.28)},
	{"fog": Color(0.045, 0.055, 0.1), "thick": 0.022, "ambient": Color(0.36, 0.42, 0.7), "light": 0.5, "energy": 0.5, "top": Color(0.01, 0.012, 0.04), "low": Color(0.06, 0.05, 0.1), "cloud": Color(0.06, 0.06, 0.11)},
	{"fog": Color(0.09, 0.12, 0.17), "thick": 0.026, "ambient": Color(0.44, 0.54, 0.72), "light": 0.55, "energy": 0.6, "top": Color(0.03, 0.05, 0.1), "low": Color(0.16, 0.2, 0.28), "cloud": Color(0.1, 0.13, 0.19)}]
const ROOFS := {"barn": 0.5, "house": 0.72, "office": 0.72, "cold": 0.62, "bar": 0.6, "hall": 0.7}


func setup(w: World) -> void:
	world = w
	_day = Looks.ALL[w.zone]
	_dark = NIGHT[w.zone]
	_env = (w.maze.get_node("Weather") as WorldEnvironment).environment
	_sun = w.maze.get_node("Sun")
	_sky = _env.sky.sky_material
	for n: String in SOUNDS:
		var p := Sound.loop(n, self, -60.0) as AudioStreamPlayer
		_loops[n] = p
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_mist = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(7.0, 2.6)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 64
	g.height = 64
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = g
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 1.2
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.5
	mat.distance_fade_max_distance = 6.0
	q.material = mat
	_mist.mesh = q
	_mist.amount = 22
	_mist.lifetime = 9.0
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_mist.emission_box_extents = Vector3(15, 0.2, 15)
	_mist.direction = Vector3(1, 0, 0.4)
	_mist.spread = 12.0
	_mist.gravity = Vector3.ZERO
	_mist.initial_velocity_min = 0.25
	_mist.initial_velocity_max = 0.7
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_mist.color_ramp = fade
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist.emitting = false
	add_child(_mist)
	_move(1.0)


func _process(delta: float) -> void:
	hush = maxf(hush - delta, 0.0)
	night = move_toward(night, 1.0 if world.st.night or out else 0.0, delta / (0.35 if out else 3.2))
	_move(1.0 - exp(-1.1 * delta))
	_sky_in -= delta
	if _sky_in <= 0.0 and (night > 0.0 or _now.get("sky", 0.0) > 0.0):        # the sky is dear to redraw: a few times a second will do
		_sky_in = 0.12
		if _now.get("sky", -1.0) != night:
			_now.sky = night
			_sky.set_shader_parameter("top", (_day.top as Color).lerp(_dark.top, night))
			_sky.set_shader_parameter("low", (_day.low as Color).lerp(_dark.low, night))
			_sky.set_shader_parameter("cloud", (_day.cloud as Color).lerp(_dark.cloud, night))
			_sky.set_shader_parameter("stars", night)


func _move(share: float) -> void:
	var eye := world.eye()
	var plan := world.plan
	var at := plan.tile(eye)
	part = plan.parts[plan.cell_at(eye)]
	var p: Dictionary = Looks.parts(world.zone)[part]
	var roof: float = ROOFS.get(plan.indoors.get(at, ""), 1.0)
	var want := {
		"fog": (p.fog as Color).lerp(_dark.fog, night),
		"thick": lerpf(p.fog_density, _dark.thick, night) * (0.4 if roof < 1.0 else 1.0),
		"ambient": (p.get("ambient", _day.ambient) as Color).lerp(_dark.ambient, night),
		"light": lerpf(p.get("ambient_energy", _day.ambient_energy), _dark.light, night) * roof,
		"sun": (p.get("sun", _day.sun) as Color).lerp(MOON, night),
		"energy": lerpf(p.energy, _dark.energy, night) * (0.35 + 0.65 * absf(sin(hush * 9.0)) if hush > 0.0 and night < 0.1 and fmod(hush, 1.7) < 0.35 else 1.0),
	}
	if out:                                                        # no moon, no lamps: only what comes back on
		want.light *= 0.4
		want.energy *= 0.12
		share = maxf(share, 0.12)
	for k: String in want:
		_now[k] = lerp(_now[k], want[k], share if hush <= 0.0 or k != "energy" else 0.6) if _now.has(k) else want[k]
	_env.fog_light_color = _now.fog
	_env.fog_density = _now.thick
	_env.ambient_light_color = _now.ambient
	_env.ambient_light_energy = _now.light
	_sun.light_color = _now.sun
	_sun.light_energy = _now.energy
	for n: String in SOUNDS:
		var loud: float = p.loops.get(n, -60.0)
		if night > 0.3:
			loud = {"wind": -14.0, "place_hum": -9.0}.get(n, -60.0)
		if hush > 0.0:                                                     # everything holds its breath
			loud = -60.0
		var s: AudioStreamPlayer = _loops[n]
		s.volume_db = lerpf(s.volume_db, loud, clampf(share * (3.0 if hush > 0.0 else 1.0), 0.0, 1.0))
		s.stream_paused = s.volume_db < -52.0
	if _mist:
		_mist.position = Vector3(eye.x, 0.75, eye.z)
		_mist.emitting = (part == 4 or night > 0.5) and roof == 1.0 and Display.level() > 0
		_mist.color = Color(_now.fog).lightened(0.25)
