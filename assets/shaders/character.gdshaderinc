// One shader for every person and zombie. Mesh colours say which region a pixel belongs to;
// per-instance colours dress each character differently without extra materials.
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable;   // R weave, G grime, B splatter, A clouds
global uniform float night;                                            // eyes shine in the dark
uniform float undead = 1.0;

instance uniform vec4 skin_color : source_color = vec4(0.45, 0.5, 0.38, 1.0);
instance uniform vec4 top_color : source_color = vec4(0.35, 0.3, 0.28, 1.0);
instance uniform vec4 bottom_color : source_color = vec4(0.18, 0.19, 0.24, 1.0);
instance uniform vec4 accent_color : source_color = vec4(0.44, 0.235, 0.19, 1.0);   // the colourful bits of an outfit
instance uniform vec4 look = vec4(0.0, 0.5, 0.0, 0.0);                // seed, blood, hair shade, hit flash

instance uniform float gloss = 0.0;                                      // wet curls and polished gold
instance uniform float craze = 0.0;                                      // wide bloodshot eyes with pinprick pupils

#ifdef SEE_THROUGH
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
#endif

varying vec3 bind_pos;
varying vec4 bake_raw;   // ambient occlusion, gore, eyes, iris
varying flat float kit_code;                                              // on gear: 0 = teeth, bone, claws; from 0.2 up = material

void vertex() {
	bind_pos = vec3(UV, UV2.x);
	bake_raw = CUSTOM0;
	kit_code = CUSTOM0.w;
}

vec4 tri(vec3 p, vec3 w) {
	return texture(detail_map, p.zy) * w.x + texture(detail_map, p.xz) * w.y + texture(detail_map, p.xy) * w.z;
}

