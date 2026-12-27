## Applies the graphics preset chosen in the settings: anti-aliasing, shadows, screen effects,
## grass and view distances. World nodes ask it for their numbers and listen to `changed`.
extends Node

signal changed

const NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]
## What a preset is made of. Each of these is a setting of its own as well (Settings "gfx_...", -1 = as the preset says).
const PRESETS: Array[Dictionary] = [
	{"aa": 1, "shadows": 0, "ssao": 0, "ssil": 0, "gi": 0, "ssr": 0, "glow": 1, "grass": 0, "detail": 0, "filter": 1},
	{"aa": 3, "shadows": 1, "ssao": 1, "ssil": 0, "gi": 0, "ssr": 0, "glow": 1, "grass": 1, "detail": 1, "filter": 2},
	{"aa": 3, "shadows": 2, "ssao": 1, "ssil": 0, "gi": 0, "ssr": 0, "glow": 1, "grass": 2, "detail": 2, "filter": 3},
	{"aa": 3, "shadows": 3, "ssao": 1, "ssil": 1, "gi": 0, "ssr": 1, "glow": 1, "grass": 3, "detail": 3, "filter": 4},
]
enum AA {OFF, FXAA, SMAA, TAA, FSR2, MSAA2, MSAA4}
const SHADOWS: Array[Dictionary] = [
	{"size": 2048, "distance": 45.0, "splits": 2, "filter": RenderingServer.SHADOW_QUALITY_HARD, "trees": false},
	{"size": 4096, "distance": 65.0, "splits": 2, "filter": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "trees": true},
	{"size": 4096, "distance": 90.0, "splits": 4, "filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "trees": true},
	{"size": 4096, "distance": 110.0, "splits": 4, "filter": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "trees": true},
]
const GRASS: Array[Dictionary] = [{"distance": 18.0, "density": 0.45}, {"distance": 28.0, "density": 0.7}, {"distance": 40.0, "density": 1.0}, {"distance": 55.0, "density": 1.0}]
const DETAIL: Array[Dictionary] = [{"lod": 2.5}, {"lod": 1.5}, {"lod": 1.0}, {"lod": 0.7}]
const TAA_SHARE := 0.95      ## smoothing over several pictures makes it soft; at a little below full size FSR 1 sharpens it again
const PREFIX := "gfx_"

const SLOW_FPS := 48.0       ## below this for a while, automatic quality steps down
const PATIENCE := 6.0        ## seconds of low frame rate before that happens
const SETTLE := 8.0          ## seconds to ignore after loading or changing quality
const SHARE := 0.85          ## first a slightly smaller, sharpened 3D picture, and only then the next preset

## Render layer of what stands under a roof. The sun leaves it out of its shadows: it can't reach it anyway.
const SUN_SIZE := 1.2        ## degrees, with thin cloud in front of it: shadows sharp at the foot, soft further out
const INDOORS := 1 << 1

var _clearing := false

var _eased := 0              # presets automatic quality has come down this session
var _share := 1.0            # of the 3D resolution, while automatic quality is short of time
var _slow := 0.0
var _settle := SETTLE


func _ready() -> void:
	Settings.changed.connect(func(key: String, _value: Variant) -> void:
		if key == "quality":             # a preset sets everything, also what was chosen one by one before
			_clearing = true
			var keep := not Settings.temporary
			for effect: String in PRESETS[0]:
				Settings.set_value(PREFIX + effect, -1.0, keep)
			_clearing = false
		if not _clearing and (key in ["quality", "render_scale", "resolution", "fullscreen"] or key.begins_with(PREFIX)):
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


## How far an effect is turned up: what the player chose for it, or else what the preset says.
func strength(effect: String) -> int:
	var chosen := int(Settings.get_value(PREFIX + effect))
	return chosen if chosen >= 0 else int(PRESETS[clampi(level(), 0, PRESETS.size() - 1)][effect])


func has(effect: String) -> bool:
	return strength(effect) > 0


## Whether something differs from the preset.
func is_mixed() -> bool:
	return PRESETS[0].keys().any(func(effect: String) -> bool:
		return strength(effect) != int(PRESETS[clampi(level(), 0, PRESETS.size() - 1)][effect]))


func shadows() -> Dictionary:
	return SHADOWS[strength("shadows")]


func grass() -> Dictionary:
	return GRASS[strength("grass")]


func detail() -> Dictionary:
	return DETAIL[strength("detail")]


func apply() -> void:
	settle()
	var view := get_viewport()
	var aa := strength("aa")
	view.msaa_3d = Viewport.MSAA_4X if aa == AA.MSAA4 else Viewport.MSAA_2X if aa == AA.MSAA2 else Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == AA.FXAA else Viewport.SCREEN_SPACE_AA_SMAA if aa in [AA.SMAA, AA.MSAA2] else Viewport.SCREEN_SPACE_AA_DISABLED
	view.use_taa = aa == AA.TAA
	view.mesh_lod_threshold = detail().lod
	view.anisotropic_filtering_level = strength("filter") as Viewport.AnisotropicFiltering
	view.scaling_3d_scale = Settings.get_value("render_scale") * Display.render_share() * (_share if int(Settings.get_value("quality")) < 0 else 1.0) * (TAA_SHARE if aa == AA.TAA else 1.0)
	view.texture_mipmap_bias = -0.5 if aa == AA.TAA else 0.0
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if aa == AA.FSR2 else Viewport.SCALING_3D_MODE_FSR if view.scaling_3d_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	var shade := shadows()
	RenderingServer.directional_shadow_atlas_set_size(shade.size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(shade.filter)
	RenderingServer.positional_soft_shadow_filter_set_quality(shade.filter)
	view.positional_shadow_atlas_size = 2048
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if level() < 2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 120.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 2, 50.0, 120.0)
	RenderingServer.gi_set_use_half_resolution(true)
	changed.emit()


## Screen effects that live in the world's Environment.
func apply_environment(env: Environment) -> void:
	env.ssao_enabled = has("ssao")
	env.ssil_enabled = has("ssil")
	env.glow_enabled = has("glow")
	env.ssr_enabled = has("ssr")
	env.ssr_max_steps = 40
	env.sdfgi_enabled = has("gi")


func apply_sun(sun: DirectionalLight3D) -> void:
	var shade := shadows()
	# Soft edges are made of noise. Only an anti-aliasing that looks at several pictures irons that out.
	sun.light_angular_distance = SUN_SIZE if strength("aa") in [AA.TAA, AA.FSR2] else 0.0
	sun.shadow_caster_mask = 0xFFFFF & ~INDOORS
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if shade.splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = shade.distance
