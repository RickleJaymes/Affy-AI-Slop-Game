// Late afternoon under heavy, drifting cloud that tears open in front of a low sun. Far ridges behind the town.
shader_type sky;
render_mode use_half_res_pass;

uniform vec3 zenith : source_color = vec3(0.50, 0.56, 0.63);
uniform vec3 horizon : source_color = vec3(0.60, 0.64, 0.68);
uniform vec3 ground : source_color = vec3(0.14, 0.15, 0.16);
uniform vec3 cloud_lit : source_color = vec3(0.62, 0.66, 0.71);
uniform vec3 cloud_dark : source_color = vec3(0.22, 0.26, 0.32);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.2);
uniform vec3 sun_color : source_color = vec3(1.0, 0.84, 0.62);
uniform float sun_glow = 1.0;
uniform float cover : hint_range(0, 1) = 0.8;
global uniform float sky_drift;          // not the material's own: the light of the sky would be worked out anew every time
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

// Four sizes of billow; the small ones ride along with the big ones and curl around them.
float billow(vec2 uv) {
	float a = textureLod(noise_map, uv * 0.055 + sky_drift * 0.0022, 0.0).a;
	vec2 curl = uv + (a - 0.5) * 1.3;
	float b = textureLod(noise_map, curl * 0.16 + sky_drift * 0.0034, 0.0).a;
	float c = textureLod(noise_map, curl * 0.31 - sky_drift * 0.003, 0.0).g;
	float e = textureLod(noise_map, curl * 0.83 + sky_drift * 0.006, 0.0).g;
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
			float facing = max(dot(d, sun_dir), 0.0);
			float edge = 0.83 - cover * 0.8 + 0.34 * pow(facing, 14.0);         // torn open in front of the sun
			float amount = smoothstep(edge - 0.1, edge + 0.1, n);
			float thick = smoothstep(edge, edge + 0.42, n);
			vec2 toward = normalize(sun_dir.xz + vec2(0.001)) * 0.3;
			// The underside: rolls and hollows inside the closed cover, too, not only at its edges.
			float roll = textureLod(noise_map, uv * 0.13 + vec2(0.37, 0.11) + sky_drift * 0.0026, 0.0).a * 0.6 + textureLod(noise_map, uv * 0.42 + n * 0.5, 0.0).g * 0.4;
			float lit = clamp(0.5 + (n - billow(uv + toward)) * 2.0 + (roll - 0.5) * 1.05 - thick * 0.12, 0.0, 1.0);
			vec3 c = mix(cloud_dark, cloud_lit, lit);
			// Light comes through where the cloud is thin, and only on that side of the sky.
			float through = (0.12 + 0.88 * (1.0 - thick) * (1.0 - thick)) * sun_glow;
			c += sun_color * through * (0.10 * pow(facing, 4.0) + 0.55 * pow(facing, 22.0));
			c = mix(horizon, c, smoothstep(0.0, 0.3, d.y));       // lost in the haze far off
			cloud = vec4(c, amount * smoothstep(0.01, 0.13, d.y) * 0.97);
		}
		COLOR = cloud.rgb;
		ALPHA = cloud.a;
	} else {
		float up = max(d.y, 0.0);
		vec3 col = mix(horizon, zenith, pow(1.0 - pow(1.0 - up, 3.0), 0.75));
		float facing = max(dot(d, sun_dir), 0.0);
		col += sun_color * (pow(facing, 6.0) * 0.12 + pow(facing, 30.0) * 0.4) * sun_glow;
		if (!AT_CUBEMAP_PASS) {
			col += sun_color * smoothstep(0.99985, 0.99992, dot(d, sun_dir)) * 5.0 * sun_glow;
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
			col = mix(col, mix(cloud_dark, cloud_lit, 0.55), cover * 0.75 * smoothstep(0.0, 0.2, d.y));
		}
		COLOR = mix(col, mix(horizon * 0.55, ground, smoothstep(0.0, 0.25, -d.y)), smoothstep(0.0, 0.03, -d.y));
	}
}
