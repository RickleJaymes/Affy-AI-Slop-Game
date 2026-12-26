## The places that make this town this town: the fair whose wheel still turns, the drive-in that still
## plays, the traffic jam nobody got out of, the wall of the missing, and the few warm corners.
## What moves or makes a sound is added at run time from the markers set here (scenes/world/haunts/).
extends RefCounted

const WHITE := Color.WHITE
const RUST := Color(0.5, 0.3, 0.22)
const FLAME := Color(1.0, 0.56, 0.18)
const PAPER := Color(0.8, 0.78, 0.7)
const SPRAY_RED := Color(0.55, 0.07, 0.05)
const SPRAY_WHITE := Color(0.72, 0.71, 0.67)
const PURPLE := Color(0.26, 0.07, 0.46)

var l: RefCounted        ## Layout
var k: RefCounted        ## Kit
var rng := RandomNumberGenerator.new()


func build(layout: RefCounted) -> void:
	l = layout
	k = l.k
	rng.seed = 13
	k.begin("Places", Transform3D.IDENTITY)
	_fair(Vector3(92, 0, 82))
	_drive_in(Vector3(-126, 0, 106))
	_jam()
	_missing_wall(Vector3(-8.2, 0, 50))
	_dinner(Vector3(-13, 0, -50))
	_shoes(Vector3(-147.5, 0, -41))
	_scarecrows()
	_vigil()
	_phones()
	_havens()
	_writing()
	_crows()


# ---------------------------------------------------------------- small parts

func _text(what: String, pos: Vector3, yaw: float, height: float, color: Color, far := 40.0, tilt := 0.0, lit := false, flat := false) -> void:
	var t := Label3D.new()
	t.name = "Text"
	t.text = what
	t.font_size = 96
	t.pixel_size = height * 0.0095
	t.line_spacing = -18
	t.modulate = color
	t.outline_size = 0
	t.shaded = not lit
	t.double_sided = false
	t.visibility_range_end = far
	t.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5 if flat else 0.0) * Basis(Vector3.BACK, tilt), pos)
	k.add(k.visuals, t)


func _light(pos: Vector3, color: Color, energy: float, reach: float, flicker := false) -> void:
	k.marker("store_light", pos, l.markers).set_meta("light", [color, energy, reach, flicker])


func _candle(pos: Vector3, h := 0.12) -> void:
	k.pipe(pos, pos + Vector3.UP * h, 0.028, "plaster", Color(0.8, 0.76, 0.66), 7)
	k.pipe(pos + Vector3.UP * (h + 0.012), pos + Vector3.UP * (h + 0.06), 0.011, "neon", FLAME, 5, 0.002)


## Bulbs on a sagging wire.
func _bulbs(a: Vector3, c: Vector3, sag: float, colors: Array, count: int) -> void:
	var at := func(t: float) -> Vector3: return a.lerp(c, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
	for i in count:
		k.pipe(at.call(float(i) / count), at.call((i + 1.0) / count), 0.008, "metal", Color(0.06, 0.06, 0.06), 3)
		if rng.randf() < 0.12:
			continue             # this one has had it
		var p: Vector3 = at.call((i + 0.5) / count)
		k.pipe(p, p + Vector3.DOWN * 0.05, 0.014, "metal", Color(0.08, 0.08, 0.08), 5)
		k.pipe(p + Vector3.DOWN * 0.05, p + Vector3.DOWN * 0.13, 0.03, "neon", colors[i % colors.size()], 6, 0.012)


func _post(p: Vector3, h: float, tint := Color(0.4, 0.33, 0.27)) -> void:
	k.pipe(p, p + Vector3.UP * h, 0.055, "planks", tint, 7)
	k.collide(Vector3(0.16, h, 0.16), p + Vector3.UP * h * 0.5, &"wood")


## Folding board on the pavement.
func _sandwich_board(p: Vector3, yaw: float, words: String, color: Color) -> void:
	var r := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.62, 0.95, 0.03), p + r * Vector3(0, 0.47, s * 0.16), "planks", Color(0.13, 0.12, 0.11), {"rot": r * Basis(Vector3.RIGHT, -s * 0.3)})
		_text(words, p + r * Vector3(0, 0.5, s * 0.19), yaw + (0.0 if s > 0 else PI), 0.105, color, 14.0)
	k.collide(Vector3(0.6, 0.9, 0.4), p + Vector3.UP * 0.45, &"wood", r)


func _bag(p: Vector3, yaw: float, tint: Color, s := 1.0) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.box(Vector3(0.62, 0.42, 0.2) * s, p + Vector3.UP * 0.21 * s, "plaster", tint, {"rot": r})
	k.box(Vector3(0.64, 0.03, 0.21) * s, p + Vector3.UP * 0.3 * s, "metal", tint * 0.5, {"rot": r})
	k.box(Vector3(0.16, 0.05, 0.03) * s, p + Vector3.UP * 0.45 * s, "metal", Color(0.1, 0.1, 0.1), {"rot": r})


# ---------------------------------------------------------------- the fair

