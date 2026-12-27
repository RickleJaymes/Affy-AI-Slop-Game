// Window panes nobody has cleaned: dust in the corners, dried runs, a wiped patch here and there. One can still see
// through them, because the dead can, too.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec4 pane : source_color = vec4(0.32, 0.38, 0.38, 0.3);
uniform vec3 dust : source_color = vec3(0.42, 0.4, 0.35);

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 p = abs(wnormal.y) > 0.6 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y);
	vec4 big = texture(clouds, p * 0.21);
	vec4 fine = texture(clouds, p * 1.3);
	float run = smoothstep(0.5, 0.75, texture(clouds, vec2(p.x * 1.9, p.y * 0.06)).g);
	vec2 rim = 1.0 - abs(UV2);
	float corner = 1.0 - smoothstep(0.0, 0.34, min(rim.x, rim.y) + rim.x * rim.y * 0.6 + (big.g - 0.5) * 0.25);
	corner *= step(0.0001, dot(abs(UV2), vec2(1.0)));
	float film = clamp(smoothstep(0.35, 0.95, big.a * 0.6 + fine.g * 0.4) * 0.45 + corner * 0.55 + run * 0.22, 0.0, 0.8);
	film *= mix(0.75, 1.2, fine.g);
	ALBEDO = mix(pane.rgb, dust * mix(0.8, 1.1, big.g), film);
	ALPHA = mix(pane.a, 0.78, film * 0.75);
	ROUGHNESS = mix(0.1, 0.85, clamp(film * 1.6, 0.0, 1.0));
	SPECULAR = mix(0.6, 0.2, film);
}
