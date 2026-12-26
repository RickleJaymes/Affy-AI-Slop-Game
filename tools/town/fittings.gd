## What makes one shop look different from the next: neon, produce bins, gun walls, booths, arcade.
extends RefCounted

const STEEL := Color(0.72, 0.74, 0.76)
const DARK := Color(0.12, 0.12, 0.13)
const RED := Color(1.0, 0.16, 0.1)
const GREEN := Color(0.2, 1.0, 0.45)
const CYAN := Color(0.2, 0.8, 1.0)
const PINK := Color(1.0, 0.25, 0.65)
const AMBER := Color(1.0, 0.58, 0.14)

var b: RefCounted      ## Buildings


func _init(buildings: RefCounted) -> void:
	b = buildings


# ---------------------------------------------------------------- light

## A coloured lamp inside, switched on at run time (see StoreLights).
func lamp(x: float, z: float, y: float, color: Color, energy := 0.9, reach := 7.0, flicker := false) -> void:
	var m: Marker3D = b.k.marker("store_light", b.p(x, z, y), b.spots)
	m.set_meta("light", [color, energy, reach, flicker])


## Bent glass tube along these points.
func tube(points: Array, color: Color, radius := 0.022) -> void:
	for i in points.size() - 1:
		b.k.pipe(points[i], points[i + 1], radius, "neon", color, 6)


func frame(x: float, y: float, z: float, w: float, h: float, color: Color) -> void:
	var a: Vector3 = b.p(x - w * 0.5, z, y - h * 0.5)
	var c: Vector3 = b.p(x + w * 0.5, z, y + h * 0.5)
	tube([a, Vector3(c.x, a.y, a.z), c, Vector3(a.x, c.y, a.z), a], color)


## Lettering that lights itself.
func neon(text: String, x: float, y: float, z: float, h: float, color: Color, deg := 0.0) -> void:
	var l := Label3D.new()
	l.name = "Neon"
	l.text = text
	l.font_size = 96
	l.pixel_size = h * 0.0095
	l.modulate = color
	l.outline_modulate = Color(color * 0.35, 0.8)
	l.outline_size = 10
	l.shaded = false
	l.double_sided = false
	l.visibility_range_end = 70.0
	l.transform = b.k.at * Transform3D(Basis(Vector3.UP, b.yaw(deg)), b.p(x, z, y))
	b.k.add(b.k.visuals, l)


func label(text: String, x: float, y: float, z: float, h: float, color: Color, deg := 0.0) -> void:
	var l := Label3D.new()
	l.name = "Label"
	l.text = text
	l.font_size = 64
	l.pixel_size = h * 0.0145
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.visibility_range_end = 16.0
	l.transform = b.k.at * Transform3D(Basis(Vector3.UP, b.yaw(deg)), b.p(x, z, y))
	b.k.add(b.k.visuals, l)


# ---------------------------------------------------------------- on the walls

## Pegboard on the wall at `z`, facing +Z (deg 0) or turned, with tools or guns on it.
func rack(x: float, z: float, w: float, deg: float, things: Array, board := Color(0.5, 0.4, 0.28), y := 1.65, h := 1.5) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z, y)
	b.k.box(Vector3(w, h, 0.04), c, "plaster", board, {"rot": r})
	var long: Array = things.filter(func(t: String) -> bool: return t in ["rifle", "shotgun", "sniper", "lmg", "spas", "smg", "crossbow", "pistol", "revolver"])
	var tall: Array = things.filter(func(t: String) -> bool: return not t in long)
	for i in long.size():
		var row := i / 2
		var side := (i % 2 - 0.5) * w * 0.5 if long.size() > 1 else 0.0
		var at: Vector3 = c + r * Vector3(side + 0.2, h * 0.36 - row * 0.34, 0.07)
		b.k.prop(long[i], at, b.yaw(deg) + PI * 0.5, Color.WHITE, Vector3.ZERO, "gun", 20.0)
		for sx in [-0.2, 0.12]:
			b.k.box(Vector3(0.02, 0.02, 0.09), at + r * Vector3(sx, -0.05, -0.02), "metal", STEEL, {"rot": r})
	for i in tall.size():
		var at: Vector3 = c + r * Vector3((i + 0.5) / tall.size() * w - w * 0.5, -h * 0.2, 0.07)
		b.k.prop(tall[i], at, b.yaw(deg) + PI * 0.5, Color.WHITE, Vector3.ZERO, "gun", 20.0)


