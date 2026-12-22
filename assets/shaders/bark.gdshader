// Trunks and branches, bending with the leaves they carry.
shader_type spatial;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 wind;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float gust = sin(TIME * 0.7 + dot(root.xz, vec2(0.05, 0.07))) * 0.5 + 0.5;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(wind.x, 0.0, wind.z) * wind.y * COLOR.r * (0.15 + gust * 0.45);
}

void fragment() {
	ALBEDO = texture(albedo_map, UV).rgb * clamp(COLOR.b, 0.0, 1.0);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
