// Everything small that hangs in the air: flies, fireflies, falling leaves. One cloud of tiny quads for
// all of them; each place says what they are with a few numbers.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

global uniform float night;
global uniform vec4 wind;

instance uniform vec3 room = vec3(1.0);        // half size of the cloud
instance uniform vec4 tint : source_color = vec4(0.02, 0.02, 0.02, 1.0);
instance uniform float size = 0.02;
instance uniform float pace = 1.0;
instance uniform float fall = 0.0;             // 1 = drifts down and starts again at the top
instance uniform float shine = 0.0;            // own light, only at night
varying float lit;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float t = TIME * pace * (0.6 + own.x * 0.8) + own.y * 60.0;
	vec3 wander = vec3(sin(t * 1.3 + own.x * 9.0) + sin(t * 0.7 + own.z * 5.0), sin(t * 1.7 + own.y * 7.0) + sin(t * 0.9), cos(t * 1.1 + own.z * 8.0) + sin(t * 0.8 + own.x * 3.0)) * 0.5;
	float down = 1.0 - fract(t * 0.12 + own.w) * 2.0;
	vec3 at = mix(wander, vec3((own.x * 2.0 - 1.0) * 0.8 + wander.x * 0.25, down, (own.z * 2.0 - 1.0) * 0.8 + wander.z * 0.25), fall) * room;
	at += vec3(wind.x, 0.0, wind.z) * wind.y * (1.0 - down) * 1.2 * fall;
	float blink = smoothstep(0.55, 0.95, sin(t * 1.9 + own.w * 20.0));
	lit = shine * blink * night;
	float big = size * (shine > 0.0 ? blink * step(0.35, night) : 1.0);
	// Leaves tumble, the rest faces the viewer.
	vec3 right = mix(INV_VIEW_MATRIX[0].xyz, vec3(cos(t * 1.4), sin(t * 0.9) * 0.6, sin(t * 1.4)), fall);
	vec3 upward = mix(INV_VIEW_MATRIX[1].xyz, vec3(sin(t * 1.1) * 0.7, cos(t * 1.7), sin(t * 0.6) * 0.7), fall);
	VERTEX = at + inverse(mat3(MODEL_MATRIX)) * (right * VERTEX.x + upward * VERTEX.y) * big;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	if (length(UV - 0.5) > 0.5) {
		discard;
	}
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * lit;
	ROUGHNESS = 0.9;
}
