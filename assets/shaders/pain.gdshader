// Blood creeping in from the screen edges; colours drain away when nearly dead. With one of them at arm's length the
// edges go dark (dread).
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D veins : filter_linear_mipmap, repeat_enable;
uniform float strength : hint_range(0, 1) = 0.0;
uniform float grey : hint_range(0, 1) = 0.0;
uniform float dread : hint_range(0, 1) = 0.0;

void fragment() {
	vec3 col = texture(screen, SCREEN_UV).rgb;
	col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * vec3(1.05, 0.96, 0.92), grey);
	vec4 n = texture(veins, UV * vec2(1.7, 1.0));
	float edge = length((UV - 0.5) * vec2(1.3, 1.15));
	float blood = smoothstep(1.02 - strength * 0.52, 1.2 - strength * 0.34, edge * 1.35 + (n.g - 0.5) * 0.35 + n.b * 0.12);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))), dread * 0.3) * (1.0 - 0.85 * dread * smoothstep(0.34, 0.85, edge));
	COLOR = vec4(mix(col, vec3(0.2, 0.004, 0.004) * (0.6 + n.a * 0.7), blood * 0.88 * min(strength * 1.8, 1.0)), 1.0);
}
