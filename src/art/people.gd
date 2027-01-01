## Everybody, living or not, from one set of rings and a description of what they wear. Facing -Z, feet at zero, 1.8 m.
class_name People

enum {HIPS, CHEST, HEAD, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R}

const NAMES := ["hips", "chest", "head", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"]
const PARENT: Array[int] = [-1, HIPS, CHEST, CHEST, ARM_L, FORE_L, CHEST, ARM_R, FORE_R, HIPS, THIGH_L, SHIN_L, HIPS, THIGH_R, SHIN_R]
## Where the joints are. +X is the right side.
const JOINT: Array[Vector3] = [Vector3(0, 0.98, 0), Vector3(0, 1.12, 0), Vector3(0, 1.5, 0), Vector3(-0.215, 1.41, 0), Vector3(-0.235, 1.13, 0.005), Vector3(-0.245, 0.87, -0.01),
		Vector3(0.215, 1.41, 0), Vector3(0.235, 1.13, 0.005), Vector3(0.245, 0.87, -0.01), Vector3(-0.1, 0.94, 0), Vector3(-0.105, 0.5, -0.01), Vector3(-0.105, 0.09, 0.015),
		Vector3(0.1, 0.94, 0), Vector3(0.105, 0.5, -0.01), Vector3(0.105, 0.09, 0.015)]

const CAST := {
	&"rick": {"skin": Color(0.72, 0.49, 0.34), "hair": Color(0.07, 0.055, 0.05), "style": "curls", "beard": 0.55, "top": Color(0.9, 0.88, 0.83), "inner": Color(0.93, 0.2, 0.5), "open": true, "collar": Color(0.93, 0.2, 0.5),
			"legs": Color(0.88, 0.86, 0.81), "shoes": Color(0.93, 0.92, 0.88), "belt": Color(0.2, 0.12, 0.08), "chain": true, "jacket": true, "cuffs": Color(0.93, 0.2, 0.5)},
	&"affy": {"skin": Color(0.82, 0.58, 0.45), "hair": Color(0.3, 0.19, 0.11), "style": "cap_back", "hat": Color(0.33, 0.34, 0.22), "hat2": Color(0.24, 0.22, 0.14), "mustache": true, "top": Color(0.2, 0.29, 0.42), "short": true,
			"legs": Color(0.18, 0.26, 0.38), "shoes": Color(0.36, 0.23, 0.13), "straps": Color(0.36, 0.2, 0.1), "wide": 1.1, "belly": 0.02, "sack": true, "rag": Color(0.7, 0.13, 0.1)},
	&"gob": {"skin": Color(0.7, 0.47, 0.33), "hair": Color(0.13, 0.08, 0.08), "style": "tail", "top": Color(0.48, 0.14, 0.13), "inner": Color(0.16, 0.16, 0.18), "open": true, "legs": Color(0.17, 0.2, 0.25), "shoes": Color(0.14, 0.12, 0.11),
			"belt": Color(0.42, 0.3, 0.16), "scarf": Color(0.86, 0.62, 0.16), "wide": 0.9, "female": true, "pack": Color(0.36, 0.38, 0.22), "gloves": Color(0.16, 0.14, 0.13)},
	&"moist": {"skin": Color(0.85, 0.62, 0.48), "hair": Color(0.1, 0.07, 0.06), "style": "mop", "top": Color(0.88, 0.85, 0.78), "collar": Color(0.8, 0.77, 0.7), "buttons": true, "waist": Color(0.92, 0.89, 0.82), "legs": Color(0.2, 0.2, 0.21), "check": Color(0.72, 0.71, 0.68),
			"shoes": Color(0.1, 0.1, 0.1), "wide": 1.28, "belly": 0.1, "short": true, "stains": true},
	&"bd": {"skin": Color(0.76, 0.53, 0.38), "hair": Color(0.09, 0.07, 0.07), "style": "mop", "wide_eyes": true, "top": Color(0.15, 0.27, 0.29), "collar": Color(0.13, 0.23, 0.25), "hood": Color(0.17, 0.3, 0.32), "phones": Color(0.06, 0.06, 0.07),
			"legs": Color(0.19, 0.17, 0.18), "cargo": true, "shoes": Color(0.1, 0.1, 0.11), "soles": Color(0.88, 0.85, 0.78), "wide": 0.92, "belly": 0.02},
	&"bunny": {"skin": Color(0.44, 0.27, 0.18), "hair": Color(0.09, 0.06, 0.05), "style": "locs", "ears": Color(0.95, 0.55, 0.66), "hoops": true, "female": true, "top": Color(0.43, 0.1, 0.24), "short": true, "vest": Color(0.9, 0.45, 0.55),
			"legs": Color(0.29, 0.15, 0.3), "cargo": true, "belt": Color(0.36, 0.17, 0.3), "pads": Color(0.92, 0.5, 0.6), "gloves": Color(0.42, 0.14, 0.3), "shoes": Color(0.8, 0.38, 0.46), "wide": 1.1},
	&"tdog": {"skin": Color(0.9, 0.66, 0.52), "hair": Color(0.5, 0.26, 0.11), "style": "curls", "beard": 0.85, "beard_color": Color(0.62, 0.32, 0.12), "full_beard": true, "top": Color(0.075, 0.078, 0.11), "inner": Color(0.14, 0.15, 0.27), "open": true,
			"collar": Color(0.14, 0.15, 0.27), "legs": Color(0.07, 0.072, 0.1), "belt": Color(0.03, 0.03, 0.03), "shoes": Color(0.05, 0.05, 0.05), "belly": 0.03, "wide": 1.3, "jacket": true, "cuffs": Color(0.14, 0.15, 0.27)},
	&"old_man": {"skin": Color(0.8, 0.6, 0.51), "hair": Color(0.88, 0.87, 0.84), "style": "old", "long_beard": true, "glasses": Color(0.62, 0.5, 0.25), "top": Color(0.34, 0.19, 0.15), "collar": Color(0.4, 0.24, 0.19), "legs": Color(0.29, 0.26, 0.2),
			"belt": Color(0.36, 0.22, 0.12), "tools": true, "straps": Color(0.25, 0.17, 0.11), "shoes": Color(0.24, 0.16, 0.1), "wide": 0.98, "belly": 0.03},
	&"doc": {"skin": Color(0.55, 0.36, 0.25), "hair": Color(0.62, 0.61, 0.6), "style": "tail", "glasses": Color(0.2, 0.2, 0.22), "top": Color(0.8, 0.8, 0.74), "inner": Color(0.3, 0.5, 0.46), "open": true, "collar": Color(0.8, 0.8, 0.74), "stains": true,
			"jacket": true, "gloves": Color(0.85, 0.62, 0.16), "legs": Color(0.3, 0.36, 0.34), "shoes": Color(0.2, 0.26, 0.18), "belt": Color(0.3, 0.2, 0.12), "wide": 0.97},
	&"lapper": {"skin": Color(0.89, 0.68, 0.54), "hair": Color(0.6, 0.42, 0.22), "style": "spikes", "beard": 0.3, "glasses": Color(0.12, 0.11, 0.11), "top": Color(0.37, 0.31, 0.27), "inner": Color(0.9, 0.87, 0.78), "open": true, "collar": Color(0.92, 0.89, 0.8),
			"legs": Color(0.33, 0.28, 0.245), "belt": Color(0.26, 0.15, 0.08), "shoes": Color(0.5, 0.29, 0.14), "jacket": true, "cuffs": Color(0.9, 0.87, 0.78), "wide": 1.04},
}
const DEAD_SKIN: Array[Color] = [Color(0.45, 0.52, 0.4), Color(0.5, 0.5, 0.42), Color(0.4, 0.47, 0.46), Color(0.52, 0.47, 0.44)]
const OUTFITS := [
	{"top": Color(0.23, 0.62, 0.68), "legs": Color(0.23, 0.62, 0.68), "shoes": Color(0.85, 0.85, 0.82), "short": true, "style": "tail", "female": true},             # nurse
	{"top": Color(0.15, 0.2, 0.36), "legs": Color(0.12, 0.14, 0.22), "style": "police", "hat": Color(0.13, 0.17, 0.33), "short": true, "belt": Color(0.08, 0.07, 0.07)},
	{"top": Color(0.55, 0.12, 0.09), "legs": Color(0.24, 0.2, 0.16), "style": "helmet", "hat": Color(0.75, 0.12, 0.08), "stripe": Color(0.93, 0.8, 0.2)},                # fire service
	{"top": Color(0.9, 0.42, 0.1), "legs": Color(0.22, 0.26, 0.34), "style": "helmet", "hat": Color(0.93, 0.78, 0.15), "stripe": Color(0.85, 0.85, 0.6), "short": true},   # road crew
	{"top": Color(0.62, 0.22, 0.2), "legs": Color(0.22, 0.3, 0.46), "style": "short", "open": true, "inner": Color(0.8, 0.78, 0.7)},
	{"top": Color(0.3, 0.4, 0.22), "legs": Color(0.36, 0.3, 0.2), "style": "cap", "hat": Color(0.24, 0.4, 0.22)},                                                           # farmer
	{"top": Color(0.72, 0.68, 0.6), "legs": Color(0.25, 0.24, 0.24), "style": "bald", "short": true},
	{"top": Color(0.5, 0.3, 0.55), "legs": Color(0.24, 0.25, 0.33), "style": "tail", "female": true},
	{"top": Color(0.18, 0.18, 0.2), "legs": Color(0.17, 0.17, 0.19), "style": "short", "open": true, "inner": Color(0.85, 0.83, 0.78), "shoes": Color(0.08, 0.08, 0.08)},    # office
	{"top": Color(0.88, 0.72, 0.16), "legs": Color(0.3, 0.32, 0.3), "style": "short"},
]

static var _cache := {}


static func survivor(id: StringName) -> ArrayMesh:
	if not _cache.has(id):
		_cache[id] = build(CAST[id], hash(id))
	return _cache[id]


const DEAD_LOOKS := 20

## `kind`: dummy, dont_know, pretender, warm, dukes.
static func dead(kind: StringName, number: int) -> ArrayMesh:
	if kind == &"pretender" and number >= DEAD_LOOKS:
		return doll(number - DEAD_LOOKS, true)
	number = posmod(number, DEAD_LOOKS)
	var key := "%s%d" % [kind, number]
	if _cache.has(key):
		return _cache[key]
	var look: Dictionary
	if kind == &"dukes":
		look = {"skin": Color(0.36, 0.44, 0.45), "top": Color(0.3, 0.27, 0.19), "legs": Color(0.2, 0.18, 0.14), "style": "sheriff", "hat": Color(0.24, 0.17, 0.1), "hair": Color(0.5, 0.5, 0.47), "mustache": true, "star": true,
				"belt": Color(0.1, 0.07, 0.05), "wide": 1.2, "belly": 0.05, "eyes": Color(0.5, 0.95, 1.0), "blood": 0.35}
	else:
		look = OUTFITS[number % OUTFITS.size()].duplicate()
		look.skin = DEAD_SKIN[number % DEAD_SKIN.size()]
		look.hair = [Color(0.16, 0.12, 0.09), Color(0.35, 0.3, 0.24), Color(0.2, 0.14, 0.1), Color(0.5, 0.42, 0.28)][(number / 2) % 4]
		look.wide = [1.0, 0.95, 1.1, 0.9, 1.05][number % 5]
		match kind:
			&"dummy":
				look.eyes = Color(0.95, 0.85, 0.3)
				look.blood = 0.95
			&"dont_know":                  # clean, pale and empty
				look.eyes = Color(0.75, 0.78, 0.75)
				look.dull = true
				look.blood = 0.0
				look.skin = look.skin.lerp(Color(0.68, 0.62, 0.56), 0.55)
			&"pretender":                  # nearly right
				look.eyes = Color(0.9, 0.95, 1.0)
				look.blood = 0.5
				look.skin = look.skin.lerp(Color(0.62, 0.52, 0.45), 0.4)
				look.pack = Color(0.3, 0.3, 0.24)
			&"warm":                       # has eaten: pink
				look.eyes = Color(1.0, 0.25, 0.12)
				look.blood = 1.0
				look.soaked = true
				look.skin = Color(0.74, 0.42, 0.38)
				look.wide *= 1.12
	_cache[key] = build(look, 100 + number)
	return _cache[key]


const SHOP := [4, 6, 7, 8, 9]            ## outfits somebody would put in a window

## A mannequin: `k` is the outfit. `alive`: one that only says it is. Very nearly the same.
static func doll(k: int, alive := false) -> ArrayMesh:
	var key := "doll%d%s" % [k, alive]
	if not _cache.has(key):
		var look: Dictionary = OUTFITS[SHOP[k % SHOP.size()]].duplicate()
		look.skin = Color(0.8, 0.72, 0.62) if k % 2 == 0 else Color(0.5, 0.4, 0.33)
		look.hair = [Color(0.16, 0.12, 0.09), Color(0.5, 0.36, 0.2), Color(0.5, 0.48, 0.44)][k % 3]
		look.doll = true
		if alive:
			look.skin = (look.skin as Color).lerp(Color(0.55, 0.58, 0.47), 0.4)
			look.blood = 0.22
		_cache[key] = build(look, 300 + k)
	return _cache[key]


## One made to look like one of the crew.
static func doll_of(id: StringName) -> ArrayMesh:
	var key := "doll_%s" % id
	if not _cache.has(key):
		var look: Dictionary = (CAST[id] as Dictionary).duplicate()
		look.skin = (look.skin as Color).lerp(Color(0.8, 0.72, 0.62), 0.35)
		look.doll = true
		_cache[key] = build(look, hash(id))
	return _cache[key]


static func build(look: Dictionary, p_seed := 1) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.skinned = true
	s.shade = 0.055
	s.blood = look.get("blood", 0.35 if look.has("stains") else 0.0)
	s.blood_from = 0.1 if look.has("soaked") else 0.33
	var wide: float = look.get("wide", 1.0)
	_torso(s, look, wide)
	_head(s, look)
	for side: float in [-1.0, 1.0]:
		_arm(s, look, side, wide)
		_leg(s, look, side, wide)
	_extras(s, look, wide)
	return s.commit()


static func _torso(s: Shape, look: Dictionary, wide: float) -> void:
	var top: Color = look.top
	var legs: Color = look.legs
	var sides := []
	for i in 10:
		var front := i >= 6 and i <= 8
		sides.append(look.inner if look.get("open", false) and front else top)
	var chest := sides.duplicate()
	if look.get("chain", false):              # shirt open at the neck
		chest[7] = look.skin
	var belly: float = look.get("belly", 0.0)
	var f := 0.92 if look.get("female", false) else 1.0
	var waist := 0.88 if look.get("female", false) else 1.0
	var belt: Color = look.get("belt", legs.darkened(0.2))
	s.loft([
		[Vector3(0, 0.86, 0), 0.13 * wide, 0.1 * wide, legs, [HIPS, HIPS, 0.0]],
		[Vector3(0, 0.93, 0), 0.172 * wide, 0.128 * wide, legs, [HIPS, HIPS, 0.0]],
		[Vector3(0, 1.0, -belly * 0.3), 0.168 * wide, 0.122 * wide + belly * 0.5, belt, [HIPS, HIPS, 0.0]],
		[Vector3(0, 1.035, -belly * 0.4), 0.166 * wide * waist, 0.12 * wide + belly * 0.7, sides, [HIPS, CHEST, 0.3]],
		[Vector3(0, 1.13, -belly * 0.45), 0.162 * wide * waist, 0.112 * wide + belly, sides, [HIPS, CHEST, 0.7]],
		[Vector3(0, 1.26, -0.008), 0.19 * wide * f, 0.128 * wide + belly * 0.4 + (0.014 if f < 1.0 else 0.0), sides, [CHEST, CHEST, 0.0]],
		[Vector3(0, 1.37, 0.004), 0.205 * wide * f, 0.122 * wide, chest, [CHEST, CHEST, 0.0]],
		[Vector3(0, 1.45, 0.012), 0.135 * wide, 0.085, look.get("collar", top.darkened(0.12)), [CHEST, CHEST, 0.0]],
		[Vector3(0, 1.485, 0.008), 0.072, 0.07, look.skin, [CHEST, HEAD, 0.4]],
		[Vector3(0, 1.56, -0.004), 0.06, 0.064, look.skin, [HEAD, HEAD, 0.0]]], 10, true, true)


static func _head(s: Shape, look: Dictionary) -> void:
	var skin: Color = look.skin
	var hair: Color = look.get("hair", Color(0.15, 0.1, 0.08))
	var jaw := skin
	if look.has("beard"):
		jaw = skin.lerp(look.get("beard_color", hair), look.beard)
	s.bone = HEAD
	var t := PI / 8.0
	if look.has("eyes") and look.blood > 0.0:
		jaw = Color(0.48, 0.05, 0.04)
	var face := func(low: Color) -> Array: return [low, low, low, low, low, low, low, low]
	s.loft([[Vector3(0, 1.545, -0.03), 0.045, 0.055, jaw], [Vector3(0, 1.572, -0.026), 0.072, 0.09, face.call(jaw)], [Vector3(0, 1.615, -0.014), 0.086, 0.106, skin],
			[Vector3(0, 1.675, -0.006), 0.094, 0.112, skin], [Vector3(0, 1.735, 0.0), 0.093, 0.112, skin], [Vector3(0, 1.79, 0.004), 0.076, 0.095, skin], [Vector3(0, 1.822, 0.006), 0.036, 0.05, skin]], 8, true, true, t)
	# Nose, brows, eyes, mouth, ears.
	var z := -0.112
	var tip := skin.lightened(0.05)
	s.tri(Vector3(0, 1.712, z), Vector3(-0.021, 1.652, z + 0.004), Vector3(0, 1.655, z - 0.032), tip)
	s.tri(Vector3(0, 1.712, z), Vector3(0, 1.655, z - 0.032), Vector3(0.021, 1.652, z + 0.004), skin.darkened(0.08))
	s.tri(Vector3(-0.021, 1.652, z + 0.004), Vector3(0.021, 1.652, z + 0.004), Vector3(0, 1.655, z - 0.032), skin.darkened(0.25))
	if look.get("doll", false):                        # no eyes, no mouth, only where they would be
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.036 * x, 1.7, z + 0.02), Vector3(0.034, 0.02, 0.012), skin.darkened(0.14))
		_hair(s, look, hair, t)
		return
	s.box(Vector3(0, 1.625, z + 0.012), Vector3(0.052, 0.009, 0.012), skin.darkened(0.4) if not look.has("eyes") else Color(0.25, 0.05, 0.05))
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.036 * x, 1.722, z + 0.016), Vector3(0.042, 0.011, 0.018), hair.lerp(skin, 0.15), Vector2.ONE, Vector3(0, -0.35 * x, 0.12 * x * (-1.0 if look.has("eyes") else 1.0)))
		if look.has("eyes"):
			s.glow = 0.0 if look.get("dull", false) else 1.5
			var keep := s.blood
			s.blood = 0.0
			s.box(Vector3(0.036 * x, 1.7, z + 0.012), Vector3(0.028, 0.015, 0.012), look.eyes, Vector2.ONE, Vector3(0, -0.35 * x, 0))
			s.glow = 0.0
			s.blood = keep
		elif look.get("wide_eyes", false):              # has seen something, and goes on seeing it
			s.box(Vector3(0.036 * x, 1.7, z + 0.014), Vector3(0.036, 0.027, 0.012), Color(0.96, 0.94, 0.9), Vector2.ONE, Vector3(0, -0.35 * x, 0))
			s.box(Vector3(0.034 * x, 1.7, z + 0.009), Vector3(0.011, 0.012, 0.012), Color(0.1, 0.06, 0.05), Vector2.ONE, Vector3(0, -0.35 * x, 0))
		else:
			s.box(Vector3(0.036 * x, 1.7, z + 0.015), Vector3(0.032, 0.015, 0.012), Color(0.92, 0.9, 0.86), Vector2.ONE, Vector3(0, -0.35 * x, 0))
			s.box(Vector3(0.034 * x, 1.7, z + 0.01), Vector3(0.013, 0.015, 0.012), Color(0.1, 0.07, 0.06), Vector2.ONE, Vector3(0, -0.35 * x, 0))
		s.box(Vector3(0.094 * x, 1.685, 0.012), Vector3(0.018, 0.05, 0.034), skin.darkened(0.06), Vector2(1, 1.2), Vector3(0, 0.3 * x, 0))
	if look.get("mustache", false):
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.022 * x, 1.64, z + 0.0), Vector3(0.05, 0.022, 0.026), hair, Vector2(0.8, 0.8), Vector3(0, -0.2 * x, -0.35 * x))
	if look.get("full_beard", false):
		var b: Color = look.beard_color
		s.loft([[Vector3(0, 1.52, -0.045), 0.03, 0.04, b.darkened(0.1)], [Vector3(0, 1.555, -0.035), 0.072, 0.085, b], [Vector3(0, 1.6, -0.022), 0.09, 0.105, b.lightened(0.04)], [Vector3(0, 1.632, -0.01), 0.09, 0.107, b]], 8, true, false, t)
		s.box(Vector3(0, 1.642, z + 0.0), Vector3(0.075, 0.016, 0.024), b, Vector2(0.8, 0.8))
	if look.get("long_beard", false):
		s.loft([[Vector3(0, 1.36, -0.13), 0.012, 0.012, hair.darkened(0.12)], [Vector3(0, 1.43, -0.125), 0.045, 0.03, hair.darkened(0.06)], [Vector3(0, 1.53, -0.09), 0.075, 0.055, hair], [Vector3(0, 1.6, -0.03), 0.093, 0.1, hair], [Vector3(0, 1.635, -0.01), 0.091, 0.106, hair]], 8, true, false, t, 0.04)
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.026 * x, 1.64, z - 0.004), Vector3(0.058, 0.022, 0.026), hair.lightened(0.05), Vector2(0.8, 0.8), Vector3(0, -0.2 * x, -0.25 * x))
	if look.has("glasses"):
		var g: Color = look.glasses
		for x: float in [-1.0, 1.0]:
			for k in 8:
				var a := TAU * k / 8.0
				var b := TAU * (k + 1) / 8.0
				var mid := Vector3(0.038 * x, 1.7, z - 0.012)
				s.rod(mid + Vector3(cos(a) * 0.025, sin(a) * 0.022, absf(cos(a)) * 0.004), mid + Vector3(cos(b) * 0.025, sin(b) * 0.022, absf(cos(b)) * 0.004), 0.0028, g, 4)
			s.rod(Vector3(0.063 * x, 1.703, z - 0.008), Vector3(0.098 * x, 1.7, 0.01), 0.0028, g, 4)
		s.rod(Vector3(-0.013, 1.703, z - 0.014), Vector3(0.013, 1.703, z - 0.014), 0.0028, g, 4)
	_hair(s, look, hair, t)
	if look.has("ears"):                            # a headband, and two ears, one of them tired
		var e: Color = look.ears
		s.box(Vector3(0, 1.862, 0.0), Vector3(0.17, 0.018, 0.028), Color(0.45, 0.2, 0.5), Vector2(0.85, 1))
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.095 * x, 1.82, 0.0), Vector3(0.02, 0.09, 0.028), Color(0.45, 0.2, 0.5), Vector2.ONE, Vector3(0, 0, 0.35 * x))
			var bend := 0.09 if x > 0.0 else 0.02
			s.loft([[Vector3(0.05 * x, 1.86, 0.0), 0.018, 0.012, e.darkened(0.15)], [Vector3(0.07 * x, 1.94, 0.005), 0.036, 0.016, e], [Vector3((0.085 + bend * 0.3) * x, 2.03, 0.012), 0.034, 0.015, e.lightened(0.06)], [Vector3((0.09 + bend) * x, 2.09 - bend * 0.5, 0.02), 0.01, 0.008, e]], 6)
			s.box(Vector3(0.076 * x, 1.955, -0.012), Vector3(0.026, 0.1, 0.008), Color(0.98, 0.78, 0.8), Vector2(0.7, 1), Vector3(0, 0, -0.12 * x))
	if look.get("hoops", false):
		for x: float in [-1.0, 1.0]:
			for k in 6:
				var a := TAU * k / 6.0
				var b := TAU * (k + 1) / 6.0
				s.rod(Vector3(0.105 * x, 1.635 + sin(a) * 0.024, 0.01 + cos(a) * 0.024), Vector3(0.105 * x, 1.635 + sin(b) * 0.024, 0.01 + cos(b) * 0.024), 0.0035, Color(0.95, 0.72, 0.2), 4)


