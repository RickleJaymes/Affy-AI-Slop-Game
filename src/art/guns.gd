## The guns: low-poly like everything else. The grip is at the origin, the barrel goes to -Z.
## Every gun comes in up to three pieces (frame, mag, bolt) so hands can take it apart.
class_name Guns

const STEEL := Color(0.38, 0.4, 0.42)
const DARK := Color(0.15, 0.15, 0.17)
const WORN := Color(0.44, 0.45, 0.46)
const WOOD := Color(0.47, 0.28, 0.15)
const TAN := Color(0.56, 0.47, 0.33)
const BRASS := Color(0.85, 0.62, 0.24)

## muzzle, fore (left hand), mag (where a magazine sits), bolt, port (where shells go in or cases come out), sight height,
## travel of the bolt, hold: 0 long, 1 pistol
const POINTS := {
	&"rattler": {"muzzle": Vector3(0, 0.055, -0.36), "fore": Vector3(0, -0.02, -0.235), "mag": Vector3(0, -0.06, -0.12), "bolt": Vector3(-0.025, 0.1, -0.1), "port": Vector3(0.03, 0.06, -0.06), "sight": 0.115, "travel": 0.06, "stock": 0.24},
	&"stitcher": {"muzzle": Vector3(0, 0.05, -0.45), "fore": Vector3(0, -0.045, -0.24), "mag": Vector3(0, -0.06, -0.14), "bolt": Vector3(0.04, 0.065, -0.1), "port": Vector3(0.03, 0.065, -0.06), "sight": 0.11, "travel": 0.08, "stock": 0.3},
	&"pump": {"muzzle": Vector3(0, 0.06, -0.74), "fore": Vector3(0, -0.005, -0.4), "mag": Vector3(0, 0.005, -0.12), "bolt": Vector3(0, 0.02, -0.4), "port": Vector3(0.03, 0.05, -0.08), "sight": 0.095, "travel": 0.13, "stock": 0.32},
	&"yardsale": {"muzzle": Vector3(0, 0.06, -0.6), "fore": Vector3(0, -0.02, -0.36), "mag": Vector3(0, -0.07, -0.16), "bolt": Vector3(-0.035, 0.075, -0.12), "port": Vector3(0.035, 0.07, -0.08), "sight": 0.13, "travel": 0.09, "stock": 0.3},
	&"deputy": {"muzzle": Vector3(0, 0.06, -0.64), "fore": Vector3(0, 0.0, -0.34), "mag": Vector3(0, -0.05, -0.14), "bolt": Vector3(0, 0.1, 0.02), "port": Vector3(0.03, 0.06, -0.08), "sight": 0.145, "travel": 0.07, "stock": 0.3},
	&"threepiece": {"muzzle": Vector3(0, 0.055, -0.5), "fore": Vector3(0, -0.02, -0.2), "mag": Vector3(0, -0.03, 0.12), "bolt": Vector3(-0.03, 0.11, -0.1), "port": Vector3(0.035, 0.07, 0.08), "sight": 0.155, "travel": 0.07, "stock": 0.28},
	&"lever": {"muzzle": Vector3(0, 0.06, -0.72), "fore": Vector3(0, 0.0, -0.36), "mag": Vector3(0.02, 0.03, -0.08), "bolt": Vector3(0, 0.08, 0.02), "port": Vector3(0.02, 0.06, -0.06), "sight": 0.11, "travel": 0.07, "stock": 0.34},
	&"goodbye": {"muzzle": Vector3(0, 0.06, -0.9), "fore": Vector3(0, -0.01, -0.34), "mag": Vector3(0, -0.03, -0.16), "bolt": Vector3(0.055, 0.06, -0.02), "port": Vector3(0.03, 0.07, -0.1), "sight": 0.145, "travel": 0.1, "stock": 0.34},
	&"baler": {"muzzle": Vector3(0, 0.06, -0.78), "fore": Vector3(0, -0.06, -0.3), "mag": Vector3(-0.02, -0.06, -0.13), "bolt": Vector3(0.045, 0.06, -0.06), "port": Vector3(0.04, 0.05, -0.12), "sight": 0.15, "travel": 0.1, "stock": 0.3},
	&"potato": {"muzzle": Vector3(0, 0.055, -0.44), "fore": Vector3(0, -0.015, -0.24), "mag": Vector3(0, 0.055, -0.05), "bolt": Vector3(0, 0.03, -0.08), "port": Vector3(0, 0.07, -0.06), "sight": 0.14, "travel": 0.0, "stock": 0.28},
	&"sixer": {"muzzle": Vector3(0, 0.075, -0.34), "fore": Vector3(-0.012, -0.03, 0.015), "mag": Vector3(0, 0.055, -0.075), "bolt": Vector3(0, 0.09, 0.03), "port": Vector3(0, 0.055, -0.07), "sight": 0.1, "travel": 0.0, "stock": 0.0, "small": true},
	&"nine": {"muzzle": Vector3(0, 0.07, -0.2), "fore": Vector3(-0.012, -0.03, 0.015), "mag": Vector3(0, -0.07, 0.012), "bolt": Vector3(0, 0.085, 0.01), "port": Vector3(0.015, 0.08, -0.05), "sight": 0.095, "travel": 0.035, "stock": 0.0, "small": true},
}

