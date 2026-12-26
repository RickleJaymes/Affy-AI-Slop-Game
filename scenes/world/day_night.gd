## The clock of the world. Time passes, days end, people get tired, and more of the dead walk in the hours
## that used to be night. But the sun doesn't move: it is four in the afternoon, always, and every clock
## in town agrees.
class_name DayNight
extends Node3D

const FOUR := 16.0                                # what it looks like, whatever the hour
const SUN_AT_FOUR := Vector3(-0.8, 0.54, 0.43)            # just clears the wall, seen from Main Street
const DAWN := 6.0
const DUSK := 20.0
const MOON_DIR := Vector3(-0.45, 0.62, -0.5)      # matches the moon in sky.gdshader
const HURRY_RATE := 2.6                          # hours per second while skipping ahead
const STEP := 0.1                                 # seconds between lighting updates
## hour, light energy, light colour, zenith, horizon, lit cloud, dark cloud, ambient, fog colour, fog density
const KEYS := [
	[0.0, 0.0, Color(1, 0.6, 0.4), Color(0.024, 0.036, 0.062), Color(0.076, 0.098, 0.13), Color(0.115, 0.138, 0.178), Color(0.032, 0.04, 0.06), 2.7, Color(0.072, 0.092, 0.124), 0.0125],
	[5.0, 0.0, Color(1, 0.6, 0.4), Color(0.03, 0.042, 0.068), Color(0.085, 0.09, 0.11), Color(0.13, 0.14, 0.17), Color(0.04, 0.045, 0.06), 1.2, Color(0.07, 0.075, 0.09), 0.015],
	[6.4, 0.3, Color(0.95, 0.66, 0.48), Color(0.12, 0.15, 0.2), Color(0.42, 0.34, 0.3), Color(0.56, 0.46, 0.4), Color(0.19, 0.18, 0.21), 1.3, Color(0.28, 0.25, 0.24), 0.0165],
	[8.5, 0.85, Color(0.95, 0.88, 0.76), Color(0.2, 0.25, 0.3), Color(0.46, 0.48, 0.46), Color(0.66, 0.66, 0.63), Color(0.28, 0.3, 0.32), 1.85, Color(0.37, 0.39, 0.375), 0.0095],
	[13.0, 1.05, Color(0.95, 0.93, 0.86), Color(0.2, 0.26, 0.31), Color(0.45, 0.49, 0.49), Color(0.68, 0.69, 0.68), Color(0.28, 0.31, 0.33), 1.9, Color(0.38, 0.41, 0.405), 0.0075],
	[16.0, 2.4, Color(1.0, 0.73, 0.42), Color(0.2, 0.27, 0.35), Color(0.62, 0.54, 0.42), Color(0.86, 0.72, 0.54), Color(0.34, 0.35, 0.39), 2.75, Color(0.43, 0.385, 0.32), 0.0023],
	[17.2, 0.85, Color(0.98, 0.8, 0.6), Color(0.18, 0.22, 0.27), Color(0.48, 0.44, 0.38), Color(0.64, 0.58, 0.5), Color(0.25, 0.25, 0.27), 1.95, Color(0.36, 0.345, 0.31), 0.009],
	[19.3, 0.4, Color(1.0, 0.52, 0.28), Color(0.1, 0.11, 0.16), Color(0.46, 0.27, 0.18), Color(0.56, 0.33, 0.23), Color(0.15, 0.13, 0.16), 2.0, Color(0.24, 0.175, 0.15), 0.0115],
	[20.4, 0.0, Color(1.0, 0.42, 0.2), Color(0.045, 0.055, 0.09), Color(0.16, 0.12, 0.13), Color(0.18, 0.14, 0.16), Color(0.05, 0.05, 0.07), 1.5, Color(0.09, 0.08, 0.09), 0.0125],
	[21.5, 0.0, Color(1, 0.6, 0.4), Color(0.024, 0.036, 0.062), Color(0.076, 0.098, 0.13), Color(0.115, 0.138, 0.178), Color(0.032, 0.04, 0.06), 2.7, Color(0.072, 0.092, 0.124), 0.0125],
	[24.0, 0.0, Color(1, 0.6, 0.4), Color(0.024, 0.036, 0.062), Color(0.076, 0.098, 0.13), Color(0.115, 0.138, 0.178), Color(0.032, 0.04, 0.06), 2.7, Color(0.072, 0.092, 0.124), 0.0125],
]

@export var start_hour := 9.0
@export var day_seconds := 330.0          ## dawn to dusk
@export var night_seconds := 230.0
@export var moon_energy := 0.56
@export var environment: Environment
@export var running := true

## Off in tests that want a real night.
var stuck := true
var hour := 9.0
var day := 1
var is_night := false
## Raised to hurry through what is left of a night whose horde is already dead.
var speed := 1.0
## The player doesn't want to wait: the sky races on to the next dusk or dawn.
var hurrying := false
## 0 in daylight, 1 deep in the night.
var darkness := 0.0

