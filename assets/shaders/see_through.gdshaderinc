// The player's own body never blinds the camera: whatever is right at the lens dissolves,
// and the body opens up around the crosshair while it stands in front of it.
instance uniform float see_through : hint_range(0.0, 1.0) = 0.0;

void make_way(vec3 at_eye, vec2 pixel, vec2 off_center) {
	float hole = see_through * (1.0 - smoothstep(0.1, 0.24, length(off_center)));
	float keep = min(smoothstep(0.3, 0.75, length(at_eye)), 1.0 - hole);
	float dots = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	if (keep < 0.999 && dots >= keep) {
		discard;
	}
}
