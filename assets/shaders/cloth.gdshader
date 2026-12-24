// Washing, flags, tarps: moves with the wind. Alpha of the vertex colour = how loose that corner is.
shader_type spatial;
render_mode cull_disabled;

global uniform vec4 wind;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = COLOR.a;
	float gust = 0.35 + wind.y;
	float wave = sin(TIME * 2.3 + at.x * 1.9 + at.z * 2.3) + 0.5 * sin(TIME * 4.7 + at.x * 4.1 - at.z * 3.0);
	VERTEX += NORMAL * wave * 0.055 * gust * loose;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(wind.x, 0.0, wind.z) * loose * 0.12 * gust;
}

void fragment() {
	float weave = 0.94 + 0.06 * sin(UV.x * 400.0) * sin(UV.y * 400.0);
	vec3 dye = clamp(COLOR.rgb, 0.0, 1.0);
	ALBEDO = dye * dye * 0.8 * weave * mix(1.0, 0.7, smoothstep(0.7, 1.0, UV.y));
	ROUGHNESS = 0.95;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