## Seen from almost everywhere: it tells you where you are, and it shouldn't be moving.
func _fair(c: Vector3) -> void:
	l.areas.append({"pos": c + Vector3(1, 0, 4), "yaw": 0.0, "size": Vector2(44, 42), "kind": "dirt"})
	l.areas.append({"pos": c + Vector3(-1, 0, -2), "yaw": 0.0, "size": Vector2(34, 7), "kind": "clear"})
	# Gate
	var g := c + Vector3(-18, 0, -2)
	for s: float in [-3.0, 3.0]:
		k.pipe(g + Vector3(0, 0, s), g + Vector3(0, 5.2, s), 0.16, "metal", Color(0.62, 0.2, 0.16), 9)
		k.collide(Vector3(0.4, 5, 0.4), g + Vector3(0, 2.5, s), &"metal")
		for i in 7:
			k.pipe(g + Vector3(0, 0.4 + i * 0.7, s), g + Vector3(0, 0.62 + i * 0.7, s), 0.168, "metal", Color(0.78, 0.75, 0.68), 9)
	k.box(Vector3(0.14, 1.5, 7.4), g + Vector3(0, 5.3, 0), "metal", Color(0.13, 0.05, 0.05), {})
	_text("HOLLOW  FAIR", g + Vector3(-0.09, 5.52, 0), -PI * 0.5, 0.85, Color(0.95, 0.72, 0.4), 110.0, 0.0, true)
	_text("FUN FOR EVER", g + Vector3(-0.09, 4.83, 0), -PI * 0.5, 0.34, Color(0.72, 0.62, 0.5), 60.0)
	_text("LET US OFF", g + Vector3(0.09, 5.3, 0), PI * 0.5, 0.95, SPRAY_WHITE, 60.0, 0.05)      # only seen on the way out
	for z: float in [-9.0, 9.0]:
		l._boards(g + Vector3(0, 0, z - signf(z) * 5.4), g + Vector3(0, 0, z + signf(z) * 6.0), "corrugated", 2.0)
	# Ticket booth
	var t := g + Vector3(2.2, 0, 4.6)
	k.box(Vector3(1.7, 1.05, 1.7), t + Vector3.UP * 0.52, "planks", Color(0.7, 0.24, 0.18), {"solid": true, "foot": 0.6})
	for q: Array in [[-0.8, -0.8], [0.8, -0.8], [-0.8, 0.8], [0.8, 0.8]]:
		k.box(Vector3(0.09, 1.2, 0.09), t + Vector3(q[0], 1.6, q[1]), "trim", Color(0.85, 0.8, 0.7))
	k.collide(Vector3(1.7, 1.3, 1.7), t + Vector3.UP * 1.6, &"wood")
	k.pipe(t + Vector3.UP * 2.2, t + Vector3.UP * 3.0, 1.45, "planks", Color(0.75, 0.68, 0.58), 4, 0.05)
	_text("ONE WAY\nTICKETS", t + Vector3(-0.87, 0.6, 0), -PI * 0.5, 0.26, Color(0.9, 0.84, 0.7), 24.0)
	# Stalls on both sides of the lane
	var stalls := [["DUCK  SHOOT", Color(0.16, 0.36, 0.42), Vector3(-10, 0, -8.6), 0.0], ["CANDY FLOSS", Color(0.6, 0.24, 0.36), Vector3(-3, 0, -8.6), 0.0],
			["GUESS YOUR WEIGHT", Color(0.5, 0.36, 0.12), Vector3(-10, 0, 4.6), PI], ["RING THE BELL", Color(0.46, 0.12, 0.1), Vector3(-3, 0, 4.6), PI]]
	for i in stalls.size():
		_stall(c + stalls[i][2], stalls[i][3], stalls[i][0], stalls[i][1], i)
	for x: float in [-13.0, -6.5, 0.0]:
		_bulbs(c + Vector3(x, 3.1, -6.9), c + Vector3(x + 3.0, 3.1, 2.9), 0.7, [Color(0.95, 0.62, 0.28), Color(0.75, 0.2, 0.14), Color(0.3, 0.5, 0.55)], 13)
	_light(c + Vector3(-6.5, 2.9, -2), Color(1.0, 0.6, 0.32), 0.7, 9.0, true)
	# Wheel: the frame stands still, the rest is added when the game runs
	var hub := c + Vector3(17, 20.0, -2)
	var turn := Basis(Vector3.UP, atan2(-hub.x, -hub.z))            # it faces the middle of town
	for s: float in [-1.7, 1.7]:
		for x: float in [-7.5, 7.5]:
			var foot := hub + turn * Vector3(x, 0, s * 1.6)
			foot.y = 0.0
			k.pipe(foot, hub + turn * Vector3(0, 0, s), 0.24, "metal", Color(0.72, 0.7, 0.64), 8, 0.16)
			k.collide(Vector3(0.7, 4, 0.7), foot + Vector3.UP * 2, &"metal")
		k.pipe(hub + turn * Vector3(-3.6, -9.6, s * 1.3), hub + turn * Vector3(3.6, -9.6, s * 1.3), 0.1, "metal", Color(0.6, 0.58, 0.54), 6)
	k.pipe(hub + turn * Vector3(0, 0, -2.1), hub + turn * Vector3(0, 0, 2.1), 0.32, "metal", RUST, 12)
	k.box(Vector3(6.5, 0.4, 5.0), Vector3(hub.x, 0.2, hub.z), "planks", Color(0.55, 0.46, 0.38), {"rot": turn, "solid": true})
	k.box(Vector3(7.5, 0.2, 6.0), Vector3(hub.x, 0.1, hub.z), "planks", Color(0.47, 0.4, 0.33), {"rot": turn, "solid": true})      # the step up
	k.marker("ferris_wheel", hub, l.markers).basis = turn
	l.areas.append({"pos": Vector3(hub.x, 0, hub.z), "yaw": 0.0, "size": Vector2(13, 13), "kind": "clear"})
	_carousel(c + Vector3(2.5, 0, 15))
	k.container("crate", c + Vector3(-3.0, 0, -11.0), PI)
	k.container("locker", c + Vector3(-10.0, 0, 6.2), PI)
	k.container("medbox", c + Vector3(9.6, 0, 9.0), 2.2)
	for q: Array in [[-12, 0.6], [4, -5], [12, 5], [-6, 11]]:
		k.marker("loot_spawn", c + Vector3(q[0], 0.1, q[1]), l.markers)
	for q: Array in [[6, -9], [8, 12], [-5, 14]]:
		k.marker("zombie_lurk", c + Vector3(q[0], 0.1, q[1]), l.markers)
	for q: Array in [[-9, -4.4, 30], [-1.6, 1.2, 100], [6.4, 1.6, 10]]:
		k.prop("covered_body", c + Vector3(q[0], 0.03, q[1]), deg_to_rad(q[2]), WHITE, Vector3.ZERO, "prop", 45.0)


func _stall(p: Vector3, yaw: float, title: String, tint: Color, i: int) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.box(Vector3(4.6, 1.0, 0.5), p + r * Vector3(0, 0.5, 1.3), "planks", tint * 1.5, {"rot": r, "solid": true, "foot": 0.6})
	k.box(Vector3(4.8, 0.06, 0.7), p + r * Vector3(0, 1.03, 1.3), "planks", Color(0.7, 0.6, 0.48), {"rot": r})
	k.box(Vector3(4.6, 2.7, 0.08), p + r * Vector3(0, 1.35, -1.4), "planks", tint, {"rot": r, "solid": true, "foot": 0.6})
	for x: float in [-2.25, 2.25]:
		k.box(Vector3(0.1, 2.8, 0.1), p + r * Vector3(x, 1.4, 1.5), "trim", Color(0.8, 0.76, 0.66), {"rot": r, "solid": true})
	for s in 10:             # striped canvas
		var tone := Color(0.8, 0.76, 0.66) if s % 2 else tint * 1.4
		k.box(Vector3(0.48, 0.03, 3.6), p + r * Vector3(-2.16 + s * 0.48, 2.95, 0.2), "plaster", tone, {"rot": r * Basis(Vector3.RIGHT, 0.12)})
		k.box(Vector3(0.48, 0.34, 0.02), p + r * Vector3(-2.16 + s * 0.48, 2.58, 1.98), "plaster", tone, {"rot": r * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))})
	k.collide(Vector3(4.8, 0.1, 3.6), p + Vector3.UP * 2.95, &"wood", r, true)
	_text(title, p + r * Vector3(0, 2.05, -1.34), yaw, 0.42, Color(0.92, 0.84, 0.68), 40.0)
	match i:
		0:                       # ducks, all but one shot
			for d in 7:
				var at := p + r * Vector3(-1.8 + d * 0.6, 1.45, -1.1)
				var down := 0.0 if d == 4 else -1.35
				var lean := r * Basis(Vector3.RIGHT, down)
				k.box(Vector3(0.24, 0.16, 0.04), at, "plaster", Color(0.8, 0.62, 0.12), {"rot": lean})
				k.box(Vector3(0.1, 0.1, 0.04), at + lean * Vector3(0.1, 0.12, 0), "plaster", Color(0.8, 0.62, 0.12), {"rot": lean})
		1:
			for d in 5:
				var at := p + r * Vector3(-1.6 + d * 0.5, 1.06, 1.25)
				k.pipe(at, at + Vector3.UP * 0.22, 0.008, "planks", Color(0.8, 0.7, 0.55), 5)
				k.pipe(at + Vector3.UP * 0.2, at + Vector3.UP * 0.44, 0.07, "plaster", Color(0.72, 0.36, 0.48), 8, 0.11)
		2:                       # a scale, with a note
			_text("LAST GUESS:\nNOT ENOUGH", p + r * Vector3(-1.2, 1.5, -1.34), yaw, 0.16, SPRAY_WHITE, 16.0)
			k.box(Vector3(0.6, 0.1, 0.5), p + r * Vector3(0.9, 0.1, 0.2), "metal", Color(0.5, 0.5, 0.5), {"rot": r})
			k.pipe(p + r * Vector3(0.9, 0.1, 0.0), p + r * Vector3(0.9, 1.4, 0.0), 0.04, "metal", Color(0.5, 0.5, 0.5), 7)
		3:                       # prizes: rabbits nobody won
			for d in 5:
				k.prop("bunny" if d % 2 else "bunny_lop", p + r * Vector3(-1.7 + d * 0.8, 1.06, 1.3), yaw + rng.randf_range(-0.5, 0.5) + PI, [Color(0.6, 0.3, 0.4), Color(0.3, 0.42, 0.55), Color(0.75, 0.7, 0.6)][d % 3], Vector3.ZERO, "prop", 30.0, 1.3)


