// People with painted textures (tools/art/heroes): colour, normal, and a surface map with
// occlusion, roughness and metal in red, green and blue.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D surface_map : filter_linear_mipmap, repeat_disable;

#ifdef SEE_THROUGH
#include "res://assets/shaders/see_through.gdshaderinc"
#endif

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float dirt : hint_range(0, 1) = 0.0;       // mud from the hem up, and wherever one has leant on something

varying vec3 at;                                   // on the body, feet at zero

void vertex() {
	at = VERTEX;
}

void fragment() {
#ifdef SEE_THROUGH
	if (!IN_SHADOW_PASS) {
		make_way(VERTEX, FRAGCOORD.xy, (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0));
	}
#endif
	vec3 surface = texture(surface_map, UV).rgb;
	// The drawings bring their own shadows. Their dark tones are lifted, or everybody is a silhouette in this weather.
	vec3 drawn = texture(albedo_map, UV).rgb;
	float light = dot(drawn, vec3(0.3, 0.6, 0.1));
	ALBEDO = drawn * 0.9 * pow(max(light, 0.004), -0.27) * mix(0.85, 1.0, surface.r);
	if (dirt > 0.0) {
		vec4 far = texture(clouds, vec2(at.x + at.z * 0.6, at.y) * 0.9);
		vec4 near = texture(clouds, UV * 7.0);
		float skin = smoothstep(0.62, 0.5, surface.g);                    // faces and hands get wiped
		float mud = smoothstep(0.52, 0.9, far.g * 0.4 + near.g * 0.25 + far.a * 0.15 + (1.0 - smoothstep(0.0, 0.7, at.y)) * 0.42) * (1.0 - skin * 0.7);
		ALBEDO = mix(ALBEDO * mix(1.0, 0.86, dirt * near.a), vec3(0.075, 0.058, 0.04), mud * dirt);
	}
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	AO = surface.r;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = surface.g;
	METALLIC = surface.b * 0.8;
	SPECULAR = 0.4;
}
