// Cracks, skid marks, leaves, oil on the ground; rain and moss on walls. Pictures in marks.png, tinted by vertex colour.
shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec4 c = texture(pictures, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a * COLOR.a;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
