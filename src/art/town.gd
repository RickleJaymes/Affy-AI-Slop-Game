## More things, for towns: motels, laundromats, diners, roads that were closed in a hurry. Same kit as Props; the front looks to -Z.
class_name Town

const ALL := ["washer", "dryer", "vending", "tv", "booth", "dstool", "toilet", "sink", "porta", "jersey", "sandbags", "twall", "semi", "cooler", "lounger", "ac", "cot",
	"cart", "fuel_can", "gas_bottle", "possum", "breaker", "fridge", "boxes", "tires", "sawhorse", "gurney", "parasol", "news_box", "ice_box", "nightstand", "motel_bed", "fan", "desk", "file_box", "bin", "drip", "sat_dish", "grill", "menu", "shelf_soap"]
const DARK := Color(0.13, 0.13, 0.14)
const STEEL := Color(0.5, 0.52, 0.54)
const RUST := Color(0.5, 0.27, 0.14)
const WOOD := Color(0.48, 0.34, 0.21)
const PAPER := Color(0.9, 0.87, 0.77)
const CONCRETE := Color(0.56, 0.55, 0.52)


static func washer(s: Shape, k: int) -> void:
	var c: Color = [Color(0.86, 0.86, 0.82), Color(0.78, 0.72, 0.5), Color(0.55, 0.68, 0.64)][k % 3]
	s.box(Vector3(0, 0.5, 0), Vector3(0.72, 1.0, 0.72), c)
	s.box(Vector3(0, 1.06, 0.24), Vector3(0.72, 0.16, 0.22), c.darkened(0.12))
	s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.5, -0.36))
	s.disc(Vector3.ZERO, 0.25, 0.05, STEEL, 12)
	s.disc(Vector3(0.02, 0, 0), 0.19, 0.06, Color(0.16, 0.2, 0.24), 12)
	s.at = Transform3D.IDENTITY
	s.box(Vector3(-0.22, 1.07, 0.12), Vector3(0.1, 0.07, 0.03), DARK)
	s.box(Vector3(0.2, 1.07, 0.12), Vector3(0.07, 0.07, 0.03), Color(0.8, 0.3, 0.2))
	s.box(Vector3(0, 0.03, -0.01), Vector3(0.74, 0.06, 0.74), DARK)
	if k % 3 == 1:                                  # left open, somebody's wash half out of it
		s.box(Vector3(0.28, 0.5, -0.52), Vector3(0.03, 0.44, 0.4), STEEL)
		s.box(Vector3(-0.02, 0.3, -0.46), Vector3(0.2, 0.34, 0.16), Color(0.65, 0.25, 0.25), Vector2(0.6, 0.6), Vector3(0.5, 0.2, 0))
		s.box(Vector3(0.02, 0.07, -0.6), Vector3(0.44, 0.1, 0.3), Color(0.35, 0.42, 0.6), Vector2(0.7, 0.6), Vector3(0, 0.5, 0))


static func dryer(s: Shape, k: int) -> void:
	var c := Color(0.84, 0.83, 0.78)
	s.box(Vector3(0, 1.02, 0), Vector3(0.82, 2.04, 0.8), c)
	s.box(Vector3(0, 2.1, 0), Vector3(0.84, 0.14, 0.84), Color(0.75, 0.32, 0.22))
	for i in 2:
		s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.52 + i * 0.98, -0.4))
		s.disc(Vector3.ZERO, 0.33, 0.05, STEEL, 12)
		s.disc(Vector3(0.02, 0, 0), 0.26, 0.06, Color(0.1, 0.11, 0.13) if (k + i) % 4 else Color(0.5, 0.3, 0.3), 12)
		s.at = Transform3D.IDENTITY
		s.box(Vector3(0.28, 0.95 + i * 0.98, -0.41), Vector3(0.14, 0.05, 0.03), DARK)


static func vending(s: Shape, k: int) -> void:
	var c: Color = [Color(0.7, 0.14, 0.12), Color(0.14, 0.32, 0.52), Color(0.2, 0.2, 0.22)][k % 3]
	s.box(Vector3(0, 0.98, 0), Vector3(1.0, 1.96, 0.82), c)
	s.box(Vector3(0, 0.05, 0), Vector3(0.94, 0.1, 0.78), DARK)
	s.glow = 1.0 if k % 3 < 2 else 0.0
	s.box(Vector3(-0.12, 1.2, -0.42), Vector3(0.66, 1.2, 0.02), (Color(0.95, 0.9, 0.72) if k % 3 == 0 else Color(0.5, 0.78, 0.9)) if k % 3 < 2 else DARK)
	s.glow = 0.0
	for y in 4:
		for x in 4:
			if s.rand(0, 1) < 0.66:
				s.box(Vector3(-0.35 + x * 0.16, 0.76 + y * 0.28, -0.44), Vector3(0.09, 0.17, 0.04), s.pick([Color(0.8, 0.2, 0.15), Color(0.9, 0.7, 0.2), Color(0.25, 0.5, 0.3), Color(0.85, 0.85, 0.8)]))
	s.box(Vector3(0.36, 1.25, -0.42), Vector3(0.18, 0.34, 0.03), DARK)
	s.box(Vector3(-0.1, 0.34, -0.42), Vector3(0.6, 0.2, 0.03), DARK)


