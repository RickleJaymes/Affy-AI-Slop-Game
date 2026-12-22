// Worn road markings laid just above the asphalt.
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float w = texture(clouds, wpos.xz * 0.55).g * 0.6 + texture(clouds, wpos.xz * 0.13).a * 0.5;
	ALBEDO = COLOR.rgb;
	ALPHA = (1.0 - smoothstep(0.42, 0.68, w)) * 0.85;
	ROUGHNESS = 0.85;
}
