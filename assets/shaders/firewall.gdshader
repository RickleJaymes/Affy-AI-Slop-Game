// Lapper's firewall: a pane of code. Dim on purpose, one has to aim through it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec2 size = vec2(8.0, 2.7);
uniform float up = 1.0;            // 0 down, 1 standing
uniform float hot = 0.0;           // somebody ran into it
uniform vec3 calm : source_color = vec3(0.16, 0.72, 0.52);
uniform vec3 angry : source_color = vec3(1.0, 0.36, 0.1);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9137.7);
}

void fragment() {
	vec2 m = vec2(UV.x, 1.0 - UV.y) * size;              // metres
	float top = size.y * up;
	vec2 cell = vec2(0.085, 0.14);
	vec2 id = floor(m / cell);
	vec2 in_cell = fract(m / cell);
	float column = hash(vec2(id.x, 3.0));
	float fall = fract(TIME * (0.18 + column * 0.35) + column * 7.0);
	float row = id.y * cell.y / size.y;
	float trail = pow(fract(row + fall), 5.0);
	vec2 dots = floor(in_cell * vec2(4.0, 6.0));
	float glyph = step(0.5, hash(dots + id * 17.0 + floor(TIME * 3.0 + column * 9.0))) * step(0.5, dots.x) * step(0.5, dots.y);
	float rim = smoothstep(0.07, 0.0, min(min(m.x, size.x - m.x), min(m.y, abs(top - m.y))));
	float far = smoothstep(26.0, 60.0, length(VERTEX));      // letters turn to noise far away
	float ink = mix(glyph * trail, trail * 0.4, far);
	ALBEDO = mix(calm, angry, hot) * (0.55 + 0.5 * ink + 0.35 * rim);
	ALPHA = step(m.y, top) * clamp(0.10 + ink * 0.55 + rim * 0.5 + hot * 0.08, 0.0, 0.8);
}
