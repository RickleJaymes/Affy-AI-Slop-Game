// Ground: grass, dirt and gravel blended by a painted mask, with large-scale variation to hide tiling.
shader_type spatial;

uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear, repeat_disable;         // R = bare dirt
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable; // detail map
uniform float world_size = 260.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 uv = wpos.xz;
	vec4 big = texture(clouds, uv * 0.011);
	vec4 mid = texture(clouds, uv * 0.047);
	vec3 g1 = texture(grass_albedo, uv * 0.31).rgb;
	vec3 g2 = texture(grass_albedo, uv.yx * 0.083 + 0.37).rgb;
	vec3 grass = mix(g1, g2, 0.4) * mix(vec3(0.7, 0.78, 0.66), vec3(1.2, 1.1, 0.88), big.a);
	vec3 dirt = texture(dirt_albedo, uv * 0.36).rgb * mix(0.75, 1.15, mid.a);
	float bare = texture(mask, uv / world_size + 0.5).r;
	bare = smoothstep(0.38, 0.62, bare + (mid.g - 0.5) * 0.7 + (big.a - 0.5) * 0.25);
	// Stones and clods up close, dead leaves where it is dark and damp.
	float near = 1.0 - smoothstep(4.0, 14.0, -VERTEX.z);
	vec3 col = mix(grass, dirt, bare);
	if (near > 0.0) {
		vec4 fine = texture(clouds, uv * 1.9);
		col *= mix(1.0, mix(0.6, 1.4, fine.g * 0.6 + fine.a * 0.4), near);
	}
	ALBEDO = col * mix(0.8, 1.08, mid.g);
	NORMAL_MAP = mix(texture(grass_normal, uv * 0.31).rgb, texture(dirt_normal, uv * 0.36).rgb, bare);
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = 0.96;
	SPECULAR = 0.2;
}
