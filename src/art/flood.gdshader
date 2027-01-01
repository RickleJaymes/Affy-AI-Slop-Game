// Standing water that somebody has to wade through: dark, slow, catches the lamps.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

varying vec3 w;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w.xz * 0.9;
	float a = n(p + TIME * 0.25) + n(p * 2.3 - TIME * 0.31) * 0.5;
	float b = n(p + vec2(0.15, 0.0) + TIME * 0.25) + n((p + vec2(0.15, 0.0)) * 2.3 - TIME * 0.31) * 0.5;
	float c = n(p + vec2(0.0, 0.15) + TIME * 0.25) + n((p + vec2(0.0, 0.15)) * 2.3 - TIME * 0.31) * 0.5;
	vec3 up = normalize(vec3((a - b) * 0.9, 1.0, (a - c) * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float scum = smoothstep(0.78, 0.84, n(w.xz * 0.5 + 9.0) * 0.7 + n(w.xz * 2.1) * 0.3);
	ALBEDO = mix(vec3(0.03, 0.05, 0.045), vec3(0.14, 0.15, 0.08), scum);
	ROUGHNESS = mix(0.08, 0.7, scum);
	SPECULAR = 0.5;
	ALPHA = mix(0.82, 0.95, scum);
}
