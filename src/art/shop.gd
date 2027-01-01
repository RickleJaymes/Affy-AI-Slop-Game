## Things for shops, a cinema, a parade, a supermarket and a clinic. Same kit as Props; the front looks to -Z.
class_name Shop

const ALL := ["cinema_seats", "barber_chair", "barber_pole", "popcorn", "projector", "statue", "scanner", "parade_float", "podium", "glass_case", "teller", "gondola", "checkout", "freezer", "produce", "pallet_rack",
	"forklift", "cart_row", "brush", "tent", "cot_sick", "xray", "kennel", "exam_table", "monitor", "cabinet_file", "microscope", "incubator", "vent", "skylight", "safe_box", "hat_stand", "mop", "wet_sign", "dog_bowl", "cash_bag", "hydro_tank", "pickup", "hat_duck", "gnome", "piggy", "deckchair", "hat_gnome", "hat_antlers", "ammo_press", "breakfast", "antenna", "parasol", "telescope", "solar_rack", "baster", "fish_pills", "vodka"]
const DARK := Color(0.13, 0.13, 0.14)
const STEEL := Color(0.5, 0.52, 0.54)
const WOOD := Color(0.45, 0.32, 0.2)
const PAPER := Color(0.9, 0.87, 0.77)
const RED := Color(0.66, 0.16, 0.13)
const GOLD := Color(0.82, 0.62, 0.22)
const WHITE := Color(0.84, 0.85, 0.83)
const CANS := [Color(0.75, 0.2, 0.15), Color(0.85, 0.65, 0.2), Color(0.25, 0.45, 0.3), Color(0.25, 0.4, 0.6), Color(0.85, 0.82, 0.75), Color(0.6, 0.35, 0.2), Color(0.55, 0.3, 0.5)]


static func cinema_seats(s: Shape, k: int) -> void:      ## four of them, 2.4 m; one sits looking to -Z
	var c := Color(0.5, 0.12, 0.14)
	for i in 4:
		var x := -0.9 + i * 0.6
		var up := (i + k) % 5 == 0
		s.box(Vector3(x, 0.72, 0.2), Vector3(0.5, 0.72, 0.12), c.darkened(0.06 * (i % 2)), Vector2(0.9, 0.8), Vector3(0.14, 0, 0))
		s.box(Vector3(x, 0.44, -0.04) if not up else Vector3(x, 0.62, 0.06), Vector3(0.48, 0.1, 0.42) if not up else Vector3(0.48, 0.4, 0.1), c)
	for i in 5:
		s.box(Vector3(-1.2 + i * 0.6, 0.33, 0.06), Vector3(0.06, 0.66, 0.4), DARK)


static func barber_chair(s: Shape, k: int) -> void:
	var c: Color = [Color(0.5, 0.14, 0.13), Color(0.16, 0.34, 0.36)][k % 2]
	s.loft([[Vector3.ZERO, 0.32, 0.32, STEEL], [Vector3(0, 0.06, 0), 0.28, 0.28, STEEL], [Vector3(0, 0.1, 0), 0.09, 0.09, STEEL], [Vector3(0, 0.46, 0), 0.08, 0.08, STEEL]], 10)
	s.box(Vector3(0, 0.55, 0), Vector3(0.58, 0.16, 0.56), c)
	s.box(Vector3(0, 0.98, 0.27), Vector3(0.52, 0.74, 0.12), c, Vector2(0.92, 1), Vector3(0.12, 0, 0))
	s.box(Vector3(0, 1.44, 0.33), Vector3(0.28, 0.18, 0.1), c.lightened(0.05))
	for x: float in [-0.33, 0.33]:
		s.box(Vector3(x, 0.76, 0.02), Vector3(0.09, 0.07, 0.5), WHITE)
		s.box(Vector3(x, 0.64, -0.14), Vector3(0.05, 0.2, 0.05), STEEL)
	s.box(Vector3(0, 0.24, -0.44), Vector3(0.4, 0.04, 0.22), STEEL, Vector2.ONE, Vector3(-0.3, 0, 0))


static func barber_pole(s: Shape, _k: int) -> void:
	s.loft([[Vector3.ZERO, 0.12, 0.12, STEEL], [Vector3(0, 0.1, 0), 0.14, 0.14, STEEL], [Vector3(0, 0.14, 0), 0.1, 0.1, WHITE]], 10)
	s.glow = 0.5
	for i in 9:
		s.loft([[Vector3(0, 0.14 + i * 0.1, 0), 0.1, 0.1, [RED, WHITE, Color(0.2, 0.3, 0.6)][i % 3]], [Vector3(0, 0.24 + i * 0.1, 0), 0.1, 0.1, WHITE]], 10, false, false, i * 0.3)
	s.glow = 0.0
	s.loft([[Vector3(0, 1.04, 0), 0.14, 0.14, STEEL], [Vector3(0, 1.14, 0), 0.12, 0.12, STEEL], [Vector3(0, 1.22, 0), 0.05, 0.05, STEEL]], 10)


static func popcorn(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.7), RED)
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.32, 0.32]:
			s.box(Vector3(x, 1.35, z), Vector3(0.05, 0.7, 0.05), GOLD)
	s.glow = 0.5
	s.box(Vector3(0, 1.14, 0), Vector3(0.78, 0.28, 0.58), Color(0.95, 0.85, 0.5), Vector2(0.8, 0.7))
	s.glow = 0.0
	s.box(Vector3(0, 1.74, 0), Vector3(0.98, 0.16, 0.78), RED, Vector2(0.85, 0.8))
	s.box(Vector3(0, 0.84, -0.37), Vector3(0.7, 0.2, 0.02), GOLD)


static func projector(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.6), DARK)
	s.box(Vector3(0, 1.2, 0), Vector3(0.4, 0.4, 0.8), STEEL.darkened(0.3))
	s.disc(Vector3(0, 1.62, -0.25), 0.28, 0.05, DARK, 12, STEEL)
	s.disc(Vector3(0, 1.62, 0.3), 0.28, 0.05, DARK, 12, STEEL)
	s.glow = 2.0
	s.box(Vector3(0, 1.22, -0.46), Vector3(0.14, 0.14, 0.12), Color(0.9, 0.95, 1.0))