## Stopped for good. Only its music is still going.
func _carousel(c: Vector3) -> void:
	k.pipe(c, c + Vector3.UP * 0.35, 4.6, "planks", Color(0.6, 0.42, 0.34), 20)
	_disc(c + Vector3.UP * 0.35, 4.6, Color(0.62, 0.52, 0.42))
	k.pipe(c, c + Vector3.UP * 0.17, 5.1, "planks", Color(0.5, 0.36, 0.3), 20)        # a step all round
	_disc(c + Vector3.UP * 0.17, 5.1, Color(0.5, 0.42, 0.34))
	for q: Array in [[9.4, 4.6], [4.6, 9.4], [7.4, 7.4]]:
		k.collide(Vector3(q[0], 0.17, q[1]), c + Vector3.UP * 0.085, &"wood")
	for q: Array in [[8.4, 4.0], [4.0, 8.4], [6.6, 6.6]]:
		k.collide(Vector3(q[0], 0.35, q[1]), c + Vector3.UP * 0.175, &"wood")
	k.pipe(c + Vector3.UP * 0.35, c + Vector3.UP * 3.9, 0.7, "metal", Color(0.7, 0.55, 0.3), 12)
	k.collide(Vector3(1.2, 3.5, 1.2), c + Vector3.UP * 2.0, &"metal")
	for i in 20:                # striped roof
		var a0 := TAU * i / 20.0
		var a1 := TAU * (i + 1) / 20.0
		var tone := Color(0.72, 0.68, 0.6) if i % 2 else Color(0.5, 0.12, 0.12)
		var p0 := c + Vector3(cos(a0) * 5.0, 3.7, sin(a0) * 5.0)
		var p1 := c + Vector3(cos(a1) * 5.0, 3.7, sin(a1) * 5.0)
		k.polygon([p1, p0, c + Vector3.UP * 5.4] as Array[Vector3], [Vector2(0, 5), Vector2(1.5, 5), Vector2(0.7, 0)] as Array[Vector2], "plaster", tone, [0.8, 0.8, 1.0])
		k.polygon([p0, p1, c + Vector3.UP * 5.3] as Array[Vector3], [Vector2(0, 5), Vector2(1.5, 5), Vector2(0.7, 0)] as Array[Vector2], "plaster", tone * 0.4, [0.8, 0.8, 0.5])
		k.box(Vector3(1.6, 0.5, 0.05), (p0 + p1) * 0.5 + Vector3.DOWN * 0.2, "plaster", tone * 1.1, {"rot": Basis(Vector3.UP, -(a0 + a1) * 0.5 + PI * 0.5)})
	for i in 9:
		var a := TAU * i / 9.0
		var r := Basis(Vector3.UP, -a)
		var at := c + r * Vector3(3.4 if i % 2 else 2.3, 0.35, 0)
		k.pipe(at, at + Vector3.UP * 3.4, 0.03, "metal", Color(0.75, 0.6, 0.3), 7)
		if i == 5:
			continue            # one of them got away
		_horse(at + Vector3.UP * (0.65 + 0.3 * sin(i * 2.1)), r, [Color(0.75, 0.72, 0.66), Color(0.2, 0.18, 0.17), Color(0.52, 0.34, 0.24)][i % 3])
	_text("SOMEBODY PAID FOR ANOTHER ROUND", c + Vector3(-5.06, 3.52, 0), -PI * 0.5, 0.2, Color(0.9, 0.8, 0.6), 22.0)
	k.marker("music_box", c + Vector3.UP * 2.6, l.markers)
	_light(c + Vector3(-2.6, 3.1, -2.0), Color(1.0, 0.52, 0.3), 0.6, 6.5, true)


func _disc(c: Vector3, radius: float, tint: Color) -> void:
	var pts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var shades := []
	for i in 20:
		var a := -TAU * i / 20.0
		pts.append(c + Vector3(cos(a), 0, sin(a)) * radius)
		uvs.append(Vector2(cos(a), sin(a)) * radius)
		shades.append(0.8)
	k.polygon(pts, uvs, "planks", tint, shades, Vector3.UP, Vector3.RIGHT)


func _horse(p: Vector3, r: Basis, tint: Color) -> void:
	k.pipe(p + r * Vector3(0, 0.35, -0.42), p + r * Vector3(0, 0.35, 0.42), 0.17, "plaster", tint, 9, 0.2)
	k.pipe(p + r * Vector3(0, 0.38, -0.36), p + r * Vector3(0, 0.86, -0.66), 0.14, "plaster", tint, 8, 0.08)
	k.pipe(p + r * Vector3(0, 0.86, -0.6), p + r * Vector3(0, 0.72, -0.94), 0.09, "plaster", tint, 7, 0.055)
	for s: float in [-0.1, 0.1]:
		k.pipe(p + r * Vector3(s, 0.28, -0.36), p + r * Vector3(s, -0.02, -0.66), 0.05, "plaster", tint, 6, 0.03)
		k.pipe(p + r * Vector3(s, 0.28, 0.36), p + r * Vector3(s, -0.1, 0.56), 0.055, "plaster", tint, 6, 0.03)
		k.pipe(p + r * Vector3(s * 0.4, 0.88, -0.6), p + r * Vector3(s * 0.6, 1.0, -0.6), 0.03, "plaster", tint, 4, 0.004)
	k.box(Vector3(0.36, 0.06, 0.36), p + r * Vector3(0, 0.54, 0), "plaster", Color(0.5, 0.1, 0.1), {"rot": r})
	k.box(Vector3(0.04, 0.4, 0.14), p + r * Vector3(0, 0.7, -0.42), "plaster", tint * 0.35, {"rot": r * Basis(Vector3.RIGHT, 0.55)})
	k.pipe(p + r * Vector3(0, 0.42, 0.42), p + r * Vector3(0, 0.0, 0.62), 0.05, "plaster", tint * 0.35, 5, 0.02)


