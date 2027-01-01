## Everything that stands around. Each function takes a seed and returns one mesh; get_mesh keeps them.
class_name Props

static var _made := {}
const RUST := Color(0.45, 0.24, 0.12)
const STEEL := Color(0.45, 0.47, 0.49)
const DARK := Color(0.12, 0.12, 0.13)
const WOOD := Color(0.42, 0.3, 0.19)
const GLASS := Color(0.2, 0.28, 0.33)
const CONCRETE := Color(0.52, 0.52, 0.5)


static func get_mesh(name: String, p_seed := 0) -> ArrayMesh:
	var key := "%s/%d" % [name, p_seed]
	if not _made.has(key):
		var s := Shape.new(hash(key))
		((Town if name in Town.ALL else Shop if name in Shop.ALL else Props) as GDScript).call(name, s, p_seed)
		_made[key] = s.commit(name in LEAFY)
	return _made[key]

const LEAFY := ["scarecrow"]

# --- On wheels -----------------------------------------------------------------------------------------------

static func car(s: Shape, k: int) -> void:
	var paint: Color = [Color(0.82, 0.62, 0.14), Color(0.3, 0.48, 0.56), Color(0.6, 0.18, 0.14), Color(0.72, 0.7, 0.64), Color(0.27, 0.4, 0.28)][k % 5]
	s.shade = 0.05
	s.extrude([[-2.2, 0.35], [-2.25, 0.7], [-2.1, 0.88], [-0.95, 0.98], [1.25, 1.0], [2.15, 0.95], [2.25, 0.65], [2.2, 0.35]], 1.72, paint)
	s.extrude([[-0.95, 0.98], [-0.35, 1.45], [0.85, 1.47], [1.45, 1.0]], 1.56, paint, 0.0, 0.12, 1.2)
	var glass := GLASS if k % 2 == 0 else Color(0.62, 0.68, 0.7)
	for x: float in [-1.0, 1.0]:
		s.quad(Vector3(0.795 * x, 1.02, -0.72), Vector3(0.7 * x, 1.4, -0.28), Vector3(0.7 * x, 1.4, 0.22), Vector3(0.795 * x, 1.02, 0.22), glass) if x > 0 else s.quad(Vector3(0.795 * x, 1.02, 0.22), Vector3(0.7 * x, 1.4, 0.22), Vector3(0.7 * x, 1.4, -0.28), Vector3(0.795 * x, 1.02, -0.72), glass)
		s.quad(Vector3(0.795 * x, 1.02, 0.3), Vector3(0.7 * x, 1.4, 0.3), Vector3(0.7 * x, 1.4, 0.82), Vector3(0.795 * x, 1.02, 1.2), glass) if x > 0 else s.quad(Vector3(0.795 * x, 1.02, 1.2), Vector3(0.7 * x, 1.4, 0.82), Vector3(0.7 * x, 1.4, 0.3), Vector3(0.795 * x, 1.02, 0.3), glass)
		s.box(Vector3(0.875 * x, 0.62, 0.25), Vector3(0.02, 0.04, 2.6), paint.darkened(0.35))
		s.box(Vector3(0.6 * x, 0.72, -2.23), Vector3(0.34, 0.16, 0.06), Color(0.9, 0.88, 0.75))
		s.box(Vector3(0.62 * x, 0.72, 2.24), Vector3(0.34, 0.14, 0.05), Color(0.6, 0.08, 0.06))
		for z: float in [-1.42, 1.38]:
			var flat := (k + int(z > 0) + int(x > 0)) % 4 == 0
			s.disc(Vector3(0.78 * x, 0.32 if not flat else 0.27, z), 0.33, 0.24, DARK, 10)
			s.disc(Vector3(0.905 * x, 0.32 if not flat else 0.27, z), 0.17, 0.02, STEEL.darkened(0.2), 8)
	s.quad(Vector3(-0.66, 1.42, -0.41), Vector3(0.66, 1.42, -0.41), Vector3(0.74, 1.02, -0.94), Vector3(-0.74, 1.02, -0.94), glass)
	s.quad(Vector3(0.66, 1.43, 0.93), Vector3(-0.66, 1.43, 0.93), Vector3(-0.74, 1.04, 1.44), Vector3(0.74, 1.04, 1.44), glass)
	s.box(Vector3(0, 0.45, -2.26), Vector3(1.7, 0.16, 0.1), STEEL.darkened(0.25))
	s.box(Vector3(0, 0.45, 2.27), Vector3(1.7, 0.16, 0.1), STEEL.darkened(0.25))
	for i in 7:                      # rust
		var p := Vector3(s.rand(-0.7, 0.7), s.rand(0.965, 0.985), s.rand(-1.9, -1.1))
		s.box(p, Vector3(s.rand(0.1, 0.35), 0.02, s.rand(0.1, 0.3)), RUST.darkened(s.rand(0, 0.2)), Vector2(0.8, 0.8), Vector3(0.09, s.rand(0, 3), 0))
		var side: float = s.pick([-1.0, 1.0])
		s.box(Vector3(0.862 * side, s.rand(0.42, 0.8), s.rand(-1.9, 1.9)), Vector3(0.015, s.rand(0.08, 0.2), s.rand(0.1, 0.5)), RUST, Vector2(0.8, 0.7))


static func truck(s: Shape, k: int) -> void:              ## taco truck / box truck; the serving side faces +X
	var paint: Color = [Color(0.93, 0.72, 0.2), Color(0.75, 0.76, 0.75)][k % 2]
	var red := Color(0.72, 0.16, 0.12)
	s.shade = 0.04
	s.extrude([[-3.3, 0.45], [-3.35, 1.1], [-2.5, 1.25], [-2.1, 2.1], [-1.5, 2.15], [-1.5, 0.45]], 2.0, red if k % 2 == 0 else Color(0.25, 0.35, 0.45))
	s.box(Vector3(0, 1.75, 1.05), Vector3(2.2, 2.5, 4.9), paint)
	s.box(Vector3(0, 0.5, 0.6), Vector3(1.7, 0.2, 5.6), DARK)
	s.quad(Vector3(-0.85, 2.04, -2.16), Vector3(0.85, 2.04, -2.16), Vector3(0.9, 1.3, -2.5), Vector3(-0.9, 1.3, -2.5), GLASS)
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.75 * x, 0.85, -3.34), Vector3(0.3, 0.2, 0.08), Color(0.95, 0.9, 0.75))
		s.box(Vector3(1.01 * x, 1.6, -1.85), Vector3(0.02, 0.5, 0.6), GLASS, Vector2(1, 0.7))
		for z: float in [-2.5, 2.2]:
			s.disc(Vector3(0.85 * x, 0.42, z), 0.42, 0.3, DARK, 10)
			s.disc(Vector3(1.01 * x, 0.42, z), 0.2, 0.02, STEEL, 8)
	if k % 2 == 0:
		s.box(Vector3(1.11, 1.95, 1.0), Vector3(0.03, 1.0, 2.8), Color(0.16, 0.12, 0.1))
		s.box(Vector3(1.32, 1.42, 1.0), Vector3(0.45, 0.06, 2.9), STEEL)
		for i in 8:                      # awning
			s.box(Vector3(1.55, 2.62, -0.44 + i * 0.41), Vector3(1.05, 0.05, 0.41), red if i % 2 == 0 else Color(0.93, 0.9, 0.82), Vector2.ONE, Vector3(0, 0, -0.35))
		s.box(Vector3(1.12, 0.95, 1.0), Vector3(0.03, 0.3, 4.6), red)
		_taco(s, Vector3(0, 3.55, 1.0), 1.0)
		s.glow = 1.2
		for i in 9:
			s.box(Vector3(1.13, 2.95, -1.0 + i * 0.5), Vector3(0.07, 0.08, 0.08), Color(1.0, 0.8, 0.4))
		s.glow = 0.0
	else:
		s.box(Vector3(0, 1.75, 3.52), Vector3(2.0, 2.2, 0.05), STEEL)


static func _taco(s: Shape, at: Vector3, k: float) -> void:
	var shell := Color(0.94, 0.72, 0.3)
	var half := []
	for i in 9:
		var a := PI * i / 8.0
		half.append([at.z + cos(a) * 1.0 * k, at.y - 0.5 * k + sin(a) * 0.85 * k])
	s.extrude(half, 0.1 * k, shell, at.x - 0.24 * k)
	s.extrude(half, 0.1 * k, shell, at.x + 0.24 * k)
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		s.rock(at + Vector3(0, -0.45 * k + sin(a) * 0.8 * k, cos(a) * 0.92 * k), Vector3(0.44, 0.26, 0.3) * k, [Color(0.36, 0.55, 0.18), Color(0.75, 0.2, 0.12), Color(0.45, 0.25, 0.14)][i % 3])


static func fire_truck(s: Shape, _k: int) -> void:
	var red := Color(0.68, 0.11, 0.08)
	s.extrude([[-3.9, 0.5], [-3.95, 1.4], [-3.6, 2.55], [-1.9, 2.55], [-1.9, 0.5]], 2.3, red)
	s.box(Vector3(0, 1.55, 1.2), Vector3(2.3, 2.0, 5.9), red)
	s.box(Vector3(0, 1.1, 0), Vector3(2.34, 0.18, 7.7), Color(0.9, 0.88, 0.8))
	s.quad(Vector3(-1.0, 2.42, -3.67), Vector3(1.0, 2.42, -3.67), Vector3(1.05, 1.5, -3.97), Vector3(-1.05, 1.5, -3.97), GLASS)
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(1.16 * x, 1.95, -2.8), Vector3(0.02, 0.7, 1.1), GLASS)
		for z: float in [-0.9, 0.6, 2.1, 3.4]:
			s.box(Vector3(1.16 * x, 1.75, z), Vector3(0.03, 1.0, 1.2), STEEL.lightened(0.15))
		for z: float in [-2.9, 1.5, 2.6]:
			s.disc(Vector3(0.95 * x, 0.5, z), 0.5, 0.35, DARK, 10)
		s.rod(Vector3(0.35 * x, 2.75, -1.6), Vector3(0.35 * x, 2.95, 4.4), 0.06, STEEL)
		s.box(Vector3(0.6 * x, 2.63, -3.0), Vector3(0.5, 0.16, 0.25), Color(0.2, 0.35, 0.75) if x > 0 else Color(0.85, 0.12, 0.1))
	for i in 11:
		s.box(Vector3(0, 2.78 + i * 0.018, -1.3 + i * 0.55), Vector3(0.7, 0.05, 0.05), STEEL)


static func helicopter(s: Shape, _k: int) -> void:
	var paint := Color(0.3, 0.36, 0.28)
	s.at = Transform3D(Basis.from_euler(Vector3(0.16, 0, 0.28)), Vector3(0, 0.1, 0))
	s.at = s.at * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.3, 0))
	s.loft([[Vector3(0, -2.4, 0.1), 0.4, 0.35, GLASS], [Vector3(0, -1.6, 0), 0.95, 0.9, GLASS], [Vector3(0, -0.6, 0), 1.1, 1.1, paint], [Vector3(0, 1.0, 0), 1.0, 1.05, paint], [Vector3(0, 1.8, -0.35), 0.45, 0.45, paint], [Vector3(0, 5.2, -0.7), 0.16, 0.2, paint]], 9)
	s.at = Transform3D(Basis.from_euler(Vector3(0.16, 0, 0.28)), Vector3(0, 0.1, 0))
	s.box(Vector3(0, 2.4, 5.2), Vector3(0.1, 1.3, 0.7), Color(0.75, 0.25, 0.12), Vector2(1, 0.6))
	s.box(Vector3(0, 2.6, 0.1), Vector3(0.4, 0.5, 0.6), DARK)
	for i in 3:
		var a := i * TAU / 3 + 0.4
		s.box(Vector3(cos(a) * 1.9, 2.85 - 0.12 * i, sin(a) * 1.9 + 0.1), Vector3(3.8, 0.05, 0.28), DARK, Vector2.ONE, Vector3(0, -a, -0.06 - 0.1 * i))
	for x: float in [-1.0, 1.0]:
		s.rod(Vector3(0.95 * x, 0.12, -1.8), Vector3(0.95 * x, 0.12, 1.4), 0.06, STEEL)

# --- Small stuff -----------------------------------------------------------------------------------------------

static func crate(s: Shape, k: int) -> void:
	var tone := WOOD.lightened(0.08 * (k % 3))
	s.box(Vector3(0, 0.5, 0), Vector3(1, 1, 1), tone.darkened(0.2))
	for y: float in [0.08, 0.5, 0.92]:
		s.box(Vector3(0, y, 0), Vector3(1.06, 0.14, 1.06), tone)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.box(Vector3(0.48 * x, 0.5, 0.48 * z), Vector3(0.13, 1.0, 0.13), tone.lightened(0.06))


static func barrel(s: Shape, k: int) -> void:
	var tone: Color = [Color(0.2, 0.36, 0.5), Color(0.6, 0.2, 0.13), Color(0.36, 0.4, 0.27), RUST][k % 4]
	s.shade = 0.08
	s.loft([[Vector3.ZERO, 0.29, 0.29, tone], [Vector3(0, 0.3, 0), 0.31, 0.31, tone.darkened(0.25)], [Vector3(0, 0.34, 0), 0.29, 0.29, tone], [Vector3(0, 0.6, 0), 0.31, 0.31, tone.darkened(0.25)],
			[Vector3(0, 0.64, 0), 0.29, 0.29, tone], [Vector3(0, 0.9, 0), 0.29, 0.29, tone.darkened(0.3)]], 9)


static func pallet(s: Shape, k: int) -> void:
	for y in 1 + k % 4:
		for i in 6:
			s.box(Vector3(-0.5 + i * 0.2, 0.13 + y * 0.16, 0), Vector3(0.15, 0.03, 1.1), WOOD.lightened(s.rand(0, 0.15)))
		for z: float in [-0.5, 0.0, 0.5]:
			s.box(Vector3(0, 0.06 + y * 0.16, z), Vector3(1.15, 0.1, 0.1), WOOD.darkened(0.2))


static func hay(s: Shape, k: int) -> void:
	var tone := Color(0.78, 0.6, 0.26)
	s.shade = 0.12
	if k % 2 == 0:
		s.at = Transform3D(Basis.IDENTITY, Vector3(0, 0.72, 0))
		s.disc(Vector3.ZERO, 0.75, 1.3, tone.darkened(0.12), 11, tone)
		s.disc(Vector3.ZERO, 0.45, 1.34, tone.lightened(0.1), 9)
	else:
		for b: Array in [[Vector3(-0.05, 0.25, 0), 0.05], [Vector3(0.1, 0.72, 0.05), 0.2]]:
			s.box(b[0], Vector3(1.2, 0.46, 0.65), tone, Vector2(0.97, 0.95), Vector3(0, b[1], 0))
			s.box(b[0], Vector3(0.05, 0.475, 0.665), RUST, Vector2.ONE, Vector3(0, b[1], 0))


static func fence(s: Shape, _k: int) -> void:              ## 3 m along x
	for x: float in [-1.45, 0.0, 1.45]:
		s.box(Vector3(x, 0.6, 0), Vector3(0.13, 1.2, 0.13), WOOD, Vector2(0.8, 0.8), Vector3(s.rand(-0.05, 0.05), 0, s.rand(-0.06, 0.06)))
	for y: float in [0.45, 0.9]:
		s.box(Vector3(0, y, 0.08), Vector3(3.0, 0.13, 0.045), WOOD.lightened(0.1), Vector2.ONE, Vector3(0, 0, s.rand(-0.03, 0.03)))


static func rubble(s: Shape, _k: int) -> void:
	s.shade = 0.1
	for i in 9:
		s.rock(Vector3(s.rand(-0.7, 0.7), 0.12, s.rand(-0.5, 0.5)), Vector3(s.rand(0.2, 0.6), s.rand(0.2, 0.5), s.rand(0.2, 0.6)), CONCRETE.darkened(s.rand(0, 0.25)))
	s.rod(Vector3(0.1, 0.1, 0), Vector3(0.5, 0.9, 0.2), 0.015, RUST, 4)