## 0 dry, 1 pouring.
var rain := 0.0
## Lightning, fades by itself (see Weather).
var flash := 0.0
var town_glow := 0.0             ## extra light at night once the street lamps are back

var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _tick := 0.0
var _drift := 0.0
var _cover := 0.34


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
	_sun.light_specular = 0.4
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
	flash = move_toward(flash, 0.0, delta * 3.2)
	_tick += delta
	if _tick >= (0.0 if hurrying or flash > 0.0 else STEP):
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


## Skips to the next dusk or dawn. Returns the real seconds saved, 0 if that isn't possible.
func hurry() -> float:
	if hurrying or not running:
		return 0.0
	hurrying = true
	return (seconds_until_dawn() / speed) if is_night else seconds_until_dusk()


func clock_text() -> String:
	return "4:00 PM" if stuck else "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 6.0) * 10]


func _advance(delta: float) -> void:
	var rate := (DUSK - DAWN) / day_seconds
	if hurrying:
		rate = HURRY_RATE
	elif is_night:
		rate = (24.0 - DUSK + DAWN) / night_seconds * speed
	hour += rate * delta
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	var night_now := hour < DAWN or hour >= DUSK
	if night_now == is_night or Net.guest:             # guests wait for the host to say so
		return
	is_night = night_now
	speed = 1.0
	hurrying = false
	if is_night:
		Events.night_started.emit(day)
	else:
		_pick_weather()
		Events.day_started.emit(day)


## Guest: the host's clock and sky.
func follow(s: Array) -> void:
	day = s[0]
	if absf(hour - s[1]) > 0.05:
		hour = s[1]
	running = s[2]
	speed = s[3]
	hurrying = s[4]
	rain = move_toward(rain, s[5], 0.05)
	_cover = move_toward(_cover, s[6], 0.02)


## Guest: night falls, or it dawns.
func turn(night: bool) -> void:
	is_night = night
	speed = 1.0
	hurrying = false


func cover() -> float:
	return _cover


func _pick_weather() -> void:
	if Net.guest:
		return
	var target: float = [0.28, 0.32, 0.36, 0.4, 0.45][randi() % 5]        # it never rains at four o'clock
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_cover", target, 25.0)
	tw.tween_property(self, "rain", smoothstep(0.7, 0.82, target), 40.0)


func _apply_quality() -> void:
	Graphics.apply_environment(environment)
	Graphics.apply_sun(_sun)


func refresh() -> void:
	var i := 0
	var shown := FOUR if stuck else hour
	while i < KEYS.size() - 2 and shown >= KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var t := smoothstep(0.0, 1.0, (shown - a[0]) / (b[0] - a[0]))
	darkness = 1.0 - clampf(minf(shown - 5.0, 21.2 - shown) / 1.2, 0.0, 1.0)
	var arc := (shown - DAWN) / (DUSK - DAWN) * PI
	var sun_dir := Vector3(cos(arc), maxf(sin(arc) * 0.95, -0.2) + 0.05, 0.42).normalized()
	if stuck:
		sun_dir = SUN_AT_FOUR.normalized()
	var energy: float = lerpf(a[1], b[1], t) * lerpf(1.0, 0.55, smoothstep(0.5, 0.75, _cover))
	if energy > 0.005:
		_sun.light_energy = energy
		_sun.light_color = a[2].lerp(b[2], t)
		_sun.basis = Basis.looking_at(-sun_dir)
	else:
		_sun.light_energy = moon_energy * smoothstep(0.3, 1.0, darkness)
		_sun.light_color = Color(0.55, 0.68, 1.0)
		_sun.basis = Basis.looking_at(-MOON_DIR.normalized())
	if flash > 0.0:
		_sun.light_energy += flash * 2.2
		_sun.light_color = _sun.light_color.lerp(Color(0.8, 0.88, 1.0), flash)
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
	environment.ambient_light_energy = lerpf(a[7], b[7], t) * (1.0 + flash * 2.0) + town_glow * darkness
	environment.tonemap_exposure = lerpf(1.55, 1.12, darkness)
	environment.fog_light_color = a[8].lerp(b[8], t)
	environment.fog_density = lerpf(a[9], b[9], t) * lerpf(1.0, 1.35, rain)
	environment.volumetric_fog_density = lerpf(0.011, 0.018, darkness)
	environment.volumetric_fog_albedo = Color(0.85, 0.82, 0.78)
	RenderingServer.global_shader_parameter_set("night", darkness)
	RenderingServer.global_shader_parameter_set("wet", smoothstep(0.05, 0.7, rain))
	for p: ReflectionProbe in get_tree().get_nodes_in_group("interior_probe"):
		p.ambient_color_energy = lerpf(1.9, 0.08, darkness)


func save_state() -> Dictionary:
	return {"day": day, "hour": hour, "cover": _cover, "rain": rain}


func load_state(s: Dictionary) -> void:
	_cover = s.cover
	rain = s.rain
	set_time(s.day, s.hour)