# ---------------------------------------------------------------- the drive-in

## The film never ends and nobody has driven off.
func _drive_in(s: Vector3) -> void:
	l.areas.append({"pos": s + Vector3(20, 0, 0), "yaw": 0.0, "size": Vector2(50, 34), "kind": "dirt"})
	for z: float in [-9.0, -3.0, 3.0, 9.0]:
		k.pipe(s + Vector3(-1.2, 0, z), s + Vector3(-1.2, 13.0, z), 0.2, "metal", Color(0.4, 0.4, 0.4), 8)
		k.pipe(s + Vector3(-4.6, 0, z), s + Vector3(-1.2, 9.5, z), 0.14, "metal", Color(0.4, 0.4, 0.4), 7)
		k.collide(Vector3(0.5, 4, 0.5), s + Vector3(-1.2, 2, z), &"metal")
	k.box(Vector3(0.5, 10.4, 20.0), s + Vector3(-0.7, 8.6, 0), "corrugated", Color(0.5, 0.5, 0.48), {})
	k.box(Vector3(0.2, 9.8, 19.4), s + Vector3(-0.42, 8.6, 0), "plaster", Color(0.62, 0.62, 0.6), {"skip": ["x-"]})
	k.marker("drive_in_screen", s + Vector3(-0.28, 8.6, 0), l.markers)
	_text("STAY IN YOUR CARS", s + Vector3(-0.96, 8.0, 0), -PI * 0.5, 1.3, SPRAY_WHITE, 90.0)
	var row := 0
	for x: float in [16.0, 25.0, 34.0]:
		for i in 6:
			var z := -12.5 + i * 5.0
			var post := s + Vector3(x - 1.0, 0, z + 2.5)
			k.pipe(post, post + Vector3.UP * 1.25, 0.04, "metal", Color(0.45, 0.45, 0.42), 6)
			k.box(Vector3(0.14, 0.22, 0.12), post + Vector3(0, 1.2, 0.1), "metal", Color(0.55, 0.54, 0.5))
			if (i * 5 + row * 3) % 7 in [0, 3]:
				continue
			l._car(["sedan", "pickup", "sedan", "van", "sedan"][(i + row * 2) % 5], s + Vector3(x, 0, z), PI * 0.5 + rng.randf_range(-0.06, 0.06), (i + row) % 3 == 0)
		row += 1
	# Projection booth and kiosk
	var b := s + Vector3(43, 0, 1)
	k.box(Vector3(4.0, 3.0, 6.0), b + Vector3.UP * 1.5, "plaster", Color(0.42, 0.5, 0.5), {"solid": true, "foot": 0.6})
	k.box(Vector3(4.6, 0.2, 6.6), b + Vector3.UP * 3.1, "metal", Color(0.4, 0.2, 0.16))
	k.box(Vector3(0.05, 0.5, 0.7), b + Vector3(-2.02, 2.3, 0), "neon", Color(0.62, 0.66, 0.7))
	_text("POPCORN  SODA", b + Vector3(-2.03, 1.35, 1.9), -PI * 0.5, 0.3, Color(0.92, 0.8, 0.55), 30.0)
	_text("INTERMISSION\nIS OVER", b + Vector3(-2.03, 1.3, -1.8), -PI * 0.5, 0.3, SPRAY_RED, 30.0, 0.06)
	k.marker("projector", b + Vector3(-1.6, 2.3, 0), l.markers)
	k.container("fridge", b + Vector3(-2.5, 0, 2.2), -PI * 0.5)
	k.container("cabinet", b + Vector3(-2.4, 0, -2.3), -PI * 0.5)
	# Sign by the southern road
	var g := Vector3(-92, 0, 126.6)
	for x: float in [-2.6, 2.6]:
		k.pipe(g + Vector3(x, 0, 0), g + Vector3(x, 6.4, 0), 0.13, "metal", Color(0.5, 0.48, 0.44), 8)
		k.collide(Vector3(0.35, 4, 0.35), g + Vector3(x, 2, 0), &"metal")
	k.box(Vector3(6.4, 1.3, 0.2), g + Vector3(0, 5.8, 0), "metal", Color(0.12, 0.2, 0.26), {})
	k.box(Vector3(6.0, 1.8, 0.16), g + Vector3(0, 4.2, 0), "plaster", Color(0.72, 0.7, 0.62), {})
	_text("MOONLITE DRIVE-IN", g + Vector3(0, 5.8, 0.12), 0.0, 0.62, Color(0.95, 0.72, 0.4), 80.0, 0.0, true)
	_text("TONIGHT\nEVERYONE YOU KNOW", g + Vector3(0, 4.2, 0.1), 0.0, 0.46, Color(0.08, 0.08, 0.08), 60.0)
	l.areas.append({"pos": g + Vector3(2, 0, 1), "yaw": 0.0, "size": Vector2(20, 7), "kind": "dirt"})
	for q: Array in [[21, 14], [30, -13], [12, 3]]:
		k.marker("zombie_lurk", s + Vector3(q[0], 0.1, q[1]), l.markers)
	k.marker("loot_spawn", s + Vector3(20.5, 0.1, 2.5), l.markers)
	k.marker("loot_spawn", b + Vector3(-3.4, 0.1, 0), l.markers)


# ---------------------------------------------------------------- the jam