static var _made := {}


## {"frame": Mesh, "mag": Mesh or null, "bolt": Mesh or null}
static func parts(id: StringName) -> Dictionary:
	if not _made.has(id):
		var out := {}
		for part: String in ["frame", "mag", "bolt"]:
			var s := Shape.new(hash(id) + part.length())
			s.shade = 0.045
			(Guns as GDScript).call("_" + String(id), s, part)
			out[part] = null if s.v.is_empty() else s.commit()
		_made[id] = out
	return _made[id]


## One piece, for tables and hands that don't shoot.
static func whole(id: StringName) -> ArrayMesh:
	var key := "w_" + String(id)
	if not _made.has(key):
		var s := Shape.new(hash(id))
		s.shade = 0.045
		for part: String in ["frame", "mag", "bolt"]:
			(Guns as GDScript).call("_" + String(id), s, part)
		_made[key] = s.commit()
	return _made[key]


## Something screwed onto it, in the gun's own place.
static func part(id: StringName, what: StringName) -> ArrayMesh:
	var key := "p_%s_%s" % [id, what]
	if not _made.has(key):
		var s := Shape.new(hash(key))
		var at: Dictionary = POINTS[id]
		var m: Vector3 = at.muzzle
		var fat := 0.03 if id in [&"pump", &"yardsale", &"potato"] else 0.019
		match what:
			&"long":
				s.rod(m + Vector3(0, 0, 0.03), m - Vector3(0, 0, 0.17), fat, DARK, 8)
				s.rod(m - Vector3(0, 0, 0.13), m - Vector3(0, 0, 0.16), fat * 1.3, STEEL, 8)
			&"choke":
				s.rod(m + Vector3(0, 0, 0.03), m - Vector3(0, 0, 0.07), fat * 1.5, STEEL, 8)
				for i in 3:
					s.rod(m - Vector3(0, 0, 0.005 + i * 0.022), m - Vector3(0, 0, 0.014 + i * 0.022), fat * 1.66, DARK, 8)
			&"brake":
				s.box(m - Vector3(0, 0, 0.035), Vector3(fat * 3.2, fat * 2.6, 0.1), DARK)
				for i in 2:
					s.box(m - Vector3(0, 0, 0.015 + i * 0.038), Vector3(fat * 3.5, fat * 1.4, 0.016), Color(0.55, 0.3, 0.18))
			&"dot":
				var y: float = at.sight
				s.box(Vector3(0, y, -0.06), Vector3(0.036, 0.014, 0.07), DARK)
				for x: float in [-0.02, 0.02]:
					s.box(Vector3(x, y + 0.026, -0.075), Vector3(0.005, 0.045, 0.02), DARK)
				s.box(Vector3(0, y + 0.05, -0.075), Vector3(0.045, 0.005, 0.02), DARK)
				s.glow = 1.6
				s.box(Vector3(0, y + 0.026, -0.075), Vector3(0.006, 0.006, 0.004), Color(1.0, 0.15, 0.1))
				s.glow = 0.0
			&"scope":
				var y: float = at.sight + 0.032
				for z: float in [-0.02, -0.12]:
					s.box(Vector3(0, y - 0.022, z), Vector3(0.016, 0.03, 0.018), STEEL)
				s.rod(Vector3(0, y, 0.05), Vector3(0, y, -0.17), 0.016, DARK, 8)
				s.rod(Vector3(0, y, -0.14), Vector3(0, y, -0.21), 0.026, DARK, 8)
				s.rod(Vector3(0, y, 0.03), Vector3(0, y, 0.08), 0.021, DARK, 8)
			&"big", &"pull":                       # tape round the magazine, or a loop to pull it by
				var g: Vector3 = at.mag
				if what == &"big":
					s.box(g + Vector3(0.026, -0.05, 0.0), Vector3(0.026, 0.13, 0.05), DARK)
					s.box(g + Vector3(0.01, -0.03, 0.0), Vector3(0.07, 0.022, 0.06), Color(0.72, 0.7, 0.62))
				else:
					s.box(g + Vector3(0, -0.1, 0.0), Vector3(0.012, 0.05, 0.034), Color(0.95, 0.5, 0.15))
		_made[key] = s.commit()
	return _made[key]


