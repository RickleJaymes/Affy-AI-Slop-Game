## Writes the town's Environment resource. Colours are animated at run time by DayNight.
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
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.ssao_radius = 1.0
	env.ssao_intensity = 2.4
	env.ssao_light_affect = 0.15
	env.ssil_intensity = 0.8
	env.glow_intensity = 0.4
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.7      # above daylight exposure: only real lights glow
	env.glow_hdr_luminance_cap = 4.0   # and no glint flares up
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.15
	env.fog_aerial_perspective = 0.5
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_ambient_inject = 0.3
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.86
	# Film grade: cold, slightly lifted shadows and warm lights. A lookup, so it costs next to nothing.
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.12, 0.45, 0.8, 1.0]
	ramp.colors = [Color(0.012, 0.018, 0.024), Color(0.112, 0.127, 0.138), Color(0.45, 0.455, 0.45), Color(0.82, 0.8, 0.765), Color(1.0, 0.985, 0.94)]
	var grade := GradientTexture1D.new()
	grade.gradient = ramp
	grade.width = 256
	env.adjustment_color_correction = grade
	ResourceSaver.save(env, "res://assets/environment/town_environment.tres")
	quit()
