// Sky for the whole day: gradient, sun and moon discs, stars and two layers of drifting cloud.
shader_type sky;
render_mode use_quarter_res_pass;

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

float layer(vec2 uv) {
	float a = texture(noise_map, uv * 0.06 + drift * 0.004).a;
	float b = texture(noise_map, uv * 0.17 - drift * 0.006).g;
	float c = texture(noise_map, uv * 0.6 + drift * 0.01).g;
	return a * 0.62 + b * 0.27 + c * 0.11;
}

void sky() {
	vec3 d = EYEDIR;
	if (AT_QUARTER_RES_PASS) {
		vec4 cloud = vec4(0.0);
		if (d.y > 0.015) {
			vec2 uv = d.xz / (d.y + 0.12);
			float n = layer(uv);
			float edge = 1.0 - cover;
			float amount = smoothstep(edge - 0.06, edge + 0.2, n);
			// Compare with a sample toward the sun for cheap self-shadowing.
			float lit = clamp(0.55 + (n - layer(uv + sun_dir.xz * 0.35)) * 4.0, 0.0, 1.0);
			vec3 c = mix(cloud_dark, cloud_lit, lit * (1.0 - amount * 0.35));
			c += sun_color * pow(max(dot(d, sun_dir), 0.0), 24.0) * (1.0 - amount) * sun_glow;
			cloud = vec4(c, amount * smoothstep(0.015, 0.16, d.y) * 0.93);
		}
		COLOR = cloud.rgb;
		ALPHA = cloud.a;
	} else {
		float up = max(d.y, 0.0);
		vec3 col = mix(horizon, zenith, pow(1.0 - pow(1.0 - up, 3.0), 0.75));
		float facing = max(dot(d, sun_dir), 0.0);
		col += sun_color * (pow(facing, 6.0) * 0.22 + pow(facing, 64.0) * 0.5) * sun_glow;
		if (!AT_CUBEMAP_PASS) {
			col += sun_color * smoothstep(0.99985, 0.99992, dot(d, sun_dir)) * 18.0 * sun_glow;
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
			vec4 cloud = QUARTER_RES_COLOR;
			col = mix(col, cloud.rgb, cloud.a);
		} else {
			col = mix(col, mix(cloud_dark, cloud_lit, 0.6), cover * 0.45 * smoothstep(0.0, 0.2, d.y));
		}
		COLOR = mix(col, mix(horizon * 0.55, ground, smoothstep(0.0, 0.25, -d.y)), smoothstep(0.0, 0.03, -d.y));
	}
}
