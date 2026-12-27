// What comes up through the pavement, and ivy. All of it is one mesh drawn many times; where a plant stands decides
// which of the four pictures in its row it wears. Shrinks away with distance instead of popping.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, shadows_disabled;

uniform sampler2D plants : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float row = 0.0;               // 0 weeds, 4 ivy
uniform float sway = 1.0;
uniform float fade_start = 38.0;
uniform float fade_end = 52.0;
global uniform vec4 wind;

varying vec3 tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 luck = fract(sin(vec3(dot(root, vec3(12.9, 37.7, 78.2)), dot(root, vec3(39.3, 71.1, 11.1)), dot(root, vec3(73.1, 9.9, 52.2)))) * 43758.5);
	float cell = floor(luck.x * 3.999);
	UV = (UV + vec2(cell, row > 0.5 ? 1.0 : 0.0)) * vec2(0.25, 0.5);
	float h = VERTEX.y;
	VERTEX *= 1.0 - smoothstep(fade_start, fade_end, distance(root, CAMERA_POSITION_WORLD) + luck.y * 6.0);
	float gust = sin(TIME * 1.5 + dot(root.xz, vec2(0.22, 0.31))) * 0.5 + 0.5 + sin(TIME * 4.3 + luck.z * 30.0) * 0.15;
	vec3 push = vec3(wind.x, 0.0, wind.z) * wind.y * gust * h * h * 0.16 * sway;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * push;
	if (row < 0.5) {
		NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0) + NORMAL * 0.3);
	}
	// Late in the year: some have gone brown altogether.
	tone = mix(vec3(0.72, 0.74, 0.66), vec3(1.0, 0.78, 0.5), smoothstep(0.55, 0.95, luck.z)) * mix(0.75, 1.1, luck.y) * mix(0.5, 1.0, clamp(h * 1.6 + (row > 0.5 ? 0.5 : 0.0), 0.0, 1.0));
}

void fragment() {
	vec4 c = texture(plants, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = c.rgb * tone;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;                 // lit from above on either side
	}
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
	BACKLIGHT = c.rgb * tone * 0.35;
}