static func statue(s: Shape, _k: int) -> void:           ## the founder, pointing at something that isn't there any more
	var g := Color(0.28, 0.42, 0.36)
	var st := Color(0.52, 0.51, 0.49)
	s.box(Vector3(0, 0.2, 0), Vector3(2.4, 0.4, 2.4), st.darkened(0.1))
	s.box(Vector3(0, 1.1, 0), Vector3(1.5, 1.5, 1.5), st, Vector2(0.9, 0.9))
	s.box(Vector3(0, 1.1, -0.74), Vector3(0.9, 0.5, 0.05), GOLD.darkened(0.3))
	for x: float in [-0.17, 0.17]:
		s.loft([[Vector3(x, 1.85, 0), 0.15, 0.2, g], [Vector3(x, 2.5, 0), 0.15, 0.17, g], [Vector3(x * 0.8, 3.05, 0), 0.19, 0.19, g]], 7)
	s.loft([[Vector3(0, 2.95, 0), 0.34, 0.24, g], [Vector3(0, 3.5, 0), 0.36, 0.26, g], [Vector3(0, 4.0, 0), 0.44, 0.26, g], [Vector3(0, 4.15, 0), 0.16, 0.15, g]], 8)
	s.rod(Vector3(0.4, 3.95, 0), Vector3(0.75, 3.95, -0.75), 0.1, g, 6)
	s.rod(Vector3(0.75, 3.95, -0.75), Vector3(0.8, 4.05, -1.25), 0.08, g, 6)
	s.rod(Vector3(-0.42, 3.95, 0), Vector3(-0.55, 3.2, -0.1), 0.1, g, 6)
	s.rod(Vector3(-0.55, 3.2, -0.1), Vector3(-0.3, 2.95, -0.36), 0.08, g, 6)
	s.rock(Vector3(0, 4.36, 0), Vector3(0.44, 0.5, 0.46), g)
	s.disc(Vector3(0, 4.56, 0), 0.1, 0.1, g, 6)
	s.loft([[Vector3(0, 4.52, 0), 0.44, 0.44, g.darkened(0.1)], [Vector3(0, 4.57, 0), 0.44, 0.44, g.darkened(0.1)], [Vector3(0, 4.58, 0), 0.24, 0.24, g], [Vector3(0, 4.88, 0), 0.22, 0.22, g]], 10)


static func scanner(s: Shape, _k: int) -> void:          ## one walks through it: 2.4 m inside, along z
	for x: float in [-1.35, 1.35]:
		s.box(Vector3(x, 1.35, 0), Vector3(0.34, 2.7, 0.9), Color(0.78, 0.78, 0.74))
		s.box(Vector3(x, 0.15, 0), Vector3(0.44, 0.3, 1.0), DARK)
		for i in 4:
			s.box(Vector3(x - signf(x) * 0.18, 0.7 + i * 0.5, 0), Vector3(0.02, 0.1, 0.7), DARK)
	s.box(Vector3(0, 2.85, 0), Vector3(3.04, 0.36, 0.9), Color(0.78, 0.78, 0.74))
	for i in 6:
		s.box(Vector3(-1.25 + i * 0.5, 2.85, 0.46), Vector3(0.26, 0.34, 0.02), Color(0.85, 0.62, 0.1) if i % 2 == 0 else DARK)


static func parade_float(s: Shape, _k: int) -> void:     ## the Ham Queen's. Drives to -Z; deck at 0.95, 3.2 by 8
	var skirt := Color(0.9, 0.86, 0.78)
	s.box(Vector3(0, 0.84, 0.3), Vector3(3.2, 0.2, 7.4), WOOD)
	for z in 15:
		for x: float in [-1.62, 1.62]:
			s.box(Vector3(x, 0.52, -3.15 + z * 0.5), Vector3(0.06, 0.66, 0.5), RED if z % 2 else skirt, Vector2(1, 0.9))
	for x in 6:
		s.box(Vector3(-1.33 + x * 0.53, 0.52, 4.0), Vector3(0.53, 0.66, 0.06), RED if x % 2 else skirt)
	# What pulls it: a mower with ambitions, and a plow in front
	s.box(Vector3(0, 0.75, -3.9), Vector3(1.7, 0.8, 1.6), Color(0.2, 0.42, 0.24), Vector2(0.9, 0.9))
	s.box(Vector3(0, 1.3, -3.55), Vector3(1.3, 0.4, 0.5), Color(0.2, 0.42, 0.24).darkened(0.2))
	for x: float in [-0.95, 0.95]:
		for z: float in [-4.3, -3.4]:
			s.disc(Vector3(x, 0.38, z), 0.38, 0.28, DARK, 10, STEEL)
		s.glow = 1.6
		s.box(Vector3(x * 0.55, 0.95, -4.72), Vector3(0.26, 0.2, 0.06), Color(1.0, 0.92, 0.7))
		s.glow = 0.0
	s.extrude([[-4.85, 0.1], [-5.35, 0.05], [-5.15, 0.5], [-4.95, 1.0], [-4.8, 1.0]], 3.0, STEEL.darkened(0.2))
	for i in 5:
		s.box(Vector3(-1.2 + i * 0.6, 0.5, -5.14), Vector3(0.3, 0.7, 0.05), Color(0.85, 0.62, 0.1) if i % 2 == 0 else DARK, Vector2.ONE, Vector3(-0.3, 0, 0))
	# Her
	var ham := Color(0.82, 0.42, 0.38)
	s.loft([[Vector3(0, 0.95, 1.6), 1.05, 0.9, GOLD], [Vector3(0, 1.25, 1.6), 0.95, 0.8, GOLD]], 12)
	s.loft([[Vector3(0, 1.25, 1.6), 0.5, 0.45, ham], [Vector3(0, 1.6, 1.6), 1.1, 0.95, ham], [Vector3(0, 2.4, 1.6), 1.25, 1.05, ham.lightened(0.05)], [Vector3(0, 3.1, 1.6), 0.95, 0.8, ham], [Vector3(0, 3.6, 1.6), 0.4, 0.36, ham.darkened(0.1)],
			[Vector3(0, 3.75, 1.6), 0.16, 0.16, PAPER], [Vector3(0, 4.15, 1.6), 0.17, 0.17, PAPER], [Vector3(0, 4.3, 1.6), 0.24, 0.24, PAPER]], 12)
	for x: float in [-0.4, 0.4]:
		s.box(Vector3(x, 2.65, 0.66), Vector3(0.24, 0.34, 0.06), Color(0.96, 0.95, 0.92))
		s.box(Vector3(x + 0.03, 2.62, 0.62), Vector3(0.11, 0.18, 0.04), DARK)
		s.box(Vector3(x, 2.9, 0.68), Vector3(0.3, 0.06, 0.06), DARK, Vector2.ONE, Vector3(0, 0, 0.25 * signf(x)))
	for i in 7:
		var a := (i - 3) * 0.2
		s.box(Vector3(a, 2.1 + absf(a) * 0.35, 0.58), Vector3(0.19, 0.16, 0.06), Color(0.96, 0.95, 0.92) if i != 4 else DARK)
	for i in 8:
		var a := TAU * i / 8.0
		s.box(Vector3(cos(a) * 0.34, 4.5, 1.6 + sin(a) * 0.34), Vector3(0.14, 0.36, 0.05), GOLD, Vector2(0.15, 1), Vector3(0, -a + PI / 2, 0))
	# Lights round the edge
	for i in 15:
		for x: float in [-1.6, 1.6]:
			s.glow = 1.5
			s.box(Vector3(x, 0.98, -3.2 + i * 0.5), Vector3(0.1, 0.1, 0.1), [Color(1.0, 0.75, 0.35), Color(1.0, 0.4, 0.5), Color(0.45, 0.9, 0.9)][i % 3])
	s.glow = 0.0
	s.rod(Vector3(-1.4, 0.95, -2.8), Vector3(-1.4, 1.8, -2.8), 0.04, GOLD, 5)
	s.rod(Vector3(1.4, 0.95, -2.8), Vector3(1.4, 1.8, -2.8), 0.04, GOLD, 5)
	s.box(Vector3(0, 1.45, -2.8), Vector3(2.9, 0.6, 0.06), PAPER)