static func tv(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.25, 0), Vector3(0.66, 0.5, 0.46), Color(0.22, 0.17, 0.13), Vector2(0.96, 0.9))
	s.glow = 0.9 if k else 0.0
	s.box(Vector3(-0.07, 0.27, -0.23), Vector3(0.44, 0.35, 0.03), Color(0.55, 0.72, 0.85) if k else Color(0.1, 0.12, 0.12))
	s.glow = 0.0
	for x: float in [-1.0, 1.0]:
		s.rod(Vector3(0, 0.5, 0), Vector3(0.25 * x, 0.85, 0.05), 0.008, STEEL, 3)
	for y: float in [0.34, 0.24]:
		s.box(Vector3(0.23, y, -0.24), Vector3(0.05, 0.05, 0.03), STEEL)


static func booth(s: Shape, k: int) -> void:                    ## a table with a bench on either side, 2.1 m along z, the wall end at +x
	var red: Color = [Color(0.66, 0.16, 0.14), Color(0.16, 0.42, 0.42)][k % 2]
	for z: float in [-1.0, 1.0]:
		s.box(Vector3(0, 0.24, 0.8 * z), Vector3(1.25, 0.48, 0.5), red.darkened(0.25))
		s.box(Vector3(0, 0.5, 0.8 * z), Vector3(1.27, 0.1, 0.54), red)
		s.box(Vector3(0, 0.82, 1.03 * z), Vector3(1.27, 0.62, 0.12), red)
		s.box(Vector3(0, 1.15, 1.03 * z), Vector3(1.3, 0.05, 0.15), STEEL)
	s.box(Vector3(0.05, 0.76, 0), Vector3(1.2, 0.05, 0.72), Color(0.86, 0.84, 0.78))
	s.box(Vector3(0.05, 0.755, 0), Vector3(1.23, 0.035, 0.75), STEEL)
	s.box(Vector3(0.05, 0.38, 0), Vector3(0.1, 0.74, 0.1), STEEL.darkened(0.3))
	s.box(Vector3(0.5, 0.86, 0.05), Vector3(0.14, 0.16, 0.1), Color(0.8, 0.78, 0.72))
	s.box(Vector3(0.48, 0.87, -0.16), Vector3(0.05, 0.16, 0.05), Color(0.75, 0.12, 0.1))
	if k % 3 != 2:
		s.loft([[Vector3(-0.2, 0.79, 0.15), 0.13, 0.13, PAPER], [Vector3(-0.2, 0.81, 0.15), 0.15, 0.15, PAPER]], 9)
		s.box(Vector3(-0.2, 0.82, 0.15), Vector3(0.12, 0.05, 0.1), Color(0.45, 0.3, 0.16), Vector2(0.7, 0.7), Vector3(0, 0.6, 0))


static func dstool(s: Shape, k: int) -> void:
	s.loft([[Vector3(0, 0, 0), 0.17, 0.17, STEEL], [Vector3(0, 0.05, 0), 0.05, 0.05, STEEL], [Vector3(0, 0.66, 0), 0.05, 0.05, STEEL], [Vector3(0, 0.68, 0), 0.19, 0.19, [Color(0.66, 0.16, 0.14), Color(0.16, 0.42, 0.42)][k % 2]], [Vector3(0, 0.77, 0), 0.19, 0.19, STEEL]], 9)


static func toilet(s: Shape, _k: int) -> void:
	var w := Color(0.88, 0.87, 0.82)
	s.loft([[Vector3(0, 0, -0.02), 0.14, 0.2, w], [Vector3(0, 0.2, -0.05), 0.13, 0.18, w], [Vector3(0, 0.4, -0.1), 0.2, 0.27, w]], 9)
	s.box(Vector3(0, 0.43, -0.08), Vector3(0.4, 0.04, 0.5), w.darkened(0.15))
	s.box(Vector3(0, 0.62, 0.22), Vector3(0.44, 0.42, 0.18), w)
	s.box(Vector3(0, 0.85, 0.22), Vector3(0.48, 0.05, 0.21), w)


static func sink(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.42, 0.05), Vector3(0.8 if k else 0.5, 0.84, 0.46), [Color(0.55, 0.4, 0.26), Color(0.7, 0.72, 0.72)][k % 2])
	s.box(Vector3(0, 0.86, 0.02), Vector3(0.88 if k else 0.58, 0.06, 0.54), Color(0.86, 0.85, 0.8) if k == 0 else STEEL)
	s.box(Vector3(0, 0.885, -0.02), Vector3(0.36, 0.02, 0.3), DARK)
	s.rod(Vector3(0, 0.88, 0.2), Vector3(0, 1.08, 0.18), 0.02, STEEL)
	s.rod(Vector3(0, 1.08, 0.18), Vector3(0, 1.06, 0.03), 0.018, STEEL)