## Everybody took the southern road on the same morning. Rick is still first in line.
func _jam() -> void:
	for q: Array in [["sedan", -2.1, 62, 180, true], ["van", 2.3, 60.6, 176, true], ["sedan", 2.0, 73.4, 186, true], ["pickup", -2.2, 67.8, 178, true], ["sedan", -2.4, 73.6, 172, false], ["van", -2.0, 79.0, 183, true],
			["sedan", 2.5, 79.2, 168, true], ["sedan", 6.4, 76.8, 150, false], ["pickup", 2.2, 85.4, 181, false], ["sedan", -6.6, 65.4, 205, true], ["sedan", 2.2, 91.0, 174, true], ["van", -2.4, 90.2, 188, false], ["sedan", -2.2, 96.4, 180, true], ["police", 2.4, 97.6, 112, true]]:
		l._car(q[0], Vector3(q[1], 0, q[2]), deg_to_rad(q[3]), q[4])
	# His car: purple, spotless, facing the wrong way on purpose
	var at := Vector3(6.6, 0, 68.6)
	l._car("sedan", at, deg_to_rad(208), false, PURPLE)
	_text("RICK  1", at + Basis(Vector3.UP, deg_to_rad(208)) * Vector3(0, 0.62, 2.36), deg_to_rad(208), 0.11, Color(0.8, 0.62, 0.25), 14.0)
	k.marker("npc_rick", Vector3(4.3, 0.02, 65.6), l.markers).rotation.y = 0.5
	l.areas.append({"pos": Vector3(6.2, 0, 69), "yaw": 0.0, "size": Vector2(7, 16), "kind": "dirt"})
	_light(Vector3(5.2, 2.4, 66.6), Color(0.72, 0.42, 1.0), 0.5, 5.0)
	# What people thought they would need
	var tints := [Color(0.35, 0.12, 0.1), Color(0.14, 0.2, 0.32), Color(0.4, 0.34, 0.22), Color(0.12, 0.26, 0.2)]
	for i in 17:
		var x := rng.randf_range(-4.6, 4.6)
		if absf(absf(x) - 2.2) < 1.3:
			x = rng.randf_range(-0.7, 0.7)
		var p := Vector3(x, 0.02, 60.0 + i * 2.3)
		var r := Basis(Vector3.BACK, PI * 0.5) if i % 3 == 0 else Basis.IDENTITY
		if i % 3 == 0:
			k.box(Vector3(0.62, 0.42, 0.2), p + Vector3.UP * 0.1, "plaster", tints[i % 4], {"rot": Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5) * r.inverse() * r})
		else:
			_bag(p, rng.randf() * TAU, tints[i % 4], rng.randf_range(0.75, 1.1))
	for q: Array in [[-2.1, 62], [2.3, 85.4], [-2.4, 90.2]]:            # roof racks
		var h := 1.62 if q[1] != 90.2 else 2.25
		for j in 3:
			_bag(Vector3(q[0] + rng.randf_range(-0.3, 0.3), h, q[1] - 0.2 + j * 0.45), rng.randf_range(-0.2, 0.2), tints[j], 0.9)
	k.breakable(&"chair", Vector3(-4.6, 0.02, 71.0), 1.3, l.markers, WHITE)
	# Bed sheet between two street signs
	for x: float in [-5.2, 5.2]:
		_post(Vector3(x, 0, 58.0), 4.6)
	k.box(Vector3(10.2, 1.2, 0.02), Vector3(0, 3.9, 58.0), "plaster", Color(0.62, 0.6, 0.54), {})
	_text("HONK IF YOU ARE ALIVE", Vector3(0, 3.9, 57.97), PI, 0.72, SPRAY_RED, 60.0, 0.01)
	_text("OH NO", Vector3(0, 3.9, 58.03), 0.0, 0.9, SPRAY_RED, 40.0, 0.04)
	for q: Array in [[0.2, 70.4, 85], [-4.8, 82, 20], [0.0, 88.0, 5]]:
		k.prop("covered_body", Vector3(q[0], 0.03, q[1]), deg_to_rad(q[2]), WHITE, Vector3.ZERO, "prop", 45.0)
	l._barrier(Vector3(-2.4, 0, 102.4), 0.1)
	l._barrier(Vector3(1.0, 0, 102.8), -0.08)
	_text("ROAD\nCLOSED", Vector3(1.0, 0.62, 102.62), PI - 0.08, 0.24, SPRAY_RED, 24.0)


# ---------------------------------------------------------------- those who are gone

## Everybody who walks between the cafe and the jam comes past it.
func _missing_wall(c: Vector3) -> void:
	for i in 4:
		_post(c + Vector3(0, 0, -4.2 + i * 2.8), 2.5)
	k.box(Vector3(0.05, 2.0, 8.6), c + Vector3(0.06, 1.35, 0), "planks", Color(0.52, 0.45, 0.38), {"solid": true})
	_text("HAVE YOU SEEN THEM", c + Vector3(0.1, 2.12, 0), PI * 0.5, 0.36, SPRAY_WHITE, 40.0)
	var names := ["MASON", "MOM", "D. ORTEGA", "MR. DELL", "THE KEMPS", "BISCUIT (DOG)", "MY BROTHER", "ALL OF THEM"]
	for i in 26:
		var z := -3.9 + (i % 13) * 0.65 + rng.randf_range(-0.05, 0.05)
		var y := (1.52 if i < 13 else 0.92) + rng.randf_range(-0.06, 0.06)
		var r := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, rng.randf_range(-0.09, 0.09))
		var p := c + Vector3(0.092, y, z)
		if i in [5, 17]:            # taken home
			k.box(Vector3(0.4, 0.5, 0.004), p, "plaster", Color(0.62, 0.55, 0.46), {"rot": r})
			continue
		k.box(Vector3(0.4, 0.5, 0.006), p, "plaster", PAPER * rng.randf_range(0.85, 1.1), {"rot": r})
		k.box(Vector3(0.27, 0.26, 0.006), p + r * Vector3(0, 0.04, 0.003), "plaster", Color(0.3, 0.31, 0.33) * rng.randf_range(0.7, 1.4), {"rot": r})
		var skin: Color = [Color(0.7, 0.52, 0.42), Color(0.42, 0.28, 0.2), Color(0.8, 0.64, 0.54)][rng.randi() % 3]
		var dress: Color = [Color(0.4, 0.14, 0.12), Color(0.14, 0.24, 0.36), Color(0.5, 0.46, 0.36)][rng.randi() % 3]
		k.box(Vector3(0.18, 0.08, 0.004), p + r * Vector3(0, -0.05, 0.007), "plaster", dress, {"rot": r})
		k.box(Vector3(0.075, 0.1, 0.004), p + r * Vector3(0, 0.05, 0.008), "plaster", skin, {"rot": r})
		k.box(Vector3(0.085, 0.035, 0.004), p + r * Vector3(0, 0.1, 0.009), "plaster", Color(0.1, 0.07, 0.05), {"rot": r})
		k.box(Vector3(0.28, 0.02, 0.004), p + r * Vector3(0, -0.2, 0.003), "plaster", Color(0.2, 0.2, 0.2), {"rot": r})
		if i % 3 == 0:
			_text(names[(i / 3) % names.size()], p + r * Vector3(0, -0.145, 0.008), PI * 0.5, 0.055, Color(0.08, 0.08, 0.08), 9.0)
		else:
			_text("MISSING", p + r * Vector3(0, 0.205, 0.006), PI * 0.5, 0.06, SPRAY_RED, 9.0)
	# Candles, flowers, a toy
	for i in 24:
		_candle(c + Vector3(rng.randf_range(0.3, 0.85), 0.0, rng.randf_range(-3.6, 3.6)), rng.randf_range(0.05, 0.2))
	for i in 9:
		var p := c + Vector3(rng.randf_range(0.25, 0.6), 0.03, -3.4 + i * 0.85)
		for j in 4:
			var tip := p + Vector3(rng.randf_range(-0.08, 0.16), 0.03, rng.randf_range(0.15, 0.4))
			k.pipe(p, tip, 0.006, "plaster", Color(0.12, 0.22, 0.08), 4)
			k.pipe(tip, tip + Vector3(0, 0.03, 0.05), 0.02, "plaster", [Color(0.55, 0.12, 0.14), Color(0.7, 0.66, 0.58), Color(0.6, 0.42, 0.12)][i % 3], 6, 0.045)
	k.prop("bunny_lop", c + Vector3(0.55, 0.02, 1.9), -1.4, Color(0.72, 0.52, 0.4), Vector3.ZERO, "prop", 30.0)
	_text("WE ARE STILL LOOKING", c + Vector3(0.1, 0.52, 0.2), PI * 0.5, 0.2, Color(0.85, 0.7, 0.4), 20.0)
	_light(c + Vector3(0.9, 0.5, -1.6), Color(1.0, 0.56, 0.24), 0.55, 4.5)
	_light(c + Vector3(0.9, 0.5, 1.8), Color(1.0, 0.56, 0.24), 0.55, 4.5)
	l.areas.append({"pos": c + Vector3(0.5, 0, 0), "yaw": 0.0, "size": Vector2(2.6, 9), "kind": "dirt"})