static func podium(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.55, 0), Vector3(0.7, 1.1, 0.5), WOOD, Vector2(1.1, 1.1))
	s.box(Vector3(0, 1.16, 0), Vector3(0.84, 0.05, 0.62), WOOD.lightened(0.1), Vector2.ONE, Vector3(0.2, 0, 0))
	s.rod(Vector3(0.1, 1.15, -0.1), Vector3(0.05, 1.5, 0.12), 0.012, DARK, 4)
	s.box(Vector3(0.05, 1.52, 0.14), Vector3(0.05, 0.06, 0.1), DARK)


static func glass_case(s: Shape, k: int) -> void:        ## a shop counter with something in it, 2 m
	s.box(Vector3(0, 0.25, 0), Vector3(2.0, 0.5, 0.6), WOOD.darkened(0.2 * (k % 2)))
	for x: float in [-0.98, 0.98]:
		for z: float in [-0.28, 0.28]:
			s.box(Vector3(x, 0.72, z), Vector3(0.04, 0.44, 0.04), GOLD)
	s.box(Vector3(0, 0.96, 0), Vector3(2.04, 0.05, 0.64), Color(0.5, 0.6, 0.62))
	s.box(Vector3(0, 0.53, 0), Vector3(1.9, 0.03, 0.5), [RED.darkened(0.3), Color(0.15, 0.2, 0.34)][k % 2])
	for i in 7:
		if s.rand(0, 1) < 0.6:
			s.box(Vector3(-0.8 + i * 0.27, 0.58, s.rand(-0.15, 0.15)), Vector3(0.1, 0.07, 0.08), [GOLD, WHITE, STEEL][i % 3])


static func teller(s: Shape, _k: int) -> void:           ## a window at the bank, 1.6 m
	s.box(Vector3(0, 0.55, 0), Vector3(1.6, 1.1, 0.5), WOOD)
	s.box(Vector3(0, 1.12, 0), Vector3(1.64, 0.06, 0.66), Color(0.3, 0.36, 0.34))
	for x: float in [-0.78, 0.78]:
		s.box(Vector3(x, 1.75, 0), Vector3(0.08, 1.2, 0.1), GOLD)
	for i in 9:
		s.rod(Vector3(-0.64 + i * 0.16, 1.45 if i in [3, 4, 5] else 1.15, 0), Vector3(-0.64 + i * 0.16, 2.3, 0), 0.014, GOLD, 4)
	s.box(Vector3(0, 2.36, 0), Vector3(1.64, 0.14, 0.14), WOOD)


static func gondola(s: Shape, k: int) -> void:           ## a supermarket shelf, both sides, 2.4 m long along x; k >= 6 has been emptied
	var back := Color(0.72, 0.7, 0.64)
	s.box(Vector3(0, 0.08, 0), Vector3(2.4, 0.16, 1.0), DARK)
	s.box(Vector3(0, 1.0, 0), Vector3(2.4, 1.9, 0.06), back)
	for y: float in [0.18, 0.68, 1.16, 1.62]:
		s.box(Vector3(0, y, 0), Vector3(2.4, 0.04, 1.0 if y < 0.2 else 0.84), back.darkened(0.12))
		for side: float in [-1.0, 1.0]:
			s.box(Vector3(0, y - 0.01, side * (0.5 if y < 0.2 else 0.42)), Vector3(2.4, 0.06, 0.02), RED if y > 1.5 else WHITE)
			var x := -1.1
			var c: Color = CANS[int(s.rand(0, 6.99))]
			while x < 1.05:
				var wide := s.rand(0.1, 0.2)
				if s.rand(0, 1) < (0.72 if k < 6 else 0.13):
					var high := s.rand(0.16, 0.34)
					if s.rand(0, 1) < 0.25:
						c = CANS[int(s.rand(0, 6.99))]
					s.box(Vector3(x + wide * 0.5, y + 0.02 + high * 0.5, side * s.rand(0.2, 0.3)), Vector3(wide, high, 0.2), c.darkened(s.rand(0, 0.2)))
				x += wide + 0.02
	s.box(Vector3(0, 1.96, 0), Vector3(2.4, 0.05, 0.1), DARK)


static func checkout(s: Shape, k: int) -> void:          ## the belt runs along z, 3 m
	s.box(Vector3(0, 0.44, 0), Vector3(0.8, 0.88, 3.0), Color(0.3, 0.44, 0.4))
	s.box(Vector3(-0.08, 0.9, 0.6), Vector3(0.5, 0.03, 1.7), DARK)
	s.box(Vector3(0, 0.9, -1.0), Vector3(0.76, 0.05, 0.9), STEEL.lightened(0.15))
	s.box(Vector3(0.22, 1.1, -0.35), Vector3(0.34, 0.36, 0.3), Color(0.2, 0.2, 0.22), Vector2(0.9, 0.7))
	s.rod(Vector3(0.34, 0.9, -1.4), Vector3(0.34, 2.5, -1.4), 0.03, STEEL, 5)
	s.glow = 1.0 if k % 3 == 0 else 0.0
	s.box(Vector3(0.34, 2.62, -1.4), Vector3(0.44, 0.34, 0.16), Color(0.95, 0.85, 0.5) if k % 3 == 0 else Color(0.5, 0.48, 0.4))
	s.glow = 0.0
	for i in 5:
		s.box(Vector3(-0.3, 0.55 + 0.11 * (i % 2), 1.0 - i * 0.14), Vector3(0.05, 0.09, 0.1), CANS[i])


