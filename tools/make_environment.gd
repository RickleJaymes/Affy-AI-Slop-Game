## Writes the town's Environment resource. The clouds, and what little changes, are up to DayNight.
## Run: godot --headless --path . --script tools/make_environment.gd
extends SceneTree


func _initialize() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/sky.gdshader")
	mat.set_shader_parameter("noise_map", load("res://assets/textures/detail.png"))
	var sky := Sky.new()
	sky.sky_material = mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 4.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.64
	env.tonemap_agx_contrast = 1.08    # the shade keeps its drawing
	# What stands on the ground gets a dark seam where it touches it, and dark hollows. Light that falls on something is
	# passed on to what is next to it (SSIL from High on, SDFGI on Ultra; see Graphics).
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssao_light_affect = 0.2
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.9
	env.sdfgi_use_occlusion = true
	env.sdfgi_min_cell_size = 0.25
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_energy = 1.2
	env.glow_intensity = 0.25
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.8       # above daylight exposure: only real lights glow
	env.glow_hdr_luminance_cap = 4.0   # and no glint flares up
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# One haze, thin and cool: nothing up close, a little on the wall at the end of the street.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 15.0
	env.fog_depth_end = 330.0
	env.fog_depth_curve = 1.0
	env.fog_light_color = Color(0.4, 0.44, 0.485)
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.02
	env.fog_aerial_perspective = 0.15
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.03
	env.adjustment_saturation = 0.94
	ResourceSaver.save(env, "res://assets/environment/town_environment.tres")
	quit()