static func porta(s: Shape, k: int) -> void:
	var c: Color = [Color(0.18, 0.36, 0.56), Color(0.2, 0.44, 0.36)][k % 2]
	s.box(Vector3(0, 1.08, 0), Vector3(1.14, 2.16, 1.14), c)
	s.box(Vector3(0, 2.24, 0), Vector3(1.2, 0.18, 1.2), Color(0.84, 0.85, 0.82), Vector2(0.85, 0.85))
	s.box(Vector3(0, 1.05, -0.58), Vector3(0.78, 1.9, 0.03), c.lightened(0.14))
	s.box(Vector3(0.3, 1.1, -0.6), Vector3(0.1, 0.14, 0.03), STEEL)
	s.box(Vector3(0, 0.05, 0), Vector3(1.2, 0.1, 1.2), DARK)


static func jersey(s: Shape, k: int) -> void:                    ## 3 m along x, 0.9 high
	var c := CONCRETE.darkened(0.06 * (k % 3))
	s.extrude([[-0.32, 0.0], [-0.3, 0.12], [-0.13, 0.36], [-0.09, 0.9], [0.09, 0.9], [0.13, 0.36], [0.3, 0.12], [0.32, 0.0]], 2.94, c)
	for z: float in [-1.0, 1.0]:
		for i in 3:
			if k % 2 == 0:
				s.box(Vector3(-1.0 + i * 1.0, 0.62, 0.118 * z), Vector3(0.34, 0.13, 0.02), Color(0.85, 0.45, 0.12), Vector2.ONE, Vector3(0.1 * -z, 0, 0))


static func sandbags(s: Shape, k: int) -> void:                 ## 2 m along x, 0.95 high
	for y in 5:
		for i in 4:
			var x := -0.75 + i * 0.5 + (0.12 if y % 2 else -0.12)
			s.at = Transform3D(Basis(Vector3.UP, s.rand(-0.12, 0.12)), Vector3(x, 0.1 + y * 0.19, s.rand(-0.03, 0.03)))
			s.loft([[Vector3(0, -0.1, 0), 0.2, 0.15, Color(0.52, 0.46, 0.34)], [Vector3.ZERO, 0.27, 0.22, Color(0.58, 0.51, 0.38).darkened(s.rand(0, 0.15))], [Vector3(0, 0.1, 0), 0.19, 0.14, Color(0.58, 0.51, 0.38)]], 6, false, true, 0.5)
	s.at = Transform3D.IDENTITY


static func twall(s: Shape, k: int) -> void:                     ## 2 m along x, 5 m high
	var c := CONCRETE.darkened(0.08 * (k % 3) + 0.05)
	s.extrude([[-0.7, 0.0], [-0.7, 0.25], [-0.16, 0.7], [-0.13, 5.0], [0.13, 5.0], [0.16, 0.7], [0.7, 0.25], [0.7, 0.0]], 1.96, c)
	for i in 3:
		s.box(Vector3(s.rand(-0.8, 0.8), s.rand(3.5, 4.8), 0.15), Vector3(0.06, s.rand(0.5, 1.6), 0.02), c.darkened(0.3))
		s.box(Vector3(s.rand(-0.8, 0.8), s.rand(3.5, 4.8), -0.15), Vector3(0.06, s.rand(0.5, 1.6), 0.02), c.darkened(0.3))


static func semi(s: Shape, k: int) -> void:                      ## the tractor: 5.2 m along z, nose to -Z
	var c: Color = [Color(0.62, 0.16, 0.13), Color(0.2, 0.33, 0.5)][k % 2]
	s.extrude([[-2.6, 0.5], [-2.6, 1.55], [-1.25, 1.75], [-0.95, 2.85], [0.85, 2.95], [0.85, 0.5]], 2.2, c)
	s.box(Vector3(0, 0.75, 1.5), Vector3(1.0, 0.3, 2.3), DARK)
	s.quad(Vector3(-0.95, 2.74, -1.02), Vector3(0.95, 2.74, -1.02), Vector3(1.0, 1.82, -1.27), Vector3(-1.0, 1.82, -1.27), Color(0.2, 0.26, 0.3))
	s.box(Vector3(0, 1.05, -2.62), Vector3(1.3, 0.85, 0.08), STEEL)
	s.box(Vector3(0, 0.5, -2.66), Vector3(2.2, 0.3, 0.2), STEEL.lightened(0.1))
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(1.11 * x, 2.1, -0.35), Vector3(0.03, 0.7, 0.9), Color(0.2, 0.26, 0.3))
		s.box(Vector3(0.9 * x, 1.05, -2.63), Vector3(0.26, 0.26, 0.06), Color(0.9, 0.88, 0.75))
		s.rod(Vector3(1.05 * x, 0.8, 1.0), Vector3(1.05 * x, 3.5, 1.0), 0.08, STEEL, 7)
		for z: float in [-1.8, 1.3, 2.3]:
			s.disc(Vector3(0.95 * x, 0.5, z), 0.5, 0.34, DARK, 10)
			s.disc(Vector3(1.13 * x, 0.5, z), 0.25, 0.03, STEEL.darkened(0.2), 8)