static func freezer(s: Shape, k: int) -> void:           ## standing, glass doors, 2.4 m; lit when k is even
	s.box(Vector3(0, 1.05, 0.2), Vector3(2.4, 2.1, 0.5), Color(0.8, 0.82, 0.82))
	s.box(Vector3(0, 0.16, -0.16), Vector3(2.4, 0.32, 0.4), DARK)
	s.box(Vector3(0, 2.05, -0.1), Vector3(2.4, 0.14, 0.5), RED)
	s.glow = 0.55 if k % 2 == 0 else 0.0
	s.box(Vector3(0, 1.15, -0.07), Vector3(2.3, 1.64, 0.02), Color(0.7, 0.86, 0.95) if k % 2 == 0 else Color(0.3, 0.36, 0.38))
	s.glow = 0.0
	for x in 3:
		for y in 4:
			for i in 3:
				if s.rand(0, 1) < 0.55:
					s.box(Vector3(-0.95 + x * 0.79 + i * 0.2 - 0.06, 0.52 + y * 0.4, -0.13), Vector3(0.16, 0.22, 0.1), CANS[int(s.rand(0, 6.99))])
		s.box(Vector3(-0.79 + x * 0.79, 1.15, -0.34), Vector3(0.76, 1.72, 0.03) if k == 5 and x == 1 else Vector3(0.02, 1.72, 0.05), STEEL)
		s.box(Vector3(-0.52 + x * 0.79, 1.15, -0.36), Vector3(0.04, 0.6, 0.05), DARK)


static func produce(s: Shape, k: int) -> void:           ## a sloping bin of what used to be fruit, 2 m
	s.box(Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 1.2), Color(0.25, 0.4, 0.25))
	for i in 3:
		var c: Color = [Color(0.45, 0.28, 0.12), Color(0.36, 0.38, 0.16), Color(0.4, 0.2, 0.12), Color(0.3, 0.26, 0.2)][(i + k) % 4]
		for j in 10:
			s.rock(Vector3(-0.66 + i * 0.66 + s.rand(-0.24, 0.24), 0.84 + s.rand(0, 0.08), s.rand(-0.48, 0.48)), Vector3(0.15, 0.13, 0.15), c.darkened(s.rand(0, 0.3)))
		s.box(Vector3(-0.66 + i * 0.66, 1.02, 0.56), Vector3(0.4, 0.24, 0.02), PAPER)


static func pallet_rack(s: Shape, k: int) -> void:       ## stockroom: 3 m along x, 3.6 high
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.5, 0.5]:
			s.box(Vector3(x, 1.8, z), Vector3(0.1, 3.6, 0.1), Color(0.2, 0.34, 0.55))
	for y: float in [0.12, 1.5, 2.8]:
		for z: float in [-0.5, 0.5]:
			s.box(Vector3(0, y, z), Vector3(3.0, 0.12, 0.08), Color(0.85, 0.45, 0.12))
		s.box(Vector3(0, y + 0.07, 0), Vector3(2.9, 0.04, 1.0), WOOD)
		for i in 3:
			if s.rand(0, 1) < (0.8 if y < 2.5 else 0.55) - 0.05 * (k % 4):
				var h := s.rand(0.5, 1.05)
				s.box(Vector3(-0.95 + i * 0.95, y + 0.1 + h * 0.5, s.rand(-0.06, 0.06)), Vector3(0.85, h, 0.85), [Color(0.6, 0.46, 0.3), Color(0.55, 0.42, 0.28), Color(0.7, 0.68, 0.6), Color(0.35, 0.45, 0.5)][int(s.rand(0, 3.99))], Vector2.ONE, Vector3(0, s.rand(-0.08, 0.08), 0))


static func forklift(s: Shape, _k: int) -> void:
	var y := Color(0.85, 0.6, 0.12)
	s.box(Vector3(0, 0.65, 0.35), Vector3(1.1, 0.8, 1.5), y)
	s.box(Vector3(0, 0.8, 1.05), Vector3(1.1, 0.9, 0.5), DARK, Vector2(0.9, 0.8))
	s.box(Vector3(0, 1.1, 0.3), Vector3(0.5, 0.12, 0.5), DARK)
	s.box(Vector3(0, 1.4, 0.55), Vector3(0.5, 0.6, 0.1), DARK)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.35, 0.95]:
			s.rod(Vector3(x, 1.0, z), Vector3(x * 0.9, 2.15, z * 0.8 + 0.1), 0.04, DARK, 4)
		for z: float in [-0.25, 0.9]:
			s.disc(Vector3(x * 1.05, 0.3, z), 0.3, 0.22, DARK, 10, STEEL)
		s.box(Vector3(x * 0.6, 1.4, -0.55), Vector3(0.1, 2.6, 0.14), DARK)
		s.box(Vector3(x * 0.6, 0.16, -1.1), Vector3(0.14, 0.06, 1.1), STEEL)
	s.box(Vector3(0, 2.18, 0.3), Vector3(1.0, 0.06, 1.3), y.darkened(0.2))
	s.box(Vector3(0, 0.5, -0.64), Vector3(0.9, 0.5, 0.06), DARK)


static func cart_row(s: Shape, k: int) -> void:          ## five of them pushed into each other, along z, 2.6 m
	for i in 5 - k % 2:
		var z := -0.9 + i * 0.42
		for x: float in [-0.28, 0.28]:
			for y: float in [0.45, 0.7, 0.95]:
				s.rod(Vector3(x, y, z - 0.4), Vector3(x * 1.05, y + 0.03, z + 0.45), 0.012, STEEL.lightened(0.15), 3)
			s.rod(Vector3(x, 0.1, z + 0.4), Vector3(x, 1.0, z + 0.45), 0.018, STEEL, 4)
			s.disc(Vector3(x, 0.07, z - 0.35), 0.07, 0.04, DARK, 6)
		s.box(Vector3(0, 0.44, z), Vector3(0.54, 0.02, 0.8), STEEL)
		s.rod(Vector3(-0.3, 1.0, z + 0.46), Vector3(0.3, 1.0, z + 0.46), 0.025, RED, 5)


static func brush(s: Shape, k: int) -> void:             ## a car wash roller, standing, 2.6 high
	var c: Color = [Color(0.2, 0.42, 0.7), Color(0.75, 0.2, 0.25)][k % 2]
	s.rod(Vector3.ZERO, Vector3(0, 2.7, 0), 0.06, STEEL, 6)
	for y in 12:
		for i in 9:
			var a := TAU * i / 9.0 + y * 0.35
			var long := s.rand(0.5, 0.62)
			s.box(Vector3(cos(a) * long * 0.5, 0.25 + y * 0.2, sin(a) * long * 0.5), Vector3(long, 0.15, 0.07), c.darkened(s.rand(0, 0.25)), Vector2.ONE, Vector3(0, -a, s.rand(-0.25, 0.1)))