static func _hair(s: Shape, look: Dictionary, hair: Color, t: float) -> void:
	var hat: Color = look.get("hat", hair)
	var keep := s.blood
	s.blood *= 0.5
	# What covers the skull: [front lower edge, back lower edge].
	var shell := func(low_front: float, low_back: float, color: Variant, fat: float) -> void:
		var rings := []
		for r: Array in [[0.0, 0.1, 0.12], [0.45, 0.103, 0.124], [0.8, 0.088, 0.108], [1.0, 0.045, 0.06]]:
			rings.append(r)
		var pts := []
		for r: Array in rings:
			var row := []
			for i in 8:
				var a := TAU * i / 8 + t
				var back := (sin(a) + 1.0) * 0.5
				var y := lerpf(lerpf(low_front, low_back, smoothstep(0.15, 0.75, back)), 1.835 * lerpf(1.0, fat, 0.12), r[0])
				row.append(Vector3(cos(a) * r[1] * fat, y, sin(a) * r[2] * fat + 0.004))
			pts.append(row)
		for y in 3:
			for i in 8:
				var j := (i + 1) % 8
				var tone: Color = color[(i / 2 + y) % color.size()] if color is Array else color
				s.quad(pts[y][i], pts[y][j], pts[y + 1][j], pts[y + 1][i], tone)
		for i in range(1, 7):
			s.tri(pts[3][0], pts[3][i], pts[3][i + 1], color[0] if color is Array else color)
	match look.get("style", "short"):
		"curls":
			shell.call(1.765, 1.61, hair, 1.06)
			for i in 46:
				var a := s.rand(0, TAU)
				var up := s.rand(0.0, 1.0)
				var back := (sin(a) + 1.0) * 0.5
				var low := lerpf(1.775, 1.62, smoothstep(0.2, 0.7, back))
				var y := lerpf(low, 1.86, up)
				var r := sqrt(maxf(1.0 - pow(maxf(y - 1.72, 0.0) / 0.165, 2.0), 0.02))
				s.rock(Vector3(cos(a) * 0.108 * r, y, sin(a) * 0.126 * r + 0.004), Vector3.ONE * s.rand(0.05, 0.072), hair.lightened(s.rand(0.0, 0.07)))
		"mop":                                       # short curls that do what they like
			shell.call(1.765, 1.63, hair, 1.04)
			for i in 34:
				var a := s.rand(0, TAU)
				var back := (sin(a) + 1.0) * 0.5
				var y := lerpf(lerpf(1.785, 1.66, smoothstep(0.2, 0.7, back)), 1.85, s.rand(0.0, 1.0))
				var r := sqrt(maxf(1.0 - pow(maxf(y - 1.74, 0.0) / 0.13, 2.0), 0.02))
				s.rock(Vector3(cos(a) * 0.098 * r, y, sin(a) * 0.116 * r + 0.004), Vector3(1.0, 0.8, 1.0) * s.rand(0.038, 0.056), hair.lightened(s.rand(0.0, 0.08)))
		"locs":                                      # down to the small of her back
			shell.call(1.77, 1.62, hair, 1.06)
			for i in 30:
				var a := lerpf(-0.28, PI + 0.28, (i + 0.5) / 30.0)
				var top_ := Vector3(cos(a) * 0.085, 1.79 + s.rand(-0.03, 0.04), sin(a) * 0.1 + 0.01)
				var down := s.rand(1.12, 1.24) if a > 0.45 and a < PI - 0.45 else s.rand(1.3, 1.42)
				var tone := hair.lightened(s.rand(0.0, 0.09))
				var low := Vector3(cos(a) * s.rand(0.15, 0.19), down, sin(a) * 0.13 + 0.09 + s.rand(-0.01, 0.02))
				if a <= 0.45 or a >= PI - 0.45:          # over the shoulder
					low = Vector3(signf(cos(a)) * s.rand(0.1, 0.14), down, -0.13)
				var mid := Vector3(cos(a) * 0.125, 1.57, sin(a) * 0.13 + 0.02)
				s.rod(top_, mid, 0.017, tone, 4)
				s.rod(mid, low, 0.015, tone, 4)
				if i % 5 == 2:
					s.rod(mid.lerp(low, 0.55), mid.lerp(low, 0.62), 0.02, Color(0.95, 0.72, 0.2), 5)
		"spikes":
			shell.call(1.765, 1.64, hair, 1.03)
			for i in 26:
				var a := s.rand(0, TAU)
				var r := s.rand(0.0, 1.0)
				var at := Vector3(cos(a) * 0.085 * r, 1.835 - r * r * 0.045, sin(a) * 0.1 * r)
				s.rod(at, at + Vector3(cos(a) * 0.025 * r + 0.008, 0.035, sin(a) * 0.02 * r - 0.018), 0.013, hair.lightened(s.rand(0.0, 0.16)), 4)
		"old":                                       # what is left, and it's combed
			for i in 16:
				var a := lerpf(-0.35, PI + 0.35, (i + 0.5) / 16.0)
				s.rock(Vector3(cos(a) * 0.098, 1.7 + s.rand(-0.045, 0.05), sin(a) * 0.112 + 0.004), Vector3(0.045, 0.06, 0.045), hair.darkened(s.rand(0.0, 0.08)))
			for i in 4:
				s.box(Vector3(0.0, 1.826 - absf(i - 1.5) * 0.004, -0.03 + i * 0.03), Vector3(0.12, 0.008, 0.016), hair, Vector2.ONE, Vector3(0, 0.1, 0))
		"short":
			shell.call(1.765, 1.62, hair, 1.04)
			s.box(Vector3(0.01, 1.805, -0.095), Vector3(0.15, 0.04, 0.05), hair.lightened(0.05), Vector2(0.8, 0.8), Vector3(-0.3, 0.1, 0.06))
		"tail":
			shell.call(1.77, 1.63, hair, 1.05)
			s.box(Vector3(-0.03, 1.79, -0.1), Vector3(0.11, 0.035, 0.04), hair.lightened(0.06), Vector2(0.8, 1), Vector3(-0.2, 0.25, 0.25))
			s.loft([[Vector3(0, 1.74, 0.12), 0.026, 0.026, hair.lightened(0.04)], [Vector3(0, 1.75, 0.165), 0.04, 0.034, hair]], 5)
			s.loft([[Vector3(0.0, 1.52, 0.17), 0.012, 0.012, hair], [Vector3(0.0, 1.6, 0.185), 0.032, 0.026, hair.lightened(0.05)], [Vector3(0, 1.75, 0.165), 0.036, 0.03, hair]], 5)
		"cap_back":
			shell.call(1.73, 1.6, hair, 1.03)
			shell.call(1.765, 1.735, [hat, look.get("hat2", hat.darkened(0.3))], 1.1)
			s.box(Vector3(0, 1.735, 0.17), Vector3(0.17, 0.016, 0.11), hat.darkened(0.15), Vector2(0.8, 0.9), Vector3(0.28, 0, 0))
		"cap", "police":
			shell.call(1.74, 1.62, hair, 1.02)
			shell.call(1.76, 1.75, hat, 1.12 if look.style == "cap" else 1.18)
			s.box(Vector3(0, 1.762, -0.165), Vector3(0.16, 0.016, 0.1), hat.darkened(0.4), Vector2(0.85, 1), Vector3(-0.22, 0, 0))
			if look.style == "police":
				s.box(Vector3(0, 1.8, -0.142), Vector3(0.035, 0.04, 0.012), Color(0.9, 0.75, 0.25))
		"helmet":
			shell.call(1.76, 1.735, hat, 1.2)
			s.loft([[Vector3(0, 1.748, 0.0), 0.15, 0.185, hat.darkened(0.1)], [Vector3(0, 1.765, 0.0), 0.125, 0.15, hat]], 8, true, true, t)
		"sheriff":
			shell.call(1.73, 1.6, hair, 1.03)
			s.loft([[Vector3(0, 1.768, 0), 0.2, 0.225, hat], [Vector3(0, 1.785, 0), 0.19, 0.215, hat.lightened(0.05)]], 9, true, true, t)
			s.loft([[Vector3(0, 1.785, 0), 0.113, 0.135, Color(0.08, 0.06, 0.05)], [Vector3(0, 1.81, 0), 0.112, 0.134, hat], [Vector3(0, 1.9, 0.0), 0.085, 0.112, hat.lightened(0.04)], [Vector3(0, 1.885, 0.0), 0.03, 0.07, hat.darkened(0.2)]], 8, true, true, t)
		"bald":
			for i in 5:
				s.box(Vector3(s.rand(-0.09, 0.09), 1.68, 0.1), Vector3(0.03, 0.05, 0.02), hair)
	s.blood = keep


