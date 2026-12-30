shader_type sky;
render_mode use_half_res_pass;

uniform vec4 top : source_color = vec4(0.25, 0.45, 0.7, 1.0);
uniform vec4 low : source_color = vec4(0.9, 0.75, 0.55, 1.0);
uniform vec4 cloud : source_color = vec4(1.0, 0.95, 0.88, 1.0);
uniform float cover = 0.5;
uniform float stars = 0.0;
uniform float sun_size = 0.035;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 c = mix(low.rgb, top.rgb, pow(up, 0.55));
	if (!AT_CUBEMAP_PASS) {
		if (stars > 0.0) {
			vec2 q = EYEDIR.xz / (0.4 + up) * 60.0;
			c += step(0.986, h(floor(q))) * stars * smoothstep(0.45, 0.1, length(fract(q) - 0.5)) * smoothstep(0.05, 0.4, up);
		}
		if (LIGHT0_ENABLED) {
			float d = distance(EYEDIR, LIGHT0_DIRECTION);
			c = mix(c, LIGHT0_COLOR * 1.4, smoothstep(sun_size, sun_size * 0.85, d));
			c += LIGHT0_COLOR * 0.22 * pow(max(1.0 - d * 0.75, 0.0), 4.0);
		}
		// Clouds in flat steps, like cut paper.
		vec2 p = EYEDIR.xz / (0.18 + up) * 1.1 + vec2(TIME * 0.006, 0.0);
		float f = n(p * 1.3) * 0.55 + n(p * 2.9 + 4.0) * 0.3 + n(p * 6.1) * 0.15;
		float edge = 1.0 - cover;
		float a = smoothstep(edge, edge + 0.02, f) * 0.5 + smoothstep(edge + 0.09, edge + 0.11, f) * 0.35;
		c = mix(c, mix(cloud.rgb * 0.86, cloud.rgb, step(edge + 0.1, f)), a * smoothstep(0.0, 0.22, up));
	}
	COLOR = c;
}