static func cooler(s: Shape, k: int) -> void:
	var c: Color = [Color(0.2, 0.36, 0.6), Color(0.66, 0.18, 0.15)][k % 2]
	s.box(Vector3(0, 0.18, 0), Vector3(0.62, 0.36, 0.38), c, Vector2(1.04, 1.04))
	s.box(Vector3(0, 0.4, 0), Vector3(0.68, 0.09, 0.43), Color(0.9, 0.9, 0.86))


static func lounger(s: Shape, k: int) -> void:
	var c: Color = [Color(0.85, 0.55, 0.2), Color(0.25, 0.55, 0.55)][k % 2]
	for i in 8:
		s.box(Vector3(0, 0.34, -0.85 + i * 0.15), Vector3(0.58, 0.03, 0.11), c if i % 2 else PAPER)
	for i in 5:
		s.box(Vector3(0, 0.4 + i * 0.12, 0.4 + i * 0.08), Vector3(0.58, 0.03, 0.12), c if i % 2 else PAPER, Vector2.ONE, Vector3(-0.95, 0, 0))
	for x: float in [-0.3, 0.3]:
		s.rod(Vector3(x, 0.33, -0.92), Vector3(x, 0.33, 0.36), 0.018, STEEL, 4)
		s.rod(Vector3(x, 0.33, 0.36), Vector3(x, 0.95, 0.76), 0.018, STEEL, 4)
		for z: float in [-0.7, 0.3]:
			s.rod(Vector3(x, 0, z), Vector3(x, 0.33, z), 0.018, STEEL, 4)


static func ac(s: Shape, _k: int) -> void:                       ## sits in a wall, the middle at the origin
	s.box(Vector3.ZERO, Vector3(0.9, 0.42, 0.3), Color(0.72, 0.7, 0.62))
	for i in 5:
		s.box(Vector3(-0.1, -0.13 + i * 0.065, -0.155), Vector3(0.62, 0.025, 0.02), DARK)
	s.box(Vector3(0.1, -0.5, -0.155), Vector3(0.05, 0.6, 0.01), RUST)


static func cot(s: Shape, k: int) -> void:                       ## 2 m along z
	for x: float in [-0.36, 0.36]:
		s.rod(Vector3(x, 0.42, -0.95), Vector3(x, 0.42, 0.95), 0.022, STEEL, 4)
		for z: float in [-0.8, 0.8]:
			s.rod(Vector3(x, 0, z), Vector3(x, 0.42, z), 0.018, STEEL, 4)
	s.box(Vector3(0, 0.43, 0), Vector3(0.7, 0.05, 1.9), Color(0.36, 0.42, 0.3))
	s.box(Vector3(0, 0.5, 0.75), Vector3(0.44, 0.1, 0.28), PAPER, Vector2(0.8, 0.8))
	if k % 2:
		s.box(Vector3(0.04, 0.5, -0.2), Vector3(0.72, 0.1, 1.1), Color(0.55, 0.55, 0.5), Vector2(0.9, 0.95), Vector3(0, 0.05, 0))
	if k % 3 == 2:
		s.box(Vector3(0.05, 0.47, 0.1), Vector3(0.4, 0.03, 0.6), Color(0.36, 0.05, 0.04), Vector2(0.8, 0.8), Vector3(0, 0.3, 0))


static func cart(s: Shape, k: int) -> void:                      ## laundry on wheels
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.45, 0.45]:
			s.disc(Vector3(x, 0.06, z), 0.06, 0.04, DARK, 7)
			s.rod(Vector3(x, 0.1, z), Vector3(x, 0.85, z), 0.016, STEEL, 4)
	s.box(Vector3(0, 0.5, 0), Vector3(0.58, 0.6, 0.9), Color(0.78, 0.74, 0.62), Vector2(1.08, 1.06))
	for i in 5:
		s.box(Vector3(s.rand(-0.15, 0.15), 0.8 + s.rand(0, 0.1), s.rand(-0.25, 0.25)), Vector3(0.3, 0.14, 0.34), s.pick([Color(0.6, 0.25, 0.25), Color(0.35, 0.42, 0.6), PAPER, Color(0.4, 0.5, 0.35)]), Vector2(0.7, 0.7), Vector3(s.rand(-0.4, 0.4), s.rand(0, 3), 0))
	if k % 2:
		s.rod(Vector3(-0.3, 0.85, 0.45), Vector3(-0.3, 1.7, 0.45), 0.014, STEEL, 4)
		s.rod(Vector3(0.3, 0.85, 0.45), Vector3(0.3, 1.7, 0.45), 0.014, STEEL, 4)
		s.rod(Vector3(-0.34, 1.7, 0.45), Vector3(0.34, 1.7, 0.45), 0.014, STEEL, 4)