static func _grip(s: Shape, c: Color, tall := 0.13) -> void:
	s.box(Vector3(0, -0.035, 0.02), Vector3(0.036, tall, 0.052), c, Vector2(1, 0.9), Vector3(0.28, 0, 0))


static func _guard(s: Shape) -> void:
	s.box(Vector3(0, -0.005, -0.075), Vector3(0.012, 0.008, 0.07), DARK)
	s.box(Vector3(0, 0.012, -0.108), Vector3(0.012, 0.035, 0.008), DARK)
	s.box(Vector3(0, 0.015, -0.055), Vector3(0.008, 0.03, 0.008), WORN, Vector2.ONE, Vector3(-0.3, 0, 0))


static func _barrel(s: Shape, y: float, from: float, to: float, r: float, c := STEEL) -> void:
	s.rod(Vector3(0, y, from), Vector3(0, y, to), r, c, 8)
	s.rod(Vector3(0, y, to + 0.002), Vector3(0, y, to - 0.001), r * 0.6, Color(0.02, 0.02, 0.02), 6)


## A little metal machine pistol somebody painted green once.
static func _rattler(s: Shape, part: String) -> void:
	var green := Color(0.27, 0.34, 0.24)
	match part:
		"frame":
			_grip(s, DARK)
			_guard(s)
			s.box(Vector3(0, 0.055, -0.08), Vector3(0.046, 0.06, 0.27), green, Vector2(0.86, 0.98))
			s.box(Vector3(0, 0.02, -0.12), Vector3(0.036, 0.05, 0.05), green.darkened(0.2))
			s.box(Vector3(0, 0.01, -0.235), Vector3(0.032, 0.075, 0.035), DARK, Vector2(1, 1), Vector3(-0.15, 0, 0))
			_barrel(s, 0.055, -0.2, -0.36, 0.014)
			s.rod(Vector3(0, 0.055, -0.215), Vector3(0, 0.055, -0.3), 0.02, green.darkened(0.3), 7)
			s.box(Vector3(0, 0.1, -0.2), Vector3(0.008, 0.026, 0.012), DARK)
			s.box(Vector3(0, 0.1, 0.03), Vector3(0.026, 0.022, 0.012), DARK)
			for y: float in [0.072, 0.04]:                       # wire stock
				s.rod(Vector3(0, y, 0.05), Vector3(0, y - 0.01, 0.23), 0.006, STEEL, 5)
			s.box(Vector3(0, 0.03, 0.235), Vector3(0.02, 0.1, 0.012), DARK)
			s.box(Vector3(-0.0245, 0.055, -0.03), Vector3(0.002, 0.02, 0.09), Color(0.86, 0.78, 0.6))       # tape with a name on it
		"mag":
			s.box(Vector3(0, -0.075, -0.125), Vector3(0.024, 0.17, 0.038), STEEL, Vector2.ONE, Vector3(-0.1, 0, 0))
			s.box(Vector3(0, -0.16, -0.134), Vector3(0.028, 0.012, 0.043), DARK, Vector2.ONE, Vector3(-0.1, 0, 0))
		"bolt":
			s.box(Vector3(-0.026, 0.085, -0.1), Vector3(0.022, 0.012, 0.018), WORN)