static func _arm(s: Shape, look: Dictionary, x: float, wide: float) -> void:
	var up := ARM_L if x < 0 else ARM_R
	var fore := up + 1
	var top: Color = look.top
	var skin: Color = look.skin
	var bare: bool = look.get("short", false)
	var k := lerpf(1.0, wide, 0.7) * (0.86 if look.get("female", false) else 1.0)
	var out := (wide - 1.0) * 0.17 * x
	var low := skin if bare else top
	var stripe: Color = look.get("stripe", low)
	s.loft([
		[Vector3(0.246 * x + out, 0.885, -0.01), 0.03 * k, 0.034 * k, low, [fore, fore + 1, 0.4]],
		[Vector3(0.245 * x + out, 0.94, -0.008), 0.038 * k, 0.04 * k, stripe, [fore, fore, 0.0]],
		[Vector3(0.243 * x + out, 0.965, -0.006), 0.04 * k, 0.043 * k, low, [fore, fore, 0.0]],
		[Vector3(0.24 * x + out, 1.07, 0.002), 0.048 * k, 0.052 * k, low, [fore, fore, 0.0]],
		[Vector3(0.236 * x + out, 1.13, 0.008), 0.047 * k, 0.05 * k, low, [fore, up, 0.5]],
		[Vector3(0.234 * x + out, 1.185, 0.006), (0.06 if bare else 0.052) * k, (0.062 if bare else 0.054) * k, top.darkened(0.06) if bare else top, [up, up, 0.0]],
		[Vector3(0.23 * x + out, 1.31, 0.0), 0.062 * k, 0.066 * k, top, [up, up, 0.0]],
		[Vector3(0.212 * x + out, 1.41, 0.002), 0.066 * k, 0.07 * k, top, [up, CHEST, 0.35]],
		[Vector3(0.17 * x + out, 1.455, 0.004), 0.045 * k, 0.055 * k, top, [CHEST, up, 0.25]]], 6, true, true)
	if look.has("cuffs"):
		s.bone = fore
		s.loft([[Vector3(0.246 * x + out, 0.872, -0.01), 0.034 * k, 0.038 * k, look.cuffs], [Vector3(0.246 * x + out, 0.9, -0.01), 0.036 * k, 0.04 * k, look.cuffs]], 6)
	s.bone = fore + 1
	var hand: Color = look.get("gloves", skin)
	if look.has("eyes") and look.blood > 0.0:          # what they have been at
		hand = Color(0.5, 0.05, 0.04)
	var hx := 0.247 * x + out
	s.box(Vector3(hx, 0.835, -0.012), Vector3(0.036, 0.085, 0.076), hand, Vector2(0.85, 0.75))
	s.box(Vector3(hx - 0.007 * x, 0.77, -0.014), Vector3(0.032, 0.065, 0.074), hand.darkened(0.04), Vector2(1, 1.05), Vector3(0, 0, -0.18 * x))
	s.box(Vector3(hx - 0.012 * x, 0.822, -0.062), Vector3(0.026, 0.062, 0.028), hand.lightened(0.03), Vector2(1, 1), Vector3(0.45, 0, 0))