static func tent(s: Shape, k: int) -> void:              ## open at both ends, 4 by 6 along z
	var c: Color = [Color(0.72, 0.72, 0.66), Color(0.36, 0.4, 0.3)][k % 2]
	for x: float in [-2.0, 2.0]:
		for z: float in [-3.0, 0.0, 3.0]:
			s.rod(Vector3(x, 0, z), Vector3(x, 2.2, z), 0.04, STEEL, 5)
			s.rod(Vector3(x, 2.2, z), Vector3(0, 3.2, z), 0.035, STEEL, 5)
		for i in 4:
			var z := -2.25 + i * 1.5
			s.box(Vector3(x, 1.25, z), Vector3(0.03, 1.95, 1.5), c.darkened(s.rand(0, 0.12)))
			s.box(Vector3(x * 0.5, 2.73, z), Vector3(2.3, 0.03, 1.5), c.darkened(s.rand(0, 0.08)), Vector2.ONE, Vector3(0, 0, -0.464 * signf(x)))


static func cot_sick(s: Shape, k: int) -> void:          ## somebody was strapped to it
	s.box(Vector3(0, 0.42, 0), Vector3(0.75, 0.08, 1.95), WHITE)
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.9, 0.9]:
			s.rod(Vector3(x, 0, z), Vector3(x, 0.42, z), 0.025, STEEL, 4)
	s.box(Vector3(0, 0.5, -0.75), Vector3(0.5, 0.1, 0.34), PAPER)
	for z: float in [-0.25, 0.45]:
		s.box(Vector3(0, 0.475, z), Vector3(0.8, 0.02, 0.08), WOOD.darkened(0.3))
	if k % 2:
		s.box(Vector3(0.05, 0.47, 0.1), Vector3(0.5, 0.015, 0.8), Color(0.35, 0.05, 0.05))
	s.rod(Vector3(0.5, 0, -0.8), Vector3(0.5, 1.7, -0.8), 0.015, STEEL, 4)
	s.box(Vector3(0.5, 1.58, -0.8), Vector3(0.14, 0.24, 0.05), Color(0.75, 0.8, 0.7) if k % 3 else Color(0.5, 0.08, 0.08))


static func xray(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 2.1), WHITE, Vector2(0.9, 1))
	s.box(Vector3(0, 0.93, 0), Vector3(0.8, 0.08, 2.1), DARK)
	s.box(Vector3(0.75, 1.3, 0), Vector3(0.24, 2.6, 0.3), STEEL)
	s.box(Vector3(0.3, 2.2, 0), Vector3(0.9, 0.18, 0.22), STEEL)
	s.box(Vector3(0, 1.98, 0), Vector3(0.42, 0.42, 0.46), WHITE, Vector2(1.2, 1.2))
	s.glow = 1.2
	s.box(Vector3(0, 1.755, 0), Vector3(0.2, 0.03, 0.2), Color(0.6, 0.9, 1.0))


static func kennel(s: Shape, k: int) -> void:            ## two over two, 1.8 wide; doors stand open when k is odd
	s.box(Vector3(0, 0.95, 0.42), Vector3(1.8, 1.9, 0.06), STEEL.darkened(0.2))
	for x: float in [-0.9, 0.0, 0.9]:
		s.box(Vector3(x, 0.95, 0), Vector3(0.05, 1.9, 0.86), STEEL)
	for y: float in [0.03, 0.95, 1.88]:
		s.box(Vector3(0, y, 0), Vector3(1.8, 0.05, 0.86), STEEL)
	for x in 2:
		for y in 2:
			var open := (x + y * 2 + k) % 3 == 0
			for i in 6:
				var q := i * 0.14
				if open:
					s.rod(Vector3(-0.88 + x * 0.9, 0.08 + y * 0.92, -0.43 - q), Vector3(-0.88 + x * 0.9, 0.9 + y * 0.92, -0.43 - q), 0.01, STEEL.lightened(0.2), 3)
				else:
					s.rod(Vector3(-0.8 + x * 0.9 + q, 0.08 + y * 0.92, -0.43), Vector3(-0.8 + x * 0.9 + q, 0.9 + y * 0.92, -0.43), 0.01, STEEL.lightened(0.2), 3)
			s.box(Vector3(-0.45 + x * 0.9, 0.09 + y * 0.92, 0.05), Vector3(0.7, 0.06, 0.6), [Color(0.5, 0.35, 0.3), Color(0.35, 0.4, 0.5)][(x + y) % 2])


static func exam_table(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 1.0), STEEL.darkened(0.25))
	s.box(Vector3(0, 0.94, 0), Vector3(0.75, 0.08, 1.8), STEEL.lightened(0.15))
	if k % 2:
		s.box(Vector3(0.02, 0.985, 0.1), Vector3(0.5, 0.01, 0.9), Color(0.35, 0.05, 0.05))


static func monitor(s: Shape, k: int) -> void:           ## on a trolley; something is still counting on it when k is 1
	for x: float in [-0.2, 0.2]:
		s.rod(Vector3(x, 0.08, 0.15), Vector3(x, 1.0, 0), 0.02, STEEL, 4)
		s.disc(Vector3(x, 0.06, 0.15), 0.06, 0.04, DARK, 6)
	s.box(Vector3(0, 0.5, 0.05), Vector3(0.5, 0.05, 0.4), STEEL)
	s.box(Vector3(0, 1.2, 0), Vector3(0.5, 0.42, 0.3), WHITE)
	s.glow = 1.3 if k else 0.0
	s.box(Vector3(-0.04, 1.22, -0.16), Vector3(0.36, 0.28, 0.01), Color(0.08, 0.2, 0.14) if k else DARK)
	if k:
		for i in 6:
			s.box(Vector3(-0.18 + i * 0.056, 1.2 + (0.09 if i == 3 else -0.03 if i == 4 else 0.0), -0.17), Vector3(0.05, 0.016, 0.005), Color(0.3, 1.0, 0.5))


static func cabinet_file(s: Shape, k: int) -> void:      ## five of them in a row, 2.5 m
	for i in 5:
		var c: Color = [Color(0.42, 0.45, 0.4), Color(0.46, 0.44, 0.38)][(i + k) % 2]
		s.box(Vector3(-1.0 + i * 0.5, 0.75, 0), Vector3(0.48, 1.5, 0.62), c)
		for y in 4:
			var out := 0.28 if s.rand(0, 1) < 0.14 else 0.0
			s.box(Vector3(-1.0 + i * 0.5, 0.21 + y * 0.36, -0.32 - out * 0.5), Vector3(0.43, 0.32, 0.03 + out), c.lightened(0.07))
			s.box(Vector3(-1.0 + i * 0.5, 0.27 + y * 0.36, -0.35 - out), Vector3(0.14, 0.03, 0.02), DARK)
			if out > 0.0:
				s.box(Vector3(-1.0 + i * 0.5, 0.36 + y * 0.36, -0.45), Vector3(0.36, 0.1, 0.2), PAPER)