## A table laid for eight in the middle of Elm Street. Seven of them came.
func _dinner(c: Vector3) -> void:
	k.box(Vector3(5.6, 0.05, 1.15), c + Vector3.UP * 0.76, "plaster", Color(0.78, 0.75, 0.68))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(5.62, 0.3, 0.012), c + Vector3(0, 0.63, s * 0.58), "plaster", Color(0.72, 0.69, 0.62))
		k.box(Vector3(0.012, 0.3, 1.16), c + Vector3(s * 2.81, 0.63, 0), "plaster", Color(0.72, 0.69, 0.62))
		for x: float in [-2.6, 0.0, 2.6]:
			k.box(Vector3(0.08, 0.75, 0.08), c + Vector3(x, 0.37, s * 0.45), "planks", Color(0.4, 0.3, 0.22))
	k.collide(Vector3(5.6, 0.78, 1.15), c + Vector3.UP * 0.39, &"wood")
	for i in 8:
		var s := -1.0 if i < 4 else 1.0
		var x := -2.1 + (i % 4) * 1.4
		if i != 6:
			k.breakable(&"chair", c + Vector3(x, 0.01, s * 0.95), PI if s < 0 else 0.0, l.markers, Color(0.8, 0.7, 0.6))
		else:                       # this one left in a hurry
			k.breakable(&"chair", c + Vector3(x + 0.5, 0.01, s * 2.2), 0.8, l.markers, Color(0.8, 0.7, 0.6))
		k.pipe(c + Vector3(x, 0.785, s * 0.34), c + Vector3(x, 0.8, s * 0.34), 0.09, "plaster", Color(0.8, 0.79, 0.76), 14, 0.125)
		k.pipe(c + Vector3(x, 0.79, s * 0.34), c + Vector3(x, 0.802, s * 0.34), 0.02, "plaster", Color(0.7, 0.69, 0.66), 14, 0.09)
		k.pipe(c + Vector3(x + 0.22, 0.785, s * 0.26), c + Vector3(x + 0.22, 0.9, s * 0.26), 0.026, "glass", WHITE, 8, 0.036)
	for x: float in [-1.4, 0.0, 1.4]:
		k.pipe(c + Vector3(x, 0.785, 0), c + Vector3(x, 0.85, 0), 0.05, "metal", Color(0.6, 0.5, 0.25), 8, 0.02)
		_candle(c + Vector3(x, 0.85, 0), 0.2)
	k.pipe(c + Vector3(0.7, 0.785, 0), c + Vector3(0.7, 0.9, 0), 0.17, "plaster", Color(0.78, 0.7, 0.62), 16)
	k.pipe(c + Vector3(0.7, 0.9, 0), c + Vector3(0.7, 0.905, 0), 0.17, "plaster", Color(0.55, 0.2, 0.24), 16, 0.001)
	for i in 9:
		k.pipe(c + Vector3(0.7 + cos(i * 0.698) * 0.12, 0.9, sin(i * 0.698) * 0.12), c + Vector3(0.7 + cos(i * 0.698) * 0.12, 0.96, sin(i * 0.698) * 0.12), 0.006, "plaster", Color(0.3, 0.45, 0.6), 4)
	for z: float in [-3.7, 3.7]:
		_post(c + Vector3(-3.6, 0, z), 3.6)
	k.box(Vector3(0.02, 0.8, 7.4), c + Vector3(-3.6, 3.1, 0), "plaster", Color(0.72, 0.7, 0.64), {})
	_text("HAPPY 40TH BIRTHDAY MASON", c + Vector3(-3.58, 3.1, 0), PI * 0.5, 0.46, Color(0.18, 0.34, 0.5), 45.0)
	_text("COME HOME", c + Vector3(-3.62, 3.1, 0), -PI * 0.5, 0.6, Color(0.18, 0.34, 0.5), 45.0)
	_light(c + Vector3(0, 1.5, 0), Color(1.0, 0.6, 0.28), 0.6, 5.0)


## Pairs of shoes, side by side, all pointing at the water.
func _shoes(c: Vector3) -> void:
	for i in 17:
		var tint: Color = [Color(0.16, 0.1, 0.07), Color(0.4, 0.08, 0.08), Color(0.12, 0.14, 0.2), Color(0.5, 0.47, 0.4)][i % 4]
		var size := rng.randf_range(0.75, 1.3)
		for s: float in [-0.075, 0.075]:
			var p := c + Vector3(rng.randf_range(-0.03, 0.03), 0.03, -4.8 + i * 0.6 + s)
			k.box(Vector3(0.27 * size, 0.055, 0.095 * size), p, "plaster", tint)
			k.pipe(p + Vector3(0.08 * size, 0.0, 0), p + Vector3(0.08 * size, 0.1 * size, 0), 0.045 * size, "plaster", tint, 7)
	_post(c + Vector3(-0.8, 0, 5.8), 1.5)
	k.box(Vector3(0.04, 0.5, 1.3), c + Vector3(-0.72, 1.3, 5.8), "planks", Color(0.6, 0.52, 0.42))
	_text("THE WATER IS FINE", c + Vector3(-0.69, 1.3, 5.8), PI * 0.5, 0.15, SPRAY_WHITE, 24.0)
	l.areas.append({"pos": c, "yaw": 0.0, "size": Vector2(3.4, 13), "kind": "dirt"})