static func boulder(s: Shape, k: int) -> void:
	s.shade = 0.08
	s.rock(Vector3(0, 0.4, 0), Vector3(1.3, 1.1, 1.1), Color(0.44, 0.44, 0.45))
	if k % 2:
		s.rock(Vector3(0.7, 0.2, 0.4), Vector3(0.6, 0.5, 0.7), Color(0.4, 0.41, 0.43))


static func dumpster(s: Shape, k: int) -> void:
	var tone: Color = [Color(0.18, 0.36, 0.27), Color(0.2, 0.32, 0.45)][k % 2]
	s.box(Vector3(0, 0.62, 0), Vector3(1.9, 1.0, 1.0), tone, Vector2(1.06, 1.15))
	for x: float in [-0.6, 0.0, 0.6]:
		s.box(Vector3(x, 0.62, -0.55), Vector3(0.08, 0.95, 0.06), tone.darkened(0.2), Vector2.ONE, Vector3(-0.07, 0, 0))
	s.box(Vector3(0, 1.2, 0.0), Vector3(2.05, 0.06, 1.2), DARK, Vector2.ONE, Vector3(0.12, 0, 0))
	s.box(Vector3(0.3, 0.12, 0.8), Vector3(0.5, 0.35, 0.4), Color(0.1, 0.1, 0.11), Vector2(0.6, 0.6))


static func hydrant(s: Shape, _k: int) -> void:
	var red := Color(0.75, 0.15, 0.1)
	s.loft([[Vector3.ZERO, 0.16, 0.16, red.darkened(0.3)], [Vector3(0, 0.06, 0), 0.11, 0.11, red], [Vector3(0, 0.55, 0), 0.11, 0.11, red], [Vector3(0, 0.58, 0), 0.14, 0.14, red.darkened(0.2)], [Vector3(0, 0.66, 0), 0.1, 0.1, red], [Vector3(0, 0.76, 0), 0.03, 0.03, STEEL]], 8)
	s.disc(Vector3(0, 0.42, 0), 0.055, 0.36, STEEL, 7)


static func trash(s: Shape, _k: int) -> void:
	for i in 3:
		s.loft([[Vector3(i * 0.42 - 0.4, 0, s.rand(-0.15, 0.15)), 0.2, 0.18, Color(0.09, 0.09, 0.1)], [Vector3(i * 0.42 - 0.4, 0.22, 0), 0.25, 0.23, Color(0.11, 0.11, 0.12)], [Vector3(i * 0.42 - 0.4, 0.46, 0), 0.06, 0.06, Color(0.09, 0.09, 0.1)]], 7, true, true, 0.0, 0.15)
	s.box(Vector3(0.1, 0.14, 0.42), Vector3(0.45, 0.28, 0.32), Color(0.6, 0.45, 0.28), Vector2.ONE, Vector3(0, 0.5, 0))


static func cone(s: Shape, _k: int) -> void:
	var o := Color(0.95, 0.4, 0.08)
	s.box(Vector3(0, 0.02, 0), Vector3(0.4, 0.04, 0.4), o.darkened(0.3))
	s.loft([[Vector3(0, 0.04, 0), 0.15, 0.15, o], [Vector3(0, 0.25, 0), 0.105, 0.105, Color(0.93, 0.92, 0.9)], [Vector3(0, 0.4, 0), 0.07, 0.07, o], [Vector3(0, 0.62, 0), 0.025, 0.025, o]], 8)


static func bench_seat(s: Shape, _k: int) -> void:
	for i in 3:
		s.box(Vector3(0, 0.45, -0.18 + i * 0.17), Vector3(1.7, 0.05, 0.14), WOOD)
	for i in 2:
		s.box(Vector3(0, 0.68 + i * 0.18, 0.27), Vector3(1.7, 0.14, 0.05), WOOD, Vector2.ONE, Vector3(-0.15, 0, 0))
	for x: float in [-0.7, 0.7]:
		s.box(Vector3(x, 0.45, 0.05), Vector3(0.07, 0.9, 0.5), DARK, Vector2(1, 0.4))


static func campfire(s: Shape, _k: int) -> void:
	for i in 9:
		var a := TAU * i / 9
		s.rock(Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), Vector3(0.32, 0.28, 0.3), Color(0.4, 0.4, 0.42))
	for i in 5:
		var a := TAU * i / 5
		s.rod(Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42), Vector3(cos(a + 2.7) * 0.1, 0.45, sin(a + 2.7) * 0.1), 0.05, Color(0.2, 0.13, 0.09))


static func flame(s: Shape, _k: int) -> void:
	s.glow = 0.75
	s.sway = 1.6
	for i in 7:
		var a := TAU * i / 7
		var r := 0.22 if i % 2 else 0.1
		s.loft([[Vector3(cos(a) * r, 0.1, sin(a) * r), 0.05, 0.05, Color(1, 0.18, 0.02)], [Vector3(cos(a) * r, 0.3, sin(a) * r), 0.09, 0.09, Color(1, 0.3, 0.03)], [Vector3(cos(a) * r * 0.5, s.rand(0.6, 1.05), sin(a) * r * 0.5), 0.005, 0.005, Color(1, 0.45, 0.05)]], 5)


static func lamp(s: Shape, k: int) -> void:               ## street lamp; light comes from the zone
	s.loft([[Vector3.ZERO, 0.14, 0.14, DARK], [Vector3(0, 0.5, 0), 0.07, 0.07, DARK], [Vector3(0, 4.6, 0), 0.05, 0.05, DARK]], 6)
	s.rod(Vector3(0, 4.5, 0), Vector3(0, 4.8, -0.9), 0.04, DARK)
	s.box(Vector3(0, 4.78, -1.05), Vector3(0.26, 0.1, 0.5), DARK)
	s.glow = 2.0 if k == 0 else 0.0
	s.box(Vector3(0, 4.72, -1.05), Vector3(0.2, 0.03, 0.42), Color(1.0, 0.82, 0.5) if k == 0 else Color(0.4, 0.4, 0.36))


static func lantern(s: Shape, k: int) -> void:            ## the safe place: post with a lantern and chalk marks. k = 1: lit
	s.box(Vector3(0, 1.1, 0), Vector3(0.16, 2.2, 0.16), WOOD, Vector2(0.9, 0.9))
	s.box(Vector3(0, 2.05, -0.25), Vector3(0.1, 0.1, 0.6), WOOD)
	for i in 5:
		s.box(Vector3(-0.05 + i * 0.022, 1.3, -0.085), Vector3(0.008, 0.13, 0.01), Color(0.95, 0.95, 0.92), Vector2.ONE, Vector3(0, 0, 0.0 if i < 4 else 1.1))
	s.loft([[Vector3(0, 1.55, -0.48), 0.11, 0.11, DARK], [Vector3(0, 1.6, -0.48), 0.09, 0.09, DARK]], 6)
	s.loft([[Vector3(0, 1.86, -0.48), 0.12, 0.12, DARK], [Vector3(0, 1.97, -0.48), 0.03, 0.03, DARK]], 6)
	s.glow = 2.2 if k else 0.0
	s.loft([[Vector3(0, 1.6, -0.48), 0.075, 0.075, Color(1, 0.72, 0.3) if k else GLASS], [Vector3(0, 1.86, -0.48), 0.085, 0.085, Color(1, 0.72, 0.3)]], 6)


static func power_pole(s: Shape, _k: int) -> void:
	s.loft([[Vector3.ZERO, 0.16, 0.16, WOOD.darkened(0.25)], [Vector3(0, 8.5, 0), 0.11, 0.11, WOOD.darkened(0.25)]], 6)
	for y: float in [7.4, 8.1]:
		s.box(Vector3(0, y, 0), Vector3(2.2, 0.12, 0.12), WOOD.darkened(0.2))
		for x: float in [-0.95, -0.45, 0.45, 0.95]:
			s.loft([[Vector3(x, y + 0.06, 0), 0.05, 0.05, Color(0.5, 0.7, 0.72)], [Vector3(x, y + 0.2, 0), 0.03, 0.03, Color(0.5, 0.7, 0.72)]], 5)


static func traffic_light(s: Shape, _k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 5.2, 0), 0.07, STEEL.darkened(0.3))
	s.rod(Vector3(0, 5.1, 0), Vector3(-2.6, 5.3, 0), 0.05, STEEL.darkened(0.3))
	for x: float in [-1.2, -2.5]:
		s.box(Vector3(x, 4.85, 0), Vector3(0.32, 0.85, 0.24), Color(0.78, 0.62, 0.12))
		for i in 3:
			s.box(Vector3(x, 5.1 - i * 0.26, -0.13), Vector3(0.18, 0.18, 0.05), [Color(0.5, 0.08, 0.06), Color(0.5, 0.4, 0.08), Color(0.08, 0.4, 0.2)][i])


static func grave(s: Shape, k: int) -> void:
	var tone := Color(0.55, 0.56, 0.56).darkened(0.06 * (k % 3))
	s.box(Vector3(0, 0.08, 0), Vector3(0.9, 0.16, 0.4), tone.darkened(0.15))
	if k % 3 == 2:
		s.box(Vector3(0, 0.7, 0), Vector3(0.18, 1.2, 0.14), tone)
		s.box(Vector3(0, 0.95, 0), Vector3(0.7, 0.17, 0.14), tone)
	else:
		s.loft([[Vector3(0, 0.14, 0), 0.38, 0.1, tone], [Vector3(0, 0.75, 0), 0.38, 0.1, tone], [Vector3(0, 0.98, 0), 0.22, 0.09, tone]], 8, true, true, PI / 8)


static func stall(s: Shape, k: int) -> void:              ## market stand
	var cloth: Color = [Color(0.75, 0.2, 0.15), Color(0.2, 0.45, 0.5), Color(0.8, 0.6, 0.15)][k % 3]
	s.box(Vector3(0, 0.45, 0), Vector3(2.2, 0.9, 0.8), WOOD)
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(x, 1.2, 0.35), Vector3(0.08, 2.4, 0.08), WOOD.darkened(0.2))
		s.box(Vector3(x, 1.05, -0.5), Vector3(0.08, 2.1, 0.08), WOOD.darkened(0.2))
	for i in 7:
		s.box(Vector3(-1.02 + i * 0.34, 2.27, -0.1), Vector3(0.34, 0.04, 1.4), cloth if i % 2 else Color(0.9, 0.87, 0.8), Vector2.ONE, Vector3(-0.25, 0, 0))


static func generator(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.55, 0), Vector3(1.5, 0.9, 0.8), Color(0.85, 0.6, 0.12))
	s.box(Vector3(0, 0.08, 0), Vector3(1.7, 0.16, 0.95), DARK)
	for i in 5:
		s.box(Vector3(-0.45 + i * 0.12, 0.6, -0.41), Vector3(0.05, 0.5, 0.03), DARK)
	s.box(Vector3(0.45, 0.65, -0.41), Vector3(0.4, 0.35, 0.03), STEEL)
	s.rod(Vector3(-0.5, 1.0, 0.2), Vector3(-0.5, 1.5, 0.2), 0.05, RUST)


static func reel(s: Shape, _k: int) -> void:
	s.at = Transform3D(Basis.IDENTITY, Vector3(0, 0.65, 0))
	s.disc(Vector3(-0.4, 0, 0), 0.65, 0.08, WOOD, 12)
	s.disc(Vector3(0.4, 0, 0), 0.65, 0.08, WOOD, 12)
	s.disc(Vector3.ZERO, 0.42, 0.75, DARK, 10)


static func bed(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.3, 0), Vector3(0.95, 0.1, 2.0), STEEL.darkened(0.3))
	s.box(Vector3(0, 0.42, 0), Vector3(0.9, 0.16, 1.95), Color(0.75, 0.73, 0.66))
	s.box(Vector3(0, 0.49, 0.3), Vector3(0.98, 0.08, 1.3), [Color(0.3, 0.38, 0.5), Color(0.5, 0.25, 0.2), Color(0.3, 0.42, 0.28), Color(0.55, 0.45, 0.2)][k % 4])
	s.box(Vector3(0, 0.54, -0.72), Vector3(0.6, 0.12, 0.35), Color(0.85, 0.84, 0.8), Vector2(0.85, 0.8))
	for x: float in [-0.44, 0.44]:
		for z: float in [-0.95, 0.95]:
			s.box(Vector3(x, 0.4, z), Vector3(0.05, 0.8, 0.05), DARK)


static func table(s: Shape, k: int) -> void:              ## workbench; more on it the further it is built
	s.box(Vector3(0, 0.88, 0), Vector3(2.2, 0.09, 0.85), WOOD)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.35, 0.35]:
			s.box(Vector3(x, 0.42, z), Vector3(0.1, 0.85, 0.1), WOOD.darkened(0.2))
	s.box(Vector3(0, 1.5, 0.4), Vector3(2.2, 1.2, 0.05), Color(0.35, 0.36, 0.33))
	if k > 0:
		s.box(Vector3(-0.8, 1.0, 0), Vector3(0.3, 0.2, 0.25), Color(0.2, 0.35, 0.5))
		s.rod(Vector3(-0.3, 1.2, 0.34), Vector3(-0.3, 1.95, 0.34), 0.03, STEEL)
	if k > 1:
		s.box(Vector3(0.1, 1.6, 0.35), Vector3(0.1, 0.6, 0.02), STEEL)
		s.box(Vector3(0.6, 1.0, 0), Vector3(0.5, 0.18, 0.35), Color(0.65, 0.15, 0.1))
	if k > 2:
		s.rod(Vector3(0.55, 1.15, 0.34), Vector3(0.55, 1.95, 0.34), 0.03, WOOD)
		s.box(Vector3(0.63, 1.85, 0.34), Vector3(0.24, 0.16, 0.04), Color(0.7, 0.12, 0.08))


static func locker(s: Shape, k: int) -> void:
	for i in 3:
		s.box(Vector3(-0.5 + i * 0.5, 0.95, 0), Vector3(0.48, 1.9, 0.5), Color(0.32, 0.42, 0.42).lightened(0.03 * i))
		s.box(Vector3(-0.35 + i * 0.5, 1.0, -0.26), Vector3(0.04, 0.16, 0.04), DARK)
	if k > 0:
		s.box(Vector3(0, 2.0, 0), Vector3(0.7, 0.2, 0.35), Color(0.35, 0.4, 0.22))


static func tower(s: Shape, k: int) -> void:              ## watchtower; k = 0 is only the legs
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.rod(Vector3(1.3 * x, 0, 1.3 * z), Vector3(0.95 * x, 5.4 if k else 2.6, 0.95 * z), 0.09, WOOD.darkened(0.15))
	s.rod(Vector3(-1.2, 0.5, -1.2), Vector3(1.1, 2.6, -1.1), 0.05, WOOD)
	if k:
		s.rod(Vector3(1.2, 2.7, 1.1), Vector3(-1.0, 5.2, 1.0), 0.05, WOOD)
		s.box(Vector3(0, 5.4, 0), Vector3(2.7, 0.14, 2.7), WOOD)
		for i in 4:
			var a := i * PI / 2
			s.box(Vector3(sin(a) * 1.3, 5.95, cos(a) * 1.3), Vector3(2.6 if i % 2 == 0 else 0.07, 0.5, 0.07 if i % 2 == 0 else 2.6), WOOD.lightened(0.05))
			s.box(Vector3(1.2 * (1 if i < 2 else -1), 6.5, 1.2 * (1 if i % 2 else -1)), Vector3(0.1, 2.0, 0.1), WOOD)
		s.loft([[Vector3(0, 7.45, 0), 2.2, 2.2, Color(0.4, 0.42, 0.42)], [Vector3(0, 8.3, 0), 0.05, 0.05, Color(0.4, 0.42, 0.42)]], 4, true, true, PI / 4)
		for i in 9:
			s.box(Vector3(0, 0.5 + i * 0.58, -1.3 + i * 0.03), Vector3(0.6, 0.05, 0.06), WOOD)