static func _stitcher(s: Shape, part: String) -> void:
	match part:
		"frame":
			_grip(s, WOOD)
			_guard(s)
			s.box(Vector3(0, 0.055, -0.07), Vector3(0.05, 0.062, 0.28), STEEL, Vector2(0.8, 1))
			_barrel(s, 0.055, -0.2, -0.45, 0.014)
			for i in 6:                                           # fins
				s.rod(Vector3(0, 0.055, -0.225 - i * 0.022), Vector3(0, 0.055, -0.233 - i * 0.022), 0.024, STEEL.lightened(0.08), 8)
			s.box(Vector3(0, 0.055, -0.44), Vector3(0.034, 0.04, 0.035), DARK)
			s.box(Vector3(0, 0.005, -0.24), Vector3(0.034, 0.1, 0.045), WOOD, Vector2(0.9, 0.85), Vector3(-0.18, 0, 0))
			s.extrude([[0.05, 0.08], [0.3, 0.055], [0.31, -0.06], [0.26, -0.05], [0.07, 0.02]], 0.038, WOOD)
			s.box(Vector3(0, 0.0, 0.31), Vector3(0.042, 0.12, 0.01), DARK)
			s.box(Vector3(0, 0.1, -0.43), Vector3(0.007, 0.03, 0.01), DARK)
			s.box(Vector3(0, 0.098, 0.04), Vector3(0.028, 0.025, 0.012), DARK)
		"mag":
			s.box(Vector3(0, -0.085, -0.14), Vector3(0.024, 0.2, 0.034), DARK.lightened(0.06))
			for i in 3:
				s.box(Vector3(0.013, -0.05 - i * 0.045, -0.14), Vector3(0.003, 0.01, 0.022), WORN)
		"bolt":
			s.box(Vector3(0.036, 0.065, -0.1), Vector3(0.034, 0.012, 0.014), WORN)


static func _pump(s: Shape, part: String) -> void:
	match part:
		"frame":
			s.extrude([[-0.02, 0.06], [0.06, 0.045], [0.32, 0.01], [0.33, -0.12], [0.28, -0.11], [0.06, -0.03], [0.0, -0.08], [-0.03, -0.07]], 0.04, WOOD)
			s.box(Vector3(0, -0.055, 0.33), Vector3(0.043, 0.14, 0.014), Color(0.5, 0.12, 0.09))
			_guard(s)
			s.box(Vector3(0, 0.05, -0.1), Vector3(0.046, 0.07, 0.2), STEEL, Vector2(0.85, 1))
			_barrel(s, 0.062, -0.2, -0.74, 0.016)
			s.rod(Vector3(0, 0.025, -0.2), Vector3(0, 0.025, -0.62), 0.014, STEEL.darkened(0.15), 7)
			s.box(Vector3(0, 0.045, -0.6), Vector3(0.022, 0.05, 0.02), DARK)
			s.box(Vector3(0, 0.084, -0.725), Vector3(0.008, 0.012, 0.01), BRASS)
			for i in 4:                                              # spare shells on the side
				s.rod(Vector3(-0.034, 0.02, -0.05 - i * 0.032), Vector3(-0.034, 0.07, -0.05 - i * 0.032), 0.011, Color(0.7, 0.13, 0.1), 6)
				s.rod(Vector3(-0.034, 0.012, -0.05 - i * 0.032), Vector3(-0.034, 0.025, -0.05 - i * 0.032), 0.0115, BRASS, 6)
		"bolt":
			s.rod(Vector3(0, 0.022, -0.33), Vector3(0, 0.022, -0.47), 0.026, WOOD.darkened(0.1), 8)
			for i in 5:
				s.rod(Vector3(0, 0.022, -0.345 - i * 0.026), Vector3(0, 0.022, -0.353 - i * 0.026), 0.0285, WOOD.darkened(0.35), 8)


static func _yardsale(s: Shape, part: String) -> void:
	var c := Color(0.5, 0.27, 0.16)
	match part:
		"frame":
			_grip(s, DARK)
			_guard(s)
			s.box(Vector3(0, 0.06, -0.1), Vector3(0.06, 0.075, 0.34), c, Vector2(0.86, 0.99))
			s.box(Vector3(0, 0.025, -0.36), Vector3(0.056, 0.07, 0.2), DARK.lightened(0.04), Vector2(0.9, 1))
			_barrel(s, 0.062, -0.3, -0.6, 0.02)
			for i in 3:
				s.box(Vector3(0, 0.062, -0.5 - i * 0.03), Vector3(0.05, 0.006, 0.012), WORN)
			s.box(Vector3(0, 0.055, 0.17), Vector3(0.04, 0.06, 0.2), c.darkened(0.2), Vector2(0.9, 1))
			s.box(Vector3(0, 0.02, 0.285), Vector3(0.048, 0.15, 0.03), DARK)
			s.box(Vector3(0, 0.115, -0.08), Vector3(0.016, 0.03, 0.2), DARK)                     # carrying handle, sights on top
			s.box(Vector3(0.0315, 0.07, 0.0), Vector3(0.002, 0.04, 0.09), Color(0.95, 0.85, 0.3))       # the price tag
		"mag":
			s.disc(Vector3(0, -0.085, -0.16), 0.085, 0.06, DARK.lightened(0.05), 11, STEEL)
			s.box(Vector3(0, -0.005, -0.16), Vector3(0.045, 0.05, 0.06), STEEL)
		"bolt":
			s.box(Vector3(-0.04, 0.078, -0.12), Vector3(0.03, 0.014, 0.018), WORN)


