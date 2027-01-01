// Friends and marked ones behind something: a flat shape in one colour, only where the thing itself can't be seen.
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_back, shadows_disabled, fog_disabled, blend_mix;

uniform vec4 color : source_color = vec4(1.0);
uniform float much = 0.55;
uniform sampler2D depth : hint_depth_texture, filter_nearest;

void fragment() {
	float raw = texture(depth, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float there = -v.z / v.w;
	float here = -VERTEX.z;
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = color.rgb;
	ALPHA = here > there + 0.25 ? much * mix(0.35, 1.0, rim) : 0.0;
	ALPHA *= smoothstep(4.0, 9.0, here);          // somebody right here needs no pointing out, and mustn't shine through oneself
}