static func microscope(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.03, 0), Vector3(0.2, 0.06, 0.28), DARK)
	s.rod(Vector3(0, 0.05, 0.1), Vector3(0, 0.34, 0.06), 0.03, WHITE, 5)
	s.rod(Vector3(0, 0.14, -0.04), Vector3(0, 0.42, 0.1), 0.028, DARK, 6)
	s.box(Vector3(0, 0.13, -0.03), Vector3(0.14, 0.02, 0.14), DARK)


static func incubator(s: Shape, _k: int) -> void:        ## what spins the blood round
	s.box(Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.8), WHITE)
	s.loft([[Vector3(0, 0.9, 0), 0.4, 0.34, STEEL], [Vector3(0, 1.0, 0), 0.38, 0.32, STEEL], [Vector3(0, 1.08, 0), 0.2, 0.17, Color(0.3, 0.36, 0.38)]], 12)
	s.box(Vector3(0, 0.72, -0.41), Vector3(0.7, 0.2, 0.03), DARK)
	for i in 4:
		s.box(Vector3(-0.24 + i * 0.16, 0.72, -0.43), Vector3(0.07, 0.07, 0.03), [RED, GOLD, Color(0.3, 0.6, 0.35), WHITE][i])


static func vent(s: Shape, k: int) -> void:              ## on a roof
	s.box(Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 1.0), STEEL.darkened(0.15))
	if k % 2:
		s.loft([[Vector3(0, 0.9, 0), 0.2, 0.2, STEEL], [Vector3(0, 1.3, 0), 0.2, 0.2, STEEL], [Vector3(0, 1.35, 0), 0.36, 0.36, STEEL], [Vector3(0, 1.6, 0), 0.3, 0.3, STEEL], [Vector3(0, 1.72, 0), 0.1, 0.1, STEEL]], 9)
	else:
		s.box(Vector3(0, 1.0, 0), Vector3(1.2, 0.1, 1.2), STEEL)


static func skylight(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.12, 0), Vector3(2.2, 0.24, 2.2), STEEL.darkened(0.2))
	s.glow = 0.4
	s.box(Vector3(0, 0.4, 0), Vector3(2.0, 0.36, 2.0), Color(0.5, 0.66, 0.66), Vector2(0.5, 0.5))


static func safe_box(s: Shape, _k: int) -> void:         ## a wall of little doors, 2.4 m
	s.box(Vector3(0, 1.1, 0.1), Vector3(2.4, 2.2, 0.4), GOLD.darkened(0.45))
	for x in 8:
		for y in 7:
			var open := s.rand(0, 1) < 0.15
			s.box(Vector3(-1.05 + x * 0.3, 0.2 + y * 0.3, -0.12), Vector3(0.27, 0.27, 0.03), DARK if open else GOLD.darkened(s.rand(0.1, 0.35)))
			if open:
				s.box(Vector3(-1.19 + x * 0.3, 0.2 + y * 0.3, -0.24), Vector3(0.02, 0.27, 0.25), GOLD.darkened(0.3))


static func hat_stand(s: Shape, _k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 1.75, 0), 0.03, WOOD, 6)
	s.loft([[Vector3.ZERO, 0.24, 0.24, WOOD], [Vector3(0, 0.05, 0), 0.2, 0.2, WOOD]], 8)
	for i in 4:
		var a := TAU * i / 4.0
		s.rod(Vector3(0, 1.6, 0), Vector3(cos(a) * 0.2, 1.75, sin(a) * 0.2), 0.018, WOOD, 4)
	s.loft([[Vector3(0.2, 1.74, 0), 0.19, 0.19, DARK], [Vector3(0.2, 1.77, 0), 0.19, 0.19, DARK], [Vector3(0.2, 1.78, 0), 0.11, 0.11, DARK], [Vector3(0.2, 1.9, 0), 0.1, 0.1, DARK]], 9)


static func mop(s: Shape, _k: int) -> void:
	s.loft([[Vector3.ZERO, 0.2, 0.17, GOLD], [Vector3(0, 0.34, 0), 0.25, 0.21, GOLD]], 9)
	s.rod(Vector3(0.05, 0.1, 0), Vector3(0.25, 1.5, 0.1), 0.018, WOOD, 4)
	s.box(Vector3(0, 0.31, 0), Vector3(0.36, 0.03, 0.3), Color(0.25, 0.08, 0.07))


static func wet_sign(s: Shape, _k: int) -> void:
	for z: float in [-0.1, 0.1]:
		s.box(Vector3(0, 0.32, z), Vector3(0.32, 0.64, 0.02), Color(0.9, 0.72, 0.12), Vector2(0.7, 1), Vector3(-0.28 * signf(z), 0, 0))
	s.box(Vector3(0, 0.36, -0.125), Vector3(0.14, 0.16, 0.01), DARK, Vector2.ONE, Vector3(0.28, 0, 0.3))


static func dog_bowl(s: Shape, k: int) -> void:
	s.loft([[Vector3.ZERO, 0.15, 0.15, RED if k else STEEL], [Vector3(0, 0.07, 0), 0.12, 0.12, RED if k else STEEL]], 9)
	s.box(Vector3(0, 0.072, 0), Vector3(0.14, 0.01, 0.14), WOOD)


static func cash_bag(s: Shape, _k: int) -> void:
	s.rock(Vector3(0, 0.2, 0), Vector3(0.42, 0.42, 0.36), PAPER.darkened(0.25))
	s.box(Vector3(0, 0.42, 0), Vector3(0.12, 0.1, 0.1), WOOD)


static func hydro_tank(s: Shape, _k: int) -> void:       ## lying on a cradle, 2.6 m: oxygen for the whole house
	s.disc(Vector3(0, 0.9, 0), 0.62, 2.4, Color(0.35, 0.55, 0.45), 12, Color(0.3, 0.48, 0.4))
	for x: float in [-0.8, 0.8]:
		s.box(Vector3(x, 0.25, 0), Vector3(0.2, 0.5, 1.1), DARK)
		s.disc(Vector3(x, 0.9, 0), 0.65, 0.1, STEEL, 12)
	s.rod(Vector3(0, 1.5, 0), Vector3(0, 1.8, 0), 0.05, STEEL, 5)
	s.disc(Vector3(0, 1.8, 0), 0.14, 0.04, RED, 8)


