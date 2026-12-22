// Rifle scope: black around a round view, fine cross hairs with range marks.
shader_type canvas_item;

uniform float aspect = 1.7778;
uniform float open = 1.0;      // 0..1 while the eye finds the scope
uniform float shake = 0.0;     // the shadow at the rim moves with recoil

float hair(float d, float width) {
	return 1.0 - smoothstep(width, width + fwidth(d) * 1.2, abs(d));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0) * 2.0;
	float r = length(p) / mix(0.55, 0.9, open);
	float rim = length(p + vec2(0.0, shake * 0.25)) / mix(0.55, 0.9, open);
	float shade = smoothstep(0.82, 0.985, rim);
	float line = max(hair(p.x, 0.0012), hair(p.y, 0.0012));
	line = max(line, hair(p.y, 0.007) * step(0.42, abs(p.x)));
	line = max(line, hair(p.x, 0.007) * step(0.42, abs(p.y)));
	vec2 grid = abs(vec2(mod(p.x + 0.05, 0.1) - 0.05, mod(p.y + 0.05, 0.1) - 0.05));
	line = max(line, hair(grid.x, 0.0016) * step(abs(p.y), 0.014) * step(abs(p.x), 0.41));
	line = max(line, hair(grid.y, 0.0016) * step(abs(p.x), 0.014) * step(abs(p.y), 0.41));
	float dotted = 1.0 - smoothstep(0.004, 0.0065, length(p));
	vec3 col = mix(vec3(0.01), vec3(0.95, 0.08, 0.04), dotted);
	float glass = 0.035 * smoothstep(0.2, 1.0, r);
	COLOR = vec4(col * (1.0 - shade), max(max(shade, max(line * 0.9, dotted) * open), glass));
}