static func trailer(s: Shape, k: int) -> void:
	var tone: Color = [Color(0.72, 0.73, 0.7), Color(0.35, 0.52, 0.52)][k % 2]
	s.box(Vector3(0, 1.7, 0), Vector3(6.2, 2.4, 2.5), tone)
	s.box(Vector3(0, 1.2, 0), Vector3(6.24, 0.35, 2.54), Color(0.7, 0.3, 0.15))
	s.box(Vector3(0, 2.95, 0), Vector3(6.4, 0.14, 2.7), tone.darkened(0.3))
	s.box(Vector3(1.4, 1.5, -1.26), Vector3(0.85, 1.9, 0.05), Color(0.45, 0.3, 0.2))
	s.box(Vector3(1.4, 0.3, -1.6), Vector3(1.0, 0.25, 0.6), WOOD)
	for x: float in [-1.9, -0.3]:
		s.box(Vector3(x, 1.95, -1.27), Vector3(1.0, 0.75, 0.05), Color(0.95, 0.93, 0.88))
		s.glow = 0.5
		s.box(Vector3(x, 1.95, -1.29), Vector3(0.88, 0.62, 0.05), Color(0.95, 0.7, 0.35))
		s.glow = 0.0
	for x: float in [-1.6, 1.4]:
		s.disc(Vector3(0, 0.4, 0), 0.01, 0.01, DARK, 5)
		s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0.4, 0))
		s.disc(Vector3.ZERO, 0.4, 2.3, DARK, 10)
		s.at = Transform3D.IDENTITY

# --- Landmarks -----------------------------------------------------------------------------------------------

static func windmill(s: Shape, _k: int) -> void:          ## the wheel is `mill_wheel`, at 24 m
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.rod(Vector3(2.6 * x, 0, 2.6 * z), Vector3(0.4 * x, 24, 0.4 * z), 0.16, STEEL.darkened(0.15))
	for i in 7:
		var y := 1.0 + i * 3.2
		var r := lerpf(2.6, 0.4, y / 24.0)
		var r2 := lerpf(2.6, 0.4, (y + 3.2) / 24.0)
		for q: Array in [[Vector3(-r, y, -r), Vector3(r2, y + 3.2, -r2)], [Vector3(r, y, -r), Vector3(r2, y + 3.2, r2)], [Vector3(r, y, r), Vector3(-r2, y + 3.2, r2)], [Vector3(-r, y, r), Vector3(-r2, y + 3.2, -r2)]]:
			s.rod(q[0], q[1], 0.07, RUST, 4)
	s.box(Vector3(0, 24.2, 1.6), Vector3(0.12, 0.2, 4.0), STEEL)
	s.box(Vector3(0, 24.4, 3.8), Vector3(0.1, 1.8, 1.8), Color(0.75, 0.2, 0.14), Vector2(1, 0.7))


static func mill_wheel(s: Shape, _k: int) -> void:
	for i in 14:
		s.at = Transform3D(Basis(Vector3(0, 0, 1), TAU * i / 14), Vector3.ZERO)
		s.box(Vector3(0, 2.4, 0), Vector3(0.75, 2.6, 0.06), STEEL.lightened(0.25), Vector2(1.4, 1), Vector3(0, 0.45, 0))
	s.at = Transform3D.IDENTITY
	s.rock(Vector3.ZERO, Vector3(0.7, 0.7, 0.7), RUST)


static func silo(s: Shape, _k: int) -> void:
	var tone := Color(0.66, 0.67, 0.65)
	var rings := []
	for i in 9:
		rings.append([Vector3(0, i * 2.6, 0), 2.7, 2.7, tone if i % 2 else tone.darkened(0.1)])
	rings.append([Vector3(0, 20.9, 0), 2.85, 2.85, Color(0.7, 0.22, 0.15)])
	rings.append([Vector3(0, 23.0, 0), 1.6, 1.6, Color(0.7, 0.22, 0.15)])
	rings.append([Vector3(0, 24.0, 0), 0.2, 0.2, Color(0.7, 0.22, 0.15)])
	s.loft(rings, 12)
	for i in 34:
		s.box(Vector3(0, 0.6 + i * 0.6, -2.75), Vector3(0.6, 0.06, 0.1), RUST)


static func steeple(s: Shape, k: int) -> void:            ## bell tower / church
	var tone: Color = [Color(0.85, 0.83, 0.77), Color(0.55, 0.3, 0.24)][k % 2]
	s.box(Vector3(0, 8, 0), Vector3(4.2, 16, 4.2), tone, Vector2(0.92, 0.92))
	for y: float in [3.0, 8.0, 13.0]:
		for i in 4:
			var a := i * PI / 2
			s.box(Vector3(sin(a) * 2.02, y, cos(a) * 2.02), Vector3(0.9 if i % 2 == 0 else 0.12, 2.0, 0.12 if i % 2 == 0 else 0.9), DARK)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.box(Vector3(1.6 * x, 17.6, 1.6 * z), Vector3(0.5, 3.2, 0.5), tone)
	s.loft([[Vector3(0, 16.6, 0), 0.9, 0.9, Color(0.75, 0.55, 0.2)], [Vector3(0, 17.4, 0), 0.65, 0.65, Color(0.75, 0.55, 0.2)], [Vector3(0, 18.2, 0), 0.3, 0.3, Color(0.75, 0.55, 0.2)]], 9)
	s.loft([[Vector3(0, 19.2, 0), 3.1, 3.1, Color(0.27, 0.29, 0.33)], [Vector3(0, 26, 0), 0.08, 0.08, Color(0.27, 0.29, 0.33)]], 4, true, true, PI / 4)
	s.box(Vector3(0, 26.6, 0), Vector3(0.14, 1.6, 0.14), DARK)
	s.box(Vector3(0, 26.8, 0), Vector3(0.8, 0.14, 0.14), DARK)


static func water_tower(s: Shape, _k: int) -> void:
	for i in 6:
		var a := TAU * i / 6
		s.rod(Vector3(cos(a) * 3.4, 0, sin(a) * 3.4), Vector3(cos(a) * 2.4, 17, sin(a) * 2.4), 0.17, STEEL.darkened(0.2))
		s.rod(Vector3(cos(a) * 3.1, 6, sin(a) * 3.1), Vector3(cos(a + TAU / 6) * 2.7, 12, sin(a + TAU / 6) * 2.7), 0.07, RUST, 4)
	var t := Color(0.5, 0.66, 0.68)
	s.loft([[Vector3(0, 16.4, 0), 0.5, 0.5, t], [Vector3(0, 17.6, 0), 3.4, 3.4, t], [Vector3(0, 19.4, 0), 3.7, 3.7, Color(0.85, 0.84, 0.78)], [Vector3(0, 20.8, 0), 3.7, 3.7, t], [Vector3(0, 22.6, 0), 2.8, 2.8, t], [Vector3(0, 24.0, 0), 0.3, 0.3, t]], 12)


static func crane(s: Shape, _k: int) -> void:
	var y := Color(0.88, 0.62, 0.1)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.rod(Vector3(0.9 * x, 0, 0.9 * z), Vector3(0.9 * x, 25, 0.9 * z), 0.11, y, 4)
	for i in 10:
		var h := i * 2.5
		for q: Array in [[Vector3(-0.9, h, -0.9), Vector3(0.9, h + 2.5, -0.9)], [Vector3(0.9, h, 0.9), Vector3(-0.9, h + 2.5, 0.9)], [Vector3(0.9, h, -0.9), Vector3(0.9, h + 2.5, 0.9)], [Vector3(-0.9, h, 0.9), Vector3(-0.9, h + 2.5, -0.9)]]:
			s.rod(q[0], q[1], 0.05, y, 4)
	s.box(Vector3(0, 25.6, 0), Vector3(2.0, 1.6, 2.0), y)
	s.box(Vector3(0, 26.6, -7), Vector3(0.8, 0.8, 22), y, Vector2(0.4, 1))
	s.box(Vector3(0, 25.9, 5.2), Vector3(1.8, 1.6, 2.2), CONCRETE)
	s.rod(Vector3(0, 26, -13), Vector3(0, 18, -13), 0.05, DARK, 4)
	s.box(Vector3(0, 17, -13), Vector3(2.4, 2.4, 6.0), Color(0.65, 0.2, 0.14))


static func mast(s: Shape, _k: int) -> void:
	for i in 3:
		var a := TAU * i / 3
		s.rod(Vector3(cos(a) * 1.2, 0, sin(a) * 1.2), Vector3(cos(a) * 0.2, 27, sin(a) * 0.2), 0.08, Color(0.8, 0.25, 0.18), 4)
	for i in 13:
		var y := 1.0 + i * 2.0
		var r := lerpf(1.2, 0.2, y / 27.0)
		for j in 3:
			var a := TAU * j / 3
			s.rod(Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a + TAU / 3) * r, y + 1.4, sin(a + TAU / 3) * r), 0.045, Color(0.85, 0.84, 0.8) if i % 2 else Color(0.8, 0.25, 0.18), 4)
	s.glow = 3.0
	s.rock(Vector3(0, 27.3, 0), Vector3(0.5, 0.6, 0.5), Color(1, 0.15, 0.1))


static func clock_tower(s: Shape, k: int) -> void:         ## k = 1: without its hands
	var b := Color(0.56, 0.3, 0.23)
	s.box(Vector3(0, 10.5, 0), Vector3(4.4, 21, 4.4), b, Vector2(0.95, 0.95))
	s.box(Vector3(0, 16.4, 0), Vector3(4.8, 0.4, 4.8), Color(0.8, 0.77, 0.7))
	s.box(Vector3(0, 21.2, 0), Vector3(5.0, 0.5, 5.0), Color(0.8, 0.77, 0.7))
	for i in 4:
		s.at = Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		s.at = s.at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 18.9, -2.15))
		s.disc(Vector3.ZERO, 1.6, 0.3, DARK, 14)
		s.glow = 0.5
		s.disc(Vector3(0.12, 0, 0), 1.4, 0.2, Color(0.93, 0.88, 0.7), 14)
		s.glow = 0.0
		if k == 1:
			for h in 12:
				s.box(Vector3(0.24, cos(h * TAU / 12) * 1.18, sin(h * TAU / 12) * 1.18), Vector3(0.04, 0.24, 0.09), DARK, Vector2.ONE, Vector3(h * TAU / 12, 0, 0))
			continue
		s.box(Vector3(0.25, 0.45, 0), Vector3(0.05, 1.0, 0.14), DARK)
		s.box(Vector3(0.25, 0, 0.3), Vector3(0.05, 0.14, 0.7), DARK)
	s.at = Transform3D.IDENTITY
	s.loft([[Vector3(0, 21.4, 0), 3.3, 3.3, Color(0.3, 0.42, 0.4)], [Vector3(0, 26.5, 0), 0.1, 0.1, Color(0.3, 0.42, 0.4)]], 4, true, true, PI / 4)


static func taco_sign(s: Shape, _k: int) -> void:
	s.rod(Vector3.ZERO, Vector3(0, 17, 0), 0.35, STEEL.darkened(0.2), 7)
	s.glow = 0.35
	_taco(s, Vector3(0, 19.8, 0), 4.2)
	s.glow = 0.0
	s.box(Vector3(0, 16.4, 0), Vector3(0.5, 1.4, 7.0), Color(0.7, 0.15, 0.12))

# --- For puzzles and pockets -----------------------------------------------------------------------------------

static func scarecrow(s: Shape, k: int) -> void:          ## faces -Z
	var cloth: Color = SIGN[k % SIGN.size()]
	s.sway = 0.03
	s.box(Vector3(0, 1.1, 0.05), Vector3(0.09, 2.2, 0.09), WOOD)
	s.box(Vector3(0, 1.55, 0.04), Vector3(1.7, 0.08, 0.08), WOOD)
	s.loft([[Vector3(0, 0.95, 0), 0.26, 0.2, Color(0.3, 0.32, 0.4)], [Vector3(0, 1.05, 0), 0.22, 0.16, cloth], [Vector3(0, 1.62, 0), 0.25, 0.16, cloth], [Vector3(0, 1.72, 0), 0.08, 0.08, cloth]], 8, true, true, 0.0, 0.08)
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.45 * x, 1.55, 0), Vector3(0.55, 0.2, 0.18), cloth, Vector2(1, 0.8), Vector3(0, 0, -0.06 * x))
		for i in 5:
			s.blade(Vector3(0.72 * x, 1.55, 0), Vector3((0.95 + s.rand(0, 0.12)) * x, 1.55 + s.rand(-0.16, 0.14), s.rand(-0.1, 0.1)), Vector3(0, 0.02, 0.01), Color(0.85, 0.68, 0.3))
			s.blade(Vector3(0.1 * x * i / 3.0, 1.0, 0), Vector3(0.13 * x * i / 3.0, 0.68, s.rand(-0.1, 0.1)), Vector3(0.025, 0, 0), Color(0.85, 0.68, 0.3))
	s.loft([[Vector3(0, 1.72, 0), 0.09, 0.09, Color(0.78, 0.62, 0.4)], [Vector3(0, 1.86, 0), 0.17, 0.17, Color(0.78, 0.62, 0.4)], [Vector3(0, 2.03, 0), 0.14, 0.14, Color(0.78, 0.62, 0.4)]], 8)
	for x: float in [-0.065, 0.065]:
		s.box(Vector3(x, 1.92, -0.155), Vector3(0.05, 0.05, 0.03), DARK, Vector2.ONE, Vector3(0, 0, 0.78))
	s.box(Vector3(0, 1.82, -0.15), Vector3(0.14, 0.02, 0.03), DARK)
	s.loft([[Vector3(0, 2.0, 0), 0.32, 0.32, cloth.darkened(0.35)], [Vector3(0, 2.03, 0), 0.17, 0.17, cloth.darkened(0.35)], [Vector3(0, 2.25, 0.03), 0.09, 0.09, cloth.darkened(0.3)]], 8)


## The colours puzzles speak of.
const SIGN: Array[Color] = [Color(0.78, 0.16, 0.12), Color(0.16, 0.38, 0.68), Color(0.88, 0.7, 0.16), Color(0.22, 0.52, 0.24), Color(0.88, 0.86, 0.8), Color(0.5, 0.26, 0.58)]
const SIGN_NAMES := ["red", "blue", "yellow", "green", "white", "purple"]


static func bell(s: Shape, k: int) -> void:               ## hangs in a frame; size falls with k
	var big := 1.0 - 0.17 * k
	for x: float in [-0.75, 0.75]:
		s.box(Vector3(x, 1.15, 0), Vector3(0.14, 2.3, 0.14), WOOD)
	s.box(Vector3(0, 2.32, 0), Vector3(1.8, 0.16, 0.18), WOOD.darkened(0.15))
	var brass := Color(0.72, 0.52, 0.2)
	var t := Vector3(0, 2.2, 0)
	s.loft([[t + Vector3(0, -0.95, 0) * big, 0.46 * big, 0.46 * big, brass], [t + Vector3(0, -0.85, 0) * big, 0.42 * big, 0.42 * big, SIGN[k]], [t + Vector3(0, -0.62, 0) * big, 0.31 * big, 0.31 * big, brass], [t + Vector3(0, -0.2, 0) * big, 0.23 * big, 0.23 * big, brass], [t, 0.06 * big, 0.06 * big, brass]], 10)
	s.rock(t + Vector3(0, -1.0, 0) * big, Vector3(0.14, 0.18, 0.14), DARK)


static func sack(s: Shape, k: int) -> void:
	var tone := Color(0.7, 0.57, 0.38).darkened(0.05 * (k % 3))
	s.loft([[Vector3.ZERO, 0.22, 0.17, tone], [Vector3(0, 0.12, 0), 0.29, 0.21, tone], [Vector3(0, 0.42, 0), 0.25, 0.18, tone], [Vector3(0, 0.56, 0), 0.08, 0.07, RUST], [Vector3(0, 0.66, 0), 0.13, 0.1, tone]], 8, true, true, 0.2, 0.06)


static func post(s: Shape, k: int) -> void:               ## a stand for levers, valves, dials: 1.05 m
	s.box(Vector3(0, 0.5, 0), Vector3(0.42, 1.0, 0.34), STEEL.darkened(0.25), Vector2(0.9, 0.9))
	s.box(Vector3(0, 1.03, 0), Vector3(0.5, 0.07, 0.42), DARK)
	s.box(Vector3(0, 0.75, -0.17), Vector3(0.34, 0.14, 0.03), SIGN[k % SIGN.size()])


