// A lick of fire: an upright card whose edge is eaten away by rising noise. Used by particles.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;   // A clouds
uniform float strength = 1.0;

varying flat float seed;
varying float age;

void vertex() {
	seed = fract(sin(float(INSTANCE_ID) * 12.9898 + 4.1) * 43758.5453);
	age = INSTANCE_CUSTOM.y;
	// Turns towards the camera but always stands upright.
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz) + vec3(1e-5, 0.0, 0.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * size.x, 0.0), vec4(0.0, size.y, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float up = 1.0 - UV.y;
	float slow = texture(detail_map, vec2(UV.x * 0.35 + seed, UV.y * 0.3 + TIME * 0.55 + seed * 3.0)).a;
	float fast = texture(detail_map, vec2(UV.x * 0.8 - seed, UV.y * 0.55 + TIME * 1.1)).a;
	float x = (UV.x - 0.5) * 2.0 + (slow - 0.5) * 1.5 * up;
	float width = mix(0.85, 0.12, pow(up, 0.7)) * sqrt(clamp(up * 4.0, 0.0, 1.0));
	float body = 1.0 - abs(x) / max(width, 0.01);
	body -= (fast - 0.35) * 1.5 * up + smoothstep(0.55, 1.0, up) * 0.6;
	float f = smoothstep(0.0, 0.75, body);
	vec3 col = mix(vec3(0.42, 0.03, 0.004), vec3(0.8, 0.2, 0.02), smoothstep(0.1, 0.5, f));
	col = mix(col, vec3(0.95, 0.46, 0.09), smoothstep(0.55, 1.0, f) * (1.0 - up * 0.7));
	ALBEDO = col * strength;
	ALPHA = clamp(f, 0.0, 1.0) * smoothstep(0.02, 0.2, up) * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
}
