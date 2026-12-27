// The wall around the town: poured in panels, with their joints, bolt holes and what the rain has carried
// down it. All of it from the place in the world, so that nothing repeats from one end to the other.
shader_type spatial;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 town_light : source_color = vec3(0.5, 0.53, 0.56);       // what the ground in front of it throws back
uniform vec2 panel = vec2(5.0, 6.0);

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// 1 on the joint. Never thinner than a pixel, only fainter.
float joint(float x, float size, float wide) {
	float d = abs(fract(x / size + 0.5) - 0.5) * size;
	float px = max(fwidth(x), 0.0001);
	return (1.0 - smoothstep(wide * 0.5, wide * 0.5 + px, d)) * min(wide / px, 1.0);
}

void fragment() {
	vec4 paint = clamp(COLOR, 0.0, 1.0);
	bool sideways = abs(wnormal.x) > abs(wnormal.z);
	vec2 p = vec2(sideways ? wpos.z : wpos.x, wpos.y);
	float side = sideways ? sign(wnormal.x) * 0.31 : sign(wnormal.z) * 0.17;
	vec4 big = texture(clouds, p * 0.011 + side);
	vec4 mid = texture(clouds, p * 0.047 + side);
	vec3 col = mix(texture(albedo_map, p / 3.0).rgb, texture(albedo_map, p.yx / 7.7 + 0.31).rgb, 0.35 + 0.4 * mid.a);
	col = mix(vec3(dot(col, vec3(0.33))) * vec3(0.98, 1.0, 1.02), col, 0.35);
	vec2 cell = floor(p / panel);
	float luck = fract(sin(dot(cell + side * 40.0, vec2(12.99, 78.23))) * 43758.5);
	col *= mix(0.84, 1.08, luck) * mix(0.72, 1.2, big.a) * mix(0.88, 1.1, mid.g);
	// Rain, from the lip and from every fourth joint
	float fine = texture(clouds, vec2(p.x * 0.09 + side, p.y * 0.0035)).g;
	float broad = texture(clouds, vec2(p.x * 0.021 + side, p.y * 0.0018 + 0.4)).a;
	float below = fract(-p.y / 24.0);
	float run = smoothstep(0.46, 0.8, fine * 0.6 + broad * 0.55) * mix(1.0, 0.35, below);
	col *= mix(vec3(1.0), vec3(0.36, 0.33, 0.31), run * 0.85);
	float rust = smoothstep(0.66, 0.85, texture(clouds, vec2(p.x * 0.13 + 0.7, p.y * 0.002)).a) * smoothstep(1.0, 0.0, below * 1.6);
	col = mix(col, col * vec3(0.9, 0.5, 0.28), rust * 0.7);
	// Damp that has come up from the ground
	float wet_line = 5.0 + 7.0 * big.g + 2.0 * mid.a;
	col *= mix(vec3(0.42, 0.44, 0.36), vec3(1.0), smoothstep(0.0, wet_line, p.y));
	float lines = max(joint(p.x, panel.x, 0.07), joint(p.y, panel.y, 0.09));
	col *= 1.0 - 0.62 * lines;
	float near = 1.0 - smoothstep(25.0, 60.0, -VERTEX.z);
	if (near > 0.0) {
		vec2 h = (fract(p / (panel * 0.5)) - 0.5) * panel * 0.5;
		col *= 1.0 - 0.7 * near * (1.0 - smoothstep(0.05, 0.08, length(h)));
	}
	ALBEDO = col * paint.rgb * mix(0.5, 1.0, paint.a) * 1.25;
	EMISSION = ALBEDO * town_light;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(normal_map, p / 3.0).rgb;
	NORMAL_MAP_DEPTH = 0.8;
}