static func _leg(s: Shape, look: Dictionary, x: float, wide: float) -> void:
	var up := THIGH_L if x < 0 else THIGH_R
	var shin := up + 1
	var legs: Color = look.legs
	var k := lerpf(1.0, wide, 0.7) * (0.93 if look.get("female", false) else 1.0)
	var tone: Variant = legs
	if look.has("check"):
		tone = [legs, look.check, legs, look.check, legs, look.check, legs]
	var other: Variant = tone
	if look.has("check"):
		other = [look.check, legs, look.check, legs, look.check, legs, look.check]
	var stripe: Variant = look.get("stripe", tone)
	s.loft([
		[Vector3(0.105 * x, 0.085, 0.012), 0.05 * k, 0.056 * k, tone, [shin, shin, 0.0]],
		[Vector3(0.105 * x, 0.2, 0.012), 0.052 * k, 0.06 * k, stripe, [shin, shin, 0.0]],
		[Vector3(0.105 * x, 0.235, 0.012), 0.054 * k, 0.062 * k, other, [shin, shin, 0.0]],
		[Vector3(0.105 * x, 0.36, 0.012), 0.063 * k, 0.07 * k, tone, [shin, shin, 0.0]],
		[Vector3(0.105 * x, 0.47, -0.006), 0.062 * k, 0.068 * k, other, [shin, up, 0.4]],
		[Vector3(0.105 * x, 0.55, -0.012), 0.067 * k, 0.074 * k, tone, [up, up, 0.0]],
		[Vector3(0.102 * x, 0.72, -0.004), 0.08 * k, 0.09 * k, other, [up, up, 0.0]],
		[Vector3(0.095 * x, 0.88, 0.0), 0.088 * k, 0.104 * k, legs, [up, HIPS, 0.35]],
		[Vector3(0.085 * x, 0.97, 0.0), 0.075 * k, 0.095 * k, legs, [HIPS, HIPS, 0.0]]], 7, true, true)
	if look.get("cargo", false):
		s.bone = up
		s.box(Vector3((0.105 + 0.07 * k) * x, 0.66, 0.0), Vector3(0.035, 0.17, 0.12), legs.lightened(0.05), Vector2(1, 0.9))
		s.box(Vector3((0.105 + 0.074 * k) * x, 0.735, 0.0), Vector3(0.04, 0.045, 0.13), legs.lightened(0.1))
	if look.has("pads"):
		s.bone = shin
		s.box(Vector3(0.105 * x, 0.49, -0.078 * k), Vector3(0.1, 0.15, 0.04), look.pads, Vector2(0.75, 0.7), Vector3(0.05, 0, 0))
		s.loft([[Vector3(0.105 * x, 0.1, 0.012), 0.06 * k, 0.066 * k, look.shoes], [Vector3(0.105 * x, 0.23, 0.012), 0.062 * k, 0.07 * k, look.shoes], [Vector3(0.105 * x, 0.25, 0.012), 0.066 * k, 0.074 * k, Color(0.95, 0.72, 0.25)]], 7)
	s.bone = shin + 1
	var shoe: Color = look.get("shoes", Color(0.2, 0.15, 0.12))
	s.loft([[Vector3(0.105 * x, 0.0, -0.035), 0.052, 0.138, look.get("soles", shoe.darkened(0.45))], [Vector3(0.105 * x, 0.022, -0.035), 0.054, 0.14, look.get("soles", shoe)], [Vector3(0.105 * x, 0.065, -0.02), 0.05, 0.115, shoe], [Vector3(0.105 * x, 0.12, 0.018), 0.047, 0.06, shoe]], 8, true, true, PI / 8)