func poster(x: float, y: float, z: float, w: float, h: float, color: Color, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	b.k.box(Vector3(w, h, 0.012), b.p(x, z, y), "plaster", color, {"rot": r * Basis(Vector3.BACK, b.k.rng.randf_range(-0.03, 0.03))})
	b.k.box(Vector3(w * 0.8, h * 0.4, 0.014), b.p(x, z, y + h * 0.18) + r * Vector3(0, 0, 0.002), "plaster", color * 0.5, {"rot": r})
	b.k.box(Vector3(w * 0.7, h * 0.05, 0.014), b.p(x, z, y - h * 0.2) + r * Vector3(0, 0, 0.002), "plaster", Color(0.9, 0.88, 0.8), {"rot": r})


## Rings on paper, with holes.
func target(x: float, y: float, z: float, size: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z, y)
	b.k.box(Vector3(size, size, 0.01), c, "plaster", Color(0.88, 0.85, 0.75), {"rot": r})
	for i in 4:
		b.k.pipe(c, c + r * Vector3(0, 0, 0.008 + i * 0.003), size * (0.44 - i * 0.11), "plaster", DARK if i % 2 == 0 else Color(0.85, 0.82, 0.72), 18)
		_disc(c + r * Vector3(0, 0, 0.008 + i * 0.003), r, size * (0.44 - i * 0.11), "plaster", DARK if i % 2 == 0 else Color(0.85, 0.82, 0.72))


func _disc(c: Vector3, r: Basis, radius: float, mat: String, tint: Color) -> void:
	var pts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + r * Vector3(cos(a), sin(a), 0) * radius)
		uvs.append(Vector2(cos(a), sin(a)) * radius)
	var shades := []
	shades.resize(18)
	shades.fill(1.0)
	b.k.polygon(pts, uvs, mat, tint, shades, r.z, r.x)