static func _deputy(s: Shape, part: String) -> void:
	match part:
		"frame":
			_grip(s, DARK)
			_guard(s)
			s.box(Vector3(0, 0.03, -0.06), Vector3(0.042, 0.05, 0.2), TAN.darkened(0.12))
			s.box(Vector3(0, 0.07, -0.07), Vector3(0.044, 0.045, 0.25), TAN)
			s.box(Vector3(0, 0.055, -0.33), Vector3(0.05, 0.062, 0.26), TAN.darkened(0.22), Vector2(0.8, 1))
			for i in 5:
				s.box(Vector3(0, 0.055, -0.24 - i * 0.045), Vector3(0.054, 0.02, 0.018), DARK)
			_barrel(s, 0.06, -0.45, -0.64, 0.012)
			s.rod(Vector3(0, 0.06, -0.6), Vector3(0, 0.06, -0.645), 0.018, DARK, 7)
			s.box(Vector3(0, 0.1, -0.44), Vector3(0.008, 0.05, 0.02), DARK, Vector2(1, 0.5))
			s.box(Vector3(0, 0.1, -0.03), Vector3(0.024, 0.016, 0.16), DARK)
			s.box(Vector3(0, 0.125, -0.04), Vector3(0.036, 0.04, 0.05), DARK)                     # a red dot somebody glued on
			s.glow = 1.2
			s.box(Vector3(0, 0.145, -0.066), Vector3(0.006, 0.006, 0.002), Color(1.0, 0.2, 0.15))
			s.glow = 0.0
			s.rod(Vector3(0, 0.06, 0.05), Vector3(0, 0.06, 0.2), 0.017, DARK, 7)
			s.extrude([[0.12, 0.09], [0.3, 0.085], [0.31, -0.05], [0.26, -0.04], [0.14, 0.03]], 0.036, TAN.darkened(0.12))
			s.box(Vector3(0, 0.02, 0.31), Vector3(0.04, 0.13, 0.012), DARK)
			s.rock(Vector3(-0.022, 0.07, -0.02), Vector3(0.006, 0.03, 0.03), BRASS)               # a badge
		"mag":
			s.box(Vector3(0, -0.04, -0.14), Vector3(0.026, 0.1, 0.055), DARK.lightened(0.05), Vector2.ONE, Vector3(-0.08, 0, 0))
			s.box(Vector3(0, -0.108, -0.153), Vector3(0.026, 0.085, 0.055), DARK.lightened(0.05), Vector2.ONE, Vector3(-0.24, 0, 0))
			s.box(Vector3(0, -0.14, -0.161), Vector3(0.028, 0.02, 0.058), Color(0.55, 0.5, 0.4), Vector2.ONE, Vector3(-0.24, 0, 0))
		"bolt":
			s.box(Vector3(0, 0.098, 0.045), Vector3(0.036, 0.012, 0.022), WORN)