static func fuel_can(s: Shape, _k: int) -> void:
	var c := Color(0.78, 0.16, 0.1)
	s.box(Vector3(0, 0.2, 0), Vector3(0.34, 0.4, 0.19), c, Vector2(0.94, 0.94))
	s.box(Vector3(-0.03, 0.46, 0), Vector3(0.2, 0.03, 0.05), c)
	for x: float in [-0.11, 0.05]:
		s.box(Vector3(x, 0.43, 0), Vector3(0.03, 0.07, 0.05), c)
	s.rod(Vector3(0.13, 0.4, 0), Vector3(0.24, 0.55, 0), 0.025, Color(0.9, 0.8, 0.2), 6)
	s.box(Vector3(0, 0.2, -0.1), Vector3(0.24, 0.05, 0.01), Color(0.95, 0.85, 0.3), Vector2.ONE, Vector3(0, 0, 0.6))
	s.box(Vector3(0, 0.2, -0.1), Vector3(0.24, 0.05, 0.01), Color(0.95, 0.85, 0.3), Vector2.ONE, Vector3(0, 0, -0.6))


static func gas_bottle(s: Shape, _k: int) -> void:
	var c := Color(0.86, 0.86, 0.82)
	s.loft([[Vector3(0, 0, 0), 0.15, 0.15, DARK], [Vector3(0, 0.05, 0), 0.19, 0.19, c], [Vector3(0, 0.2, 0), 0.2, 0.2, Color(0.8, 0.25, 0.12)], [Vector3(0, 0.3, 0), 0.2, 0.2, c], [Vector3(0, 0.45, 0), 0.19, 0.19, c], [Vector3(0, 0.53, 0), 0.1, 0.1, c]], 10)
	s.loft([[Vector3(0, 0.52, 0), 0.11, 0.11, STEEL], [Vector3(0, 0.64, 0), 0.12, 0.12, STEEL]], 8, false, false)
	s.rod(Vector3(0, 0.5, 0), Vector3(0, 0.6, 0), 0.03, Color(0.7, 0.55, 0.2), 6)


## The motel sold them at the desk. Nobody ever bought one.
static func possum(s: Shape, _k: int) -> void:
	var g := Color(0.7, 0.68, 0.66)
	s.loft([[Vector3(0, 0.0, 0.02), 0.08, 0.1, g.darkened(0.2)], [Vector3(0, 0.09, 0.02), 0.1, 0.12, g], [Vector3(0, 0.18, 0), 0.06, 0.07, g]], 8)
	s.loft([[Vector3(0, 0.17, -0.02), 0.05, 0.05, Color(0.92, 0.9, 0.86)], [Vector3(0, 0.23, -0.03), 0.075, 0.075, Color(0.92, 0.9, 0.86)], [Vector3(0, 0.3, -0.01), 0.04, 0.04, g]], 8)
	s.box(Vector3(0, 0.22, -0.11), Vector3(0.05, 0.04, 0.08), Color(0.92, 0.9, 0.86), Vector2(0.7, 0.8))
	s.box(Vector3(0, 0.225, -0.155), Vector3(0.025, 0.02, 0.015), Color(0.85, 0.45, 0.5))
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.06 * x, 0.32, 0), Vector3(0.05, 0.05, 0.015), DARK)
		s.box(Vector3(0.033 * x, 0.25, -0.1), Vector3(0.018, 0.018, 0.015), DARK)
	s.rod(Vector3(0, 0.05, 0.1), Vector3(0.14, 0.04, 0.2), 0.012, Color(0.85, 0.6, 0.6), 5)


static func breaker(s: Shape, k: int) -> void:                   ## hangs on a wall, the middle at the origin; k = 1: all of it on
	s.box(Vector3.ZERO, Vector3(0.7, 1.0, 0.16), Color(0.46, 0.5, 0.48))
	s.box(Vector3(0, 0, -0.085), Vector3(0.52, 0.8, 0.02), DARK)
	for i in 5:
		for x: float in [-0.12, 0.12]:
			s.box(Vector3(x, 0.28 - i * 0.14, -0.1), Vector3(0.14, 0.06, 0.03), Color(0.3, 0.75, 0.35) if k else Color(0.75, 0.2, 0.15))
	s.rod(Vector3(0, 0.5, 0), Vector3(0, 1.4, 0), 0.03, STEEL, 5)
	s.box(Vector3(0.5, 0, 0.08), Vector3(0.36, 1.0, 0.02), Color(0.46, 0.5, 0.48), Vector2.ONE, Vector3(0, -0.6, 0))