void fragment() {
#ifdef SEE_THROUGH
	if (!IN_SHADOW_PASS) {
		make_way(VERTEX, FRAGCOORD.xy, (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0));
	}
#endif
	// With MSAA, edge pixels are evaluated just outside the triangle, where values overshoot.
	vec4 region = clamp(COLOR, 0.0, 1.0);
	vec4 bake = clamp(bake_raw, 0.0, 1.0);
	// Edge-on pixels have no slope: normalize() would give NaN there, which glow smears into blobs.
	vec3 slope = cross(dFdx(bind_pos), dFdy(bind_pos));
	vec3 bn = abs(slope) / max(length(slope), 1e-12) + 1e-3;
	bn = pow(bn, vec3(4.0));
	bn /= max(bn.x + bn.y + bn.z, 0.001);
	float seed = look.x;
	vec4 fine = tri(bind_pos * 3.1, bn);
	// Threads thinner than a few pixels would only shimmer.
	vec3 texel = fwidth(bind_pos);
	float footprint = max(texel.x, max(texel.y, texel.z));
	fine.r = mix(0.55, fine.r, 1.0 - smoothstep(0.0009, 0.003, footprint));
	vec4 broad = tri(bind_pos * 0.9 + seed * 3.7, bn);

	// Region weights, sharpened so borders stay crisp between vertices.
	float gear = clamp(1.0 - dot(region, vec4(1.0)), 0.0, 1.0);
	vec4 r = smoothstep(vec4(0.38), vec4(0.62), region);
	gear = smoothstep(0.38, 0.62, gear);
	float total = max(r.x + r.y + r.z + r.w + gear, 0.001);
	r /= total;
	gear /= total;

	vec3 veins = mix(vec3(1.0), vec3(0.62, 0.55, 0.72), smoothstep(0.52, 0.75, broad.a) * undead);
	vec3 skin = skin_color.rgb * mix(0.72, 1.18, fine.g) * veins;
	skin = mix(skin, skin * vec3(1.18, 0.82, 0.76), (1.0 - bake.x) * 0.8);
	vec3 top = top_color.rgb * mix(0.72, 1.16, fine.r);
	vec3 bottom = bottom_color.rgb * mix(0.7, 1.25, fine.r);
	vec3 hair = mix(mix(vec3(0.045, 0.035, 0.03), vec3(0.3, 0.24, 0.16), min(look.z * 1.6, 1.0)), vec3(0.62, 0.61, 0.58), smoothstep(0.75, 1.0, look.z)) * mix(0.6, 1.4, fine.r) * mix(1.0, 0.45, gloss);
	// Gear: leather, nylon, canvas, accent colour, steel; or bone.
	float shade = (kit_code - 0.2) * 5.0;
	vec3 kit = mix(vec3(0.1, 0.06, 0.036), vec3(0.03, 0.031, 0.034), smoothstep(0.3, 0.7, shade));
	kit = mix(kit, vec3(0.135, 0.115, 0.07), smoothstep(1.3, 1.7, shade));
	kit = mix(kit, accent_color.rgb, smoothstep(2.3, 2.7, shade));
	float steel = smoothstep(3.3, 3.7, shade) * gear;
	kit = mix(kit, mix(vec3(0.17, 0.172, 0.178), vec3(0.15, 0.075, 0.035), smoothstep(0.5, 0.75, broad.g) * 0.8), steel);
	float bone = gear * step(kit_code, 0.1);
	kit = mix(kit * mix(0.65, 1.3, fine.r), mix(vec3(0.4, 0.34, 0.2), vec3(0.16, 0.1, 0.045), fine.g), bone);
	float weave = 1.0 - max(steel, bone);
	vec3 col = skin * r.x + top * r.y + bottom * r.z + hair * r.w + kit * gear;

	// Dirt climbs from the feet and gathers everywhere on the undead.
	float cloth = r.y + r.z + gear;
	float dirt = smoothstep(0.35, 0.8, broad.g + (0.75 - bind_pos.y) * 0.45) * mix(0.35, 0.75, undead);
	col = mix(col, vec3(0.13, 0.105, 0.075), dirt * (0.35 + 0.55 * cloth) * mix(0.6, 0.8, undead));
	// Raised folds are worn pale, creases stay dark.
	col *= mix(1.0, mix(0.62, 1.16, smoothstep(0.35, 0.95, bake.x)), cloth * 0.7);

	// Blood: sculpted wounds plus random spatter.
	float spatter = smoothstep(0.35, 0.7, tri(bind_pos * 1.7 + seed, bn).b) * smoothstep(0.45, 0.6, broad.a + look.y * 0.25);
	float gore = clamp(smoothstep(0.3, 0.6, bake.y + (fine.g - 0.5) * 0.5) * undead + spatter * look.y, 0.0, 1.0);
	col = mix(col, mix(vec3(0.115, 0.007, 0.006), vec3(0.035, 0.005, 0.005), fine.a), gore * 0.94);

	float eye = smoothstep(0.35, 0.65, bake.z);
	vec3 white = mix(vec3(0.4, 0.36, 0.32), vec3(0.42, 0.36, 0.17), undead);
	vec3 iris_col = mix(mix(vec3(0.07, 0.14, 0.17), vec3(0.09, 0.05, 0.025), step(0.5, fract(seed * 0.37))), vec3(0.62, 0.6, 0.42), undead);
	vec3 eye_col = mix(iris_col, white, smoothstep(mix(0.66, 0.42, undead), mix(0.8, 0.55, undead), bake.w));
	eye_col = mix(vec3(0.004), eye_col, smoothstep(mix(0.26, 0.12, undead), mix(0.4, 0.24, undead), bake.w));
	// Wild eyes: pinprick pupils of two sizes, jittering, with veins creeping in from the rim.
	vec2 gaze = vec2(abs(bind_pos.x) - 0.0315, bind_pos.y - 1.778) + vec2(sin(TIME * 31.0), cos(TIME * 23.0)) * 0.0004;
	float from_pupil = length(gaze);
	float vein = smoothstep(0.72, 1.0, abs(sin(atan(gaze.y, gaze.x) * 4.5 + sin(from_pupil * 500.0) * 0.8))) * smoothstep(0.009, 0.02, from_pupil);
	vec3 mad = mix(vec3(0.66, 0.62, 0.56), vec3(0.5, 0.05, 0.03), vein * 0.8 + smoothstep(0.018, 0.026, from_pupil) * 0.4);
	mad = mix(vec3(0.16, 0.36, 0.38), mad, smoothstep(0.0062, 0.0072, from_pupil));
	mad = mix(vec3(0.002), mad, smoothstep(0.0, 0.0008, from_pupil - (bind_pos.x > 0.0 ? 0.0036 : 0.0022)));
	eye_col = mix(eye_col, mad, craze);
	col = mix(col, eye_col, eye);

	ALBEDO = mix(col, vec3(1.0, 0.85, 0.7), look.w * 0.5) * mix(0.5, 1.0, bake.x);
	AO = bake.x;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(mix(mix(0.92, 0.55 + fine.g * 0.15, r.x), 0.46 + fine.g * 0.3, steel), 0.28, max(gore * 0.75, eye));
	float shine = gloss * max(r.w, smoothstep(2.3, 2.7, shade) * (1.0 - smoothstep(3.3, 3.7, shade)) * gear);
	ROUGHNESS = mix(ROUGHNESS, 0.42, shine);
	METALLIC = max(steel * 0.55, shine * (1.0 - r.w) * 0.6);
	SPECULAR = mix(0.35, 0.4, shine * r.w);
	EMISSION = mad * eye * craze * mix(0.05, 0.12, night) + vec3(1.0, 0.62, 0.18) * eye * mix(0.05, 3.2, night) * undead * (1.0 - bake.w * 0.7);

	// Fine relief from the weave, without tangents (surface gradient from screen derivatives).
	float h = (fine.r * (cloth - gear * (1.0 - weave)) + fine.g * r.x * 0.8) * 0.0012;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float fade = 1.0 - smoothstep(0.0006, 0.0022, footprint);
	vec3 bent = abs(det) * NORMAL - grad * fade;
	NORMAL = dot(bent, bent) > 1e-24 ? normalize(bent) : NORMAL;
}