static func lever(s: Shape, _k: int) -> void:             ## turns around the origin
	s.rod(Vector3.ZERO, Vector3(0, 0.5, 0), 0.03, STEEL)
	s.rock(Vector3(0, 0.54, 0), Vector3(0.13, 0.15, 0.13), Color(0.75, 0.14, 0.1))


static func valve(s: Shape, k: int) -> void:              ## lies in the XY plane, facing -Z
	var tone: Color = SIGN[k % SIGN.size()]
	for i in 10:
		var a := TAU * i / 10
		var b := TAU * (i + 1) / 10
		s.rod(Vector3(cos(a), sin(a), 0) * 0.27, Vector3(cos(b), sin(b), 0) * 0.27, 0.035, tone)
	for i in 3:
		var a := TAU * i / 3
		s.rod(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.27, 0.025, tone.darkened(0.2))
	s.rod(Vector3(0, 0, -0.05), Vector3(0, 0, 0.3), 0.05, STEEL)


static func dial(s: Shape, k: int) -> void:               ## a round face looking to -Z, k = marks around it
	s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	s.disc(Vector3(-0.02, 0, 0), 0.5, 0.1, DARK, 16)
	s.disc(Vector3(0.04, 0, 0), 0.44, 0.04, Color(0.92, 0.89, 0.8), 16)
	s.at = Transform3D.IDENTITY
	for i in maxi(k, 1):
		var a := TAU * i / maxi(k, 1)
		s.box(Vector3(sin(a) * 0.37, cos(a) * 0.37, -0.07), Vector3(0.025, 0.1 if i % 3 == 0 else 0.055, 0.02), DARK, Vector2.ONE, Vector3(0, 0, -a))


static func hand(s: Shape, k: int) -> void:               ## clock hand pointing up, on a dial facing -Z
	s.box(Vector3(0, 0.13, -0.09), Vector3(0.05, 0.36, 0.02), [Color(0.7, 0.1, 0.08), DARK, Color(0.85, 0.62, 0.2)][k % 3], Vector2(0.4, 1))
	s.rock(Vector3(0, 0, -0.09), Vector3(0.08, 0.08, 0.05), DARK)


static func bulb(s: Shape, _k: int) -> void:
	s.rock(Vector3.ZERO, Vector3(0.24, 0.24, 0.16), Color.WHITE)


static func panel(s: Shape, k: int) -> void:              ## a board on two legs, k = tone. 1.9 x 1.1 m face at 1.45 m, looking to -Z
	var tone: Color = [Color(0.27, 0.3, 0.29), Color(0.35, 0.26, 0.18), Color(0.3, 0.31, 0.34)][k % 3]
	for x: float in [-0.85, 0.85]:
		s.box(Vector3(x, 0.95, 0.06), Vector3(0.1, 1.9, 0.1), DARK)
	s.box(Vector3(0, 1.45, 0), Vector3(2.0, 1.2, 0.1), tone.darkened(0.3))
	s.box(Vector3(0, 1.45, -0.03), Vector3(1.86, 1.06, 0.08), tone)


static func note(s: Shape, k: int) -> void:               ## paper on a stake, so it can be seen from the corridor
	s.box(Vector3(0, 0.65, 0.03), Vector3(0.09, 1.3, 0.05), WOOD)
	s.box(Vector3(0, 1.25, 0), Vector3(0.62, 0.46, 0.04), WOOD.lightened(0.1))
	s.glow = 0.12
	s.box(Vector3(0.0, 1.26, -0.03), Vector3(0.36, 0.38, 0.015), Color(0.95, 0.92, 0.8), Vector2.ONE, Vector3(0, 0, 0.07 * (k % 3 - 1)))
	s.glow = 0.0
	for i in 5:
		s.box(Vector3(-0.02 * (i % 2), 1.38 - i * 0.055, -0.04), Vector3(0.25 - 0.05 * (i % 3), 0.013, 0.01), Color(0.25, 0.22, 0.2))


static func mirror(s: Shape, _k: int) -> void:            ## stands in the XY plane
	s.box(Vector3(0, 0.35, 0), Vector3(0.3, 0.7, 0.3), STEEL.darkened(0.3), Vector2(0.6, 0.6))
	s.box(Vector3(0, 1.2, 0), Vector3(1.0, 1.0, 0.08), DARK)
	s.glow = 0.1
	s.box(Vector3(0, 1.2, 0), Vector3(0.88, 0.88, 0.1), Color(0.75, 0.88, 0.92))


static func pedestal(s: Shape, k: int) -> void:
	s.box(Vector3(0, 0.1, 0), Vector3(0.9, 0.2, 0.9), CONCRETE.darkened(0.2))
	s.box(Vector3(0, 0.55, 0), Vector3(0.6, 0.8, 0.6), CONCRETE.lightened(0.02 * k), Vector2(0.9, 0.9))
	s.box(Vector3(0, 1.0, 0), Vector3(0.76, 0.12, 0.76), CONCRETE.darkened(0.1))


static func portrait(s: Shape, k: int) -> void:           ## framed face, facing -Z, middle at the origin
	s.box(Vector3.ZERO, Vector3(0.8, 1.0, 0.07), Color(0.62, 0.45, 0.17))
	s.box(Vector3(0, 0, -0.02), Vector3(0.66, 0.86, 0.06), [Color(0.27, 0.32, 0.3), Color(0.35, 0.26, 0.24), Color(0.26, 0.28, 0.38), Color(0.36, 0.34, 0.22)][k % 4])
	var skin: Color = [Color(0.8, 0.6, 0.48), Color(0.45, 0.3, 0.2), Color(0.72, 0.52, 0.38), Color(0.85, 0.68, 0.56)][k % 4]
	s.box(Vector3(0, -0.3, -0.05), Vector3(0.5, 0.26, 0.05), [DARK, Color(0.4, 0.12, 0.12), Color(0.16, 0.22, 0.32), Color(0.3, 0.34, 0.2)][k % 4], Vector2(0.6, 1))
	s.box(Vector3(0, 0.03, -0.06), Vector3(0.25, 0.34, 0.06), skin, Vector2(1.1, 1))
	var hair: Color = [Color(0.8, 0.8, 0.78), DARK, Color(0.45, 0.25, 0.12), Color(0.2, 0.16, 0.14)][k % 4]
	s.box(Vector3(0, 0.23, -0.06), Vector3(0.31, 0.1, 0.07), hair)
	if k % 4 == 0:
		s.box(Vector3(0, -0.13, -0.09), Vector3(0.2, 0.16, 0.04), hair, Vector2(1.2, 1))
	elif k % 4 == 1:
		s.box(Vector3(0, 0.34, -0.06), Vector3(0.24, 0.16, 0.08), DARK)
		s.box(Vector3(0, 0.27, -0.06), Vector3(0.46, 0.03, 0.1), DARK)
	elif k % 4 == 2:
		for x: float in [-0.17, 0.17]:
			s.box(Vector3(x, 0.0, -0.05), Vector3(0.08, 0.42, 0.05), hair)
	else:
		s.box(Vector3(0, -0.03, -0.095), Vector3(0.18, 0.04, 0.03), hair)
	for x: float in [-0.06, 0.06]:
		s.box(Vector3(x, 0.07, -0.095), Vector3(0.035, 0.025, 0.02), DARK)


static func chest(s: Shape, k: int) -> void:              ## supply box; k = 1 open
	s.box(Vector3(0, 0.22, 0), Vector3(0.8, 0.44, 0.5), Color(0.3, 0.36, 0.22))
	s.box(Vector3(0, 0.3, -0.255), Vector3(0.14, 0.12, 0.03), Color(0.85, 0.65, 0.2))
	if k:
		s.box(Vector3(0, 0.62, 0.27), Vector3(0.8, 0.44, 0.06), Color(0.3, 0.36, 0.22), Vector2.ONE, Vector3(0.2, 0, 0))
		s.box(Vector3(0, 0.44, 0), Vector3(0.7, 0.02, 0.4), DARK)
	else:
		s.box(Vector3(0, 0.48, 0), Vector3(0.84, 0.1, 0.54), Color(0.35, 0.41, 0.25), Vector2(0.95, 0.9))


static func scrap(s: Shape, k: int) -> void:
	s.rod(Vector3(-0.2, 0.05, 0), Vector3(0.2, 0.12, 0.05), 0.035, RUST)
	s.box(Vector3(0.05, 0.08, 0.1), Vector3(0.24, 0.05, 0.18), STEEL.lightened(0.1), Vector2.ONE, Vector3(0.2, k, 0.1))
	s.at = Transform3D(Basis.from_euler(Vector3(0, 0.5, PI / 2 - 0.3)), Vector3(-0.08, 0.1, -0.08))
	s.disc(Vector3.ZERO, 0.11, 0.05, Color(0.75, 0.6, 0.25), 7)


static func bandage(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.12, 0), Vector3(0.34, 0.24, 0.14), Color(0.92, 0.9, 0.86))
	s.box(Vector3(0, 0.12, -0.075), Vector3(0.06, 0.16, 0.01), Color(0.8, 0.1, 0.08))
	s.box(Vector3(0, 0.12, -0.075), Vector3(0.16, 0.06, 0.01), Color(0.8, 0.1, 0.08))


static func bottle(s: Shape, _k: int) -> void:
	var g := Color(0.3, 0.5, 0.25)
	s.loft([[Vector3.ZERO, 0.045, 0.045, g], [Vector3(0, 0.16, 0), 0.045, 0.045, g], [Vector3(0, 0.21, 0), 0.018, 0.018, g], [Vector3(0, 0.29, 0), 0.018, 0.018, Color(0.8, 0.7, 0.3)]], 7)


static func ammo(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.07, 0), Vector3(0.22, 0.14, 0.14), Color(0.72, 0.2, 0.12))
	for i in 3:
		s.loft([[Vector3(-0.06 + i * 0.06, 0.14, 0), 0.02, 0.02, Color(0.85, 0.65, 0.25)], [Vector3(-0.06 + i * 0.06, 0.2, 0), 0.008, 0.008, Color(0.7, 0.4, 0.2)]], 6)


static func bag(s: Shape, _k: int) -> void:               ## what somebody dropped when it went wrong
	s.glow = 0.12
	s.box(Vector3(0, 0.2, 0), Vector3(0.5, 0.36, 0.3), Color(0.6, 0.3, 0.14), Vector2(0.8, 0.7))
	s.box(Vector3(0, 0.4, 0), Vector3(0.2, 0.08, 0.08), Color(0.4, 0.2, 0.1))


static func piece(s: Shape, k: int) -> void:              ## what a solved puzzle gives: a third of the plate
	s.glow = 0.35
	s.at = Transform3D(Basis(Vector3(0, 0, 1), TAU * k / 3), Vector3.ZERO)
	var gold := Color(0.92, 0.68, 0.22)
	var pts := [[0.0, 0.0]]
	for i in 5:
		var a := TAU / 3 * i / 4
		pts.append([cos(a) * 0.3, sin(a) * 0.3])
	s.at = s.at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	s.extrude(pts, 0.07, gold)


static func hour(s: Shape, k: int) -> void:               ## one of the four hours: a clock hand as long as an arm
	s.glow = 0.8
	var tone: Color = [Color(1.0, 0.7, 0.25), Color(0.95, 0.4, 0.3), Color(0.75, 0.85, 1.0), Color(0.35, 0.8, 0.85)][k % 4]
	s.box(Vector3(0, 0.35, 0), Vector3(0.09, 0.9, 0.05), tone, Vector2(0.3, 1))
	s.box(Vector3(0, 0.6, 0), Vector3(0.28, 0.12, 0.05), tone, Vector2(0.2, 1), Vector3(0, 0, 0))
	s.loft([[Vector3(0, -0.12, 0), 0.02, 0.02, tone], [Vector3(0, -0.02, 0), 0.12, 0.05, tone], [Vector3(0, 0.08, 0), 0.02, 0.02, tone]], 8)


static func farm_gate(s: Shape, _k: int) -> void:         ## a gate in a field, and no field to go with it
	for x: float in [-0.95, 0.95]:
		s.box(Vector3(x, 0.95, 0), Vector3(0.2, 1.9, 0.2), WOOD.darkened(0.2), Vector2(0.9, 0.9))
		s.box(Vector3(x, 1.93, 0), Vector3(0.27, 0.08, 0.27), WOOD.darkened(0.35))
	for i in 5:
		s.box(Vector3(0, 0.55 + i * 0.27, -0.02), Vector3(1.66, 0.13, 0.05), Color(0.86, 0.84, 0.77).darkened(0.06 * (i % 3)))
	for x: float in [-0.76, 0.76]:
		s.box(Vector3(x, 1.09, 0.02), Vector3(0.12, 1.24, 0.05), Color(0.8, 0.78, 0.7))
	s.box(Vector3(0, 1.09, 0.03), Vector3(1.85, 0.11, 0.04), Color(0.8, 0.78, 0.7), Vector2.ONE, Vector3(0, 0, 0.62))


static func boards(s: Shape, _k: int) -> void:            ## what the old man nails up
	for i in 7:
		var tone := WOOD.lightened(0.05 + 0.05 * (i % 3))
		s.box(Vector3(0.05 * (i % 2), 0.2 + i * 0.37, 0.07 * (1 if i % 2 else -1)), Vector3(4.9, 0.3, 0.07), tone, Vector2.ONE, Vector3(0, 0, [0.02, -0.03, 0.04, -0.015, 0.03, -0.04, 0.01][i]))
	for x: float in [-1.9, -0.1, 1.8]:
		s.box(Vector3(x, 1.3, 0.0), Vector3(0.16, 2.65, 0.1), WOOD.darkened(0.15))
	for x: float in [-1.7, 1.7]:
		for z: float in [-0.5, 0.5]:
			s.box(Vector3(x, 0.65, z), Vector3(0.12, 1.7, 0.12), WOOD.darkened(0.25), Vector2.ONE, Vector3(-0.65 * signf(z), 0, 0))


static func noisemaker(s: Shape, _k: int) -> void:        ## an alarm clock, a car horn and a lot of tape
	s.box(Vector3.ZERO, Vector3(0.2, 0.12, 0.14), Color(0.8, 0.35, 0.12))
	s.box(Vector3(0, 0, 0), Vector3(0.05, 0.13, 0.15), Color(0.6, 0.62, 0.62))
	s.rod(Vector3(0.1, 0.02, 0), Vector3(0.2, 0.04, 0), 0.05, STEEL, 7)
	s.rod(Vector3(-0.05, 0.05, 0), Vector3(-0.07, 0.24, 0.02), 0.006, STEEL, 4)


static func plate(s: Shape, _k: int) -> void:             ## a road plate
	s.box(Vector3(0, 1.3, 0), Vector3(4.9, 2.6, 0.1), STEEL.darkened(0.1))
	for x: float in [-2.0, -0.7, 0.7, 2.0]:
		s.box(Vector3(x, 1.3, 0.0), Vector3(0.12, 2.62, 0.2), Color(0.9, 0.6, 0.1))
	for x: float in [-1.8, 1.8]:
		s.box(Vector3(x, 0.6, 0.5), Vector3(0.12, 1.6, 0.12), RUST, Vector2.ONE, Vector3(-0.7, 0, 0))
		s.box(Vector3(x, 0.6, -0.5), Vector3(0.12, 1.6, 0.12), RUST, Vector2.ONE, Vector3(0.7, 0, 0))


