// The one shader for everything solid: plain facets in vertex colours.
// UV.x = how much it glows by itself, UV.y = how much the wind moves it.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

instance uniform float flash = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	if (UV.y > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float t = TIME * 1.3 + w.x * 0.21 + w.z * 0.17;
		float gust = sin(t) * 0.6 + sin(t * 2.7 + w.z) * 0.25 + sin(t * 0.31) * 0.7;
		VERTEX.x += gust * UV.y * 0.16;
		VERTEX.z += sin(t * 1.4 + 1.7) * UV.y * 0.08;
	}
}

void fragment() {
	NORMAL = normalize(mix(NORMAL * (FRONT_FACING ? 1.0 : 1.0), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
	ALBEDO = COLOR.rgb * tint.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * UV.x * 2.2 + vec3(0.17, 0.035, 0.025) * flash;
}
