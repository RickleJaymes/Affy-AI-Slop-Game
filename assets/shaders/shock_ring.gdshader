// Ring of light racing over the ground (class skills).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float fade = 1.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.72, 0.95, d) * smoothstep(1.0, 0.96, d) + 0.16 * smoothstep(0.0, 0.9, d) * step(d, 1.0);
	ALBEDO = tint.rgb * 1.8;
	ALPHA = ring * fade;
}
