// What the drive-in shows: a worn print of nothing in particular. `reel` picks the picture.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform int reel = 0;             // 0 leader with a sweeping hand, 1 snow, 2 somebody standing there, 3 blank
uniform float close : hint_range(0.0, 1.0) = 0.0;      // how near they have come
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float blob(vec2 p, vec2 c, vec2 r) {
	return length((p - c) / r) - 1.0;
}

void fragment() {
	float frame = floor(TIME * 18.0);
	vec2 uv = UV + vec2(0.0, (hash(vec2(frame, 1.0)) - 0.5) * 0.006);
	vec2 p = (uv - 0.5) * vec2(2.0, 1.0);
	float v = 0.55;
	if (reel == 0) {
		float r = length(p);
		float a = fract(atan(p.x, -p.y) / TAU + 0.5);
		v = a < fract(TIME * 0.5) ? 0.4 : 0.62;
		v = mix(v, 0.12, smoothstep(0.008, 0.003, abs(r - 0.4)) + smoothstep(0.008, 0.003, abs(r - 0.35)));
		v = mix(v, 0.15, smoothstep(0.004, 0.001, min(abs(p.x), abs(p.y))));
	} else if (reel == 1) {
		v = hash(floor(uv * vec2(320.0, 180.0)) + frame) * 0.6;
	} else if (reel == 2) {
		// A road at night, a lamp, and someone under it
		float s = mix(0.24, 1.5, close * close);
		vec2 q = (p - vec2(0.0, 0.2)) / s + vec2(0.0, 0.55);
		v = 0.34 - length(p * vec2(0.7, 1.0) - vec2(0.0, -0.1)) * 0.34;
		v += smoothstep(0.5, 0.0, abs(p.x) / (0.1 + max(p.y + 0.4, 0.0))) * 0.14;
		float d = blob(q, vec2(0.0, -0.36), vec2(0.075, 0.1));
		d = min(d, blob(q, vec2(0.0, 0.0), vec2(0.13, 0.3)));
		d = min(d, blob(q, vec2(0.0, 0.42), vec2(0.09, 0.36)));
		d = min(d, blob(q, vec2(-0.15, 0.08), vec2(0.035, 0.34)));
		d = min(d, blob(q, vec2(0.15, 0.08), vec2(0.035, 0.34)));
		v = mix(v, 0.015, smoothstep(0.12, -0.02, d));
		float eyes = min(length((q - vec2(-0.028, -0.37)) * vec2(1.0, 1.4)), length((q - vec2(0.028, -0.37)) * vec2(1.0, 1.4)));
		v += smoothstep(0.012, 0.006, eyes) * step(0.6, close) * 0.7;
	} else {
		v = 0.5;
	}
	// Scratches, dust, flicker, dark corners
	float line = hash(vec2(floor(uv.x * 260.0), floor(TIME * 7.0)));
	v += step(0.9965, line) * 0.25;
	v -= step(0.9993, hash(floor(uv * vec2(90.0, 50.0)) + frame * 0.37)) * 0.4;
	v += (hash(uv * 700.0 + frame) - 0.5) * 0.08;
	v *= 0.9 + 0.1 * hash(vec2(frame, 7.0));
	v *= smoothstep(0.86, 0.3, length(p * vec2(0.62, 1.0)));
	ALBEDO = vec3(1.0, 0.95, 0.84) * max(v, 0.0) * power;
}
