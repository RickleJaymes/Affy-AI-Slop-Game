// Blood, oil and soot soaked into the ground: one of four splats, tinted by vertex colour.
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform sampler2D splats : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
global uniform float wet;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(splats, UV).a;
	float grain = texture(clouds, wpos.xz * 0.9 + wpos.y).g;
	ALBEDO = COLOR.rgb * mix(1.1, 0.45, smoothstep(0.5, 0.9, a)) * mix(0.7, 1.3, grain);
	ALPHA = smoothstep(0.05, 0.75, a) * smoothstep(0.12, 0.5, grain + a * 0.25) * COLOR.a;
	ROUGHNESS = mix(0.72, 0.4, wet);
	SPECULAR = 0.3;
}
