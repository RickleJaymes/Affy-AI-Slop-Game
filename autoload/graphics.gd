## Applies the graphics preset chosen in the settings: anti-aliasing, shadows, screen effects,
## grass and view distances. World nodes ask it for their numbers and listen to `changed`.
extends Node

signal changed

const NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]
const PRESETS: Array[Dictionary] = [
	{"msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "shadow_size": 2048, "shadow_distance": 45.0, "splits": 2, "shadow_filter": RenderingServer.SHADOW_QUALITY_HARD,
			"ssao": false, "ssil": false, "gi": false, "glow": true, "ssr": false, "grass_distance": 18.0, "grass_density": 0.45, "tree_shadows": false, "lod": 2.5, "lamps": 5},
	{"msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "shadow_size": 4096, "shadow_distance": 65.0, "splits": 2, "shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW,
			"ssao": true, "ssil": false, "gi": false, "glow": true, "ssr": false, "grass_distance": 28.0, "grass_density": 0.7, "tree_shadows": true, "lod": 1.5, "lamps": 9},
	{"msaa": Viewport.MSAA_2X, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "shadow_size": 4096, "shadow_distance": 90.0, "splits": 4, "shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
			"ssao": true, "ssil": true, "gi": false, "glow": true, "ssr": false, "grass_distance": 40.0, "grass_density": 1.0, "tree_shadows": true, "lod": 1.0, "lamps": 16},
	{"msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_DISABLED, "shadow_size": 8192, "shadow_distance": 120.0, "splits": 4, "shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_HIGH,
			"ssao": true, "ssil": true, "gi": true, "glow": true, "ssr": true, "grass_distance": 55.0, "grass_density": 1.0, "tree_shadows": true, "lod": 0.7, "lamps": 24},
]

const SLOW_FPS := 48.0       ## below this for a while, automatic quality steps down
const PATIENCE := 6.0        ## seconds of low frame rate before that happens
const SETTLE := 8.0          ## seconds to ignore after loading or changing quality
const SHARE := 0.85          ## first a slightly smaller, sharpened 3D picture, and only then the next preset

## Render layer of what stands under a roof. The sun leaves it out of its shadows: it can't reach it anyway.
const INDOORS := 1 << 1

var preset: Dictionary = PRESETS[1]

var _eased := 0              # presets automatic quality has come down this session
var _share := 1.0            # of the 3D resolution, while automatic quality is short of time
var _slow := 0.0
var _settle := SETTLE


func _ready() -> void:
	Settings.changed.connect(func(key: String, _value: Variant) -> void:
		if key in ["quality", "render_scale", "resolution", "fullscreen"]:
			apply())
	apply()


## Automatic quality keeps an eye on the frame rate and gives way before the game gets choppy.
func _process(delta: float) -> void:
	watch(delta, Engine.get_frames_per_second())


func watch(delta: float, fps: float) -> void:
	if delta > 1.0:              # it was loading something, that says nothing about the computer
		return
	if int(Settings.get_value("quality")) >= 0 or (level() == 0 and _share < 0.75) or get_tree().paused or not get_window().has_focus():
		return
	_settle -= delta
	if _settle > 0.0:
		return
	var limit := int(Settings.get_value("fps_limit"))          # a limit the player chose is not a slow machine
	_slow = _slow + delta if fps < (minf(SLOW_FPS, limit * 0.8) if limit > 0 else SLOW_FPS) else maxf(_slow - delta, 0.0)
	if _slow >= PATIENCE:
		_step_down()


## Something was loaded or somebody came in: the frame rate means nothing for a while.
func settle() -> void:
	_slow = 0.0
	_settle = SETTLE


func _step_down() -> void:
	if _share == 1.0 or level() == 0:
		_share *= SHARE
		apply()
		return
	_share = 1.0
	_eased += 1
	apply()
	Events.notice.emit("Graphics lowered to %s to keep things smooth" % NAMES[level()], Events.NOTICE_INFO)


## The preset in use, with "automatic" resolved.
func level() -> int:
	var chosen := int(Settings.get_value("quality"))
	return chosen if chosen >= 0 else maxi(recommended() - _eased, 0)


## Integrated graphics start on Low so the game runs smoothly out of the box.
func recommended() -> int:
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			return 2
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return 0
	return 1


func apply() -> void:
	settle()
	preset = PRESETS[clampi(level(), 0, PRESETS.size() - 1)]
	var view := get_viewport()
	view.msaa_3d = preset.msaa
	view.screen_space_aa = preset.aa
	view.mesh_lod_threshold = preset.lod
	view.scaling_3d_scale = Settings.get_value("render_scale") * Display.render_share() * (_share if int(Settings.get_value("quality")) < 0 else 1.0)
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if view.scaling_3d_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	RenderingServer.directional_shadow_atlas_set_size(preset.shadow_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(preset.shadow_filter)
	RenderingServer.positional_soft_shadow_filter_set_quality(preset.shadow_filter)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM if preset.gi else RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 2, 50.0, 120.0)
	RenderingServer.gi_set_use_half_resolution(true)
	view.positional_shadow_atlas_size = 2048 if preset.shadow_size <= 4096 else 4096
	changed.emit()


## Screen effects that live in the world's Environment.
func apply_environment(env: Environment) -> void:
	env.ssao_enabled = preset.ssao
	env.ssil_enabled = preset.ssil
	env.glow_enabled = preset.glow
	env.ssr_enabled = preset.ssr          # wet streets mirror the lamps
	env.ssr_max_steps = 40
	env.sdfgi_enabled = preset.gi


func apply_sun(sun: DirectionalLight3D) -> void:
	sun.shadow_caster_mask = 0xFFFFF & ~INDOORS
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if preset.splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = preset.shadow_distance