static func platter(s: Shape, k: int) -> void:            ## beans, greens, potato, tomato: k plates
	s.loft([[Vector3.ZERO, 0.42, 0.42, STEEL], [Vector3(0, 0.04, 0), 0.48, 0.48, STEEL.lightened(0.2)]], 10)
	for i in k:
		var a := TAU * i / k
		var at := Vector3(cos(a), 0, sin(a)) * 0.27
		s.loft([[at + Vector3(0, 0.05, 0), 0.09, 0.09, Color(0.9, 0.88, 0.82)], [at + Vector3(0, 0.075, 0), 0.15, 0.15, Color(0.95, 0.93, 0.88)]], 9)
		for f: Array in [[Color(0.42, 0.18, 0.1), 0.0], [Color(0.25, 0.45, 0.14), 1.57], [Color(0.86, 0.72, 0.4), 3.14], [Color(0.8, 0.16, 0.1), 4.71]]:
			s.rock(at + Vector3(cos(f[1]) * 0.06, 0.1, sin(f[1]) * 0.06), Vector3(0.09, 0.07, 0.09), f[0])

# --- In the hand: grip at the origin, pointing to -Z (ahead of a lowered fist) -------------------------------------

static func board(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0, -0.52), Vector3(0.05, 0.09, 1.3), WOOD.lightened(0.1), Vector2.ONE)
	for i in 5:
		s.rod(Vector3(-0.07, 0, -0.8 - i * 0.075), Vector3(0.07, 0.01, -0.81 - i * 0.075), 0.007, STEEL, 4)


static func pipe(s: Shape, _k: int) -> void:
	s.rod(Vector3(0, 0, 0.12), Vector3(0, 0, -1.12), 0.024, STEEL, 7)
	s.rod(Vector3(0, 0, -1.04), Vector3(0, 0, -1.17), 0.045, RUST, 7)
	s.rod(Vector3(0, 0, 0.1), Vector3(0, 0, -0.1), 0.03, Color(0.65, 0.12, 0.1), 7)


static func machete(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0, 0), Vector3(0.035, 0.05, 0.2), WOOD.darkened(0.3))
	s.extrude([[-0.1, -0.03], [-1.0, -0.06], [-1.14, 0.05], [-0.86, 0.06], [-0.1, 0.03]], 0.012, STEEL.lightened(0.25))
	s.box(Vector3(0, -0.02, -0.8), Vector3(0.016, 0.05, 0.26), Color(0.5, 0.06, 0.05))


static func axe(s: Shape, _k: int) -> void:
	s.rod(Vector3(0, 0, 0.2), Vector3(0, 0, -1.08), 0.024, Color(0.75, 0.6, 0.25), 6)
	s.extrude([[-0.94, 0.05], [-1.1, 0.05], [-1.12, -0.05], [-1.2, -0.24], [-0.87, -0.24], [-0.94, -0.05]], 0.035, Color(0.72, 0.1, 0.08))
	s.box(Vector3(0, -0.235, -1.035), Vector3(0.02, 0.05, 0.34), STEEL.lightened(0.3))


static func revolver(s: Shape, _k: int) -> void:
	s.box(Vector3(0, -0.03, 0.03), Vector3(0.035, 0.14, 0.055), WOOD.darkened(0.2), Vector2.ONE, Vector3(0.35, 0, 0))
	s.box(Vector3(0, 0.055, -0.07), Vector3(0.035, 0.06, 0.16), STEEL)
	s.rod(Vector3(0, 0.05, -0.03), Vector3(0, 0.05, -0.11), 0.032, STEEL.darkened(0.2), 7)
	s.rod(Vector3(0, 0.07, -0.13), Vector3(0, 0.07, -0.32), 0.015, STEEL, 6)


static func torch(s: Shape, _k: int) -> void:
	s.rod(Vector3(0, 0, 0.06), Vector3(0, 0, -0.1), 0.02, DARK, 6)
	s.rod(Vector3(0, 0, -0.1), Vector3(0, 0, -0.16), 0.032, DARK, 7)
	s.glow = 2.5
	s.rod(Vector3(0, 0, -0.155), Vector3(0, 0, -0.165), 0.026, Color(1, 0.95, 0.8), 7)

# --- The Rows --------------------------------------------------------------------------------------------------------------------

static func harvester(s: Shape, _k: int) -> void:         ## looks to -Z, 5.6 m long, the reel turns on its own (`reel_bar`)
	var red := Color(0.62, 0.15, 0.1)
	s.shade = 0.06
	s.box(Vector3(0, 1.75, 0.9), Vector3(2.5, 1.7, 3.2), red, Vector2(0.94, 0.96))
	s.box(Vector3(0, 2.85, 1.3), Vector3(2.1, 0.55, 2.0), red.darkened(0.2), Vector2(0.8, 0.85))
	s.box(Vector3(0, 2.45, -1.15), Vector3(1.6, 1.7, 1.1), red.darkened(0.1))
	s.box(Vector3(0, 2.6, -1.72), Vector3(1.4, 1.1, 0.04), Color(0.1, 0.12, 0.13))
	s.box(Vector3(0, 3.38, -1.2), Vector3(1.9, 0.12, 1.5), DARK)
	s.box(Vector3(0, 0.95, -1.9), Vector3(1.1, 0.7, 1.4), DARK, Vector2.ONE, Vector3(0.25, 0, 0))
	s.box(Vector3(0, 0.45, -2.85), Vector3(4.3, 0.55, 0.9), red.darkened(0.25))
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(2.2 * x, 0.75, -3.0), Vector3(0.12, 1.1, 1.5), red)
		s.disc(Vector3(1.25 * x, 0.95, -0.7), 0.95, 0.55, DARK, 12)
		s.disc(Vector3(1.55 * x, 0.95, -0.7), 0.45, 0.06, Color(0.75, 0.6, 0.15), 8)
		s.disc(Vector3(1.05 * x, 0.5, 2.1), 0.5, 0.35, DARK, 10)
	for i in 13:
		s.box(Vector3(-2.05 + i * 0.342, 0.28, -3.5), Vector3(0.07, 0.08, 0.6), STEEL, Vector2(1, 0.4))
	s.rod(Vector3(0.9, 2.6, 1.9), Vector3(0.9, 4.0, 1.9), 0.08, RUST)
	s.rod(Vector3(-1.1, 2.9, 1.0), Vector3(-2.6, 3.7, 1.6), 0.16, red.darkened(0.3))
	s.glow = 1.8
	for x: float in [-0.65, 0.65]:
		s.rock(Vector3(x, 3.25, -1.98), Vector3(0.26, 0.2, 0.12), Color(1.0, 0.92, 0.7))


static func reel_bar(s: Shape, _k: int) -> void:
	for i in 6:
		var a := TAU * i / 6
		var at := Vector3(0, sin(a) * 0.62, cos(a) * 0.62)
		s.box(at, Vector3(4.2, 0.07, 0.07), Color(0.75, 0.6, 0.2))
		for x: float in [-1.7, 0.0, 1.7]:
			s.rod(Vector3(x, 0, 0), Vector3(x, at.y, at.z), 0.025, STEEL, 4)


static func hog(s: Shape, k: int) -> void:
	var skin: Color = [Color(0.78, 0.55, 0.5), Color(0.35, 0.29, 0.27), Color(0.72, 0.5, 0.44)][k % 3]
	s.at = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.55, 0))
	s.loft([[Vector3(0, -0.65, 0), 0.12, 0.14, skin], [Vector3(0, -0.45, 0), 0.31, 0.32, skin], [Vector3(0, 0.15, -0.02), 0.34, 0.35, skin], [Vector3(0, 0.42, 0.0), 0.25, 0.26, skin], [Vector3(0, 0.66, -0.03), 0.15, 0.16, skin.lightened(0.06)], [Vector3(0, 0.8, -0.05), 0.1, 0.09, Color(0.62, 0.38, 0.36)]], 8)
	s.at = Transform3D.IDENTITY
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.14 * x, 0.83, -0.5), Vector3(0.13, 0.18, 0.04), skin.darkened(0.15), Vector2(0.3, 1), Vector3(-0.6, 0, -0.3 * x))
		s.box(Vector3(0.12 * x, 0.68, -0.63), Vector3(0.03, 0.03, 0.03), DARK)
		for z: float in [-0.35, 0.35]:
			s.box(Vector3(0.18 * x, 0.16, z), Vector3(0.12, 0.34, 0.13), skin.darkened(0.2), Vector2(1.3, 1.3))


static func supper(s: Shape, k: int) -> void:             ## the table; k = how many plates have been eaten off
	s.box(Vector3(0, 0.76, 0), Vector3(2.5, 0.07, 1.1), WOOD.lightened(0.05))
	s.box(Vector3(0, 0.8, 0), Vector3(0.5, 0.015, 1.12), Color(0.75, 0.25, 0.2))
	for x: float in [-1.1, 1.1]:
		for z: float in [-0.42, 0.42]:
			s.box(Vector3(x, 0.37, z), Vector3(0.09, 0.74, 0.09), WOOD.darkened(0.2))
	var i := 0
	for p: Vector2 in [Vector2(-0.8, -0.36), Vector2(0, -0.36), Vector2(0.8, -0.36), Vector2(-0.45, 0.36), Vector2(0.45, 0.36)]:
		s.at = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.805, p.y))
		s.loft([[Vector3.ZERO, 0.09, 0.09, Color(0.92, 0.9, 0.84)], [Vector3(0, 0.02, 0), 0.15, 0.15, Color(0.92, 0.9, 0.84)]], 9)
		if i >= k:
			s.rock(Vector3(-0.03, 0.04, 0), Vector3(0.12, 0.05, 0.1), Color(0.42, 0.25, 0.14))
			s.rock(Vector3(0.06, 0.035, 0.03), Vector3(0.07, 0.04, 0.07), Color(0.4, 0.5, 0.2))
		else:
			s.box(Vector3(0.02, 0.028, 0.0), Vector3(0.12, 0.006, 0.09), Color(0.35, 0.05, 0.04))
		s.box(Vector3(0.21, 0.005, 0), Vector3(0.02, 0.01, 0.2), STEEL.lightened(0.2))
		i += 1
	s.at = Transform3D.IDENTITY


static func chair(s: Shape, k: int) -> void:              ## sits towards -Z; k = 1 rocks
	var c := WOOD.darkened(0.08) if k == 0 else WOOD.lightened(0.08)
	s.box(Vector3(0, 0.45, 0), Vector3(0.44, 0.05, 0.44), c)
	for x: float in [-0.19, 0.19]:
		s.box(Vector3(x, 0.22, -0.18), Vector3(0.05, 0.45, 0.05), c.darkened(0.15))
		s.box(Vector3(x, 0.55, 0.2), Vector3(0.05, 1.1, 0.05), c.darkened(0.15))
		if k:
			for i in 5:
				var a := -0.5 + i * 0.25
				s.box(Vector3(x, 0.09 * a * a * 4.0 + 0.02, a), Vector3(0.05, 0.045, 0.27), c.darkened(0.2), Vector2.ONE, Vector3(-a * 0.7, 0, 0))
	for y: float in [0.68, 0.84, 1.0]:
		s.box(Vector3(0, y, 0.2), Vector3(0.36, 0.08, 0.03), c)


static func stove(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.65), Color(0.17, 0.17, 0.18))
	s.box(Vector3(0, 0.92, 0), Vector3(1.08, 0.06, 0.72), DARK)
	s.rod(Vector3(0.3, 0.9, 0.2), Vector3(0.3, 3.2, 0.2), 0.09, DARK, 7)
	s.loft([[Vector3(-0.2, 0.95, 0), 0.2, 0.2, STEEL], [Vector3(-0.2, 1.2, 0), 0.2, 0.2, STEEL.darkened(0.2)]], 9)
	s.glow = 0.9
	s.box(Vector3(-0.1, 0.42, -0.33), Vector3(0.5, 0.25, 0.02), Color(1.0, 0.42, 0.12))


static func wall_clock(s: Shape, _k: int) -> void:        ## faces -Z, middle at the origin; it is four o'clock
	s.box(Vector3.ZERO, Vector3(0.5, 0.9, 0.12), WOOD.darkened(0.15))
	s.glow = 0.15
	s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.18, -0.07))
	s.disc(Vector3.ZERO, 0.19, 0.02, Color(0.93, 0.9, 0.8), 14)
	s.at = Transform3D.IDENTITY
	s.box(Vector3(0, 0.25, -0.09), Vector3(0.018, 0.15, 0.01), DARK)
	s.box(Vector3(-0.045, 0.155, -0.09), Vector3(0.02, 0.1, 0.01), DARK, Vector2.ONE, Vector3(0, 0, PI * 2 / 3))


static func shelf(s: Shape, k: int) -> void:              ## jars: preserves, mostly
	for x: float in [-0.95, 0.95]:
		s.box(Vector3(x, 1.0, 0), Vector3(0.06, 2.0, 0.35), WOOD.darkened(0.2))
	for y: float in [0.3, 0.85, 1.4, 1.95]:
		s.box(Vector3(0, y, 0), Vector3(1.9, 0.05, 0.36), WOOD)
		if y > 1.9:
			continue
		for i in 6:
			if (i * 7 + int(y * 10) + k) % 5 == 0:
				continue
			var c: Color = s.pick([Color(0.6, 0.18, 0.1), Color(0.72, 0.5, 0.14), Color(0.35, 0.42, 0.16), Color(0.45, 0.14, 0.24)])
			s.loft([[Vector3(-0.75 + i * 0.3, y + 0.03, 0), 0.075, 0.075, c], [Vector3(-0.75 + i * 0.3, y + 0.21, 0), 0.07, 0.07, Color(0.7, 0.62, 0.35)], [Vector3(-0.75 + i * 0.3, y + 0.25, 0), 0.06, 0.06, Color(0.7, 0.62, 0.35)]], 7)


static func bedroll(s: Shape, k: int) -> void:
	var c: Color = [Color(0.45, 0.2, 0.18), Color(0.24, 0.32, 0.4), Color(0.36, 0.4, 0.24)][k % 3]
	s.box(Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 1.9), c, Vector2(0.94, 0.97))
	s.box(Vector3(0.05, 0.12, 0.35), Vector3(0.84, 0.06, 1.1), c.lightened(0.12), Vector2(0.9, 0.95), Vector3(0, 0.12, 0.03))
	s.disc(Vector3(0, 0.16, -0.78), 0.14, 0.6, c.darkened(0.2), 8)


static func tarp(s: Shape, _k: int) -> void:              ## a lean-to, open to -Z
	var c := Color(0.32, 0.4, 0.46)
	for x: float in [-1.5, 1.5]:
		s.rod(Vector3(x, 0, -0.9), Vector3(x, 1.9, -0.9), 0.04, WOOD)
	s.box(Vector3(0, 1.1, 0.25), Vector3(3.3, 0.03, 2.95), c, Vector2.ONE, Vector3(0.68, 0, 0))
	s.box(Vector3(-0.8, 1.35, -0.08), Vector3(0.6, 0.035, 0.7), c.darkened(0.2), Vector2.ONE, Vector3(0.68, 0.1, 0))


static func well(s: Shape, _k: int) -> void:
	s.loft([[Vector3.ZERO, 0.95, 0.95, CONCRETE], [Vector3(0, 0.8, 0), 0.9, 0.9, CONCRETE.lightened(0.05)]], 10)
	s.loft([[Vector3(0, 0.78, 0), 0.7, 0.7, Color(0.03, 0.03, 0.04)], [Vector3(0, 0.81, 0), 0.7, 0.7, Color(0.03, 0.03, 0.04)]], 10)
	for x: float in [-0.85, 0.85]:
		s.box(Vector3(x, 1.2, 0), Vector3(0.1, 2.4, 0.1), WOOD)
		s.box(Vector3(x * 0.55, 2.55, 0), Vector3(1.15, 0.06, 1.3), WOOD.darkened(0.25), Vector2.ONE, Vector3(0, 0, -0.5 * signf(x)))
	s.rod(Vector3(-0.85, 1.9, 0), Vector3(0.85, 1.9, 0), 0.05, WOOD)
	s.rod(Vector3(0.1, 1.9, 0), Vector3(0.1, 0.9, 0), 0.012, Color(0.6, 0.5, 0.3), 4)


