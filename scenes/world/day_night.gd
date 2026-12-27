## The clock of the world. Time passes, days end, people get tired, and more of the dead walk in the hours
## that used to be night. But the sun doesn't move: it is four in the afternoon, always, and every clock
## in town agrees.
class_name DayNight
extends Node3D

const SUN_AT_FOUR := Vector3(-0.8, 0.54, 0.43)            # just clears the wall, seen from Main Street
const SUN_LIGHT := Color(1.0, 0.89, 0.74)                 # low sun, but not a sunset
const SUN_ENERGY := 2.1
const HAZE := 0.42                                # most of it that anything gets, far away
const ROOM_LIGHT := Color(0.5, 0.54, 0.58)        # what the sky leaves of itself indoors
const ROOM_ENERGY := 2.1
const OVERCAST := 0.44                            # the sky is that much fuller than `cover` says
const DAWN := 6.0
const DUSK := 20.0
const HURRY_RATE := 2.6                          # hours per second while skipping ahead
const STEP := 0.1                                 # seconds between lighting updates

@export var start_hour := 9.0
@export var day_seconds := 330.0          ## dawn to dusk
@export var night_seconds := 230.0
@export var environment: Environment
@export var running := true

var hour := 9.0
var day := 1
var is_night := false
## Raised to hurry through what is left of a night whose horde is already dead.
var speed := 1.0
## The player doesn't want to wait: the sky races on to the next dusk or dawn.
var hurrying := false
## 0 in daylight, 1 deep in the night. It never is one: "night" is when more of them walk.
var darkness := 0.0

## 0 dry, 1 pouring.
var rain := 0.0
## Lightning, fades by itself (see Weather).
var flash := 0.0

var _sun: DirectionalLight3D
var _sky: ShaderMaterial
var _tick := 0.0
var _tinted := {}                                # what the sky was last told
var _drift := 0.0
var _cover := 0.34
var _ambient := 1.0


func _init() -> void:
	add_to_group("day_night")      # early: lamps and zombies look for the clock when they get ready


func _ready() -> void:
	hour = start_hour
	is_night = hour < DAWN or hour >= DUSK
	_drift = randf() * 1000.0
	environment = environment.duplicate(true)
	_sky = environment.sky.sky_material
	_ambient = environment.ambient_light_energy
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.0
	_sun.light_specular = 0.4
	_sun.light_color = SUN_LIGHT
	_sun.basis = Basis.looking_at(-SUN_AT_FOUR.normalized())
	_sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sun)
	Graphics.changed.connect(_apply_quality)
	_apply_quality()
	_pick_weather()
	_sky.set_shader_parameter("sun_dir", SUN_AT_FOUR.normalized())
	_light_rooms.call_deferred()               # the town may come after the clock
	refresh()


## Rooms are darker than the shade outside, and light enough to find your way.
func _light_rooms() -> void:
	for p: ReflectionProbe in get_tree().get_nodes_in_group("interior_probe"):
		p.ambient_color = ROOM_LIGHT
		p.ambient_color_energy = ROOM_ENERGY
	Graphics.changed.connect(_fill_rooms)
	_fill_rooms()


## Global illumination leaves the light of the rooms out and makes them pitch black. There a soft lamp
## without shadow gives it back.
func _fill_rooms() -> void:
	if not Graphics.has("gi"):
		get_tree().call_group("room_fill", "queue_free")
		return
	if get_tree().get_first_node_in_group("room_fill") != null:
		return
	for p: ReflectionProbe in get_tree().get_nodes_in_group("interior_probe"):
		var l := OmniLight3D.new()
		l.omni_range = p.size.length() * 0.75
		l.omni_attenuation = 0.4
		l.light_color = Color(0.86, 0.93, 1.0)
		l.light_energy = 0.7
		l.light_specular = 0.0
		l.light_indirect_energy = 0.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 25.0
		l.distance_fade_length = 10.0
		l.add_to_group("room_fill")
		p.add_child(l)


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
	return "4:00 PM"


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


## The light stays as it is. What moves are the clouds, and rain and lightning if there are any.
func refresh() -> void:
	_sun.light_energy = SUN_ENERGY * lerpf(1.0, 0.45, rain) + flash * 2.2
	_sun.light_color = SUN_LIGHT.lerp(Color(0.8, 0.88, 1.0), flash)
	_tint_sky("sun_glow", lerpf(1.0, 0.3, rain))
	_tint_sky("cover", minf(_cover + OVERCAST, 1.0))
	RenderingServer.global_shader_parameter_set("sky_drift", _drift)
	environment.ambient_light_energy = _ambient * (1.0 + flash * 2.0)
	environment.fog_density = lerpf(HAZE, 0.7, rain)
	RenderingServer.global_shader_parameter_set("wet", smoothstep(0.05, 0.7, rain))


## Every change makes the graphics card work out the light of the whole sky again, so only when one could see it.
func _tint_sky(what: String, value: float) -> void:
	if absf(_tinted.get(what, -9.0) - value) > 0.004:
		_tinted[what] = value
		_sky.set_shader_parameter(what, value)


func save_state() -> Dictionary:
	return {"day": day, "hour": hour, "cover": _cover, "rain": rain}


func load_state(s: Dictionary) -> void:
	_cover = s.cover
	rain = s.rain
	set_time(s.day, s.hour)
