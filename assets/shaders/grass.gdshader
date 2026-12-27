// Grass tufts drawn with MultiMesh. Every tile holds the same tufts; the painted density map
// hides those standing on roads and in houses. Blades bend in the wind and away from the player.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, shadows_disabled;

uniform sampler2D density_map : filter_linear, repeat_disable;   // R = bare dirt, G = grass height
uniform sampler2D clouds : filter_linear, repeat_enable;
uniform float world_size = 260.0;
uniform float fade_start = 26.0;
uniform float fade_end = 38.0;
global uniform vec4 wind;
global uniform vec3 player_position;

varying vec3 blade;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float h = UV.y;                                    // 0 at the root, 1 at the tip
	float rnd = fract(sin(dot(root.xz, vec2(41.3, 17.9))) * 9631.7);
	float dist = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float grow = textureLod(density_map, root.xz / world_size + 0.5, 0.0).g;
	float patches = textureLod(clouds, root.xz * 0.011, 0.0).a;
	float keep = smoothstep(0.2, 0.75, grow) * (0.5 + 0.8 * patches) * step(rnd * 0.55, grow);
	keep *= 1.0 - smoothstep(fade_start, fade_end, dist + rnd * 8.0);
	vec3 local = (VERTEX - root) * keep;
	float gust = sin(TIME * 1.6 + dot(root.xz, vec2(0.22, 0.31))) * 0.5 + 0.5;
	float flutter = sin(TIME * 5.0 + rnd * 30.0) * 0.25;
	vec2 lean = wind.xz * wind.y * (0.25 + gust * 0.75 + flutter) * 0.38;
	vec2 away = root.xz - player_position.xz;
	float near = (1.0 - smoothstep(0.15, 0.95, length(away))) * step(abs(player_position.y - root.y), 1.2);
	lean += normalize(away + 0.001) * near * 0.7;
	local.xz += lean * h * h * 0.45 * keep;
	local.y *= 1.0 - near * h * 0.45;
	VERTEX = root + local;
	// Lit like the ground it grows from, so fields read as one surface.
	NORMAL = normalize(vec3(NORMAL.x * 0.4, 1.0, NORMAL.z * 0.4));
	vec3 dry = mix(COLOR.rgb, vec3(0.17, 0.135, 0.055), clamp((patches - 0.45) * 1.6 + rnd * 0.3, 0.0, 0.75));
	float fresh = smoothstep(0.5, 0.72, textureLod(clouds, root.xz * 0.023 + 0.4, 0.0).a + (rnd - 0.5) * 0.25);
	dry = mix(dry, vec3(0.085, 0.105, 0.036), fresh * 0.8);              // some of it is still green
	blade = mix(dry * 0.35, dry * (0.85 + rnd * 0.4), h);
}

void fragment() {
	ALBEDO = blade;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = blade * 0.5;
}
