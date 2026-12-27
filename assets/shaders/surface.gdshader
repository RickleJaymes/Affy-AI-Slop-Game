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
uniform float tile = 2.0;                            // metres per picture, as in kit.gd
uniform float rust : hint_range(0, 1) = 0.0;         // eats in from the edges and from below, and runs down
uniform float edge_wear : hint_range(0, 1) = 0.0;    // paint and corners knocked off
uniform vec3 core : source_color = vec3(0.4, 0.38, 0.34);   // what comes out under them
uniform float runs : hint_range(0, 1) = 0.0;         // what the rain washes down from the top edge
uniform float repairs : hint_range(0, 1) = 0.0;      // roads: squares that were dug up and filled again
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
	float upright = step(abs(wnormal.y), 0.5);
	float eaten = 0.0;
	float bare = 0.0;
	if (repairs > 0.0) {
		vec2 field = wpos.xz / vec2(9.0, 5.0);
		vec2 at = floor(field);
		vec3 luck = fract(sin(vec3(dot(at, vec2(12.99, 78.23)), dot(at, vec2(39.35, 11.14)), dot(at, vec2(73.16, 52.24)))) * 43758.5);
		vec2 half_size = vec2(0.10, 0.12) + luck.yz * vec2(0.22, 0.26);
		vec2 off = (abs(fract(field) - 0.5) - half_size) * vec2(9.0, 5.0);
		float inside = max(off.x, off.y) + (big.g - 0.5) * 0.10;
		float there = step(luck.x, repairs);
		float soft = max(fwidth(inside), 0.02);
		col = mix(col, vec3(dot(col, vec3(0.33))) * mix(0.62, 1.3, luck.y), there * (1.0 - smoothstep(-soft, soft, inside)) * 0.85);
		col *= 1.0 - there * 0.6 * (1.0 - smoothstep(0.03, 0.03 + soft, abs(inside)));       // tar in the seam
	}
	// UV2 goes from -1 to 1 across the piece; how fast it does tells how large that is.
	vec2 pace = vec2(length(vec2(dFdx(UV2.x), dFdy(UV2.x))), length(vec2(dFdx(UV2.y), dFdy(UV2.y))));
	float close = 1.0 - smoothstep(38.0, 55.0, -VERTEX.z);           // from further off nobody sees it
	if (close > 0.0 && min(pace.x, pace.y) > 1e-9 && rust + edge_wear + runs > 0.0) {
		vec3 clean = col;
		vec2 half_size = tile * vec2(length(vec2(dFdx(UV.x), dFdy(UV.x))), length(vec2(dFdx(UV.y), dFdy(UV.y)))) / pace;
		vec2 off = (1.0 - abs(UV2)) * half_size;
		float side = min(off.x, off.y);
		float top = (1.0 - UV2.y) * half_size.y;
		float low = (1.0 + UV2.y) * half_size.y;
		float thin = min(half_size.x, half_size.y);
		float px = max(fwidth(side), 1e-4);
		vec4 rag = big;
		vec4 rags = vec4(0.5);
		if (rust > 0.0 || side < 0.12) {
			rags = texture(clouds, flat_uv * 2.9 + wnormal.yz * 0.61);
		}
		float torn = rag.g * 0.55 + rags.g * 0.45;
		float line = 0.0;                                // away from the top nothing runs
		if (upright > 0.5 && top < 3.0 && rust + runs > 0.0) {
			line = texture(clouds, vec2(flat_uv.x * 1.7, flat_uv.y * 0.07)).g * (1.0 - smoothstep(2.0, 3.0, top));
		}
		if (runs > 0.0) {
			float run = smoothstep(0.46, 0.72, line) * exp(-top * 0.9) * upright;
			col *= mix(vec3(1.0), vec3(0.42, 0.39, 0.34), run * runs);
		}
		if (edge_wear > 0.0) {
			float band = min(0.035, thin * 0.35) * edge_wear;
			bare = (1.0 - smoothstep(band * 0.6, band * 0.6 + max(px, 0.006), side + (0.66 - torn) * 0.17)) * smoothstep(0.0, 0.004, thin) * (1.0 - smoothstep(0.02, 0.08, px));
			col = mix(col, core * mix(0.65, 1.25, grit) * mix(0.8, 1.1, rags.a), bare * 0.85);
		}
		if (rust > 0.0) {
			float reach = min(0.16, thin * 0.8);
			float from_edge = 1.0 - smoothstep(0.0, reach, side);
			float from_low = (1.0 - smoothstep(0.0, 0.45, low)) * upright;
			float spread = torn + from_edge * 0.24 + from_low * 0.20 + (rag.a - 0.5) * 0.45 + (rust - 0.5) * 0.35;
			eaten = smoothstep(0.80, 0.88, spread);
			float weep = smoothstep(0.52, 0.75, line) * exp(-top * 2.2) * 0.7 + smoothstep(0.66, 0.86, spread) * 0.45;
			col = mix(col, col * vec3(0.92, 0.58, 0.36), weep * rust * 1.2);
			vec3 flakes = mix(vec3(0.045, 0.022, 0.014), vec3(0.20, 0.075, 0.028), smoothstep(0.25, 0.75, rags.a * 0.5 + grit * 0.5));
			col = mix(col, flakes, eaten * 0.94);
		}
		col = mix(clean, col, close);
		eaten *= close;
		bare *= close;
	}
	// Rain has carried dirt down the walls, thickest right above the ground.
	float splash = (1.0 - smoothstep(0.0, 0.55, wpos.y - big.g * 0.5)) * step(abs(wnormal.y), 0.5) * grime;
	col = mix(col, col * vec3(0.42, 0.38, 0.32), max(dirt, splash * 0.8));
	float open = wetness * step(0.6, wnormal.y);
	float puddle = 0.0;
	if (open > 0.0) {
		float pool = texture(clouds, wpos.xz * 0.021).a + (big.g - 0.5) * 0.12;
		puddle = smoothstep(0.62 - wet * 0.13, 0.7 - wet * 0.1, pool) * open;
	}
	float damp = wet * open;
	ALBEDO = col * mix(1.0, 0.45, puddle) * mix(1.0, 0.68, damp) * mix(0.55, 1.0, paint.a);
	METALLIC = orm.b * mix(0.35, 1.0, wear) * (1.0 - max(eaten, bare));
	// Dry, anything smoother than this glares in a low sun. In the rain there is no sun.
	ROUGHNESS = mix(clamp(mix(mix(orm.g, 0.95, max(eaten, bare * 0.7)) + (grit - 0.5) * 0.35, 0.42, puddle), 0.3, 1.0), mix(0.5, 0.1, puddle), damp);
	NORMAL_MAP = mix(texture(normal_map, UV).rgb, vec3(0.5, 0.5, 1.0), puddle);
	if (damp > 0.2 && near > 0.0) {
		NORMAL_MAP.xy += (drops(wpos.xz * 2.7) + drops(wpos.xz * 4.1 + 7.7)) * 0.22 * near * damp * (0.3 + puddle);
	}
	NORMAL_MAP_DEPTH = normal_depth;
	AO = orm.r * paint.a;
	AO_LIGHT_AFFECT = 0.2;
	SPECULAR = mix(mix(0.35, 0.16, puddle), 0.45, damp);
}
