// The wall around the town: poured in panels, with their joints, bolt holes and what the rain has carried
// down it. All of it from the place in the world, so that nothing repeats from one end to the other.
shader_type spatial;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 town_light : source_color = vec3(0.5, 0.53, 0.56);       // what the ground in front of it throws back
uniform vec2 panel = vec2(8.0, 6.0);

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
	// Everything it is made of, large to small. The large things carry it: from afar only they are left.
	vec4 huge = texture(clouds, p * 0.0043 + side);
	vec4 big = texture(clouds, p * vec2(0.017, 0.012) + side);
	vec4 mid = texture(clouds, p.yx * 0.071 + side);
	float away = -VERTEX.z;                            // most of the wall one ever sees is far off: no small things there
	vec3 col = textureLod(albedo_map, p.yx / 13.0 + 0.31, 6.0).rgb;
	if (away < 90.0) {
		col = mix(texture(albedo_map, p / 5.0).rgb, col, 0.4 + 0.6 * smoothstep(45.0, 90.0, away));
	}
	col = mix(vec3(dot(col, vec3(0.33))) * vec3(0.98, 1.0, 1.02), col, 0.45);
	// Poured in lifts of three panels a crew: each batch its own grey, and a few panels patched later
	vec2 cell = floor(p / panel);
	float luck = fract(sin(dot(cell + side * 40.0, vec2(12.99, 78.23))) * 43758.5);
	float batch = fract(sin(dot(vec2(floor(cell.x / 5.0), floor(cell.y / 2.0)) + side * 40.0, vec2(39.35, 11.14))) * 43758.5);
	col *= mix(0.86, 1.1, batch) * mix(0.93, 1.05, luck) * mix(0.68, 1.26, smoothstep(0.2, 0.8, huge.a * 0.6 + big.a * 0.4));
	col *= mix(vec3(1.0), vec3(1.16, 1.15, 1.12), step(0.955, luck));
	// Buttresses every forty metres and ledges every twenty-four: it is darker where they meet the wall
	float off = abs(fract((p.x + 200.0) / 40.0) - 0.5) * 40.0;
	float by_post = smoothstep(1.7, 4.6, off);
	float face = step(abs(abs(sideways ? wpos.x : wpos.z) - 199.0), 0.12);
	col *= mix(1.0, mix(0.6, 1.0, by_post), face);
	col *= mix(1.0, 1.13, (1.0 - face) * step(p.y, 92.0));
	float under = p.y > 72.0 ? 92.8 - p.y : p.y > 48.0 ? 71.75 - p.y : p.y > 24.0 ? 47.75 - p.y : 23.75 - p.y;
	under = max(under, 0.0);
	col *= mix(0.55, 1.0, smoothstep(0.0, 1.6, under));
	// The rain runs from every ledge, broad and dark, longest from the top
	vec4 thin = texture(clouds, vec2(p.x * 0.047 + side, p.y * 0.0021));
	float fine = thin.g;
	float broad = texture(clouds, vec2(p.x * 0.0137 + side, p.y * 0.0006 + 0.4)).g;      // metres wide, to be seen from the street
	float reach_down = mix(1.5, p.y > 72.0 ? 26.0 : 15.0, smoothstep(0.42, 0.68, broad * 0.6 + fine * 0.4));     // no two the same length
	float run = smoothstep(0.47, 0.62, fine * 0.35 + broad * 0.65) * (1.0 - smoothstep(0.25, 1.0, under / reach_down));
	col *= mix(vec3(1.0), vec3(0.42, 0.41, 0.4), run * 0.95);
	float rust = smoothstep(0.7, 0.86, thin.a) * exp(-under / 6.0);
	col = mix(col, col * vec3(0.92, 0.55, 0.33), rust * 0.75);
	// Damp that has come up from the ground, and moss on it
	float wet_line = 4.0 + 10.0 * big.g + 3.0 * mid.a;
	col *= mix(vec3(0.38, 0.4, 0.33), vec3(1.0), smoothstep(0.0, wet_line, p.y));
	float lines = max(joint(p.x, panel.x, 0.06), joint(p.y, panel.y, 0.10) * 0.9);
	col *= 1.0 - 0.5 * lines;
	float near = 1.0 - smoothstep(25.0, 60.0, -VERTEX.z);
	if (near > 0.0) {
		vec2 h = (fract(p / (panel * 0.5)) - 0.5) * panel * 0.5;
		col *= 1.0 - 0.7 * near * (1.0 - smoothstep(0.05, 0.08, length(h)));
	}
	// Ivy: up from the ground, and down from the top where something has taken root
	float ivy = 0.0;
	float leaf = 0.0;
	if (p.y < 38.0 || p.y > 60.0) {
	float vine = texture(clouds, vec2(p.x * 0.0063 + side * 3.0, 0.21)).a + (texture(clouds, vec2(p.x * 0.031, p.y * 0.012 + side)).g - 0.5) * 0.35;
	float climb = p.y / mix(3.0, 34.0, smoothstep(0.52, 0.8, vine));
	float hang = max(92.8 - p.y, 0.0) / mix(1.0, 30.0, smoothstep(0.56, 0.8, 1.05 - vine));
	leaf = texture(clouds, p * 0.33).g;
	if (away < 60.0) {
		leaf = leaf * 0.55 + texture(clouds, p * 1.27).g * 0.45;
	}
	float reach = min(climb, hang) + (mid.g - 0.5) * 1.1;
	ivy = smoothstep(0.03, 0.12, leaf - mix(0.36, 0.72, clamp(reach, 0.0, 1.0))) * step(reach, 1.0) * step(0.3, abs(wnormal.x) + abs(wnormal.z));
	}
	vec3 green = mix(vec3(0.018, 0.028, 0.012), vec3(0.075, 0.095, 0.036), smoothstep(0.35, 0.8, leaf)) * mix(vec3(1.0), vec3(1.5, 1.0, 0.6), smoothstep(0.55, 0.75, mid.g));
	ALBEDO = mix(col * paint.rgb * mix(0.5, 1.0, paint.a) * 1.35, green, ivy);
	EMISSION = ALBEDO * town_light;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	if (away < 45.0) {
		NORMAL_MAP = texture(normal_map, p / 5.0).rgb;
		NORMAL_MAP_DEPTH = 0.8 * (1.0 - smoothstep(25.0, 45.0, away));
	}
}
