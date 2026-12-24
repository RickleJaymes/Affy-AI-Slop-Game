// People with painted textures (tools/art/heroes): colour, normal, and a surface map with
// occlusion, roughness and metal in red, green and blue.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D surface_map : filter_linear_mipmap, repeat_disable;

#ifdef SEE_THROUGH
#include "res://assets/shaders/see_through.gdshaderinc"
#endif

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
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	AO = surface.r;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = surface.g;
	METALLIC = surface.b * 0.8;
	SPECULAR = 0.4;
}
