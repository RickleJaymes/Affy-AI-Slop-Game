// Crows: two triangles for wings, beating at each bird's own pace, with glides in between.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

global uniform float night;

void vertex() {
	float own = float(INSTANCE_ID) * 1.7;
	float glide = smoothstep(-0.2, 0.6, sin(TIME * 0.7 + own));
	float beat = sin(TIME * 11.0 + own * 3.0) * glide + 0.25 * (1.0 - glide);
	VERTEX.y += abs(VERTEX.x) * beat * 0.75;
}

void fragment() {
	ALBEDO = mix(vec3(0.02, 0.021, 0.024), vec3(0.003), night);
}
