shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.45, 0.02, 0.02, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = smoothstep(0.25, 0.85, length((UV - 0.5) * vec2(1.25, 1.1)));
	COLOR = vec4(tint.rgb, edge * strength * tint.a);
}
