// Damp air lit up below a street lamp. Soft at the rim, gone up close, never bright.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.66, 0.36);
uniform float strength = 0.05;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float fall = pow(1.0 - clamp(UV.y * 2.0, 0.0, 1.0), 1.6);
	float mist = texture(clouds, vec2(wpos.x + wpos.z, wpos.y) * 0.07 + TIME * vec2(0.006, 0.002)).a;
	ALBEDO = tint * strength * rim * fall * mix(0.5, 1.4, mist) * smoothstep(1.0, 6.0, -VERTEX.z);
}
