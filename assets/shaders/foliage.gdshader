// Leaf cards: cut-out, lit from both sides, moving in the wind. Thins out with distance.
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley;

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
global uniform vec4 wind;              // xz direction, y strength

varying float shade;
varying float variant;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = TIME;
	float gust = sin(t * 0.7 + dot(root.xz, vec2(0.05, 0.07))) * 0.5 + 0.5;
	vec3 push = vec3(wind.x, 0.0, wind.z) * wind.y * COLOR.r * (0.15 + gust * 0.45);
	push += vec3(sin(t * 3.1 + COLOR.a * 40.0), sin(t * 2.7 + COLOR.a * 23.0) * 0.6, cos(t * 2.9 + COLOR.a * 31.0)) * 0.05 * COLOR.g * wind.y;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push);
	shade = COLOR.b;
	variant = fract(sin(dot(root.xz, vec2(12.9, 78.2))) * 43758.5);
}

void fragment() {
	vec4 c = texture(leaves, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 col = c.rgb * tint * mix(vec3(0.82, 0.95, 0.8), vec3(1.25, 1.08, 0.78), variant);
	ALBEDO = col * shade;
	NORMAL = normalize(FRONT_FACING ? NORMAL : NORMAL);
	ROUGHNESS = 0.88;
	SPECULAR = 0.15;
	BACKLIGHT = col * 0.55 * shade;
}
