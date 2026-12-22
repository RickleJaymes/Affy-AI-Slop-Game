## The clock of the world: moves the sun, colours sky and fog, and announces dawn and nightfall.
## Days are for scavenging; the horde comes at night (see WaveSpawner).
class_name DayNight
extends Node3D

const DAWN := 6.0
const DUSK := 20.0
const MOON_DIR := Vector3(-0.45, 0.62, -0.5)      # matches the moon in sky.gdshader
const STEP := 0.1                                 # seconds between lighting updates
## hour, light energy, light colour, zenith, horizon, lit cloud, dark cloud, ambient, fog colour, fog density
const KEYS := [
	[0.0, 0.0, Color(1, 0.6, 0.4), Color(0.05, 0.075, 0.145), Color(0.125, 0.16, 0.235), Color(0.2, 0.235, 0.32), Color(0.055, 0.07, 0.11), 2.0, Color(0.085, 0.11, 0.165), 0.0075],
	[5.0, 0.0, Color(1, 0.6, 0.4), Color(0.055, 0.08, 0.15), Color(0.17, 0.17, 0.23), Color(0.24, 0.25, 0.32), Color(0.07, 0.08, 0.12), 1.5, Color(0.12, 0.12, 0.16), 0.009],
	[6.4, 0.55, Color(1.0, 0.6, 0.36), Color(0.15, 0.21, 0.36), Color(0.78, 0.5, 0.36), Color(1.0, 0.68, 0.5), Color(0.3, 0.28, 0.36), 0.8, Color(0.5, 0.4, 0.36), 0.009],
	[8.5, 1.7, Color(1.0, 0.85, 0.66), Color(0.17, 0.31, 0.53), Color(0.68, 0.68, 0.64), Color(1.0, 0.95, 0.86), Color(0.48, 0.51, 0.57), 0.85, Color(0.6, 0.6, 0.57), 0.0036],
	[13.0, 2.1, Color(1.0, 0.94, 0.83), Color(0.14, 0.3, 0.56), Color(0.62, 0.68, 0.7), Color(1.0, 0.98, 0.94), Color(0.5, 0.54, 0.6), 0.85, Color(0.6, 0.63, 0.63), 0.0028],
	[17.2, 1.75, Color(1.0, 0.78, 0.52), Color(0.16, 0.28, 0.48), Color(0.8, 0.66, 0.48), Color(1.0, 0.86, 0.68), Color(0.44, 0.42, 0.47), 0.8, Color(0.62, 0.54, 0.44), 0.0036],
	[19.3, 0.8, Color(1.0, 0.5, 0.24), Color(0.15, 0.17, 0.32), Color(0.86, 0.43, 0.23), Color(1.0, 0.56, 0.34), Color(0.26, 0.2, 0.28), 0.8, Color(0.48, 0.31, 0.24), 0.0055],
	[20.4, 0.0, Color(1.0, 0.42, 0.2), Color(0.08, 0.1, 0.19), Color(0.36, 0.24, 0.26), Color(0.36, 0.27, 0.32), Color(0.1, 0.1, 0.14), 0.8, Color(0.19, 0.155, 0.18), 0.0068],
	[21.5, 0.0, Color(1.0, 0.42, 0.2), Color(0.05, 0.075, 0.145), Color(0.125, 0.16, 0.235), Color(0.2, 0.235, 0.32), Color(0.055, 0.07, 0.11), 2.0, Color(0.085, 0.11, 0.165), 0.0075],
	[24.0, 0.0, Color(1, 0.6, 0.4), Color(0.05, 0.075, 0.145), Color(0.125, 0.16, 0.235), Color(0.2, 0.235, 0.32), Color(0.055, 0.07, 0.11), 2.0, Color(0.085, 0.11, 0.165), 0.0075],
]

@export var start_hour := 9.0
@export var day_seconds := 420.0          ## dawn to dusk
@export var night_seconds := 240.0
@export var moon_energy := 0.6
@export var environment: Environment
@export var running := true

var hour := 9.0
var day := 1
var is_night := false
## Raised to hurry through what is left of a night whose horde is already dead.
var speed := 1.0
## 0 in daylight, 1 deep in the night.
var darkness := 0.0

var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _tick := 0.0
var _drift := 0.0
var _cover := 0.5


func _init() -> void:
	add_to_group("day_night")      # early: lamps and zombies look for the clock when they get ready


