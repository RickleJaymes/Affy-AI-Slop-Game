## Window mode, resolution, vertical sync and frame limit, applied from the settings.
extends Node

var _controlled := false      # a test tool or the command line decides about the window


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_controlled = DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty()
	Settings.changed.connect(func(key: String, _value: Variant) -> void:
		if key in ["fullscreen", "resolution"]:
			_apply_window()
		elif key in ["wait_for_screen", "fps_limit"]:
			apply_timing()
		if key == "brightness":
			apply_brightness()
		if key in ["quality", "render_scale", "resolution", "fullscreen"]:
			apply_quality())
	_apply_window()
	apply_timing()
	apply_quality()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		Settings.set_value("fullscreen", not Settings.get_value("fullscreen"))
		get_viewport().set_input_as_handled()


## Share of the full 3D resolution to render at: in full screen a lower resolution means a
## smaller 3D picture, while the interface stays sharp.
func render_share() -> float:
	var wanted := float(Settings.get_value("resolution"))
	if _controlled or wanted <= 0.0 or not Settings.get_value("fullscreen"):
		return 1.0
	return clampf(wanted / DisplayServer.screen_get_size(get_window().current_screen).y, 0.3, 1.0)


func _apply_window() -> void:
	if _controlled:
		return
	var window := get_window()
	if Settings.get_value("fullscreen"):
		window.mode = Window.MODE_FULLSCREEN
		return
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	var height := int(Settings.get_value("resolution"))
	if height <= 0:
		height = 900
	# Never larger than the screen has room for, title bar included.
	height = mini(height, mini(area.size.y - 40, area.size.x * 9 / 16))
	window.size = Vector2i(height * 16 / 9, height)
	window.position = area.position + (area.size - window.size) / 2


func apply_timing() -> void:
	if _controlled:
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Settings.get_value("wait_for_screen") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(Settings.get_value("fps_limit"))

# --- How much the graphics card has to do ------------------------------------------------------------------------------------

const LEVELS := ["Low", "Medium", "High", "Ultra"]
var _env: Environment
var _sun: DirectionalLight3D


func level() -> int:
	return int(Settings.get_value("quality"))


## Share of the grass that is drawn.
func grass() -> float:
	return [0.3, 0.6, 1.0, 1.0][level()]


## Called by a level for its light, and again whenever the setting changes.
func dress(env: Environment, sun: DirectionalLight3D) -> void:
	_env = env
	_sun = sun
	_exposure = env.tonemap_exposure
	_ambient = env.ambient_light_energy
	apply_brightness()
	apply_quality()


var _exposure := 1.0
var _ambient := 1.0

func apply_brightness() -> void:
	if _env:
		var k := float(Settings.get_value("brightness"))
		_env.tonemap_exposure = _exposure * k
		_env.ambient_light_energy = _ambient * (k if k > 1.0 else 1.0)


func apply_quality() -> void:
	var q := level()
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_scale = render_share() * float(Settings.get_value("render_scale"))
	view.positional_shadow_atlas_size = [0, 1024, 2048, 4096][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 2, 3][q])
	if is_instance_valid(_sun):
		_sun.directional_shadow_max_distance = [35.0, 50.0, 70.0, 90.0][q]
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if _env:
		_env.ssao_enabled = q >= 1
		_env.ssao_radius = 1.4
		_env.ssao_intensity = 2.2
		_env.ssao_light_affect = 0.12
		_env.ssil_enabled = q >= 3
		_env.glow_enabled = q >= 1
		_env.glow_intensity = 0.35
		_env.glow_bloom = 0.0
		_env.glow_hdr_threshold = 1.15
		_env.volumetric_fog_enabled = false
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if q < 3 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300)