static func pickup(s: Shape, k: int) -> void:            ## drives to -Z, 5.2 m long; bed floor at 0.78, open at the back
	var c: Color = [Color(0.5, 0.14, 0.12), Color(0.62, 0.4, 0.16), Color(0.3, 0.38, 0.42)][k % 3]
	s.extrude([[-2.6, 0.45], [-2.62, 0.95], [-1.35, 1.08], [-0.85, 1.72], [0.25, 1.76], [0.4, 1.05], [0.4, 0.45]], 1.9, c)
	s.box(Vector3(0, 0.7, 1.5), Vector3(1.9, 0.16, 2.3), DARK)
	for x: float in [-0.93, 0.93]:
		s.box(Vector3(x, 0.9, 1.5), Vector3(0.08, 0.5, 2.3), c)
		s.box(Vector3(x * 1.01, 1.38, -0.3), Vector3(0.03, 0.42, 0.9), Color(0.2, 0.28, 0.33), Vector2(1, 0.8))
		for z: float in [-1.75, 1.6]:
			s.disc(Vector3(x * 0.96, 0.4, z), 0.4, 0.26, DARK, 10, STEEL)
		s.glow = 0.9
		s.box(Vector3(x * 0.74, 0.8, -2.63), Vector3(0.3, 0.18, 0.05), Color(1.0, 0.92, 0.7))
		s.glow = 0.0
	s.quad(Vector3(-0.8, 1.68, -0.9), Vector3(0.8, 1.68, -0.9), Vector3(0.86, 1.12, -1.34), Vector3(-0.86, 1.12, -1.34), Color(0.2, 0.28, 0.33))
	s.box(Vector3(0, 0.55, -2.68), Vector3(1.96, 0.2, 0.16), STEEL)


static func hat_duck(s: Shape, _k: int) -> void:
	var y := Color(0.95, 0.76, 0.15)
	s.rock(Vector3(0, 0.1, 0.02), Vector3(0.26, 0.2, 0.32), y)
	s.rock(Vector3(0, 0.27, -0.06), Vector3(0.18, 0.18, 0.18), y)
	s.box(Vector3(0, 0.25, -0.17), Vector3(0.09, 0.035, 0.08), Color(0.9, 0.4, 0.1))
	for x: float in [-0.05, 0.05]:
		s.box(Vector3(x, 0.3, -0.135), Vector3(0.025, 0.03, 0.02), DARK)
	s.box(Vector3(0, 0.36, -0.05), Vector3(0.1, 0.08, 0.1), DARK)
	s.box(Vector3(0, 0.325, -0.05), Vector3(0.18, 0.012, 0.18), DARK)


static func gnome(s: Shape, k: int) -> void:
	s.loft([[Vector3.ZERO, 0.1, 0.1, [Color(0.2, 0.34, 0.5), Color(0.24, 0.42, 0.26)][k % 2]], [Vector3(0, 0.2, 0), 0.08, 0.08, [Color(0.2, 0.34, 0.5), Color(0.24, 0.42, 0.26)][k % 2]]], 7, true, true)
	s.rock(Vector3(0, 0.25, 0), Vector3(0.14, 0.13, 0.13), Color(0.85, 0.62, 0.48))
	s.rock(Vector3(0, 0.19, -0.06), Vector3(0.13, 0.16, 0.08), Color(0.92, 0.9, 0.86))
	s.box(Vector3(0, 0.25, -0.075), Vector3(0.035, 0.035, 0.04), Color(0.85, 0.5, 0.42))
	s.loft([[Vector3(0, 0.29, 0), 0.085, 0.085, RED], [Vector3(0, 0.46, 0.03), 0.008, 0.008, RED]], 7, true, true)


static func baster(s: Shape, _k: int) -> void:
	s.rod(Vector3(-0.2, 0.05, 0), Vector3(0.1, 0.05, 0), 0.022, Color(0.75, 0.85, 0.88), 7)
	s.rod(Vector3(-0.3, 0.05, 0), Vector3(-0.2, 0.05, 0), 0.01, Color(0.75, 0.85, 0.88), 6)
	s.rock(Vector3(0.17, 0.06, 0), Vector3(0.17, 0.11, 0.11), RED)


static func fish_pills(s: Shape, _k: int) -> void:
	s.disc(Vector3(0, 0.1, 0), 0.07, 0.2, Color(0.2, 0.5, 0.66), 9)
	s.disc(Vector3(0, 0.22, 0), 0.072, 0.05, PAPER, 9)
	s.box(Vector3(0, 0.1, -0.068), Vector3(0.09, 0.08, 0.01), Color(0.95, 0.6, 0.2))
	s.tri(Vector3(0.045, 0.14, -0.07), Vector3(0.045, 0.06, -0.07), Vector3(0.0, 0.1, -0.075), Color(0.95, 0.6, 0.2))


static func vodka(s: Shape, _k: int) -> void:
	s.disc(Vector3(0, 0.12, 0), 0.05, 0.24, Color(0.7, 0.82, 0.86), 8)
	s.disc(Vector3(0, 0.29, 0), 0.02, 0.1, Color(0.7, 0.82, 0.86), 7)
	s.disc(Vector3(0, 0.35, 0), 0.025, 0.03, RED, 7)
	s.box(Vector3(0, 0.12, -0.05), Vector3(0.07, 0.12, 0.01), PAPER)


static func piggy(s: Shape, _k: int) -> void:
	var c := Color(0.92, 0.55, 0.6)
	s.rock(Vector3(0, 0.15, 0), Vector3(0.22, 0.2, 0.3), c)
	s.box(Vector3(0, 0.155, -0.155), Vector3(0.08, 0.06, 0.04), c.darkened(0.15))
	for x: float in [-0.06, 0.06]:
		s.box(Vector3(x, 0.25, -0.07), Vector3(0.05, 0.06, 0.03), c.darkened(0.12), Vector2(0.3, 1))
		s.box(Vector3(x * 0.6, 0.2, -0.14), Vector3(0.02, 0.02, 0.02), DARK)
		for z: float in [-0.08, 0.08]:
			s.box(Vector3(x, 0.03, z), Vector3(0.05, 0.07, 0.05), c.darkened(0.1))
	s.box(Vector3(0, 0.25, 0.03), Vector3(0.02, 0.012, 0.08), DARK)


static func deckchair(s: Shape, _k: int) -> void:
	for x: float in [-0.3, 0.3]:
		s.rod(Vector3(x, 0, 0.35), Vector3(x, 0.75, -0.25), 0.025, WOOD)
		s.rod(Vector3(x, 0, -0.4), Vector3(x, 0.9, 0.5), 0.025, WOOD)
	for i in 6:
		s.box(Vector3(0, 0.3 + absf(i - 1.0) * 0.1 + 0.02 * i, -0.28 + i * 0.13), Vector3(0.56, 0.025, 0.15), [Color(0.86, 0.4, 0.32), PAPER][i % 2], Vector2.ONE, Vector3(-0.7 if i > 1 else 0.3, 0, 0))


static func parasol(s: Shape, _k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 2.2, 0), 0.03, PAPER, 5)
	s.plate(Vector3(0, 0.05, 0), 0.28, 0.1, Color(0.5, 0.5, 0.48), 9)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var c: Color = [Color(0.86, 0.4, 0.32), PAPER][i % 2]
		var p := Vector3(cos(a) * 1.25, 1.85, sin(a) * 1.25)
		var q := Vector3(cos(b) * 1.25, 1.85, sin(b) * 1.25)
		s.tri(Vector3(0, 2.25, 0), q, p, c)
		s.tri(Vector3(0, 2.25, 0), p, q, c.darkened(0.25))