static func fridge(s: Shape, k: int) -> void:
	var c: Color = [Color(0.8, 0.8, 0.76), Color(0.6, 0.62, 0.62)][k % 2]
	s.box(Vector3(0, 0.95, 0), Vector3(0.84, 1.9, 0.74), c)
	s.box(Vector3(0, 0.66, -0.39), Vector3(0.8, 1.2, 0.05), c.lightened(0.05))
	s.box(Vector3(0, 1.6, -0.39), Vector3(0.8, 0.56, 0.05), c.lightened(0.05))
	for y: float in [0.95, 1.5]:
		s.box(Vector3(0.32, y, -0.44), Vector3(0.03, 0.3, 0.04), STEEL)


static func boxes(s: Shape, k: int) -> void:
	for i in 3 + k % 3:
		var c := Color(0.62, 0.48, 0.32).darkened(s.rand(0, 0.15))
		var z := Vector3(s.rand(0.4, 0.6), s.rand(0.34, 0.5), s.rand(0.4, 0.55))
		var at := Vector3([-0.3, 0.32, 0.0, -0.25, 0.3][i], 0.22 if i < 2 else 0.62, s.rand(-0.1, 0.1))
		s.box(at, z, c, Vector2.ONE, Vector3(0, s.rand(-0.3, 0.3), 0))
		s.box(at + Vector3(0, z.y * 0.5, 0), Vector3(0.07, 0.012, z.z * 0.95), Color(0.75, 0.68, 0.5))


static func tires(s: Shape, k: int) -> void:
	for i in 2 + k % 3:
		var at := Vector3(s.rand(-0.05, 0.05), 0.11 + i * 0.21, s.rand(-0.05, 0.05))
		s.loft([[at - Vector3(0, 0.1, 0), 0.3, 0.3, DARK], [at - Vector3(0, 0.05, 0), 0.36, 0.36, DARK.lightened(0.03)], [at + Vector3(0, 0.05, 0), 0.36, 0.36, DARK.lightened(0.06)], [at + Vector3(0, 0.1, 0), 0.3, 0.3, DARK.darkened(0.4)]], 11)


static func sawhorse(s: Shape, k: int) -> void:                  ## 2 m along x
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.24, 0.24]:
			s.rod(Vector3(x, 0, z), Vector3(x, 0.98, 0), 0.03, WOOD, 4)
	for y: float in [0.9, 0.55]:
		for i in 8:
			s.box(Vector3(-0.875 + i * 0.25, y, 0.05 if y < 0.8 else 0.0), Vector3(0.25, 0.2, 0.035), Color(0.87, 0.42, 0.1) if (i + int(y > 0.8)) % 2 else PAPER)
	s.glow = 1.6 if k % 2 else 0.0
	s.loft([[Vector3(0.7, 1.0, 0), 0.07, 0.07, Color(1.0, 0.62, 0.12)], [Vector3(0.7, 1.14, 0), 0.08, 0.08, Color(1.0, 0.62, 0.12)]], 8)
	s.glow = 0.0


static func gurney(s: Shape, k: int) -> void:
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.75, 0.75]:
			s.disc(Vector3(x, 0.07, z), 0.07, 0.04, DARK, 7)
			s.rod(Vector3(x, 0.1, z), Vector3(x, 0.7, z * 0.8), 0.018, STEEL, 4)
	s.box(Vector3(0, 0.76, 0), Vector3(0.66, 0.12, 1.95), PAPER)
	s.box(Vector3(0, 0.95, 0.72), Vector3(0.62, 0.08, 0.6), PAPER, Vector2.ONE, Vector3(-0.5, 0, 0))
	if k % 2:
		s.loft([[Vector3(0, 0.84, -0.8), 0.16, 0.14, Color(0.2, 0.2, 0.22)], [Vector3(0, 0.98, -0.1), 0.3, 0.8, Color(0.24, 0.24, 0.26)], [Vector3(0, 1.1, 0), 0.16, 0.6, Color(0.24, 0.24, 0.26)]], 8)
	for z: float in [-0.35, 0.3]:
		s.box(Vector3(0, 0.83, z), Vector3(0.68, 0.03, 0.07), Color(0.75, 0.35, 0.12))


static func parasol(s: Shape, k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 2.3, 0), 0.03, STEEL, 5)
	s.loft([[Vector3(0, 0.0, 0), 0.25, 0.25, CONCRETE], [Vector3(0, 0.1, 0), 0.2, 0.2, CONCRETE]], 8)
	s.loft([[Vector3(0, 0.7, 0), 0.5, 0.5, PAPER], [Vector3(0, 0.74, 0), 0.5, 0.5, PAPER]], 9)
	var c: Color = [Color(0.8, 0.5, 0.2), Color(0.2, 0.5, 0.5)][k % 2]
	s.loft([[Vector3(0, 2.05, 0), 1.25, 1.25, [c, PAPER, c, PAPER, c, PAPER, c, PAPER]], [Vector3(0, 2.45, 0), 0.05, 0.05, c]], 8, true, true)