static func _threepiece(s: Shape, part: String) -> void:             ## magazine behind the grip
	var c := Color(0.2, 0.27, 0.36)
	match part:
		"frame":
			_grip(s, DARK)
			_guard(s)
			s.extrude([[-0.28, 0.025], [-0.28, 0.1], [0.1, 0.115], [0.28, 0.1], [0.285, -0.05], [0.18, -0.03], [0.03, 0.03]], 0.05, c, 0.0, 0.006, 0.09)
			s.box(Vector3(0, 0.02, 0.288), Vector3(0.045, 0.15, 0.014), DARK)
			s.box(Vector3(0, 0.0, -0.2), Vector3(0.036, 0.04, 0.14), c.darkened(0.3))
			_barrel(s, 0.06, -0.27, -0.5, 0.013)
			s.rod(Vector3(0, 0.06, -0.455), Vector3(0, 0.06, -0.5), 0.019, DARK, 7)
			s.rod(Vector3(0, 0.148, -0.1), Vector3(0, 0.148, 0.06), 0.02, DARK, 8)
			s.box(Vector3(0, 0.125, -0.02), Vector3(0.014, 0.03, 0.05), DARK)
			s.box(Vector3(0.026, 0.06, 0.16), Vector3(0.002, 0.03, 0.1), Color(0.92, 0.9, 0.85))
			for i in 3:
				s.box(Vector3(0.0275, 0.06, 0.13 + i * 0.03), Vector3(0.002, 0.02, 0.012), Color(0.75, 0.15, 0.12))
		"mag":
			s.box(Vector3(0, -0.05, 0.12), Vector3(0.028, 0.15, 0.06), DARK.lightened(0.06), Vector2.ONE, Vector3(-0.12, 0, 0))
		"bolt":
			s.box(Vector3(-0.032, 0.1, -0.1), Vector3(0.026, 0.012, 0.018), WORN)


static func _lever(s: Shape, part: String) -> void:
	match part:
		"frame":
			s.extrude([[-0.02, 0.055], [0.07, 0.03], [0.34, 0.0], [0.345, -0.125], [0.29, -0.12], [0.09, -0.06], [0.03, -0.075], [-0.02, -0.02]], 0.038, WOOD.lightened(0.04))
			s.box(Vector3(0, -0.062, 0.345), Vector3(0.04, 0.13, 0.01), BRASS.darkened(0.25))
			s.box(Vector3(0, 0.045, -0.08), Vector3(0.04, 0.075, 0.19), BRASS.darkened(0.12), Vector2(0.8, 1))
			_barrel(s, 0.065, -0.17, -0.72, 0.014)
			s.rod(Vector3(0, 0.032, -0.17), Vector3(0, 0.032, -0.66), 0.012, STEEL.darkened(0.1), 7)
			s.box(Vector3(0, 0.035, -0.32), Vector3(0.04, 0.05, 0.28), WOOD, Vector2(0.8, 1))
			s.box(Vector3(0, 0.045, -0.475), Vector3(0.042, 0.055, 0.02), BRASS.darkened(0.2))
			s.box(Vector3(0, 0.09, -0.7), Vector3(0.006, 0.022, 0.014), BRASS)
			s.box(Vector3(0, 0.088, -0.14), Vector3(0.026, 0.016, 0.012), DARK)
			s.rod(Vector3(0, -0.01, -0.1), Vector3(0, -0.05, -0.05), 0.006, STEEL, 5)
			s.rod(Vector3(0, -0.05, -0.05), Vector3(0, -0.09, 0.03), 0.006, STEEL, 5)
			s.rod(Vector3(0, -0.09, 0.03), Vector3(0, -0.06, 0.06), 0.006, STEEL, 5)
		"bolt":
			s.box(Vector3(0, 0.083, 0.005), Vector3(0.018, 0.016, 0.06), WORN)


static func _goodbye(s: Shape, part: String) -> void:
	var c := Color(0.22, 0.24, 0.2)
	match part:
		"frame":
			s.extrude([[-0.45, 0.045], [-0.45, 0.005], [-0.06, -0.01], [-0.02, -0.1], [0.05, -0.1], [0.08, -0.02], [0.3, -0.05], [0.34, -0.06], [0.34, 0.075], [0.12, 0.08], [0.06, 0.05]], 0.044, c)
			s.box(Vector3(0, 0.01, 0.345), Vector3(0.046, 0.135, 0.014), DARK)
			s.box(Vector3(0, 0.085, 0.22), Vector3(0.036, 0.03, 0.12), Color(0.5, 0.42, 0.3))
			_guard(s)
			s.box(Vector3(0, 0.065, -0.1), Vector3(0.038, 0.04, 0.24), STEEL)
			_barrel(s, 0.065, -0.2, -0.86, 0.014)
			s.box(Vector3(0, 0.065, -0.87), Vector3(0.05, 0.034, 0.07), DARK)
			s.rod(Vector3(0, 0.135, -0.2), Vector3(0, 0.135, 0.06), 0.017, DARK, 8)
			s.rod(Vector3(0, 0.135, -0.2), Vector3(0, 0.135, -0.27), 0.028, DARK, 8)
			s.rod(Vector3(0, 0.135, 0.04), Vector3(0, 0.135, 0.09), 0.024, DARK, 8)
			s.rod(Vector3(0, 0.135, -0.271), Vector3(0, 0.135, -0.272), 0.023, Color(0.25, 0.35, 0.5), 8)
			for z: float in [-0.14, 0.0]:
				s.box(Vector3(0, 0.1, z), Vector3(0.014, 0.04, 0.02), DARK)
			for x: float in [-1.0, 1.0]:
				s.rod(Vector3(0.016 * x, 0.02, -0.42), Vector3(0.03 * x, 0.015, -0.24), 0.007, WORN, 5)
			for i in 6:                                               # one notch for each goodbye
				s.box(Vector3(-0.0225, 0.0, 0.15 + i * 0.016), Vector3(0.002, 0.03, 0.005), Color(0.75, 0.72, 0.62))
		"mag":
			s.box(Vector3(0, -0.03, -0.16), Vector3(0.028, 0.06, 0.08), DARK)
		"bolt":
			s.rod(Vector3(0.015, 0.07, -0.02), Vector3(0.055, 0.055, -0.01), 0.006, WORN, 5)
			s.rock(Vector3(0.06, 0.052, -0.01), Vector3(0.022, 0.022, 0.022), WORN)


