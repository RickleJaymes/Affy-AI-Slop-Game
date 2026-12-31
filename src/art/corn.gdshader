// Corn that gets out of the way: it leans away from whoever walks through it, shakes over whatever crawls in it,
// and ducks in front of the camera.  UV as in leaves.gdshader.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform vec4 movers[12];       // xz = place, y = how wide, w = how much it shakes

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = clamp(VERTEX.y / 2.3, 0.0, 1.2);
	float t = TIME * 1.1 + root.x * 0.23 + root.z * 0.19;
	vec2 push = vec2(sin(t) * 0.6 + sin(t * 0.33) * 0.8, sin(t * 1.3 + 1.7) * 0.4) * 0.11;
	for (int i = 0; i < 12; i++) {
		vec4 m = movers[i];
		if (m.y <= 0.0) { continue; }
		vec2 d = root.xz - m.xz;
		float near = 1.0 - smoothstep(0.15, m.y, length(d));
		push += normalize(d + vec2(0.001)) * near * 0.95;
		push += vec2(sin(TIME * 23.0 + root.x * 3.0), cos(TIME * 19.0 + root.z * 3.0)) * near * m.w * 0.16;
	}
	float cam = 1.0 - smoothstep(0.7, 1.9, length(root.xz - CAMERA_POSITION_WORLD.xz));
	w.xz += push * up * up;
	w.y = mix(w.y, w.y * 0.22, cam);
	w.y -= dot(push, push) * up * 0.5;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * UV.x * 2.2;
}