static func news_box(s: Shape, k: int) -> void:
	var c: Color = [Color(0.7, 0.2, 0.14), Color(0.2, 0.34, 0.55), Color(0.8, 0.62, 0.16)][k % 3]
	s.box(Vector3(0, 0.25, 0), Vector3(0.1, 0.5, 0.1), DARK)
	s.box(Vector3(0, 0.78, 0), Vector3(0.48, 0.66, 0.4), c)
	s.box(Vector3(0, 0.86, -0.21), Vector3(0.38, 0.38, 0.02), PAPER)
	s.box(Vector3(0, 0.97, -0.225), Vector3(0.32, 0.07, 0.01), DARK)
	s.box(Vector3(0, 0.02, 0), Vector3(0.4, 0.04, 0.36), DARK)


static func ice_box(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 0.8), Color(0.82, 0.84, 0.84))
	s.box(Vector3(0, 1.72, -0.02), Vector3(1.34, 0.26, 0.84), Color(0.2, 0.42, 0.66))
	s.box(Vector3(0, 1.1, -0.42), Vector3(1.1, 0.6, 0.05), Color(0.66, 0.7, 0.72))
	s.box(Vector3(0, 0.4, -0.42), Vector3(0.6, 0.4, 0.03), DARK)


static func nightstand(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.28, 0), Vector3(0.48, 0.56, 0.4), WOOD.darkened(0.15))
	s.box(Vector3(0, 0.3, -0.21), Vector3(0.4, 0.2, 0.02), WOOD)
	s.loft([[Vector3(0, 0.56, 0), 0.08, 0.08, Color(0.6, 0.45, 0.25)], [Vector3(0, 0.78, 0), 0.03, 0.03, Color(0.6, 0.45, 0.25)]], 7)
	s.glow = 1.3 if k % 2 else 0.0
	s.loft([[Vector3(0, 0.76, 0), 0.17, 0.17, Color(0.95, 0.8, 0.55)], [Vector3(0, 0.98, 0), 0.1, 0.1, Color(0.95, 0.8, 0.55)]], 8)
	s.glow = 0.0


static func motel_bed(s: Shape, k: int) -> void:                 ## the head at +z
	var c: Color = [Color(0.55, 0.3, 0.22), Color(0.25, 0.42, 0.4), Color(0.56, 0.48, 0.24)][k % 3]
	s.box(Vector3(0, 0.16, 0), Vector3(1.45, 0.3, 2.0), WOOD.darkened(0.25))
	s.box(Vector3(0, 0.42, 0), Vector3(1.5, 0.24, 2.02), PAPER)
	s.box(Vector3(s.rand(-0.1, 0.1), 0.5, -0.3), Vector3(1.56, 0.14, 1.4), c, Vector2(0.96, 0.96), Vector3(0, s.rand(-0.06, 0.06), 0))
	for x: float in [-0.36, 0.36]:
		s.box(Vector3(x, 0.6, 0.76), Vector3(0.58, 0.14, 0.34), PAPER.lightened(0.1), Vector2(0.8, 0.7), Vector3(0, s.rand(-0.3, 0.3), 0))
	s.box(Vector3(0, 0.75, 1.05), Vector3(1.6, 0.9, 0.08), WOOD)
	if k % 4 == 1:
		s.box(Vector3(0.2, 0.585, -0.1), Vector3(0.7, 0.01, 0.9), Color(0.34, 0.05, 0.04), Vector2.ONE, Vector3(0, 0.4, 0))


static func fan(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.3, 0), Vector3(0.6, 0.6, 0.14), Color(0.35, 0.4, 0.38))
	s.box(Vector3(0, 0.3, -0.075), Vector3(0.5, 0.5, 0.01), DARK)
	for i in 4:
		s.box(Vector3(0, 0.3, -0.085), Vector3(0.44, 0.07, 0.01), STEEL, Vector2.ONE, Vector3(0, 0, i * PI / 4))


static func desk(s: Shape, k: int) -> void:                      ## reception: 2.4 m along x
	s.box(Vector3(0, 0.52, 0), Vector3(2.4, 1.04, 0.6), [Color(0.5, 0.36, 0.22), Color(0.42, 0.5, 0.46)][k % 2])
	s.box(Vector3(0, 1.07, -0.03), Vector3(2.5, 0.06, 0.74), Color(0.3, 0.22, 0.15) if k % 2 == 0 else STEEL)
	for i in 5:
		s.box(Vector3(-0.96 + i * 0.48, 0.52, -0.31), Vector3(0.4, 0.8, 0.02), [Color(0.56, 0.41, 0.26), Color(0.48, 0.56, 0.52)][k % 2])
	s.box(Vector3(0.7, 1.16, 0.05), Vector3(0.3, 0.14, 0.26), DARK)
	s.box(Vector3(-0.5, 1.12, -0.05), Vector3(0.3, 0.03, 0.22), PAPER, Vector2.ONE, Vector3(0, 0.2, 0))