static func picket(s: Shape, _k: int) -> void:            ## 3 m along x
	for y: float in [0.3, 0.75]:
		s.box(Vector3(0, y, 0.04), Vector3(3.0, 0.08, 0.04), Color(0.78, 0.76, 0.7))
	for i in 10:
		if s.rand(0, 1) < 0.1:
			continue
		s.box(Vector3(-1.35 + i * 0.3, 0.5, 0), Vector3(0.11, s.rand(0.95, 1.05), 0.03), Color(0.84, 0.82, 0.76).darkened(s.rand(0, 0.15)), Vector2(0.6, 1), Vector3(0, 0, s.rand(-0.05, 0.05)))


static func crank(s: Shape, _k: int) -> void:             ## turns round x, the handle out in front (-Z side is where one stands)
	s.disc(Vector3.ZERO, 0.28, 0.08, RUST, 10)
	s.box(Vector3(0.1, 0.0, -0.2), Vector3(0.05, 0.08, 0.5), STEEL)
	s.rod(Vector3(0.1, 0, -0.42), Vector3(0.38, 0, -0.42), 0.04, WOOD.lightened(0.15))


static func post_cross(s: Shape, k: int) -> void:         ## what a scarecrow hangs on; k = 1: somebody's white suit is buttoned round it
	s.box(Vector3(0, 1.0, 0), Vector3(0.11, 2.0, 0.11), WOOD.darkened(0.1))
	s.box(Vector3(0, 1.45, 0), Vector3(1.5, 0.09, 0.09), WOOD)
	for x: float in [-0.6, 0.6]:
		s.box(Vector3(x, 1.45, 0), Vector3(0.12, 0.13, 0.13), Color(0.3, 0.2, 0.12))
	if k:
		var white := Color(0.86, 0.85, 0.82)
		s.blood = 0.8
		s.box(Vector3(0, 1.2, 0), Vector3(0.48, 0.62, 0.26), white, Vector2(1.06, 1))
		for x: float in [-1.0, 1.0]:
			s.box(Vector3(0.45 * x, 1.44, 0), Vector3(0.5, 0.17, 0.18), white.darkened(0.04), Vector2.ONE, Vector3(0, 0, -0.14 * x))
			s.box(Vector3(0.1 * x, 1.33, -0.14), Vector3(0.09, 0.32, 0.02), white.lightened(0.05), Vector2(0.5, 1), Vector3(0, 0, 0.18 * x))
		s.blood = 0.0
		s.box(Vector3(0, 1.36, -0.13), Vector3(0.11, 0.26, 0.02), Color(0.98, 0.32, 0.6))


static func chalk_lie(s: Shape, _k: int) -> void:         ## like Scrappy's mark, but the line through the four leans the other way
	s.box(Vector3(0, 0.75, 0), Vector3(0.9, 1.5, 0.16), Color(0.3, 0.31, 0.32), Vector2(0.92, 1), Vector3(-0.12, 0, 0))
	s.glow = 0.25
	for i in 5:
		s.box(Vector3(-0.22 + i * 0.11 if i < 4 else 0.0, 1.0, -0.13 if i < 4 else -0.14), Vector3(0.03, 0.42 if i < 4 else 0.62, 0.02), Color(0.98, 0.95, 0.85), Vector2.ONE, Vector3(-0.12, 0, 0.0 if i < 4 else -1.05))
	s.box(Vector3(0, 0.55, -0.1), Vector3(0.22, 0.03, 0.02), Color(0.98, 0.95, 0.85), Vector2.ONE, Vector3(-0.12, 0, -0.3))


static func page(s: Shape, k: int) -> void:               ## torn paper held down by a stone: not a clue, somebody's own words
	s.glow = 0.12
	s.box(Vector3(0, 0.02, 0), Vector3(0.36, 0.012, 0.46), Color(0.93, 0.88, 0.74), Vector2.ONE, Vector3(0, 0.2, 0))
	s.box(Vector3(0.05, 0.034, 0.03), Vector3(0.3, 0.01, 0.4), Color(0.97, 0.93, 0.8), Vector2.ONE, Vector3(0, -0.15, 0))
	s.glow = 0.0
	s.rock(Vector3(-0.1, 0.07, -0.13), Vector3(0.16, 0.1, 0.13), CONCRETE.darkened(0.1 * (k % 3)))


static func corn_knife(s: Shape, _k: int) -> void:
	s.box(Vector3(0, 0, 0.02), Vector3(0.036, 0.045, 0.24), Color(0.5, 0.33, 0.18))
	s.box(Vector3(0, 0, -0.12), Vector3(0.045, 0.06, 0.04), Color(0.75, 0.6, 0.2))
	for i in 5:
		var a := i * 0.17
		s.box(Vector3(0, -0.02 - i * i * 0.012, -0.2 - i * 0.125), Vector3(0.014, 0.085 - i * 0.008, 0.15), STEEL.lightened(0.3), Vector2.ONE, Vector3(-a * 0.55, 0, 0))


static func straw_hat(s: Shape, k: int) -> void:          ## sits on a head: the origin is its middle
	var c := Color(0.82, 0.66, 0.34) if k == 0 else Color(0.2, 0.36, 0.24)
	if k == 0:
		s.loft([[Vector3(0, 0.055, 0), 0.31, 0.33, c.darkened(0.12)], [Vector3(0, 0.075, 0), 0.3, 0.32, c]], 12)
		s.loft([[Vector3(0, 0.06, 0), 0.155, 0.17, Color(0.4, 0.12, 0.1)], [Vector3(0, 0.1, 0), 0.153, 0.168, c], [Vector3(0, 0.2, 0), 0.12, 0.14, c.lightened(0.05)], [Vector3(0, 0.215, 0), 0.06, 0.08, c]], 10)
	else:                                                 # a feed cap
		s.loft([[Vector3(0, 0.02, 0), 0.148, 0.165, c], [Vector3(0, 0.1, 0), 0.145, 0.16, c], [Vector3(0, 0.17, 0), 0.08, 0.1, c.lightened(0.05)]], 10)
		s.box(Vector3(0, 0.035, -0.2), Vector3(0.21, 0.018, 0.16), c.darkened(0.2), Vector2(0.9, 1), Vector3(0.12, 0, 0))
		s.box(Vector3(0, 0.1, -0.152), Vector3(0.12, 0.07, 0.012), Color(0.93, 0.9, 0.8), Vector2.ONE, Vector3(0.2, 0, 0))


static func cellar(s: Shape, k: int) -> void:            ## storm cellar doors in the ground, opens towards -Z; k = 1: open
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(1.15 * x, 0.25, 0), Vector3(0.25, 0.5, 2.3), CONCRETE, Vector2(1, 1))
	s.box(Vector3(0, 0.45, 1.1), Vector3(2.5, 0.9, 0.25), CONCRETE.darkened(0.05))
	s.box(Vector3(0, 0.03, 0), Vector3(2.05, 0.06, 2.1), Color(0.03, 0.03, 0.04))
	if k:
		for i in 4:
			s.box(Vector3(0, 0.08 + i * 0.012, -0.8 + i * 0.4), Vector3(2.0, 0.03, 0.3), CONCRETE.darkened(0.25 + i * 0.17))
	for x: float in [-1.0, 1.0]:
		var turn := Vector3(0.3, 0, 0) if k == 0 else Vector3(0.3, 0, -1.9 * x)
		var at := Vector3(0.52 * x, 0.6, 0) if k == 0 else Vector3(1.55 * x, 0.95, 0)
		s.box(at, Vector3(1.0, 0.07, 2.2), Color(0.32, 0.4, 0.36), Vector2.ONE, turn)
	if k == 0:
		s.box(Vector3(0, 0.72, -0.1), Vector3(1.6, 0.1, 0.12), WOOD.lightened(0.1), Vector2.ONE, Vector3(0.3, 0, 0))

# --- The Freight ----------------------------------------------------------------------------------------------------------------------

const YELLOW := Color(0.88, 0.62, 0.1)

static func crane_tower(s: Shape, _k: int) -> void:        ## the arm turns on it at 26 m
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.rod(Vector3(0.95 * x, 0, 0.95 * z), Vector3(0.95 * x, 25, 0.95 * z), 0.12, YELLOW, 4)
			s.box(Vector3(0.95 * x, 0.3, 0.95 * z), Vector3(0.7, 0.6, 0.7), CONCRETE)
	for i in 10:
		var h := i * 2.5
		for q: Array in [[Vector3(-0.95, h, -0.95), Vector3(0.95, h + 2.5, -0.95)], [Vector3(0.95, h, 0.95), Vector3(-0.95, h + 2.5, 0.95)], [Vector3(0.95, h, -0.95), Vector3(0.95, h + 2.5, 0.95)], [Vector3(-0.95, h, 0.95), Vector3(-0.95, h + 2.5, -0.95)]]:
			s.rod(q[0], q[1], 0.05, YELLOW, 4)
	s.box(Vector3(0, 25.2, 0), Vector3(2.2, 0.5, 2.2), DARK)


static func crane_arm(s: Shape, _k: int) -> void:          ## from the pivot out to -Z, 19 m
	s.box(Vector3(0, 0.4, 0), Vector3(1.8, 1.5, 1.8), YELLOW)
	s.box(Vector3(1.3, 0.2, -0.9), Vector3(1.2, 1.5, 1.4), YELLOW.darkened(0.15))
	s.glow = 0.7
	s.box(Vector3(1.3, 0.35, -1.62), Vector3(0.95, 0.8, 0.05), Color(0.95, 0.76, 0.42))
	s.glow = 0.0
	for x: float in [-0.5, 0.5]:
		s.rod(Vector3(x, 0.2, 5.6), Vector3(x, 0.2, -19), 0.09, YELLOW, 4)
	s.rod(Vector3(0, 1.3, 1.0), Vector3(0, 1.1, -18.6), 0.08, YELLOW, 4)
	for i in 13:
		var z := -0.8 - i * 1.4
		for x: float in [-0.5, 0.5]:
			s.rod(Vector3(x, 0.2, z), Vector3(0, 1.2, z - 0.7), 0.04, YELLOW, 4)
			s.rod(Vector3(0, 1.2, z - 0.7), Vector3(x, 0.2, z - 1.4), 0.04, YELLOW, 4)
	s.rod(Vector3(0, 1.0, 0), Vector3(0, 4.2, 0), 0.12, YELLOW, 4)
	s.rod(Vector3(0, 4.2, 0), Vector3(0, 1.2, -15), 0.035, DARK, 4)
	s.rod(Vector3(0, 4.2, 0), Vector3(0, 0.6, 5.4), 0.035, DARK, 4)
	s.box(Vector3(0, 0.1, 5.2), Vector3(1.9, 1.7, 2.0), CONCRETE)
	s.glow = 3.0
	s.rock(Vector3(0, 0.5, -19.1), Vector3(0.35, 0.4, 0.35), Color(1, 0.15, 0.1))


static func crane_hook(s: Shape, _k: int) -> void:         ## hangs from 0 down; the cable is drawn by itself
	s.box(Vector3(0, 0.3, 0), Vector3(1.6, 0.5, 1.6), DARK)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			s.rod(Vector3(0, 0.2, 0), Vector3(2.6 * x, -1.5, 0.45 * z), 0.035, DARK, 4)
	s.box(Vector3(0, -1.6, 0), Vector3(5.7, 0.18, 1.1), YELLOW.darkened(0.2))


static func flood(s: Shape, k: int) -> void:               ## yard light on a pole, looks to -Z; k = 0 lit
	s.rod(Vector3(0, 0, 0), Vector3(0, 6.6, 0), 0.09, STEEL, 6)
	s.box(Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5), CONCRETE)
	s.box(Vector3(0, 6.6, -0.25), Vector3(1.5, 0.12, 0.3), STEEL)
	for x: float in [-0.45, 0.45]:
		s.box(Vector3(x, 6.5, -0.5), Vector3(0.6, 0.45, 0.3), DARK, Vector2.ONE, Vector3(0.7, 0, 0))
		s.glow = 2.4 if k == 0 else 0.0
		s.box(Vector3(x, 6.42, -0.62), Vector3(0.5, 0.36, 0.12), Color(1.0, 0.85, 0.58) if k == 0 else GLASS, Vector2.ONE, Vector3(0.7, 0, 0))
		s.glow = 0.0


static func rails(s: Shape, _k: int) -> void:              ## 6 m along x
	for i in 8:
		s.box(Vector3(-2.65 + i * 0.75, 0.02, 0), Vector3(0.26, 0.07, 2.3), WOOD.darkened(s.rand(0.25, 0.45)))
	for z: float in [-0.75, 0.75]:
		s.box(Vector3(0, 0.08, z), Vector3(6.0, 0.09, 0.09), RUST.lightened(0.12))


static func boxcar(s: Shape, k: int) -> void:              ## 9 m along x, the doors open towards -Z when k = 1
	var tone: Color = [Color(0.44, 0.19, 0.13), Color(0.2, 0.3, 0.33)][k % 2]
	s.box(Vector3(0, 0.95, 0), Vector3(9.2, 0.3, 2.7), DARK)
	for x: float in [-3.3, -2.3, 2.3, 3.3]:
		s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 0.45, 0))
		s.disc(Vector3.ZERO, 0.45, 1.75, DARK, 11)
		s.at = Transform3D.IDENTITY
	for z: float in [-1.25, 1.25]:
		for i in 18:
			var x := -4.3 + i * 0.505
			if z < 0 and absf(x) < 1.25 and k == 1:
				continue
			s.box(Vector3(x, 2.4, z), Vector3(0.48, 2.7, 0.12), tone.darkened(s.rand(0.0, 0.2)))
	for x: float in [-4.5, 4.5]:
		s.box(Vector3(x, 2.4, 0), Vector3(0.14, 2.7, 2.6), tone.darkened(0.12))
	s.box(Vector3(0, 3.82, 0), Vector3(9.3, 0.16, 2.9), tone.darkened(0.35), Vector2(1, 0.8))
	s.box(Vector3(0, 1.12, 0), Vector3(9.0, 0.06, 2.5), WOOD.darkened(0.35))
	if k == 1:
		s.box(Vector3(-2.35, 2.4, -1.38), Vector3(2.3, 2.6, 0.08), tone.lightened(0.05))
		s.box(Vector3(0, 0.55, -1.75), Vector3(1.6, 0.16, 0.5), WOOD)
	else:
		s.box(Vector3(0, 2.4, -1.36), Vector3(2.4, 2.6, 0.1), tone.lightened(0.06))


static func tank(s: Shape, k: int) -> void:                ## standing, 2.4 m round, 13 m high
	var band: Color = SIGN[k % 3]
	var c := Color(0.62, 0.61, 0.56)
	s.shade = 0.05
	s.loft([[Vector3.ZERO, 2.5, 2.5, CONCRETE], [Vector3(0, 0.4, 0), 2.5, 2.5, CONCRETE], [Vector3(0, 0.42, 0), 2.35, 2.35, c], [Vector3(0, 7.6, 0), 2.35, 2.35, band], [Vector3(0, 9.4, 0), 2.35, 2.35, c], [Vector3(0, 12, 0), 2.35, 2.35, c], [Vector3(0, 13.2, 0), 0.5, 0.5, c.darkened(0.2)]], 12)
	for y: float in [3.4, 6.6, 10.6]:
		s.loft([[Vector3(0, y, 0), 2.4, 2.4, c.darkened(0.3)], [Vector3(0, y + 0.12, 0), 2.4, 2.4, c.darkened(0.3)]], 12)
	for x: float in [-0.25, 0.25]:
		s.rod(Vector3(x, 0.4, -2.45), Vector3(x, 12.2, -2.45), 0.03, DARK, 4)
	for i in 28:
		s.rod(Vector3(-0.25, 0.8 + i * 0.4, -2.45), Vector3(0.25, 0.8 + i * 0.4, -2.45), 0.02, DARK, 4)


