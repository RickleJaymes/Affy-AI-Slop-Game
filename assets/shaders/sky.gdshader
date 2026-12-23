// Sky for the whole day: gradient, far ridges, sun and moon discs, stars and heaped, drifting cloud.
shader_type sky;
render_mode use_half_res_pass;

uniform vec3 zenith : source_color = vec3(0.2, 0.32, 0.5);
uniform vec3 horizon : source_color = vec3(0.7, 0.66, 0.6);
uniform vec3 ground : source_color = vec3(0.13, 0.12, 0.11);
uniform vec3 cloud_lit : source_color = vec3(0.95, 0.9, 0.84);
uniform vec3 cloud_dark : source_color = vec3(0.4, 0.42, 0.47);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.2);
uniform vec3 sun_color : source_color = vec3(1.0, 0.85, 0.65);
uniform float sun_glow = 1.0;
uniform float night : hint_range(0, 1) = 0.0;
uniform float cover : hint_range(0, 1) = 0.55;
uniform float drift = 0.0;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

// Four sizes of billow; the small ones ride along with the big ones and curl around them.
float billow(vec2 uv) {
	float a = textureLod(noise_map, uv * 0.055 + drift * 0.0022, 0.0).a;
	vec2 curl = uv + (a - 0.5) * 1.3;
	float b = textureLod(noise_map, curl * 0.16 + drift * 0.0034, 0.0).a;
	float c = textureLod(noise_map, curl * 0.31 - drift * 0.003, 0.0).g;
	float e = textureLod(noise_map, curl * 0.83 + drift * 0.006, 0.0).g;
	return a * 0.5 + b * 0.27 + c * 0.15 + e * 0.08;
}

void sky() {
	vec3 d = EYEDIR;
	if (AT_HALF_RES_PASS) {
		vec4 cloud = vec4(0.0);
		if (d.y > 0.01) {
			// A shallow dome instead of a flat ceiling, so clouds don't smear out towards the horizon.
			float y = d.y * 7.0;
			vec2 uv = d.xz * (sqrt(y * y + 15.0) - y) * 1.6;
			float n = billow(uv);
			float edge = 0.83 - cover * 0.8;
			float amount = smoothstep(edge - 0.07, edge + 0.12, n);
			float thick = smoothstep(edge, edge + 0.36, n);
			vec2 toward = normalize(sun_dir.xz + vec2(0.001)) * 0.32;
			float lit = clamp(0.62 + (n - billow(uv + toward)) * 4.2 - thick * 0.4, 0.0, 1.0);
			vec3 c = mix(cloud_dark, cloud_lit, lit);
			c += sun_color * pow(max(dot(d, sun_dir), 0.0), 24.0) * (1.0 - amount) * sun_glow;
			c = mix(horizon * mix(0.9, 1.25, night), c, smoothstep(0.0, mix(0.22, 0.4, night), d.y));       // lost in the haze far off
			cloud = vec4(c, amount * smoothstep(0.01, 0.13, d.y) * 0.95);
		}
		COLOR = cloud.rgb;
		ALPHA = cloud.a;
	} else {
		float up = max(d.y, 0.0);
		vec3 col = mix(horizon, zenith, pow(1.0 - pow(1.0 - up, 3.0), 0.75));
		float facing = max(dot(d, sun_dir), 0.0);
		col += sun_color * (pow(facing, 6.0) * 0.22 + pow(facing, 64.0) * 0.5) * sun_glow;
		if (!AT_CUBEMAP_PASS) {
			col += sun_color * smoothstep(0.99985, 0.99992, dot(d, sun_dir)) * 5.0 * sun_glow;
			if (night > 0.01 && d.y > 0.0) {
				vec3 moon = normalize(vec3(-0.45, 0.62, -0.5));
				float disc = smoothstep(0.99925, 0.99945, dot(d, moon));
				float craters = texture(noise_map, d.xz * 9.0).a;
				vec2 cell = floor(d.xz / (d.y + 0.35) * 190.0);
				float star = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
				col += night * (step(0.9965, star) * vec3(0.55, 0.6, 0.72) * (star - 0.9965) * 130.0 * smoothstep(0.02, 0.3, d.y));
				col = mix(col, vec3(1.15, 1.18, 1.1) * mix(0.55, 1.0, craters), disc * night);
				col += vec3(0.3, 0.38, 0.52) * pow(max(dot(d, moon), 0.0), 60.0) * 0.35 * night;
			}
			vec4 cloud = HALF_RES_COLOR;
			col = mix(col, cloud.rgb, cloud.a);
			if (d.y > -0.02 && d.y < 0.16) {          // two rows of hills nobody has come back from
				float turn = atan(d.z, d.x) / TAU;
				float far = 0.035 + 0.085 * textureLod(noise_map, vec2(turn * 2.0, 0.21), 0.0).a;
				float near = 0.012 + 0.07 * textureLod(noise_map, vec2(turn * 3.0, 0.63), 0.0).a + 0.007 * textureLod(noise_map, vec2(turn * 26.0, 0.4), 0.0).g;
				col = mix(col, horizon * 0.84, smoothstep(0.002, -0.002, d.y - far) * 0.7);
				col = mix(col, horizon * 0.66, smoothstep(0.0015, -0.0015, d.y - near) * 0.8);
			}
		} else {
			col = mix(col, mix(cloud_dark, cloud_lit, 0.55), cover * 0.45 * smoothstep(0.0, 0.2, d.y));
		}
		COLOR = mix(col, mix(horizon * 0.55, ground, smoothstep(0.0, 0.25, -d.y)), smoothstep(0.0, 0.03, -d.y));
	}
}