static func file_box(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.66, 0), Vector3(0.46, 1.32, 0.6), Color(0.42, 0.45, 0.42))
	for i in 4:
		s.box(Vector3(0, 0.18 + i * 0.32, -0.31 - (0.2 if i == k % 4 else 0.0)), Vector3(0.42, 0.28, 0.03 + (0.4 if i == k % 4 else 0.0)), Color(0.5, 0.53, 0.5))
		s.box(Vector3(0, 0.22 + i * 0.32, -0.33 - (0.41 if i == k % 4 else 0.0)), Vector3(0.12, 0.03, 0.03), DARK)


static func bin(s: Shape, k: int) -> void:
	var c: Color = [Color(0.78, 0.62, 0.1), Color(0.3, 0.34, 0.3)][k % 2]
	s.loft([[Vector3.ZERO, 0.24, 0.24, c], [Vector3(0, 0.8, 0), 0.3, 0.3, c.darkened(0.3)]], 9)
	s.loft([[Vector3(0, 0.8, 0), 0.32, 0.32, c.lightened(0.1)], [Vector3(0, 0.92, 0), 0.2, 0.2, c]], 9)


static func drip(s: Shape, _k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 1.8, 0), 0.016, STEEL, 5)
	for i in 4:
		var a := i * PI / 2
		s.rod(Vector3(0, 0.1, 0), Vector3(cos(a) * 0.26, 0.03, sin(a) * 0.26), 0.014, STEEL, 4)
	s.rod(Vector3(-0.14, 1.8, 0), Vector3(0.14, 1.8, 0), 0.01, STEEL, 4)
	s.box(Vector3(0.13, 1.62, 0), Vector3(0.14, 0.26, 0.05), Color(0.75, 0.8, 0.74), Vector2(0.7, 1))
	s.rod(Vector3(0.13, 1.5, 0), Vector3(0.2, 0.9, 0.1), 0.006, PAPER, 3)


static func sat_dish(s: Shape, _k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 0.8, 0), 0.03, STEEL, 5)
	s.at = Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0, 0.9, 0))
	s.loft([[Vector3(0, 0, 0), 0.1, 0.1, STEEL], [Vector3(0, 0.14, 0), 0.5, 0.5, Color(0.8, 0.8, 0.76)]], 11)
	s.at = Transform3D.IDENTITY


static func grill(s: Shape, _k: int) -> void:                    ## a flat-top, 1.8 m along x
	s.box(Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.8), STEEL)
	s.box(Vector3(0, 0.92, 0), Vector3(1.7, 0.05, 0.7), DARK)
	s.box(Vector3(0, 1.12, 0.36), Vector3(1.8, 0.4, 0.06), STEEL.darkened(0.1))
	for i in 5:
		s.box(Vector3(-0.7 + i * 0.35, 0.74, -0.42), Vector3(0.07, 0.07, 0.05), DARK)
	for i in 3:
		s.box(Vector3(-0.5 + i * 0.4, 0.96, 0.05), Vector3(0.14, 0.03, 0.14), Color(0.25, 0.14, 0.1), Vector2(0.8, 0.8))


static func menu(s: Shape, _k: int) -> void:                     ## hangs over a counter, the middle at the origin, 3 m along x
	s.box(Vector3.ZERO, Vector3(3.0, 0.8, 0.06), DARK)
	s.box(Vector3.ZERO, Vector3(3.1, 0.9, 0.04), Color(0.62, 0.16, 0.13))
	for x in 3:
		for y in 5:
			s.box(Vector3(-1.0 + x * 1.0 - 0.1, 0.28 - y * 0.14, -0.035), Vector3(s.rand(0.35, 0.6), 0.045, 0.01), PAPER.darkened(s.rand(0, 0.2)))


static func shelf_soap(s: Shape, k: int) -> void:                ## 1.6 m along x
	for x: float in [-0.78, 0.78]:
		s.box(Vector3(x, 0.9, 0), Vector3(0.05, 1.8, 0.4), STEEL.darkened(0.2))
	for y in 4:
		s.box(Vector3(0, 0.2 + y * 0.5, 0), Vector3(1.56, 0.04, 0.4), STEEL)
		for i in 6:
			if s.rand(0, 1) < 0.65 - 0.1 * (k % 3):
				var h := s.rand(0.16, 0.34)
				s.box(Vector3(-0.62 + i * 0.25, 0.22 + y * 0.5 + h * 0.5, s.rand(-0.06, 0.06)), Vector3(0.17, h, 0.16), s.pick([Color(0.85, 0.45, 0.12), Color(0.2, 0.42, 0.7), Color(0.9, 0.88, 0.8), Color(0.3, 0.55, 0.3)]))
