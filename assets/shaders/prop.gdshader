// Sculpted props: colour, metalness, roughness and shading are baked into the mesh.
// Adds paint wear, rust and dust so nothing looks factory-new. One material for all of them.
shader_type spatial;

uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;
uniform float scale = 1.0;             // texture repeats per metre
uniform float wear : hint_range(0, 1) = 0.5;
uniform float dust : hint_range(0, 1) = 0.5;

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float glow = 0.0;     // lights on

varying vec3 bind_pos;
varying vec4 bake_raw;                     // occlusion, roughness, light, tintable
varying vec3 up;

void vertex() {
	bind_pos = vec3(UV, UV2.x);
	bake_raw = CUSTOM0;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	// With MSAA, pixels at an edge are evaluated just outside the triangle, where interpolated
	// values overshoot. A negative colour makes pow() return NaN: black specks in a white halo.
	vec4 paint = clamp(COLOR, 0.0, 1.0);
	vec4 bake = clamp(bake_raw, 0.0, 1.0);
	// Edge-on pixels have no slope: normalize() would give NaN there, which glow smears into blobs.
	vec3 slope = cross(dFdx(bind_pos), dFdy(bind_pos));
	vec3 w = abs(slope) / max(length(slope), 1e-12) + 1e-3;
	w = pow(w, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.001);
	vec3 p = bind_pos * scale;
	vec4 d = texture(detail_map, p.zy) * w.x + texture(detail_map, p.xz) * w.y + texture(detail_map, p.xy) * w.z;
	vec4 f = texture(detail_map, p.zy * 3.7) * w.x + texture(detail_map, p.xz * 3.7) * w.y + texture(detail_map, p.xy * 3.7) * w.z;

	vec3 base = pow(paint.rgb, vec3(1.55));
	vec3 col = base * mix(vec3(1.0), tint.rgb * 2.0, bake.w);
	float painted = bake.w * paint.a * 3.0;
	float rust = smoothstep(0.62, 0.72, d.g * 0.6 + f.g * 0.4 + (1.0 - bake.x) * 0.16 + (wear - 0.5) * 0.5) * clamp(painted + paint.a, 0.0, 1.0) * wear * 1.6;
	rust = clamp(rust, 0.0, 1.0);
	col = mix(col * mix(0.82, 1.1, f.g), mix(vec3(0.16, 0.06, 0.025), vec3(0.055, 0.03, 0.02), f.a), rust);
	float grime = clamp(smoothstep(0.35, 0.95, d.a + max(up.y, 0.0) * 0.3 + (1.0 - bake.x) * 0.35) * dust, 0.0, 0.85);
	grime *= 1.0 - 0.75 * step(0.2, bake.z);
	col = mix(col, vec3(0.17, 0.145, 0.11), grime * 0.75);

	ALBEDO = col * mix(0.45, 1.0, bake.x);
	METALLIC = paint.a * (1.0 - rust) * (1.0 - grime);
	ROUGHNESS = max(mix(mix(bake.y * mix(0.85, 1.2, f.g), 0.95, rust), 0.95, grime * 0.8), 0.34);
	SPECULAR = 0.35;
	AO = bake.x;
	AO_LIGHT_AFFECT = 0.25;
	EMISSION = paint.rgb * bake.z * glow * 9.0;
}
