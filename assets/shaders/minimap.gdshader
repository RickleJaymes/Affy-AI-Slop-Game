// Round window onto the baked town map, turned so that "up" is where the player looks.
shader_type canvas_item;

uniform sampler2D map : filter_linear, repeat_disable;
uniform vec2 center = vec2(0.5);     // player position on the map, 0..1
uniform float turn = 0.0;
uniform float span = 0.35;           // share of the map that fits in the window

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float c = cos(turn);
	float s = sin(turn);
	vec2 q = center + vec2(p.x * c + p.y * s, -p.x * s + p.y * c) * span * 0.5;
	vec3 col = texture(map, q).rgb * 1.5;
	float inside = step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0);
	col = mix(vec3(0.09, 0.11, 0.08), col, inside);
	col *= mix(1.0, 0.45, smoothstep(0.55, 1.0, d));
	COLOR = vec4(col, 0.86 * (1.0 - smoothstep(0.975, 1.0, d)));
}
