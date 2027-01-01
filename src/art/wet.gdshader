// The ground after hours of rain: the same plain facets, with puddles that catch the sky and the signs.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;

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
	float up = smoothstep(0.9, 0.99, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
	float p = n(w.xz * 0.33) * 0.65 + n(w.xz * 0.9 + 3.0) * 0.35;
	float wet = smoothstep(0.52, 0.56, p) * up;
	float far = smoothstep(40.0, 15.0, length(VERTEX));
	vec2 q = w.xz * 2.6;
	vec2 cell = floor(q);
	float t = fract(TIME * 0.9 + h(cell));
	vec2 o = fract(q) - 0.3 - 0.4 * vec2(h(cell + 7.0), h(cell + 19.0));
	float ring = smoothstep(0.06, 0.0, abs(length(o) - t * 0.32)) * (1.0 - t) * far;
	ALBEDO = COLOR.rgb * mix(0.8, 0.45, wet);
	ROUGHNESS = mix(0.62, 0.07, wet);
	SPECULAR = mix(0.25, 0.55, wet);
	EMISSION = COLOR.rgb * UV.x * 2.2;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(o.x, 0.0, o.y, 0.0)).xyz * ring * 2.2 * wet);
}
