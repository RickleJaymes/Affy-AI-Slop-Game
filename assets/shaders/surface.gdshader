// Walls, floors, roofs, roads: tiling texture in world metres, tinted by vertex colour, with
// large-scale dirt so repeated tiles don't show. Vertex alpha = baked shading.
shader_type spatial;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float normal_depth = 1.0;
uniform float gain = 1.0;                            // vertex colours stop at 1, new wood needs more
uniform float grime : hint_range(0, 1) = 0.5;
uniform float patchwork : hint_range(0, 1) = 0.0;    // for materials without rows: blend in a second, turned copy
uniform float wetness : hint_range(0, 1) = 0.0;      // puddles on roads
uniform float wear : hint_range(0, 1) = 1.0;         // less: newer paint, only the worst chips left
global uniform float wet;                            // 0 dry, 1 after hours of rain

varying vec3 wpos;
varying vec3 wnormal;

// Rings from single drops, up close only.
vec2 drops(vec2 p) {
	vec2 cell = floor(p);
	float r = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	float t = fract(TIME * 1.3 + r);
	vec2 o = fract(p) - 0.5 - (vec2(r, fract(r * 7.3)) - 0.5) * 0.4;
	float d = length(o);
	return o / max(d, 0.01) * sin((d - t * 0.4) * 60.0) * smoothstep(0.06, 0.0, abs(d - t * 0.4)) * (1.0 - t);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec4 paint = clamp(COLOR, 0.0, 1.0);   // MSAA overshoots at edges
	vec3 orm = texture(orm_map, UV).rgb;
	vec2 flat_uv = abs(wnormal.y) > 0.6 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y);
	vec4 big = texture(clouds, flat_uv * 0.06);
	float dirt = smoothstep(0.35, 0.95, big.g * 0.7 + (1.0 - paint.a) * 0.7) * grime;
	vec3 base = texture(albedo_map, UV).rgb;
	if (patchwork > 0.0) {                 // the same crack never shows up twice in a row
		base = mix(base, texture(albedo_map, UV.yx * 0.77 + 0.31).rgb, smoothstep(0.42, 0.58, big.r * 0.4 + big.a * 0.6) * patchwork);
	}
	if (wear < 1.0) {
		base = mix(textureLod(albedo_map, UV, 8.0).rgb * 1.12, base, wear * smoothstep(0.35, 0.75, big.a) + 0.08);
	}
	// Up close: pores and scratches finer than the texture itself. Fades out before it can shimmer.
	float near = 1.0 - smoothstep(3.0, 11.0, -VERTEX.z);
	float grit = 0.5;
	if (near > 0.0) {
		vec4 fine = texture(clouds, UV * 5.3);
		grit = mix(0.5, fine.g * 0.65 + fine.a * 0.35, near);
	}
	vec3 col = base * paint.rgb * gain * mix(0.82, 1.1, big.a) * mix(0.72, 1.28, grit);
	// Rain has carried dirt down the walls, thickest right above the ground.
	float splash = (1.0 - smoothstep(0.0, 0.55, wpos.y - big.g * 0.5)) * step(abs(wnormal.y), 0.5) * grime;
	col = mix(col, col * vec3(0.42, 0.38, 0.32), max(dirt, splash * 0.8));
	float open = wetness * step(0.6, wnormal.y);
	float pool = texture(clouds, wpos.xz * 0.021).a + (big.g - 0.5) * 0.12;
	float puddle = smoothstep(0.62 - wet * 0.13, 0.7 - wet * 0.1, pool) * open;
	float damp = wet * open;
	ALBEDO = col * mix(1.0, 0.45, puddle) * mix(1.0, 0.68, damp) * mix(0.55, 1.0, paint.a);
	METALLIC = orm.b * mix(0.35, 1.0, wear);
	// Dry, anything smoother than this glares in a low sun. In the rain there is no sun.
	ROUGHNESS = mix(clamp(mix(orm.g + (grit - 0.5) * 0.35, 0.42, puddle), 0.3, 1.0), mix(0.5, 0.1, puddle), damp);
	NORMAL_MAP = mix(texture(normal_map, UV).rgb, vec3(0.5, 0.5, 1.0), puddle);
	if (damp > 0.2 && near > 0.0) {
		NORMAL_MAP.xy += (drops(wpos.xz * 2.7) + drops(wpos.xz * 4.1 + 7.7)) * 0.22 * near * damp * (0.3 + puddle);
	}
	NORMAL_MAP_DEPTH = normal_depth;
	AO = orm.r * paint.a;
	AO_LIGHT_AFFECT = 0.2;
	SPECULAR = mix(mix(0.35, 0.16, puddle), 0.45, damp);
}
