shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec4 tone : source_color = vec4(0.04, 0.1, 0.1, 0.82);
varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 1.7 + TIME * 1.1) * 0.012 + sin(w.z * 2.3 + TIME * 0.8) * 0.012;
}

void fragment() {
	vec2 p = w.xz * 1.1;
	float a = sin(p.x * 1.9 + TIME * 0.9 + sin(p.y * 1.3)) + sin(p.y * 2.3 - TIME * 0.7 + sin(p.x * 1.7));
	ALBEDO = mix(tone.rgb, tone.rgb * 2.6 + 0.02, smoothstep(1.35, 1.5, a));
	ALPHA = tone.a;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(cos(p.x * 1.9 + TIME) * 0.05, 1.0, cos(p.y * 2.3 - TIME) * 0.05, 0.0)).xyz);
}