static func _baler(s: Shape, part: String) -> void:
	var c := Color(0.33, 0.36, 0.26)
	match part:
		"frame":
			_grip(s, DARK)
			_guard(s)
			s.box(Vector3(0, 0.055, -0.1), Vector3(0.07, 0.085, 0.38), c, Vector2(0.85, 1))
			s.box(Vector3(0, 0.105, -0.1), Vector3(0.05, 0.02, 0.2), c.darkened(0.25))
			_barrel(s, 0.062, -0.28, -0.78, 0.017)
			s.rod(Vector3(0, 0.062, -0.3), Vector3(0, 0.062, -0.56), 0.028, STEEL, 8)
			for i in 6:
				s.box(Vector3(0, 0.062, -0.33 - i * 0.04), Vector3(0.06, 0.012, 0.016), DARK)
			s.rod(Vector3(0, 0.062, -0.72), Vector3(0, 0.062, -0.785), 0.024, DARK, 7)
			s.box(Vector3(0, -0.005, -0.3), Vector3(0.03, 0.1, 0.04), DARK, Vector2.ONE, Vector3(-0.2, 0, 0))
			s.box(Vector3(0, 0.155, -0.14), Vector3(0.02, 0.016, 0.16), DARK)
			for z: float in [-0.21, -0.07]:
				s.box(Vector3(0, 0.13, z), Vector3(0.016, 0.05, 0.014), DARK)
			s.extrude([[0.08, 0.09], [0.3, 0.09], [0.31, -0.06], [0.25, -0.05], [0.1, 0.02]], 0.045, c.darkened(0.15))
			for x: float in [-1.0, 1.0]:
				s.rod(Vector3(0.02 * x, 0.03, -0.62), Vector3(0.045 * x, 0.01, -0.4), 0.008, WORN, 5)
			for i in 5:                                               # the belt
				s.rod(Vector3(-0.04 - i * 0.004, 0.055 - i * 0.02, -0.15), Vector3(-0.04 - i * 0.004, 0.055 - i * 0.02, -0.11), 0.007, BRASS, 5)
		"mag":
			s.box(Vector3(-0.035, -0.07, -0.13), Vector3(0.1, 0.12, 0.13), Color(0.36, 0.4, 0.28))
			s.box(Vector3(-0.035, -0.005, -0.13), Vector3(0.104, 0.014, 0.134), Color(0.28, 0.31, 0.22))
			s.box(Vector3(-0.087, -0.07, -0.13), Vector3(0.002, 0.05, 0.08), Color(0.85, 0.75, 0.3))
		"bolt":
			s.box(Vector3(0.05, 0.06, -0.06), Vector3(0.04, 0.014, 0.02), WORN)