## Clock, menu or price board hanging behind a counter.
func board(lines: Array, x: float, y: float, z: float, w: float, h: float, bg: Color, fg: Color, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	b.k.box(Vector3(w, h, 0.05), b.p(x, z, y), "plaster", bg, {"rot": r})
	b.k.box(Vector3(w + 0.08, h + 0.08, 0.03), b.p(x, z, y) - r * Vector3(0, 0, 0.02), "planks", Color(0.4, 0.3, 0.2), {"rot": r})
	var out: Vector3 = b.p(x, z, y) + r * Vector3(0, 0, 0.032)
	for i in lines.size():
		label(lines[i], out.x * b.flip, y + h * 0.5 - (i + 0.6) * h / lines.size(), out.z, h / lines.size() * 0.62, fg, deg)


# ---------------------------------------------------------------- on the floor

## Slanted bins of fruit and vegetables, long past their best.
func produce(x: float, z: float, w: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	var kinds: Array[Color] = [Color(0.55, 0.12, 0.08), Color(0.62, 0.4, 0.06), Color(0.24, 0.36, 0.1), Color(0.6, 0.52, 0.12), Color(0.35, 0.2, 0.12)]
	b.k.box(Vector3(w, 0.7, 0.9), c + Vector3.UP * 0.35, "planks", Color(0.5, 0.42, 0.32), {"rot": r, "foot": 0.6})
	var n := int(w / 0.8)
	for i in n:
		var cx := (i + 0.5) * w / n - w * 0.5
		var tilt := r * Basis(Vector3.RIGHT, 0.35)
		b.k.box(Vector3(w / n - 0.05, 0.14, 0.95), c + r * Vector3(cx, 0.82, 0), "planks", Color(0.75, 0.66, 0.5), {"rot": tilt})
		var color := kinds[(i + int(x * 3.0)) % kinds.size()]
		for j in 14:
			var at := Vector3(b.k.rng.randf_range(-0.3, 0.3) * w / n * 1.3, 0.1, b.k.rng.randf_range(-0.4, 0.4))
			var s: float = b.k.rng.randf_range(0.06, 0.1)
			b.k.box(Vector3.ONE * s, c + r * Vector3(cx, 0.82, 0) + tilt * at, "plaster", color * b.k.rng.randf_range(0.45, 1.0), {"rot": Basis.from_euler(Vector3(j, j * 2.0, j * 3.0)), "skip": ["y-"]})
	b.k.collide(Vector3(w, 1.0, 0.95), c + Vector3.UP * 0.5, &"wood", r)


## Long open freezer chest with a glass lid.
func freezer(x: float, z: float, w: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	b.k.box(Vector3(w, 0.82, 0.95), c + Vector3.UP * 0.41, "trim", Color(0.88, 0.92, 0.95), {"rot": r, "foot": 0.6})
	b.k.box(Vector3(w + 0.03, 0.09, 0.98), c + Vector3.UP * 0.3, "metal", Color(0.2, 0.4, 0.62), {"rot": r})
	b.k.box(Vector3(w - 0.14, 0.01, 0.8), c + Vector3.UP * 0.826, "plaster", Color(0.1, 0.12, 0.14), {"rot": r})
	b.k.box(Vector3(w - 0.14, 0.015, 0.8), c + Vector3.UP * 0.86, "glass", Color.WHITE, {"rot": r})
	b.k.collide(Vector3(w, 0.88, 0.95), c + Vector3.UP * 0.44, &"metal", r)


## Checkout with a belt and a till.
func checkout(x: float, z: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	b.k.box(Vector3(0.8, 0.86, 2.4), c + Vector3.UP * 0.43, "trim", Color(0.55, 0.6, 0.52), {"rot": r, "foot": 0.6})
	b.k.box(Vector3(0.6, 0.03, 1.5), c + r * Vector3(0, 0.88, 0.3), "plaster", Color(0.06, 0.06, 0.06), {"rot": r})
	till(x, z, 0.87, deg, r * Vector3(0, 0, -0.8))
	b.k.pipe(c + r * Vector3(-0.35, 0.86, -1.1), c + r * Vector3(-0.35, 2.2, -1.1), 0.025, "metal", STEEL, 6)
	b.k.box(Vector3(0.3, 0.3, 0.12), c + r * Vector3(-0.35, 2.3, -1.1), "plaster", Color(0.95, 0.9, 0.7), {"rot": r})
	b.k.collide(Vector3(0.8, 0.9, 2.4), c + Vector3.UP * 0.45, &"wood", r)


func till(x: float, z: float, y: float, deg := 0.0, off := Vector3.ZERO) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z, y) + off
	b.k.box(Vector3(0.42, 0.14, 0.4), c + Vector3.UP * 0.07, "metal", Color(0.25, 0.26, 0.28), {"rot": r})
	b.k.box(Vector3(0.34, 0.2, 0.1), c + r * Vector3(0, 0.25, -0.08), "metal", DARK, {"rot": r * Basis(Vector3.RIGHT, -0.3)})
	b.k.box(Vector3(0.3, 0.08, 0.2), c + r * Vector3(0, 0.16, 0.1), "plaster", Color(0.6, 0.6, 0.58), {"rot": r * Basis(Vector3.RIGHT, 0.2)})


func cart(x: float, z: float, deg := 0.0, tipped := false) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg)) * (Basis(Vector3.BACK, 1.45) if tipped else Basis.IDENTITY)
	var c: Vector3 = b.p(x, z, 0.3 if tipped else 0.03)
	for y in [0.5, 0.65, 0.8, 0.95]:
		for s in [-1.0, 1.0]:
			b.k.box(Vector3(0.012, 0.012, 0.85), c + r * Vector3(s * (0.2 + y * 0.07), y, 0), "metal", STEEL, {"rot": r})
			b.k.box(Vector3(0.4 + y * 0.14, 0.012, 0.012), c + r * Vector3(0, y, s * 0.42), "metal", STEEL, {"rot": r})
	for i in 7:
		b.k.box(Vector3(0.012, 0.48, 0.012), c + r * Vector3(0.25, 0.72, -0.42 + i * 0.14), "metal", STEEL, {"rot": r})
		b.k.box(Vector3(0.012, 0.48, 0.012), c + r * Vector3(-0.25, 0.72, -0.42 + i * 0.14), "metal", STEEL, {"rot": r})
	b.k.box(Vector3(0.44, 0.012, 0.82), c + r * Vector3(0, 0.49, 0), "metal", STEEL * 0.8, {"rot": r})
	b.k.box(Vector3(0.56, 0.035, 0.035), c + r * Vector3(0, 1.0, 0.55), "plaster", Color(0.6, 0.1, 0.08), {"rot": r})
	for q: Array in [[-0.2, -0.36], [0.2, -0.36], [-0.2, 0.36], [0.2, 0.36]]:
		b.k.pipe(c + r * Vector3(q[0], 0.06, q[1]), c + r * Vector3(q[0], 0.48, q[1]), 0.012, "metal", STEEL, 4)
		b.k.box(Vector3(0.03, 0.11, 0.11), c + r * Vector3(q[0], 0.055, q[1]), "plaster", DARK, {"rot": r})
	b.k.collide(Vector3(0.55, 0.9, 0.9), c + Vector3.UP * 0.45, &"metal", Basis(Vector3.UP, b.yaw(deg)))


## Glass counter with pistols on felt.
func gun_case(x: float, z: float, w: float) -> void:
	b.k.box(Vector3(w, 0.62, 0.62), b.p(x, z, 0.31), "planks", Color(0.4, 0.28, 0.2), {"foot": 0.6})
	b.k.box(Vector3(w - 0.04, 0.02, 0.56), b.p(x, z, 0.64), "plaster", Color(0.16, 0.26, 0.18))
	b.k.box(Vector3(w, 0.02, 0.62), b.p(x, z, 0.96), "glass")
	b.k.box(Vector3(w, 0.32, 0.01), b.p(x, z + 0.31, 0.8), "glass")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.k.box(Vector3(0.03, 0.34, 0.03), b.p(x + sx * (w * 0.5 - 0.015), z + sz * 0.3, 0.8), "metal", STEEL)
	for i in int(w / 0.5):
		b.k.prop(["pistol", "revolver"][i % 2], b.p(x - w * 0.5 + 0.35 + i * 0.5, z + 0.04, 0.665), b.yaw(20.0 + i * 25.0), Color.WHITE, Vector3.ZERO, "gun", 14.0).rotate_object_local(Vector3.BACK, PI * 0.5)
	b.k.collide(Vector3(w, 0.98, 0.64), b.p(x, z, 0.49), &"wood")


func ammo_pile(x: float, z: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	for q: Array in [[0.0, 0.0, 0], [0.5, 0.05, 0], [0.22, 0.0, 1], [-0.45, 0.1, 0], [-0.24, 0.03, 1], [0.0, 0.02, 2]]:
		var c: Vector3 = b.p(x, z, 0.14 + q[2] * 0.24) + r * Vector3(q[0], 0, q[1])
		b.k.box(Vector3(0.42, 0.22, 0.24), c, "metal", Color(0.3, 0.34, 0.2), {"rot": r * Basis(Vector3.UP, q[0] * 0.4)})
		b.k.box(Vector3(0.2, 0.05, 0.242), c + Vector3.UP * 0.02, "plaster", Color(0.85, 0.75, 0.3), {"rot": r * Basis(Vector3.UP, q[0] * 0.4)})
	b.k.collide(Vector3(1.4, 0.6, 0.35), b.p(x, z, 0.3), &"metal", r)


## Buckets of paint on a shelf, in every colour there is.
func paint_shelf(x: float, z: float, w: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	for s: float in [-1.0, 1.0]:
		for d: float in [-0.18, 0.18]:
			b.k.box(Vector3(0.04, 1.95, 0.04), b.p(x, z, 0.975) + r * Vector3(s * (w * 0.5 - 0.02), 0, d), "metal", STEEL * 0.7, {"rot": r, "soft": true})
	for i in 4:
		var y := 0.2 + i * 0.5
		b.k.box(Vector3(w, 0.03, 0.4), b.p(x, z, y), "planks", Color(0.7, 0.6, 0.48), {"rot": r})
		for j in int(w / 0.28):
			if b.k.rng.randf() < 0.25:
				continue
			var c: Vector3 = b.p(x, z, y + 0.02) + r * Vector3(-w * 0.5 + 0.16 + j * 0.28, 0, 0)
			b.k.pipe(c, c + Vector3.UP * 0.24, 0.1, "metal", STEEL, 10)
			b.k.pipe(c + Vector3.UP * 0.05, c + Vector3.UP * 0.19, 0.103, "plaster", Color.from_hsv(j * 0.13 + i * 0.07, 0.65, 0.6), 10)
	b.k.collide(Vector3(w, 1.9, 0.4), b.p(x, z, 0.95), &"wood", r)


func stool(x: float, z: float, color: Color, y := 0.72) -> void:
	b.k.pipe(b.p(x, z), b.p(x, z, y - 0.1), 0.035, "metal", STEEL, 8)
	b.k.pipe(b.p(x, z, y - 0.1), b.p(x, z, y), 0.18, "plaster", color, 12)
	b.k.box(Vector3(0.25, 0.012, 0.25), b.p(x, z, y + 0.004), "plaster", color)


func booth(x: float, z: float, seat: Color, top: Color) -> void:
	b.table(x, z, 0.8, 1.2, 0.76, top)
	for s in [-1.0, 1.0]:
		b.k.box(Vector3(0.45, 0.45, 1.2), b.p(x + s * 0.72, z, 0.24), "plaster", seat, {"solid": true})
		b.k.box(Vector3(0.12, 0.6, 1.2), b.p(x + s * 0.92, z, 0.72), "plaster", seat)


## Bottles in front of a mirror, lit from below.
func back_bar(x: float, z: float, w: float, glow: Color) -> void:
	b.k.box(Vector3(w, 0.95, 0.5), b.p(x, z, 0.475), "planks", Color(0.4, 0.25, 0.16), {"solid": true, "foot": 0.6})
	b.k.box(Vector3(w, 1.6, 0.03), b.p(x, z - 0.2, 1.9), "metal", Color(0.5, 0.52, 0.56))
	for i in 3:
		var y := 0.97 + i * 0.45
		b.k.box(Vector3(w, 0.03, 0.26), b.p(x, z - 0.06, y), "planks", Color(0.35, 0.22, 0.14))
		tube([b.p(x - w * 0.48, z + 0.075, y - 0.005), b.p(x + w * 0.48, z + 0.075, y - 0.005)], glow, 0.008)
		for j in int(w / 0.15):
			if b.k.rng.randf() < 0.3:
				continue
			var c: Vector3 = b.p(x - w * 0.5 + 0.1 + j * 0.15, z - 0.06, y + 0.015)
			var tint := Color.from_hsv(b.k.rng.randf_range(0.05, 0.42), 0.6, b.k.rng.randf_range(0.25, 0.6))
			b.k.pipe(c, c + Vector3.UP * 0.19, 0.036, "metal", tint, 7)
			b.k.pipe(c + Vector3.UP * 0.19, c + Vector3.UP * 0.29, 0.03, "metal", tint, 7, 0.012)


func pool_table(x: float, z: float, deg := 0.0) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	b.k.box(Vector3(2.4, 0.2, 1.35), c + Vector3.UP * 0.72, "planks", Color(0.42, 0.24, 0.15), {"rot": r})
	b.k.box(Vector3(2.16, 0.02, 1.1), c + Vector3.UP * 0.825, "plaster", Color(0.1, 0.34, 0.2), {"rot": r})
	for s in [-1.0, 1.0]:
		b.k.box(Vector3(2.4, 0.07, 0.12), c + r * Vector3(0, 0.86, s * 0.61), "planks", Color(0.36, 0.2, 0.12), {"rot": r})
		b.k.box(Vector3(0.12, 0.07, 1.35), c + r * Vector3(s * 1.14, 0.86, 0), "planks", Color(0.36, 0.2, 0.12), {"rot": r})
		for t in [-1.0, 1.0]:
			b.k.box(Vector3(0.14, 0.64, 0.14), c + r * Vector3(s * 1.0, 0.32, t * 0.5), "planks", Color(0.36, 0.2, 0.12), {"rot": r})
	for i in 7:
		_ball(c + r * Vector3(b.k.rng.randf_range(-0.9, 0.9), 0.862, b.k.rng.randf_range(-0.45, 0.45)), Color.from_hsv(i * 0.17, 0.75, 0.7))
	b.k.pipe(c + r * Vector3(-0.8, 0.9, 0.2), c + r * Vector3(0.7, 0.92, -0.3), 0.012, "planks", Color(0.9, 0.75, 0.5), 6)
	b.k.collide(Vector3(2.4, 0.9, 1.35), c + Vector3.UP * 0.45, &"wood", r)


func _ball(c: Vector3, tint: Color) -> void:
	b.k.pipe(c - Vector3.UP * 0.026, c, 0.016, "metal", tint, 8, 0.028)
	b.k.pipe(c, c + Vector3.UP * 0.026, 0.028, "metal", tint, 8, 0.01)


## Coin-op with a lit screen.
func arcade(x: float, z: float, deg: float, color: Color, screen := "GAME\nOVER") -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	b.k.box(Vector3(0.68, 0.95, 0.72), c + Vector3.UP * 0.475, "plaster", color, {"rot": r, "foot": 0.6})
	b.k.box(Vector3(0.68, 0.8, 0.4), c + r * Vector3(0, 1.3, -0.16), "plaster", color, {"rot": r})
	b.k.box(Vector3(0.68, 0.26, 0.6), c + r * Vector3(0, 1.8, -0.06), "plaster", color * 0.8, {"rot": r})
	b.k.box(Vector3(0.6, 0.16, 0.01), c + r * Vector3(0, 1.8, 0.246), "neon", Color(1.0, 0.75, 0.25), {"rot": r})
	b.k.box(Vector3(0.6, 0.06, 0.34), c + r * Vector3(0, 0.98, 0.2), "metal", DARK, {"rot": r * Basis(Vector3.RIGHT, 0.2)})
	b.k.box(Vector3(0.54, 0.5, 0.02), c + r * Vector3(0, 1.32, 0.05), "neon", Color(0.03, 0.06, 0.16), {"rot": r})
	b.k.pipe(c + r * Vector3(-0.14, 1.0, 0.24), c + r * Vector3(-0.14, 1.09, 0.25), 0.01, "metal", DARK, 6)
	for i in 3:
		b.k.box(Vector3(0.035, 0.02, 0.035), c + r * Vector3(0.04 + i * 0.08, 1.02, 0.24), "neon", [RED, AMBER, GREEN][i] * 0.6, {"rot": r})
	var text: Vector3 = c + r * Vector3(0, 0, 0.07)
	neon(screen, text.x * b.flip, 1.32, text.z, 0.15, RED, deg)
	b.k.collide(Vector3(0.7, 1.9, 0.75), c + Vector3.UP * 0.95, &"wood", r)


func jukebox(x: float, z: float, deg: float) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	b.k.box(Vector3(0.85, 1.35, 0.5), c + Vector3.UP * 0.68, "planks", Color(0.45, 0.2, 0.12), {"rot": r, "foot": 0.7})
	b.k.box(Vector3(0.6, 0.35, 0.01), c + r * Vector3(0, 1.05, 0.253), "neon", Color(0.5, 0.3, 0.08), {"rot": r})
	var arch := []
	for i in 13:
		var a := PI * i / 12.0
		arch.append(c + r * Vector3(cos(a) * 0.38, 1.0 + sin(a) * 0.32, 0.27))
	arch.push_front(c + r * Vector3(0.38, 0.15, 0.27))
	arch.append(c + r * Vector3(-0.38, 0.15, 0.27))
	tube(arch, AMBER, 0.026)
	b.k.collide(Vector3(0.85, 1.4, 0.5), c + Vector3.UP * 0.7, &"wood", r)


## Strings of cut paper flags across the room.
func paper_flags(x0: float, x1: float, z: float, y: float) -> void:
	var colors: Array[Color] = [Color(0.75, 0.12, 0.25), Color(0.1, 0.5, 0.45), Color(0.85, 0.55, 0.08), Color(0.35, 0.2, 0.55), Color(0.2, 0.5, 0.15)]
	var n := int((x1 - x0) / 0.34)
	for i in n:
		var u := (i + 0.5) / n
		var sag := 4.0 * u * (1.0 - u) * 0.28
		b.k.box(Vector3(0.28, 0.2, 0.006), b.p(lerpf(x0, x1, u), z, y - sag - 0.1), "plaster", colors[i % colors.size()], {"rot": Basis(Vector3.RIGHT, b.k.rng.randf_range(-0.3, 0.3))})


func cactus(x: float, z: float, h := 1.1) -> void:
	var green := Color(0.16, 0.34, 0.14)
	b.k.pipe(b.p(x, z), b.p(x, z, 0.32), 0.17, "plaster", Color(0.65, 0.3, 0.16), 10, 0.23)
	b.k.pipe(b.p(x, z, 0.3), b.p(x, z, h), 0.1, "plaster", green, 9, 0.09)
	b.k.pipe(b.p(x, z, h), b.p(x, z, h + 0.07), 0.09, "plaster", green, 9, 0.02)
	for s in [-1.0, 1.0]:
		var y := h * (0.55 if s > 0 else 0.68)
		b.k.pipe(b.p(x, z, y), b.p(x + s * 0.24, z, y + 0.04), 0.055, "plaster", green, 7)
		b.k.pipe(b.p(x + s * 0.24, z, y), b.p(x + s * 0.24, z, y + 0.3), 0.055, "plaster", green, 7, 0.04)
	b.k.collide(Vector3(0.45, h, 0.45), b.p(x, z, h * 0.5), &"wood")


## A taco the size of a car, for the roof.
func taco(x: float, z: float, y: float, r: float) -> void:
	var shell := Color(1.9, 1.25, 0.42)
	var depth := r * 0.3
	for s in [-1.0, 1.0]:
		for i in 14:
			var a0 := PI * i / 14.0
			var a1 := PI * (i + 1) / 14.0
			for face in [1.0, -1.0]:
				var o: float = s * depth + face * 0.05
				var lean := Vector3(0, 0, s * r * 0.12)
				var quad: Array[Vector3] = [b.p(x, z + o * 0.4, y), b.p(x + cos(a0) * r, z + o, y + sin(a0) * r) + lean * sin(a0), b.p(x + cos(a1) * r, z + o, y + sin(a1) * r) + lean * sin(a1)]
				if face < 0.0:
					quad = [quad[0], quad[2], quad[1]]
				b.k.polygon(quad, [Vector2(0.5, 0), Vector2(cos(a0), sin(a0)), Vector2(cos(a1), sin(a1))] as Array[Vector2], "plaster", shell * (0.82 + 0.18 * sin(a0)), [0.7, 1.0, 1.0])
	for i in 46:
		var a := PI * (i + 0.5) / 46.0
		var c: Color = [Color(0.2, 0.42, 0.1), Color(0.3, 0.5, 0.14), Color(0.6, 0.1, 0.06), Color(0.8, 0.62, 0.2), Color(0.3, 0.16, 0.08)][i % 5]
		b.k.box(Vector3(0.34, 0.3, depth * 1.5) * r * 0.5, b.p(x + cos(a) * r * 0.95, z, y + sin(a) * r * 0.95), "plaster", c * 1.6, {"rot": Basis.from_euler(Vector3(b.k.rng.randf_range(-0.5, 0.5), a, a * 1.7))})
	for s in [-0.5, 0.5]:
		b.k.pipe(b.p(x + s * r, z, y - 0.5), b.p(x + s * r, z, y + 0.4), 0.06, "metal", STEEL, 6)


## Clothes on a round rack.
func clothes(x: float, z: float, hue: float) -> void:
	b.k.pipe(b.p(x, z), b.p(x, z, 1.35), 0.025, "metal", STEEL, 6)
	for i in 16:
		var a := TAU * i / 16.0
		b.k.box(Vector3(0.05, 0.72, 0.42), b.p(x + sin(a) * 0.42, z + cos(a) * 0.42, 0.98), "plaster", Color.from_hsv(fmod(hue + i * 0.021, 1.0), 0.5, 0.3 + 0.2 * (i % 3)), {"rot": Basis(Vector3.UP, a), "shade": 0.9})
	b.k.collide(Vector3(1.0, 1.3, 1.0), b.p(x, z, 0.65), &"wood")


## Kayak or canoe, hung up on a wall that faces +Z.
func canoe(x: float, y: float, z: float, length: float, tint: Color) -> void:
	for i in 10:
		var u0 := i / 10.0 * 2.0 - 1.0
		var u1 := (i + 1) / 10.0 * 2.0 - 1.0
		var r0 := maxf(0.3 * sqrt(1.0 - u0 * u0), 0.02)
		var r1 := maxf(0.3 * sqrt(1.0 - u1 * u1), 0.02)
		b.k.pipe(b.p(x + u0 * length * 0.5, z, y + u0 * u0 * 0.12), b.p(x + u1 * length * 0.5, z, y + u1 * u1 * 0.12), r0, "plaster", tint, 10, r1)
