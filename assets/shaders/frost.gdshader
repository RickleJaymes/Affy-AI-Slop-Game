// Blurred, darkened game behind menus.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.03, 0.035, 0.04, 0.62);
uniform float blur = 2.6;

void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, blur).rgb;
	float edge = smoothstep(0.3, 0.95, length((UV - 0.5) * vec2(1.3, 1.0)));
	COLOR = vec4(mix(c, tint.rgb, min(tint.a + edge * 0.25, 1.0)), 1.0);
}