## Plumbing, mostly.
static func _potato(s: Shape, part: String) -> void:
	match part:
		"frame":
			_grip(s, WOOD)
			_guard(s)
			s.box(Vector3(0, 0.03, -0.02), Vector3(0.046, 0.06, 0.13), STEEL)
			s.extrude([[0.04, 0.06], [0.26, 0.03], [0.28, -0.1], [0.22, -0.09], [0.05, 0.0]], 0.04, WOOD)
			s.box(Vector3(0, -0.035, 0.282), Vector3(0.044, 0.14, 0.012), Color(0.15, 0.13, 0.12))
		"bolt":                                                       # the barrel, hinged at the front of the frame
			s.rod(Vector3(0, 0.055, -0.06), Vector3(0, 0.055, -0.44), 0.036, Color(0.5, 0.33, 0.16), 9)
			s.rod(Vector3(0, 0.055, -0.439), Vector3(0, 0.055, -0.4405), 0.028, Color(0.02, 0.02, 0.02), 9)
			for z: float in [-0.08, -0.25, -0.42]:
				s.rod(Vector3(0, 0.055, z + 0.014), Vector3(0, 0.055, z - 0.014), 0.042, WORN, 9)
			s.box(Vector3(0, 0.01, -0.24), Vector3(0.05, 0.035, 0.15), WOOD)
			s.box(Vector3(0, 0.115, -0.3), Vector3(0.03, 0.05, 0.006), STEEL, Vector2(1.0, 1))
		"mag":
			s.rod(Vector3(0, 0.055, -0.055), Vector3(0, 0.055, -0.13), 0.025, Color(0.8, 0.66, 0.2), 8)


static func _sixer(s: Shape, part: String) -> void:
	match part:
		"frame":
			s.extrude([[0.0, 0.03], [0.03, 0.05], [0.075, -0.07], [0.02, -0.085], [-0.005, -0.02]], 0.036, WOOD.darkened(0.15), 0.0, 0.0)
			_guard(s)
			s.box(Vector3(0, 0.088, -0.075), Vector3(0.022, 0.014, 0.11), STEEL.lightened(0.1))
			s.box(Vector3(0, 0.028, -0.07), Vector3(0.026, 0.02, 0.1), STEEL.lightened(0.1))
			s.box(Vector3(0, 0.06, -0.005), Vector3(0.03, 0.06, 0.03), STEEL.lightened(0.1))
			_barrel(s, 0.075, -0.12, -0.34, 0.014, STEEL.lightened(0.12))
			s.box(Vector3(0, 0.052, -0.2), Vector3(0.014, 0.022, 0.15), STEEL.lightened(0.05))
			s.box(Vector3(0, 0.098, -0.325), Vector3(0.006, 0.02, 0.02), Color(0.9, 0.25, 0.15), Vector2(1, 0.4))
			s.box(Vector3(0, 0.1, 0.022), Vector3(0.01, 0.03, 0.014), STEEL, Vector2.ONE, Vector3(-0.5, 0, 0))
		"mag":
			s.rod(Vector3(0, 0.057, -0.03), Vector3(0, 0.057, -0.115), 0.03, STEEL, 8)
			for i in 6:
				var a := TAU * i / 6.0
				s.rod(Vector3(cos(a) * 0.019, 0.057 + sin(a) * 0.019, -0.026), Vector3(cos(a) * 0.019, 0.057 + sin(a) * 0.019, -0.03), 0.0075, BRASS, 5)


static func _nine(s: Shape, part: String) -> void:
	match part:
		"frame":
			s.box(Vector3(0, -0.02, 0.018), Vector3(0.032, 0.13, 0.05), DARK.lightened(0.07), Vector2(1, 0.95), Vector3(0.22, 0, 0))
			_guard(s)
			s.box(Vector3(0, 0.05, -0.06), Vector3(0.03, 0.03, 0.19), DARK.lightened(0.07))
			_barrel(s, 0.075, -0.1, -0.198, 0.009, WORN)
		"mag":
			s.box(Vector3(0, -0.075, 0.03), Vector3(0.022, 0.07, 0.036), STEEL, Vector2.ONE, Vector3(0.22, 0, 0))
			s.box(Vector3(0, -0.09, 0.034), Vector3(0.034, 0.012, 0.054), DARK, Vector2.ONE, Vector3(0.22, 0, 0))
		"bolt":
			s.box(Vector3(0, 0.08, -0.06), Vector3(0.032, 0.034, 0.2), STEEL, Vector2(0.85, 1))
			for i in 4:
				s.box(Vector3(0, 0.08, 0.008 + i * 0.009), Vector3(0.034, 0.026, 0.003), DARK)
			s.box(Vector3(0, 0.101, -0.15), Vector3(0.005, 0.01, 0.01), Color(0.95, 0.9, 0.8))