static func telescope(s: Shape, _k: int) -> void:
	for a: float in [0.2, 2.3, 4.4]:
		s.rod(Vector3(sin(a) * 0.35, 0, cos(a) * 0.35), Vector3(0, 1.1, 0), 0.02, WOOD)
	s.rod(Vector3(0, 1.05, 0.35), Vector3(0, 1.4, -0.5), 0.06, Color(0.8, 0.6, 0.25), 8)
	s.rod(Vector3(0, 1.01, 0.45), Vector3(0, 1.06, 0.33), 0.035, DARK, 8)


static func solar_rack(s: Shape, _k: int) -> void:
	for i in 3:
		var z := -1.5 + i * 1.5
		s.box(Vector3(0, 0.62, z), Vector3(3.6, 0.05, 1.1), Color(0.13, 0.18, 0.34), Vector2.ONE, Vector3(0.45, 0, 0))
		for x in 6:
			s.box(Vector3(-1.5 + x * 0.6, 0.65, z), Vector3(0.02, 0.05, 1.1), STEEL, Vector2.ONE, Vector3(0.45, 0, 0))
		for x: float in [-1.5, 1.5]:
			s.rod(Vector3(x, 0, z - 0.4), Vector3(x, 0.82, z - 0.4), 0.03, STEEL)
			s.rod(Vector3(x, 0, z + 0.4), Vector3(x, 0.42, z + 0.4), 0.03, STEEL)


static func hat_gnome(s: Shape, _k: int) -> void:
	s.loft([[Vector3(0, -0.03, 0), 0.15, 0.16, RED], [Vector3(0, 0.2, 0.01), 0.08, 0.08, RED], [Vector3(0, 0.42, 0.07), 0.008, 0.008, RED]], 9, true, true)
	s.loft([[Vector3(0, -0.05, 0), 0.155, 0.165, RED.darkened(0.25)], [Vector3(0, 0.0, 0), 0.155, 0.165, RED.darkened(0.25)]], 9, true, true)


static func hat_antlers(s: Shape, _k: int) -> void:
	var c := Color(0.62, 0.48, 0.34)
	s.rod(Vector3(-0.15, -0.01, 0), Vector3(0.15, -0.01, 0), 0.014, DARK, 5)
	for x: float in [-1.0, 1.0]:
		s.rod(Vector3(0.07 * x, 0, 0), Vector3(0.2 * x, 0.2, 0.02), 0.016, c, 5)
		s.rod(Vector3(0.2 * x, 0.2, 0.02), Vector3(0.17 * x, 0.38, 0.0), 0.013, c, 5)
		s.rod(Vector3(0.13 * x, 0.1, 0.01), Vector3(0.24 * x, 0.12, -0.06), 0.01, c, 4)
		s.rod(Vector3(0.2 * x, 0.2, 0.02), Vector3(0.3 * x, 0.28, 0.0), 0.011, c, 4)
		s.rod(Vector3(0.185 * x, 0.3, 0.01), Vector3(0.26 * x, 0.37, 0.0), 0.009, c, 4)


static func ammo_press(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 0.7), WOOD)
	s.box(Vector3(0, 0.83, 0), Vector3(1.4, 0.06, 0.8), WOOD.darkened(0.2))
	s.box(Vector3(-0.2, 1.15, 0), Vector3(0.2, 0.6, 0.24), Color(0.2, 0.36, 0.3))
	s.box(Vector3(-0.2, 1.5, 0.06), Vector3(0.3, 0.14, 0.4), Color(0.2, 0.36, 0.3))
	s.rod(Vector3(-0.2, 1.48, 0.2), Vector3(0.35, 1.75, 0.2), 0.025, STEEL)
	s.rock(Vector3(0.37, 1.77, 0.2), Vector3(0.09, 0.09, 0.09), RED)
	for i in 12:
		s.rod(Vector3(0.2 + (i % 4) * 0.07, 0.86, -0.12 + (i / 4) * 0.08), Vector3(0.2 + (i % 4) * 0.07, 0.95, -0.12 + (i / 4) * 0.08), 0.014, Color(0.82, 0.62, 0.25), 5)


static func breakfast(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.7), Color(0.55, 0.57, 0.56))
	s.box(Vector3(0, 0.45, 0.36), Vector3(0.6, 0.4, 0.02), DARK)
	s.box(Vector3(0, 0.92, 0), Vector3(1.0, 0.05, 0.8), DARK)
	s.plate(Vector3(-0.2, 0.98, 0.05), 0.2, 0.05, DARK, 10)
	s.rod(Vector3(-0.36, 0.99, 0.15), Vector3(-0.62, 1.02, 0.35), 0.015, DARK)
	for p: Vector3 in [Vector3(-0.26, 1.02, 0.02), Vector3(-0.13, 1.02, 0.1)]:
		s.plate(p, 0.07, 0.015, Color(0.95, 0.94, 0.9), 8)
		s.rock(p + Vector3(0, 0.015, 0), Vector3(0.05, 0.04, 0.05), Color(0.98, 0.72, 0.15))
	s.loft([[Vector3(0.27, 0.95, 0), 0.11, 0.11, Color(0.2, 0.45, 0.45)], [Vector3(0.27, 1.15, 0), 0.08, 0.08, Color(0.2, 0.45, 0.45)]], 8, true, true)
	s.rod(Vector3(-0.35, 0.9, -0.3), Vector3(-0.35, 2.4, -0.3), 0.06, DARK, 6)


static func antenna(s: Shape, _k: int) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		s.rod(Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3(cos(a) * 0.08, 9.0, sin(a) * 0.08), 0.025, STEEL, 4)
	for k in 12:
		var r := lerpf(0.34, 0.1, k / 12.0)
		for i in 3:
			var a := TAU * i / 3.0
			var b := TAU * (i + 1) / 3.0
			s.rod(Vector3(cos(a) * r, 0.5 + k * 0.72, sin(a) * r), Vector3(cos(b) * r, 0.5 + k * 0.72 + 0.35, sin(b) * r), 0.012, STEEL, 3)
	s.rod(Vector3(0, 9, 0), Vector3(0, 11, 0), 0.02, STEEL, 4)
	for y: float in [9.3, 9.9, 10.5]:
		s.rod(Vector3(-0.6, y, 0), Vector3(0.6, y, 0), 0.014, STEEL, 3)
	s.glow = 2.0
	s.box(Vector3(0, 11.05, 0), Vector3(0.1, 0.1, 0.1), Color(1.0, 0.2, 0.15))
	s.glow = 0.0