## Six of them in a ring in the high grass, all looking at the seventh. The farmer put up one.
func _scarecrows() -> void:
	var c := Vector3(-90, 0, 47)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var p := c + Vector3(cos(a), 0, sin(a)) * 4.6
		var r := Basis(Vector3.UP, atan2(c.x - p.x, c.z - p.z))
		var coat: Color = [Color(0.2, 0.16, 0.12), Color(0.3, 0.1, 0.08), Color(0.12, 0.16, 0.2)][i % 3]
		k.pipe(p, p + Vector3.UP * 2.5, 0.05, "planks", Color(0.5, 0.42, 0.34), 6)
		k.pipe(p + r * Vector3(-0.85, 1.85, 0), p + r * Vector3(0.85, 1.85 + rng.randf_range(-0.12, 0.12), 0), 0.04, "planks", Color(0.5, 0.42, 0.34), 6)
		k.pipe(p + Vector3.UP * 0.95, p + Vector3.UP * 1.95, 0.32, "plaster", coat, 9, 0.2)
		for s: float in [-1.0, 1.0]:
			k.pipe(p + r * Vector3(s * 0.12, 1.86, 0), p + r * Vector3(s * 0.74, 1.8, 0), 0.13, "plaster", coat, 7, 0.09)
		var head := p + Vector3.UP * 2.16
		k.pipe(head - Vector3.UP * 0.2, head, 0.08, "plaster", Color(0.55, 0.46, 0.32), 9, 0.15)
		k.pipe(head, head + Vector3.UP * 0.16, 0.15, "plaster", Color(0.55, 0.46, 0.32), 9, 0.09)
		k.pipe(head + Vector3.UP * 0.12, head + Vector3.UP * 0.14, 0.3, "plaster", coat * 0.6, 12)
		k.pipe(head + Vector3.UP * 0.14, head + Vector3.UP * 0.34, 0.15, "plaster", coat * 0.6, 10, 0.1)
		k.collide(Vector3(0.3, 2.2, 0.3), p + Vector3.UP * 1.1, &"wood")
	k.marker("loot_spawn", c + Vector3(1.6, 0.1, 0.8), l.markers)


## The chapel has never been so well lit.
func _vigil() -> void:
	for i in 34:
		var x := rng.randf_range(-1.9, 1.9)
		_candle(Vector3(-60 + x, 0.03 + (0.0 if absf(x) > 0.8 else 0.0), 25.0 + rng.randf_range(-0.3, 12.0)) if absf(x) > 0.95 else Vector3(-60 + signf(x) * rng.randf_range(0.95, 1.5), 0.03, 22.0 + rng.randf_range(-1.2, 14.0)), rng.randf_range(0.06, 0.22))
	_light(Vector3(-60, 1.0, 27.5), Color(1.0, 0.56, 0.24), 0.55, 6.0)
	_light(Vector3(-60, 1.0, 34.0), Color(1.0, 0.56, 0.24), 0.55, 6.0, true)
	k.marker("bell", Vector3(-60, 11.0, 22.6), l.markers)
	for s: float in [-1.0, 1.0]:
		k.marker("swing", Vector3(-12 + s * 0.8, 2.4, 56), l.markers)
	k.marker("bus_stop", Vector3(-65, 0.1, 6.4), l.markers)


func _phones() -> void:
	for q: Array in [[25.4, -6.5, 0.0], [-46.6, 6.5, PI], [-100.6, -10.4, 0.0], [51.4, 138.6, 0.0], [75.0, 73.4, PI * 0.5]]:
		var p := Vector3(q[0], 0.06 if absf(q[1]) < 7.0 else 0.0, q[1])
		var r := Basis(Vector3.UP, q[2])           # open towards +Z
		var steel := Color(0.42, 0.13, 0.1)
		for x: float in [-0.45, 0.45]:
			for z: float in [-0.45, 0.45]:
				k.box(Vector3(0.07, 2.3, 0.07), p + r * Vector3(x, 1.15, z), "metal", steel, {"rot": r})
			k.box(Vector3(0.02, 1.7, 0.84), p + r * Vector3(x, 1.25, 0), "glass", WHITE, {"rot": r})
			k.box(Vector3(0.05, 0.34, 0.86), p + r * Vector3(x, 0.2, 0), "metal", steel, {"rot": r})
			k.collide(Vector3(0.08, 2.2, 0.95), p + r * Vector3(x, 1.1, 0), &"metal", r)
		k.box(Vector3(0.9, 2.2, 0.05), p + r * Vector3(0, 1.15, -0.45), "metal", steel * 0.8, {"rot": r})
		k.collide(Vector3(0.9, 2.2, 0.08), p + r * Vector3(0, 1.1, -0.45), &"metal", r)
		k.box(Vector3(1.04, 0.26, 1.04), p + Vector3.UP * 2.4, "metal", steel, {"rot": r})
		k.box(Vector3(0.86, 0.17, 0.02), p + r * Vector3(0, 2.4, 0.525), "neon", Color(0.5, 0.52, 0.48), {"rot": r})
		_text("PHONE", p + r * Vector3(0, 2.4, 0.54), q[2], 0.17, Color(0.1, 0.1, 0.1), 40.0, 0.0, true)
		k.box(Vector3(0.3, 0.5, 0.16), p + r * Vector3(0.05, 1.4, -0.36), "metal", Color(0.1, 0.1, 0.11), {"rot": r})
		k.box(Vector3(0.12, 0.14, 0.01), p + r * Vector3(0.1, 1.44, -0.275), "metal", Color(0.6, 0.6, 0.58), {"rot": r})
		k.pipe(p + r * Vector3(-0.05, 1.3, -0.25), p + r * Vector3(-0.05, 1.52, -0.25), 0.02, "metal", Color(0.05, 0.05, 0.05), 7)
		_light(p + r * Vector3(0, 2.15, 0.1), Color(0.7, 0.85, 0.8), 0.45, 3.2, true)
		k.marker("phone", p, l.markers).basis = r


# ---------------------------------------------------------------- the good places