static func body_bag(s: Shape, k: int) -> void:            ## hangs from 0 down to -2.1; the origin is the hook
	var c: Color = [Color(0.16, 0.18, 0.2), Color(0.2, 0.24, 0.28), Color(0.28, 0.27, 0.24)][k % 3]
	s.rod(Vector3.ZERO, Vector3(0, -0.32, 0), 0.025, STEEL, 4)
	s.shade = 0.09
	s.loft([[Vector3(0, -0.3, 0), 0.05, 0.05, c], [Vector3(0, -0.5, 0), 0.17, 0.15, c], [Vector3(0, -0.78, 0), 0.31, 0.2, c], [Vector3(0, -1.3, 0), 0.27, 0.21, c], [Vector3(0, -1.9, 0), 0.2, 0.17, c], [Vector3(0, -2.12, 0), 0.13, 0.13, c.darkened(0.2)]], 8)
	s.box(Vector3(0, -1.2, -0.215), Vector3(0.025, 1.45, 0.02), Color(0.6, 0.6, 0.56))
	s.box(Vector3(0.09, -0.92, -0.225), Vector3(0.15, 0.1, 0.02), Color(0.9, 0.85, 0.7))
	if k == 2:
		s.box(Vector3(-0.05, -1.75, -0.19), Vector3(0.2, 0.5, 0.02), Color(0.26, 0.06, 0.04), Vector2(0.4, 1))


static func sealed(s: Shape, k: int) -> void:              ## 2.4 wide, 1.7 deep, 2.5 high, open to -Z; the doors are `sealed_door`
	var c: Color = [Color(0.25, 0.37, 0.4), Color(0.55, 0.22, 0.14), Color(0.42, 0.42, 0.36)][k % 3]
	s.box(Vector3(0, 0.08, 0), Vector3(2.4, 0.16, 1.7), DARK)
	s.box(Vector3(0, 2.44, 0), Vector3(2.4, 0.14, 1.7), c.darkened(0.25))
	s.box(Vector3(0, 1.25, 0.8), Vector3(2.4, 2.4, 0.1), c.darkened(0.45))
	for x: float in [-1.15, 1.15]:
		s.box(Vector3(x, 1.25, 0), Vector3(0.1, 2.4, 1.7), c)
		for i in 5:
			s.box(Vector3(x * 1.04, 1.25, -0.6 + i * 0.3), Vector3(0.05, 2.2, 0.12), c.darkened(0.15))


static func sealed_door(s: Shape, k: int) -> void:         ## hinge at the origin, 1.1 m along +x
	var c: Color = [Color(0.25, 0.37, 0.4), Color(0.55, 0.22, 0.14), Color(0.42, 0.42, 0.36)][k % 3]
	s.box(Vector3(0.56, 1.27, 0), Vector3(1.1, 2.2, 0.08), c.lightened(0.05))
	for y: float in [0.6, 1.3, 2.0]:
		s.box(Vector3(0.56, y, -0.05), Vector3(0.95, 0.1, 0.04), c.darkened(0.2))
	s.rod(Vector3(0.95, 0.2, -0.09), Vector3(0.95, 2.35, -0.09), 0.025, STEEL, 5)
	s.box(Vector3(0.85, 1.15, -0.11), Vector3(0.3, 0.07, 0.05), Color(0.75, 0.6, 0.2))


static func steel_plate(s: Shape, k: int) -> void:         ## 1 x 1 m, laid out by scale; diamond pattern
	s.box(Vector3(0, 0.02, 0), Vector3(1, 0.045, 1), Color(0.46, 0.48, 0.5).darkened(0.06 * k))
	for i in 5:
		for j in 5:
			if (i + j) % 2 == 0:
				s.box(Vector3(-0.4 + i * 0.2, 0.046, -0.4 + j * 0.2), Vector3(0.12, 0.012, 0.035), Color(0.62, 0.64, 0.65), Vector2.ONE, Vector3(0, 0.78 if j % 2 else -0.78, 0))
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.46, 0.46]:
			s.box(Vector3(x, 0.05, z), Vector3(0.035, 0.02, 0.035), RUST)


static func suitcase(s: Shape, k: int) -> void:
	var c: Color = [Color(0.42, 0.26, 0.15), Color(0.2, 0.28, 0.36), Color(0.5, 0.16, 0.14), Color(0.25, 0.3, 0.2)][k % 4]
	s.box(Vector3(0, 0.29, 0), Vector3(0.72, 0.5, 0.24), c)
	for x: float in [-0.2, 0.2]:
		s.box(Vector3(x, 0.29, 0), Vector3(0.06, 0.52, 0.26), c.darkened(0.35))
	s.box(Vector3(0, 0.58, 0), Vector3(0.2, 0.05, 0.05), c.darkened(0.4))
	s.box(Vector3(0.24, 0.42, -0.13), Vector3(0.12, 0.16, 0.02), Color(0.92, 0.88, 0.75))


static func scale_head(s: Shape, _k: int) -> void:         ## the big scale's face, looks to -Z
	s.box(Vector3(0, 0.75, 0), Vector3(0.28, 1.5, 0.2), DARK)
	s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.85, 0))
	s.disc(Vector3.ZERO, 0.52, 0.22, YELLOW, 14)
	s.disc(Vector3(0.02, 0, 0), 0.45, 0.24, Color(0.93, 0.9, 0.8), 14)
	s.at = Transform3D.IDENTITY


static func hard_hat(s: Shape, k: int) -> void:            ## on a head like `straw_hat`; k = 1: a striped railroad cap
	if k == 0:
		var y := Color(0.93, 0.72, 0.1)
		s.loft([[Vector3(0, 0.04, -0.015), 0.205, 0.235, y.darkened(0.15)], [Vector3(0, 0.06, -0.015), 0.2, 0.23, y.darkened(0.05)]], 12)
		s.loft([[Vector3(0, 0.05, 0), 0.172, 0.188, y], [Vector3(0, 0.13, 0), 0.16, 0.176, y], [Vector3(0, 0.195, 0), 0.115, 0.13, y.lightened(0.05)], [Vector3(0, 0.225, 0), 0.05, 0.06, y.lightened(0.05)]], 12)
		s.box(Vector3(0, 0.205, 0), Vector3(0.045, 0.05, 0.24), y.darkened(0.08))
		s.box(Vector3(0, 0.12, -0.18), Vector3(0.09, 0.07, 0.012), Color(0.62, 0.17, 0.12), Vector2.ONE, Vector3(0.12, 0, 0))
		return
	var blue := Color(0.36, 0.43, 0.55)
	s.loft([[Vector3(0, 0.02, 0), 0.158, 0.174, blue], [Vector3(0, 0.09, 0), 0.158, 0.174, blue], [Vector3(0, 0.17, 0), 0.178, 0.19, blue], [Vector3(0, 0.2, 0), 0.14, 0.15, blue.lightened(0.05)]], 12)
	for i in 12:
		var a := TAU * i / 12.0
		s.box(Vector3(cos(a) * 0.167, 0.1, sin(a) * 0.182), Vector3(0.016, 0.13, 0.016), Color(0.9, 0.88, 0.82))
	s.box(Vector3(0, 0.03, -0.215), Vector3(0.2, 0.018, 0.13), blue.darkened(0.3), Vector2.ONE, Vector3(-0.15, 0, 0))


static func galoshes(s: Shape, _k: int) -> void:
	for x: float in [-0.11, 0.11]:
		s.box(Vector3(x, 0.05, -0.05), Vector3(0.13, 0.1, 0.32), Color(0.1, 0.1, 0.1))
		s.box(Vector3(x, 0.2, 0.05), Vector3(0.13, 0.24, 0.14), Color(0.14, 0.14, 0.13))
		s.box(Vector3(x, 0.31, 0.05), Vector3(0.14, 0.03, 0.15), Color(0.62, 0.17, 0.12))


static func switchboard(s: Shape, _k: int) -> void:        ## dispatch: a desk with the whole yard on it, faces -Z
	s.box(Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 0.8), Color(0.3, 0.36, 0.34))
	s.box(Vector3(0, 0.93, -0.05), Vector3(2.7, 0.06, 0.95), WOOD.darkened(0.1))
	s.box(Vector3(0, 1.4, 0.3), Vector3(2.5, 0.9, 0.14), Color(0.2, 0.25, 0.24), Vector2.ONE, Vector3(-0.2, 0, 0))
	for i in 14:
		s.glow = 1.2 if i % 3 == 0 else 0.0
		s.box(Vector3(-1.05 + (i % 7) * 0.35, 1.25 + i / 7 * 0.32, 0.17 + i / 7 * 0.06), Vector3(0.07, 0.07, 0.05), Color(1.0, 0.3, 0.18) if i % 3 == 0 else Color(0.35, 0.16, 0.12))
	s.glow = 0.0
	for y: float in [1.25, 1.57]:
		s.box(Vector3(0, y - 0.09, 0.2), Vector3(2.2, 0.025, 0.05), Color(0.75, 0.72, 0.6))
	s.box(Vector3(-0.9, 1.03, -0.2), Vector3(0.1, 0.13, 0.1), Color(0.85, 0.83, 0.77))
	s.box(Vector3(0.5, 0.97, -0.2), Vector3(0.5, 0.02, 0.35), Color(0.9, 0.86, 0.74), Vector2.ONE, Vector3(0, 0.2, 0))


static func culvert(s: Shape, k: int) -> void:             ## a grate in a concrete box, slid open when k = 1. Looks to -Z
	s.box(Vector3(0, 0.9, 0.5), Vector3(2.6, 1.8, 1.4), CONCRETE.darkened(0.2))
	s.box(Vector3(0, 0.75, -0.18), Vector3(1.6, 1.4, 0.06), Color(0.02, 0.02, 0.02))
	for i in 6:
		s.box(Vector3(-0.65 + i * 0.26 + (1.45 if k == 1 else 0.0), 0.75, -0.26 - 0.05 * k), Vector3(0.05, 1.4, 0.05), RUST)

# --- Main Street ------------------------------------------------------------------------------------------------------------

const PAINT: Array[Color] = [Color(0.62, 0.2, 0.16), Color(0.16, 0.38, 0.38), Color(0.24, 0.27, 0.42), Color(0.76, 0.58, 0.22), Color(0.34, 0.44, 0.26), Color(0.5, 0.28, 0.42)]


## A shop: 4.4 m wide, its back against z = 0.6, its front at z = 1.7 looking to +Z. The opening is 3.4 by 2.7.
static func storefront(s: Shape, k: int) -> void:
	var c := PAINT[k % 6]
	var trim := Color(0.88, 0.84, 0.74)
	var back := Color(0.62, 0.55, 0.45) if k % 2 else Color(0.48, 0.52, 0.5)
	s.shade = 0.03
	s.box(Vector3(0, 1.45, 0.66), Vector3(3.5, 2.9, 0.1), back)
	s.box(Vector3(0, 0.02, 1.15), Vector3(3.5, 0.05, 1.1), WOOD.darkened(0.15))
	s.box(Vector3(0, 2.85, 1.15), Vector3(3.5, 0.12, 1.1), back.darkened(0.3))
	for x: float in [-1.95, 1.95]:
		s.box(Vector3(x, 1.5, 1.15), Vector3(0.5, 3.0, 1.1), c)
		s.box(Vector3(x, 1.5, 1.72), Vector3(0.34, 2.5, 0.06), c.lightened(0.12))
		s.box(Vector3(x, 0.2, 1.74), Vector3(0.56, 0.4, 0.1), c.darkened(0.3))
	s.box(Vector3(0, 3.35, 1.15), Vector3(4.4, 0.9, 1.1), c)
	s.box(Vector3(0, 3.35, 1.72), Vector3(3.9, 0.62, 0.07), trim)
	s.box(Vector3(0, 3.86, 1.2), Vector3(4.6, 0.16, 1.3), trim)
	s.glow = 1.4
	s.box(Vector3(0, 2.77, 1.3), Vector3(2.2, 0.06, 0.12), Color(1.0, 0.9, 0.68))
	s.glow = 0.0
	for y: float in [1.15, 1.75]:                    # shelves at the back, with whatever it sells
		s.box(Vector3(0, y, 0.8), Vector3(3.3, 0.05, 0.22), WOOD)
		for i in 9:
			if s.rand(0, 1) < 0.72:
				var h := s.rand(0.14, 0.4)
				s.box(Vector3(-1.45 + i * 0.36, y + 0.03 + h * 0.5, 0.8), Vector3(s.rand(0.14, 0.28), h, 0.16), PAINT[int(s.rand(0, 5.99))].lightened(s.rand(0, 0.3)))


static func shutter(s: Shape, k: int) -> void:            ## hangs in front of it; k = 1 somebody has written on it
	for i in 18:
		s.box(Vector3(0, 0.075 + i * 0.15, 0), Vector3(3.44, 0.14, 0.05 + 0.03 * (i % 2)), Color(0.55, 0.57, 0.56).darkened(s.rand(0.0, 0.1) + (0.18 if i < 2 else 0.0)))
	s.box(Vector3(0, 0.04, 0.03), Vector3(3.44, 0.1, 0.12), DARK)
	s.box(Vector3(0, 0.3, 0.07), Vector3(0.5, 0.07, 0.05), DARK)
	for i in 4 + 4 * (k % 2):
		s.box(Vector3(s.rand(-1.5, 1.5), s.rand(0.5, 2.3), 0.05), Vector3(s.rand(0.06, 0.14), s.rand(0.2, 0.7), 0.03), RUST.lerp(Color(0.55, 0.57, 0.56), 0.45))


static func doll_stand(s: Shape, _k: int) -> void:        ## what a real one has under it
	s.loft([[Vector3.ZERO, 0.36, 0.36, STEEL.lightened(0.15)], [Vector3(0, 0.045, 0), 0.34, 0.34, STEEL.lightened(0.25)]], 14)
	s.rod(Vector3(0, 0.04, 0.14), Vector3(0, 0.95, 0.14), 0.018, STEEL.lightened(0.2), 5)
	s.rod(Vector3(0, 0.95, 0.14), Vector3(0, 0.98, 0.02), 0.018, STEEL.lightened(0.2), 5)


static func photo_camera(s: Shape, _k: int) -> void:      ## on three legs, looking to -Z
	for i in 3:
		var a := TAU * i / 3 + PI / 2
		s.rod(Vector3(0, 1.25, 0), Vector3(cos(a) * 0.45, 0, sin(a) * 0.45), 0.03, WOOD, 5)
	s.box(Vector3(0, 1.45, 0), Vector3(0.36, 0.34, 0.34), Color(0.3, 0.16, 0.1))
	s.box(Vector3(0, 1.45, -0.24), Vector3(0.24, 0.24, 0.2), DARK)
	s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 1.45, -0.38))
	s.disc(Vector3.ZERO, 0.1, 0.12, Color(0.72, 0.55, 0.2), 10)
	s.disc(Vector3.ZERO, 0.075, 0.14, GLASS, 10)
	s.at = Transform3D.IDENTITY
	s.rod(Vector3(0.24, 1.3, 0), Vector3(0.24, 1.9, 0), 0.02, STEEL, 5)
	s.box(Vector3(0.24, 1.95, -0.05), Vector3(0.3, 0.16, 0.14), Color(0.8, 0.8, 0.78))


static func stool(s: Shape, _k: int) -> void:
	s.loft([[Vector3.ZERO, 0.22, 0.22, STEEL], [Vector3(0, 0.05, 0), 0.2, 0.2, STEEL]], 10)
	s.rod(Vector3(0, 0.05, 0), Vector3(0, 0.72, 0), 0.035, STEEL, 6)
	s.loft([[Vector3(0, 0.72, 0), 0.19, 0.19, Color(0.5, 0.12, 0.22)], [Vector3(0, 0.82, 0), 0.21, 0.21, Color(0.62, 0.16, 0.28)]], 10)


static func jukebox(s: Shape, _k: int) -> void:           ## looks to -Z
	s.box(Vector3(0, 0.6, 0), Vector3(0.95, 1.2, 0.6), Color(0.42, 0.13, 0.12))
	s.loft([[Vector3(0, 1.2, 0), 0.52, 0.34, Color(0.5, 0.16, 0.14)], [Vector3(0, 1.5, 0), 0.42, 0.28, Color(0.62, 0.22, 0.16)], [Vector3(0, 1.66, 0), 0.2, 0.16, Color(0.8, 0.5, 0.2)]], 8, true, true, PI / 8)
	s.glow = 0.9
	s.box(Vector3(0, 1.15, -0.31), Vector3(0.7, 0.36, 0.05), Color(1.0, 0.76, 0.36))
	for x: float in [-0.43, 0.43]:
		s.box(Vector3(x, 0.72, -0.31), Vector3(0.07, 1.2, 0.05), Color(0.95, 0.35, 0.5))
	s.glow = 0.0
	s.box(Vector3(0, 0.5, -0.31), Vector3(0.66, 0.56, 0.04), DARK)
	for i in 6:
		s.box(Vector3(-0.27 + i * 0.11, 0.5, -0.34), Vector3(0.03, 0.54, 0.02), STEEL)