func _ready() -> void:
	hour = start_hour
	is_night = hour < DAWN or hour >= DUSK
	_drift = randf() * 1000.0
	environment = environment.duplicate(true)
	_sky = environment.sky.sky_material
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.2
	_sun.light_angular_distance = 0.4
	_sun.shadow_opacity = 0.96
	_sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sun)
	Graphics.changed.connect(_apply_quality)
	_apply_quality()
	_pick_weather()
	refresh()


func _process(delta: float) -> void:
	_drift += delta
	if running:
		_advance(delta)
	_tick += delta
	if _tick >= STEP:
		_tick = 0.0
		refresh()


## Jumps to a time of day without announcing anything (tools, loading a save).
func set_time(p_day: int, p_hour: float) -> void:
	day = p_day
	hour = p_hour
	is_night = hour < DAWN or hour >= DUSK
	refresh()


func seconds_until_dusk() -> float:
	return 0.0 if is_night else (DUSK - hour) / (DUSK - DAWN) * day_seconds


func seconds_until_dawn() -> float:
	if not is_night:
		return 0.0
	return wrapf(DAWN - hour, 0.0, 24.0) / (24.0 - DUSK + DAWN) * night_seconds


func clock_text() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 6.0) * 10]


func _advance(delta: float) -> void:
	var rate := (DUSK - DAWN) / day_seconds
	if is_night:
		rate = (24.0 - DUSK + DAWN) / night_seconds * speed
	hour += rate * delta
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	var night_now := hour < DAWN or hour >= DUSK
	if night_now == is_night:
		return
	is_night = night_now
	speed = 1.0
	if is_night:
		Events.night_started.emit(day)
	else:
		_pick_weather()
		Events.day_started.emit(day)


func _pick_weather() -> void:
	var target: float = [0.42, 0.5, 0.58, 0.72][randi() % 4]
	create_tween().tween_property(self, "_cover", target, 25.0)


func _apply_quality() -> void:
	Graphics.apply_environment(environment)
	Graphics.apply_sun(_sun)


func refresh() -> void:
	var i := 0
	while i < KEYS.size() - 2 and hour >= KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var t := smoothstep(0.0, 1.0, (hour - a[0]) / (b[0] - a[0]))
	darkness = 1.0 - clampf(minf(hour - 5.0, 21.2 - hour) / 1.2, 0.0, 1.0)
	var arc := (hour - DAWN) / (DUSK - DAWN) * PI
	var sun_dir := Vector3(cos(arc), maxf(sin(arc) * 0.95, -0.2) + 0.05, 0.42).normalized()
	var energy: float = lerpf(a[1], b[1], t) * lerpf(1.0, 0.55, smoothstep(0.5, 0.75, _cover))
	if energy > 0.005:
		_sun.light_energy = energy
		_sun.light_color = a[2].lerp(b[2], t)
		_sun.basis = Basis.looking_at(-sun_dir)
	else:
		_sun.light_energy = moon_energy * smoothstep(0.3, 1.0, darkness)
		_sun.light_color = Color(0.55, 0.68, 1.0)
		_sun.basis = Basis.looking_at(-MOON_DIR.normalized())
	_sun.visible = _sun.light_energy > 0.01
	var grey := smoothstep(0.5, 0.75, _cover) * 0.35 * (1.0 - darkness)
	for e: Array in [["zenith", 3], ["horizon", 4], ["cloud_lit", 5], ["cloud_dark", 6]]:
		var c: Color = a[e[1]].lerp(b[e[1]], t)
		_sky.set_shader_parameter(e[0], c.lerp(Color(c.v, c.v, c.v) * 0.8, grey))
	_sky.set_shader_parameter("sun_dir", sun_dir)
	_sky.set_shader_parameter("sun_color", a[2].lerp(b[2], t))
	_sky.set_shader_parameter("sun_glow", clampf(energy, 0.0, 1.0))
	_sky.set_shader_parameter("night", darkness)
	_sky.set_shader_parameter("cover", _cover)
	_sky.set_shader_parameter("drift", _drift)
	_sky.set_shader_parameter("ground", a[8].lerp(b[8], t) * 0.4)
	environment.ambient_light_energy = lerpf(a[7], b[7], t)
	environment.fog_light_color = a[8].lerp(b[8], t)
	environment.fog_density = lerpf(a[9], b[9], t)
	environment.volumetric_fog_density = lerpf(0.004, 0.012, darkness)
	environment.volumetric_fog_albedo = Color(0.85, 0.82, 0.78)
	RenderingServer.global_shader_parameter_set("night", darkness)
	for p: ReflectionProbe in get_tree().get_nodes_in_group("interior_probe"):
		p.ambient_color_energy = lerpf(1.7, 0.14, darkness)