## Light strung out over the pavement, somebody's radio, a board that means it.
func _havens() -> void:
	var warm := Color(1.0, 0.66, 0.32)
	for h: Array in [
			[Vector3(-12.6, 0, 14.6), PI, [warm, Color(0.2, 0.62, 0.52), Color(0.85, 0.3, 0.16)], Color(1.0, 0.62, 0.32), "radio_taco", Vector3(2.4, 1.1, -1.4), "STILL OPEN\nNO, REALLY", "TACOS CURE\nMOST THINGS"],
			[Vector3(-14.2, 0, 37), PI * 0.5, [warm, Color(0.9, 0.42, 0.55), Color(0.9, 0.78, 0.66)], Color(1.0, 0.66, 0.5), "radio_bunny", Vector3(-3.3, 1.1, -2.3), "FREE COFFEE\nFREE RABBITS*\n*TO LOOK AT", "BE NICE\nOR BE BITTEN"],
			[Vector3(14.2, 0, 33), -PI * 0.5, [warm, Color(0.85, 0.2, 0.1), Color(0.35, 0.6, 0.25)], Color(1.0, 0.55, 0.26), "radio_bbq", Vector3(3.3, 1.1, -2.2), "HOT FOOD\nCOLD WORLD", "BEANS GREENS\nPOTATO TOMATO\nHOPE"]]:
		var r := Basis(Vector3.UP, h[1])
		var at := func(x: float, y: float, z: float) -> Vector3: return h[0] + r * Vector3(x, y, z)
		var reach := 1.35            # poles stand on the pavement in front
		for x: float in [-5.3, 5.3]:
			_post(at.call(x, 0.0, 5.0 + reach), 3.7)
		var wall := 3.35
		_bulbs(at.call(-5.4, wall, 5.1), at.call(5.3, 3.6, 5.0 + reach), 0.35, h[2], 15)
		_bulbs(at.call(5.4, wall, 5.1), at.call(-5.3, 3.6, 5.0 + reach), 0.35, h[2], 15)
		_bulbs(at.call(-5.3, 3.6, 5.0 + reach), at.call(5.3, 3.6, 5.0 + reach), 0.45, h[2], 15)
		_light(at.call(-2.6, 2.7, 5.9), h[3], 1.2, 6.0)
		_light(at.call(2.6, 2.7, 5.9), h[3], 1.2, 6.0)
		_sandwich_board(at.call(2.5, 0.06, 6.1), h[1] + 0.25, h[6], Color(0.95, 0.85, 0.62))
		_text(h[7], at.call(-1.55, 1.75, 5.09), h[1], 0.12, Color(0.95, 0.85, 0.62), 12.0)
		# Radio
		var p: Vector3 = at.call(h[5].x, h[5].y, h[5].z)
		k.box(Vector3(0.34, 0.2, 0.12), p + Vector3.UP * 0.1, "planks", Color(0.42, 0.24, 0.15), {"rot": r})
		k.box(Vector3(0.13, 0.13, 0.01), p + r * Vector3(-0.08, 0.1, 0.062), "plaster", Color(0.6, 0.52, 0.38), {"rot": r})
		k.box(Vector3(0.12, 0.04, 0.01), p + r * Vector3(0.09, 0.14, 0.062), "neon", Color(0.8, 0.5, 0.2), {"rot": r})
		k.pipe(p + r * Vector3(0.14, 0.2, 0), p + r * Vector3(0.24, 0.55, 0), 0.004, "metal", Color(0.7, 0.7, 0.7), 4)
		k.marker("radio", p, l.markers).set_meta("station", h[4])
	# Take what you need
	var s := Vector3(8.7, 0.0, 23.6)
	k.box(Vector3(0.45, 1.9, 1.9), s + Vector3(0.1, 0.95, 0), "planks", Color(0.32, 0.46, 0.44), {"foot": 0.7, "skip": ["x-"]})
	for y: float in [0.12, 0.62, 1.12, 1.86]:
		k.box(Vector3(0.5, 0.05, 2.0), s + Vector3(0, y, 0), "planks", Color(0.36, 0.5, 0.47))
	for z: float in [-0.97, 0.97]:
		k.box(Vector3(0.5, 1.86, 0.05), s + Vector3(0, 0.93, z), "planks", Color(0.36, 0.5, 0.47))
	for i in 14:
		var p := s + Vector3(-0.08, [0.15, 0.65, 1.15][i % 3], -0.8 + (i / 3) * 0.36 + rng.randf_range(-0.05, 0.05))
		k.pipe(p, p + Vector3.UP * rng.randf_range(0.11, 0.2), 0.05, "plaster", [Color(0.5, 0.14, 0.1), Color(0.6, 0.5, 0.2), Color(0.2, 0.34, 0.44), Color(0.7, 0.68, 0.6)][i % 4], 9)
	k.collide(Vector3(0.5, 1.9, 2.0), s + Vector3.UP * 0.95, &"wood")
	_text("TAKE WHAT YOU NEED", s + Vector3(-0.26, 1.72, 0), -PI * 0.5, 0.15, Color(0.95, 0.88, 0.7), 24.0)
	_text("LEAVE WHAT YOU CAN", s + Vector3(-0.26, 1.5, 0), -PI * 0.5, 0.15, Color(0.95, 0.88, 0.7), 24.0)
	k.container("crate", s + Vector3(-0.75, 0.06, 0), -PI * 0.5, "kitchen")
	_light(s + Vector3(-1.0, 2.3, 0), Color(1.0, 0.68, 0.4), 0.5, 4.0)


# ---------------------------------------------------------------- written by somebody

func _writing() -> void:
	# On the freight yard fence, the houses' board fences and the road
	_text("DON'T LOOK AT THE WHEEL", Vector3(59.9, 1.25, 32), -PI * 0.5, 0.95, SPRAY_RED, 60.0, 0.02)
	_text("NOBODY IS COMING", Vector3(26, 1.3, 52.6), 0.0, 0.8, SPRAY_WHITE, 60.0, -0.03)
	_text("I AM", Vector3(51, 1.3, 52.6), 0.0, 0.8, Color(0.86, 0.62, 0.25), 60.0, 0.03)
	_text("IT KNOCKED ALL NIGHT\nIT HAD HER VOICE", Vector3(-41, 0.95, -78.62), PI, 0.42, SPRAY_RED, 34.0)
	_text("DAY 3: STILL FUNNY\nDAY 9: NOT FUNNY", Vector3(62, 0.95, -78.62), PI, 0.38, SPRAY_WHITE, 34.0)
	for q: Array in [["TURN\nBACK", Vector3(0, 0.03, 54.5), PI, 1.5, SPRAY_WHITE], ["THEY CAN HEAR\nTHE MUSIC TOO", Vector3(70, 0.05, 78), -PI * 0.5, 0.9, SPRAY_RED], ["LEFT = MILL\nRIGHT = LIVE", Vector3(0, 0.03, -108), 0.0, 1.0, SPRAY_WHITE],
			["SORRY MOM", Vector3(-84, 0.03, 0.6), PI * 0.5, 1.1, SPRAY_WHITE]]:
		_text(q[0], q[1], q[2], q[3], q[4], 38.0, 0.0, false, true)
	# White rabbits painted on the road lead from the crossing to the cafe
	for z: float in [9.0, 15.0, 21.0, 27.0, 32.5]:
		_rabbit(Vector3(-3.1, 0.022, z), 0.55)
	_rabbit(Vector3(-4.0, 0.022, 37), 0.9)


func _rabbit(c: Vector3, s: float) -> void:
	var white := Color(0.75, 0.73, 0.68)
	for e: Array in [[0.0, 0.0, 0.42, 0.36, 0.0], [-0.17, -0.62, 0.11, 0.38, -0.16], [0.17, -0.62, 0.11, 0.38, 0.16]]:
		var pts: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		var shades := []
		for i in 14:
			var a := -TAU * i / 14.0
			var p := Basis(Vector3.UP, -e[4]) * Vector3(cos(a) * e[2], 0, sin(a) * e[3])
			pts.append(c + (Vector3(e[0], 0, e[1]) + p) * s)
			uvs.append(Vector2.ZERO)
			shades.append(1.0)
		k.polygon(pts, uvs, "paint", white, shades, Vector3.UP, Vector3.RIGHT)


func _crows() -> void:
	for q: Array in [[24, 3.4, 7], [-30, -45.6, 6], [52.6, 4.2, 7], [38, 41, 6], [-72.5, 24.5, 9], [90, 80, 8], [-88, 51, 9], [-12, 60, 5], [0, 88, 8], [-106, 103, 8], [36, 136.6, 8], [94, -8, 7]]:
		k.marker("crows", Vector3(q[0], 0.04, q[1]), l.markers).set_meta("count", q[2])