static func _extras(s: Shape, look: Dictionary, wide: float) -> void:
	var keep := s.blood
	s.bone = CHEST
	if look.get("open", false):                     # lapels
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.07 * x * wide, 1.32, -0.124 * wide), Vector3(0.045, 0.2, 0.014), (look.top as Color).darkened(0.1), Vector2(1.3, 1), Vector3(0.05, -0.25 * x, 0.25 * x))
	if look.get("chain", false):
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.025 * x, 1.4, -0.112), Vector3(0.008, 0.09, 0.008), Color(0.95, 0.75, 0.2), Vector2.ONE, Vector3(0.25, 0, 0.5 * x))
	if look.has("straps"):
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.085 * x, 1.24, -0.148), Vector3(0.038, 0.36, 0.014), look.straps, Vector2.ONE, Vector3(-0.02, 0, 0.0))
			s.box(Vector3(0.055 * x, 1.25, 0.138), Vector3(0.038, 0.4, 0.014), look.straps, Vector2.ONE, Vector3(0.03, 0, 0.18 * x))
			s.box(Vector3(0.082 * x, 1.44, 0.0), Vector3(0.038, 0.014, 0.2), look.straps, Vector2.ONE, Vector3(0, 0, -0.35 * x))
			s.box(Vector3(0.085 * x, 1.36, -0.156), Vector3(0.03, 0.03, 0.01), Color(0.75, 0.62, 0.3))
	if look.has("scarf"):
		s.loft([[Vector3(0, 1.43, -0.01), 0.12, 0.115, look.scarf], [Vector3(0, 1.485, -0.012), 0.1, 0.1, (look.scarf as Color).darkened(0.12)], [Vector3(0, 1.525, -0.01), 0.075, 0.08, look.scarf]], 7, true, true, 0.2, 0.06)
		s.box(Vector3(0.04, 1.4, -0.13), Vector3(0.06, 0.1, 0.02), look.scarf, Vector2(1.4, 1), Vector3(0.15, 0, 0.3))
	if look.get("jacket", false):                   # the skirt of it, open in front, with a vent behind
		var j: Color = look.top
		for x: float in [-1.0, 1.0]:
			s.bone = HIPS
			s.box(Vector3(0.152 * x * wide, 0.945, 0.0), Vector3(0.03, 0.25, 0.2 * wide), j, Vector2(0.95, 0.8), Vector3(0, 0, -0.1 * x))
			s.box(Vector3(0.079 * x * wide, 0.955, 0.118 * wide), Vector3(0.158 * wide, 0.28, 0.03), j, Vector2(0.86, 1), Vector3(-0.1, 0, 0))
			s.box(Vector3(0.125 * x * wide, 0.93, -0.118 * wide), Vector3(0.075 * wide, 0.23, 0.026), j, Vector2(1.1, 1), Vector3(0.08, 0.2 * x, 0.06 * x))
			s.box(Vector3(0.13 * x * wide, 0.965, -0.134 * wide), Vector3(0.07, 0.02, 0.014), j.darkened(0.15), Vector2.ONE, Vector3(0, 0.2 * x, 0))
		s.box(Vector3(0, 1.0, 0.12 * wide), Vector3(0.05, 0.12, 0.024), j, Vector2.ONE, Vector3(-0.1, 0, 0))
		s.box(Vector3(0, 0.9, 0.136 * wide), Vector3(0.007, 0.17, 0.012), j.darkened(0.3), Vector2.ONE, Vector3(-0.1, 0, 0))
		s.bone = CHEST
		s.box(Vector3(0, 1.24, 0.128 * wide), Vector3(0.006, 0.34, 0.012), j.darkened(0.12))
	if look.has("hood"):
		var h: Color = look.hood
		s.loft([[Vector3(0, 1.39, 0.125), 0.055, 0.035, h.darkened(0.12)], [Vector3(0, 1.45, 0.12), 0.13, 0.07, h], [Vector3(0, 1.52, 0.09), 0.135, 0.085, h.lightened(0.04)], [Vector3(0, 1.545, 0.07), 0.1, 0.07, h.darkened(0.25)]], 8)
		s.box(Vector3(0, 1.12, -0.132), Vector3(0.24, 0.13, 0.03), (look.top as Color).lightened(0.05), Vector2(0.75, 1), Vector3(0.02, 0, 0))
		for x: float in [-1.0, 1.0]:
			s.rod(Vector3(0.035 * x, 1.44, -0.11), Vector3(0.04 * x, 1.25, -0.142), 0.005, Color(0.85, 0.8, 0.7), 4)
	if look.has("phones"):
		var f: Color = look.phones
		for x: float in [-1.0, 1.0]:
			s.rod(Vector3(0.075 * x, 1.475, -0.09), Vector3(0.098 * x, 1.475, -0.125), 0.045, f.lightened(0.05), 8)
			s.rod(Vector3(0.1 * x, 1.5, -0.08), Vector3(0.105 * x, 1.52, 0.06), 0.011, f, 5)
		s.rod(Vector3(-0.105, 1.52, 0.06), Vector3(0.105, 1.52, 0.06), 0.011, f, 5)
	if look.has("vest"):
		var v: Color = look.vest
		s.box(Vector3(0, 1.3, -0.15), Vector3(0.25, 0.2, 0.035), v, Vector2(0.85, 0.9), Vector3(0.0, 0, 0))
		s.box(Vector3(0, 1.32, -0.171), Vector3(0.06, 0.05, 0.008), Color(0.98, 0.9, 0.86))       # the rabbit
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.016 * x, 1.365, -0.17), Vector3(0.016, 0.05, 0.008), Color(0.98, 0.9, 0.86), Vector2.ONE, Vector3(0, 0, -0.12 * x))
			s.box(Vector3(0.012 * x, 1.325, -0.176), Vector3(0.007, 0.009, 0.004), Color(0.2, 0.1, 0.12))
			s.box(Vector3(0.105 * x, 1.44, -0.03), Vector3(0.05, 0.02, 0.25), v.darkened(0.08), Vector2.ONE, Vector3(0.25, 0, -0.3 * x))
			s.box(Vector3(0.1 * x, 1.4, -0.148), Vector3(0.04, 0.035, 0.014), Color(0.95, 0.72, 0.25))
			s.box(Vector3(0.175 * x * wide, 1.2, 0.0), Vector3(0.03, 0.14, 0.22), v.darkened(0.1))
		for i in 4:
			s.box(Vector3(-0.105 + i * 0.07, 1.14, -0.152), Vector3(0.06, 0.1, 0.05), Color(0.4, 0.17, 0.36).lightened(0.05 * (i % 2)))
			s.box(Vector3(-0.105 + i * 0.07, 1.175, -0.18), Vector3(0.05, 0.03, 0.01), v)
		s.box(Vector3(0, 1.25, 0.128), Vector3(0.3, 0.26, 0.03), v.darkened(0.12), Vector2(0.85, 1))
		s.bone = HIPS
		s.box(Vector3(0, 1.0, -0.142), Vector3(0.055, 0.045, 0.015), Color(0.95, 0.72, 0.25))
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.18 * x * wide, 0.94, 0.05), Vector3(0.06, 0.12, 0.12), v.darkened(0.05))
		s.bone = CHEST
	if look.get("buttons", false):
		for x: float in [-1.0, 1.0]:
			for i in 4:
				s.box(Vector3(0.05 * x, 1.16 + i * 0.07, -0.185 + i * i * 0.0052 - i * 0.002), Vector3(0.017, 0.017, 0.02), Color(0.12, 0.11, 0.11))
	if look.has("waist"):                           # an apron, tied behind, and a towel in it
		var w: Color = look.waist
		s.bone = HIPS
		s.box(Vector3(0, 1.02, -0.012), Vector3(0.44, 0.06, 0.39), w.darkened(0.08), Vector2(0.97, 0.97))
		s.box(Vector3(0, 0.79, -0.205), Vector3(0.4, 0.45, 0.02), w, Vector2(0.92, 1), Vector3(0.08, 0, 0))
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.205 * x, 0.82, -0.08), Vector3(0.02, 0.38, 0.25), w.darkened(0.04), Vector2(1, 0.9))
			s.box(Vector3(0.03 * x, 0.9, 0.195), Vector3(0.035, 0.2, 0.012), w, Vector2(0.8, 1), Vector3(-0.08, 0, 0.12 * x))
		s.box(Vector3(-0.13, 0.86, -0.222), Vector3(0.09, 0.3, 0.018), Color(0.97, 0.95, 0.9), Vector2(0.9, 1), Vector3(0.06, 0, 0.05))
		s.bone = CHEST
	if look.get("tools", false):                    # a hammer that has built half this town
		s.bone = HIPS
		s.box(Vector3(0.19, 0.92, 0.0), Vector3(0.06, 0.15, 0.14), Color(0.42, 0.26, 0.14))
		s.rod(Vector3(0.215, 0.72, 0.04), Vector3(0.215, 1.0, 0.04), 0.011, Color(0.66, 0.48, 0.28), 5)
		s.box(Vector3(0.215, 1.01, 0.03), Vector3(0.03, 0.035, 0.11), Color(0.45, 0.47, 0.48))
		s.box(Vector3(-0.19, 0.92, 0.02), Vector3(0.06, 0.13, 0.12), Color(0.42, 0.26, 0.14))
		s.bone = CHEST
	if look.has("apron"):
		var a: Color = look.apron
		s.box(Vector3(0, 1.21, -0.2), Vector3(0.25, 0.32, 0.018), a, Vector2(0.75, 1), Vector3(-0.12, 0, 0))
		s.box(Vector3(0, 1.05, -0.01), Vector3(0.4, 0.045, 0.34), a.darkened(0.08))
		s.bone = HIPS
		s.box(Vector3(0, 0.86, -0.18), Vector3(0.34, 0.4, 0.02), a, Vector2(0.95, 1), Vector3(0.1, 0, 0))
	s.blood = keep * 0.4
	s.bone = CHEST
	if look.get("star", false):
		s.glow = 0.15
		s.rock(Vector3(-0.09, 1.34, -0.155), Vector3(0.06, 0.06, 0.015), Color(0.95, 0.8, 0.3))
		s.glow = 0.0
	if look.has("pack"):
		var p: Color = look.pack
		s.box(Vector3(0, 1.27, 0.215), Vector3(0.29, 0.36, 0.16), p, Vector2(0.85, 0.75))
		s.box(Vector3(0, 1.17, 0.305), Vector3(0.21, 0.14, 0.05), p.darkened(0.14), Vector2(0.9, 0.7))
		s.loft([[Vector3(-0.16, 1.485, 0.2), 0.0, 0.0, p], [Vector3(-0.155, 1.485, 0.2), 0.001, 0.001, p]], 5)
		s.at = Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(0, 1.49, 0.2))
		s.loft([[Vector3(0, -0.17, 0), 0.05, 0.05, Color(0.55, 0.47, 0.32)], [Vector3(0, 0.17, 0), 0.05, 0.05, Color(0.5, 0.42, 0.3)]], 7)
		s.at = Transform3D.IDENTITY
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.115 * x * wide, 1.31, -0.118 * wide), Vector3(0.036, 0.26, 0.014), p.darkened(0.25), Vector2.ONE, Vector3(-0.02, 0, 0.12 * x))
			s.box(Vector3(0.115 * x * wide, 1.445, 0.03), Vector3(0.036, 0.016, 0.24), p.darkened(0.25), Vector2.ONE, Vector3(0, 0, -0.3 * x))
	if look.get("sack", false):                     # nobody asks
		var k := Color(0.56, 0.45, 0.3)
		s.loft([[Vector3(0.02, 0.98, 0.24), 0.07, 0.05, k.darkened(0.15)], [Vector3(0.03, 1.05, 0.255), 0.15, 0.105, k], [Vector3(0.02, 1.2, 0.26), 0.165, 0.12, k.lightened(0.04)], [Vector3(-0.02, 1.34, 0.235), 0.115, 0.09, k],
				[Vector3(-0.07, 1.43, 0.19), 0.035, 0.035, Color(0.32, 0.22, 0.13)], [Vector3(-0.09, 1.48, 0.17), 0.055, 0.045, k.darkened(0.08)]], 7, true, true, 0.3, 0.07)
		s.box(Vector3(-0.1, 1.45, 0.06), Vector3(0.03, 0.018, 0.24), Color(0.32, 0.22, 0.13), Vector2.ONE, Vector3(0.1, 0.1, 0.3))
	s.bone = HIPS
	if look.has("rag"):
		s.box(Vector3(-0.17, 0.86, 0.06), Vector3(0.03, 0.22, 0.09), look.rag, Vector2(0.7, 0.6), Vector3(0, 0, -0.1))
		s.box(Vector3(0.19, 0.9, 0.02), Vector3(0.05, 0.14, 0.1), Color(0.4, 0.26, 0.14))
	s.blood = keep


## Transform of a joint against its parent at rest.
static func rest(i: int) -> Vector3:
	return JOINT[i] - (JOINT[PARENT[i]] if PARENT[i] >= 0 else Vector3.ZERO)


static var _skin: Skin

## Bones and mesh, ready to be posed.
static func skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	for i in NAMES.size():
		sk.add_bone(NAMES[i])
		if PARENT[i] >= 0:
			sk.set_bone_parent(i, PARENT[i])
		sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, rest(i)))
		sk.set_bone_pose_position(i, rest(i))
	return sk


static func skin() -> Skin:
	if _skin == null:
		_skin = Skin.new()
		for i in NAMES.size():
			_skin.add_bind(i, Transform3D(Basis.IDENTITY, -JOINT[i]))
	return _skin
