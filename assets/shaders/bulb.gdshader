// Coloured bulbs of the big wheel. Seen through any fog, brighter at night; some flicker, some are dead.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

global uniform float night;

void vertex() {
	float own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float on = own < 0.24 ? 0.0 : 1.0;
	if (own > 0.86) {
		on = step(0.25, fract(sin(floor(TIME * 9.0) + own * 91.0) * 4375.5));
	}
	// A dark patch wanders round the rim
	on *= 0.35 + 0.65 * step(-0.7, sin(TIME * 0.6 - float(INSTANCE_ID) * 0.13));
	COLOR.rgb *= on * mix(0.55, 1.25, night) + 0.03;
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