static func flour_sack(s: Shape, _k: int) -> void:
	var c := Color(0.88, 0.83, 0.7)
	s.loft([[Vector3.ZERO, 0.2, 0.15, c.darkened(0.1)], [Vector3(0, 0.12, 0), 0.25, 0.18, c], [Vector3(0, 0.42, 0), 0.23, 0.16, c], [Vector3(0, 0.56, 0), 0.1, 0.06, c.darkened(0.06)], [Vector3(0, 0.66, 0), 0.16, 0.07, c]], 9, true, true, 0.0, 0.04)
	s.box(Vector3(0, 0.3, -0.175), Vector3(0.28, 0.2, 0.03), Color(0.2, 0.36, 0.55))


static func top_hat(s: Shape, _k: int) -> void:           ## sits on a head, as straw_hat
	var c := Color(0.1, 0.09, 0.11)
	s.loft([[Vector3(0, 0.055, 0), 0.25, 0.28, c], [Vector3(0, 0.075, 0), 0.245, 0.275, c.lightened(0.06)]], 12)
	s.loft([[Vector3(0, 0.07, 0), 0.155, 0.172, Color(0.5, 0.12, 0.1)], [Vector3(0, 0.13, 0), 0.153, 0.17, Color(0.5, 0.12, 0.1)], [Vector3(0, 0.135, 0), 0.15, 0.167, c], [Vector3(0, 0.38, 0), 0.165, 0.185, c.lightened(0.05)]], 12)


static func taco_hat(s: Shape, _k: int) -> void:
	s.loft([[Vector3(0, 0.03, 0), 0.15, 0.168, Color(0.72, 0.2, 0.14)], [Vector3(0, 0.1, 0), 0.14, 0.158, Color(0.72, 0.2, 0.14)]], 10)
	_taco(s, Vector3(0, 0.27, 0), 0.24)


static func manhole(s: Shape, k: int) -> void:            ## k = 1: pushed aside, and a ladder goes down
	s.loft([[Vector3.ZERO, 0.95, 0.95, Color(0.36, 0.36, 0.36)], [Vector3(0, 0.14, 0), 0.85, 0.85, Color(0.45, 0.45, 0.44)]], 14)
	s.loft([[Vector3(0, 0.1, 0), 0.66, 0.66, Color(0.02, 0.03, 0.03)], [Vector3(0, 0.15, 0), 0.66, 0.66, Color(0.02, 0.03, 0.03)]], 14)
	var at := Vector3.ZERO if k == 0 else Vector3(1.15, -0.1, 0.35)
	s.loft([[at + Vector3(0, 0.15, 0), 0.66, 0.66, STEEL.darkened(0.3)], [at + Vector3(0, 0.22, 0), 0.64, 0.64, STEEL.darkened(0.2)]], 14)
	for i in 4:
		s.box(at + Vector3(-0.3 + i * 0.2, 0.23, 0), Vector3(0.07, 0.03, 0.8 if i in [1, 2] else 0.5), STEEL)
	for x: float in [-0.25, 0.25]:
		s.rod(Vector3(x, 0.1, -0.6), Vector3(x, 0.95, -0.72), 0.03, STEEL, 5)
	s.rod(Vector3(-0.25, 0.7, -0.69), Vector3(0.25, 0.7, -0.69), 0.025, STEEL, 5)


static func judge(s: Shape, _k: int) -> void:             ## a big painting; whoever it is, he has the Sheriff's nose
	s.box(Vector3.ZERO, Vector3(1.7, 2.1, 0.1), Color(0.62, 0.45, 0.17))
	s.box(Vector3(0, 0, -0.03), Vector3(1.45, 1.85, 0.09), Color(0.2, 0.16, 0.14))
	s.box(Vector3(0, -0.62, -0.08), Vector3(1.2, 0.58, 0.08), Color(0.07, 0.06, 0.07), Vector2(0.55, 1))
	s.box(Vector3(0, -0.36, -0.12), Vector3(0.24, 0.3, 0.05), Color(0.9, 0.88, 0.82), Vector2(0.6, 1))
	s.box(Vector3(0, 0.12, -0.1), Vector3(0.5, 0.66, 0.1), Color(0.78, 0.6, 0.48), Vector2(1.08, 1))
	for x: float in [-0.3, 0.3]:
		s.box(Vector3(x, 0.1, -0.09), Vector3(0.16, 0.78, 0.1), Color(0.86, 0.85, 0.8))
	s.box(Vector3(0, 0.5, -0.09), Vector3(0.7, 0.22, 0.12), Color(0.9, 0.89, 0.85))
	s.box(Vector3(0, 0.05, -0.19), Vector3(0.11, 0.26, 0.14), Color(0.72, 0.5, 0.42), Vector2(0.6, 0.7))
	s.box(Vector3(0, -0.11, -0.17), Vector3(0.3, 0.07, 0.05), Color(0.62, 0.61, 0.57))
	for x: float in [-0.12, 0.12]:
		s.box(Vector3(x, 0.2, -0.16), Vector3(0.09, 0.035, 0.03), Color(0.55, 0.9, 0.95))
		s.box(Vector3(x, 0.27, -0.16), Vector3(0.14, 0.04, 0.04), Color(0.7, 0.69, 0.65), Vector2.ONE, Vector3(0, 0, -0.25 * signf(x)))


static func tray(s: Shape, k: int) -> void:               ## what a dead cashier has to offer: 0 gum and bottles, 1 bandages, 2 tacos
	s.box(Vector3(0, 0.02, 0), Vector3(1.7, 0.04, 0.6), STEEL.lightened(0.1))
	for i in 5:
		var at := Vector3(-0.66 + i * 0.33, 0.04, 0)
		match k:
			0:
				s.loft([[at, 0.05, 0.05, Color(0.3, 0.5, 0.34)], [at + Vector3(0, 0.2, 0), 0.05, 0.05, Color(0.3, 0.5, 0.34)], [at + Vector3(0, 0.32, 0), 0.02, 0.02, Color(0.3, 0.5, 0.34)]], 7)
			1:
				s.box(at + Vector3(0, 0.1, 0), Vector3(0.24, 0.2, 0.2), Color(0.92, 0.9, 0.86))
				s.box(at + Vector3(0, 0.1, -0.105), Vector3(0.05, 0.13, 0.01), Color(0.75, 0.12, 0.1))
				s.box(at + Vector3(0, 0.1, -0.105), Vector3(0.13, 0.05, 0.01), Color(0.75, 0.12, 0.1))
			2:
				_taco(s, at + Vector3(0, 0.09, 0), 0.11)
	s.box(Vector3(0.98, 0.14, 0.05), Vector3(0.36, 0.28, 0.36), Color(0.24, 0.25, 0.27))          # the till
	s.box(Vector3(0.98, 0.34, 0.12), Vector3(0.3, 0.14, 0.12), Color(0.85, 0.82, 0.7))


# --- The campaign: things to carry and put down ------------------------------------------------------------------------------------

static func shell(s: Shape, k: int) -> void:              ## k = 0 shotgun, 1 a brass round; lies along z
	if k == 0:
		s.rod(Vector3(0, 0, 0.0), Vector3(0, 0, -0.045), 0.011, Color(0.72, 0.13, 0.1), 7)
		s.rod(Vector3(0, 0, 0.012), Vector3(0, 0, 0.0), 0.012, Color(0.85, 0.62, 0.24), 7)
	else:
		s.rod(Vector3(0, 0, 0.0), Vector3(0, 0, -0.03), 0.007, Color(0.85, 0.62, 0.24), 6)
		s.rod(Vector3(0, 0, -0.03), Vector3(0, 0, -0.045), 0.005, Color(0.72, 0.42, 0.26), 6)


static func medkit(s: Shape, _k: int) -> void:
	var red := Color(0.78, 0.16, 0.13)
	s.box(Vector3(0, 0.12, 0), Vector3(0.36, 0.24, 0.16), red, Vector2(0.96, 0.9))
	s.box(Vector3(0, 0.25, 0), Vector3(0.14, 0.02, 0.03), DARK)
	for z: float in [-1.0, 1.0]:
		s.box(Vector3(0, 0.12, 0.079 * z), Vector3(0.15, 0.045, 0.012), Color(0.96, 0.94, 0.9))
		s.box(Vector3(0, 0.12, 0.079 * z), Vector3(0.045, 0.15, 0.012), Color(0.96, 0.94, 0.9))
	s.box(Vector3(0.13, 0.13, 0), Vector3(0.04, 0.245, 0.17), red.darkened(0.3))


static func pills(s: Shape, _k: int) -> void:
	s.rod(Vector3(0, 0, 0), Vector3(0, 0.12, 0), 0.045, Color(0.92, 0.5, 0.14), 9)
	s.rod(Vector3(0, 0.12, 0), Vector3(0, 0.155, 0), 0.05, Color(0.95, 0.94, 0.9), 9)
	s.rod(Vector3(0, 0.035, 0), Vector3(0, 0.095, 0), 0.0465, Color(0.95, 0.94, 0.9), 9)


static func shot(s: Shape, _k: int) -> void:
	s.rod(Vector3(0, 0.03, 0.09), Vector3(0, 0.03, -0.09), 0.025, Color(0.95, 0.82, 0.2), 8)
	s.rod(Vector3(0, 0.03, -0.09), Vector3(0, 0.03, -0.12), 0.014, Color(0.85, 0.3, 0.15), 6)
	s.rod(Vector3(0, 0.03, 0.09), Vector3(0, 0.03, 0.12), 0.018, Color(0.25, 0.25, 0.27), 6)


static func paddles(s: Shape, _k: int) -> void:            ## a car battery, two ladles, and optimism
	s.box(Vector3(0, 0.11, 0), Vector3(0.3, 0.22, 0.18), Color(0.16, 0.17, 0.19))
	s.box(Vector3(0, 0.1, -0.092), Vector3(0.22, 0.1, 0.006), Color(0.95, 0.8, 0.2))
	for x: float in [-1.0, 1.0]:
		s.rod(Vector3(0.09 * x, 0.22, 0), Vector3(0.09 * x, 0.26, 0), 0.018, [Color(0.8, 0.15, 0.1), Color(0.1, 0.1, 0.12)][int(x > 0)], 6)
		s.rod(Vector3(0.09 * x, 0.26, 0), Vector3(0.2 * x, 0.1, 0.05), 0.008, [Color(0.8, 0.15, 0.1), Color(0.1, 0.1, 0.12)][int(x > 0)], 5)
		s.rod(Vector3(0.2 * x, 0.02, 0.05), Vector3(0.2 * x, 0.2, 0.05), 0.012, STEEL, 6)
		s.disc(Vector3(0.2 * x, 0.02, 0.05), 0.05, 0.02, STEEL.lightened(0.2), 8)


static func turret(s: Shape, k: int) -> void:               ## k = 0 folded up, 1 the legs, 2 the head (turns, looks to -Z)
	var pink := Color(0.95, 0.5, 0.6)
	if k == 0:
		s.box(Vector3(0, 0.14, 0), Vector3(0.22, 0.26, 0.4), pink.darkened(0.1), Vector2(0.9, 0.9))
		s.rod(Vector3(0, 0.2, -0.15), Vector3(0, 0.2, -0.42), 0.02, DARK, 7)
		return
	if k == 1:
		for a: float in [0.5, 2.6, 4.7]:
			s.rod(Vector3(0, 0.62, 0), Vector3(sin(a) * 0.38, 0, cos(a) * 0.38), 0.02, DARK, 5)
		s.rod(Vector3(0, 0.5, 0), Vector3(0, 0.78, 0), 0.03, STEEL, 7)
		return
	s.loft([[Vector3(0, -0.08, 0.04), 0.1, 0.16, pink.darkened(0.15)], [Vector3(0, 0.03, 0.02), 0.13, 0.2, pink], [Vector3(0, 0.12, 0.05), 0.07, 0.12, pink.lightened(0.1)]], 8)       # it was a flamingo
	s.rod(Vector3(0, 0.1, -0.08), Vector3(0, 0.3, -0.12), 0.025, pink, 6)
	s.rock(Vector3(0, 0.32, -0.13), Vector3(0.08, 0.08, 0.1), pink)
	s.box(Vector3(0, 0.3, -0.2), Vector3(0.03, 0.03, 0.08), DARK, Vector2(0.6, 1))
	for x: float in [-0.05, 0.05]:
		s.rod(Vector3(x, 0.0, -0.1), Vector3(x, 0.0, -0.48), 0.016, DARK, 7)
	s.box(Vector3(0.16, 0.0, 0.03), Vector3(0.1, 0.14, 0.14), Color(0.36, 0.4, 0.28))


static func wire(s: Shape, k: int) -> void:                  ## k = 0 a roll, 1 a stake
	if k == 1:
		s.rod(Vector3.ZERO, Vector3(0, 0.5, 0), 0.02, RUST, 5)
		s.box(Vector3(0, 0.42, 0), Vector3(0.07, 0.07, 0.07), Color(0.85, 0.7, 0.2))
		return
	for i in 5:
		s.disc(Vector3(-0.05 + i * 0.025, 0.14, 0), 0.13 + 0.01 * (i % 2), 0.014, STEEL.darkened(0.05 * i), 10)
	for i in 8:
		var a := TAU * i / 8
		s.box(Vector3(0, 0.14 + sin(a) * 0.15, cos(a) * 0.15), Vector3(0.12, 0.012, 0.012), STEEL.lightened(0.2), Vector2.ONE, Vector3(0, a, 0.5))


static func ammobag(s: Shape, k: int) -> void:                ## k = 1 open on the ground
	var c := Color(0.34, 0.36, 0.24)
	s.box(Vector3(0, 0.15, 0), Vector3(0.52, 0.3, 0.3), c, Vector2(0.92, 0.85))
	if k == 1:
		for i in 6:
			s.rod(Vector3(-0.18 + i * 0.07, 0.28, 0.02), Vector3(-0.18 + i * 0.07, 0.36, -0.02), 0.022, [Color(0.85, 0.62, 0.24), Color(0.72, 0.13, 0.1)][i % 2], 6)
	else:
		s.box(Vector3(0, 0.31, 0), Vector3(0.5, 0.03, 0.27), c.darkened(0.2))
	s.rod(Vector3(-0.2, 0.3, 0.1), Vector3(0.2, 0.3, 0.1), 0.014, c.darkened(0.35), 5)
	s.box(Vector3(0, 0.15, -0.153), Vector3(0.2, 0.1, 0.01), Color(0.88, 0.8, 0.55))


static func ammo_pile(s: Shape, _k: int) -> void:              ## somebody was going to hold out here
	s.box(Vector3(0, 0.16, 0), Vector3(0.8, 0.32, 0.45), Color(0.36, 0.39, 0.25), Vector2(1, 1))
	s.box(Vector3(0.1, 0.46, 0.02), Vector3(0.6, 0.28, 0.4), Color(0.4, 0.42, 0.28), Vector2(1, 1), Vector3(0, 0.15, 0))
	s.box(Vector3(0.1, 0.46, -0.19), Vector3(0.34, 0.08, 0.02), Color(0.95, 0.82, 0.3), Vector2.ONE, Vector3(0, 0.15, 0))
	s.box(Vector3(0, 0.16, -0.23), Vector3(0.5, 0.09, 0.01), Color(0.95, 0.82, 0.3))
	for i in 7:
		s.rod(Vector3(-0.3 + i * 0.1, 0.0, -0.32 - 0.05 * (i % 3)), Vector3(-0.3 + i * 0.1, 0.07, -0.32 - 0.05 * (i % 3)), 0.016, Color(0.85, 0.62, 0.24), 6)
