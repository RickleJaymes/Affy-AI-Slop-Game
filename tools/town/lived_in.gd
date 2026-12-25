## What people left lying about, and what still moves: story pages and tapes, things somebody wants
## back, washing on the line, animals, camps, and what the eight of them did to the place.
## The town doesn't get bigger by any of it.
extends RefCounted

const Places := preload("res://tools/town/places.gd")
const WOOD := Color(0.5, 0.42, 0.34)
const STEEL := Color(0.42, 0.44, 0.45)
const DARK := Color(0.08, 0.08, 0.09)
const PINK := Color(0.72, 0.34, 0.44)
const GOLD := Color(0.88, 0.64, 0.22)

var l: RefCounted
var k: RefCounted
var parts := Places.new()
var rng := RandomNumberGenerator.new()


func build(layout: RefCounted) -> void:
	l = layout
	k = l.k
	parts.l = l
	parts.k = k
	rng.seed = 160
	parts.rng.seed = 161
	k.begin("LivedIn", Transform3D.IDENTITY)
	_hut(Vector3(-174.6, 0, -166.0))
	_story()
	_tapes()
	_pages()
	_favours()
	_yards()
	_porches()
	_camps()
	_marks_of_the_eight()
	_help_desk()
	_memorials()
	_animals()
	_air()


# ---------------------------------------------------------------- small parts

func _text(what: String, pos: Vector3, yaw: float, height: float, color: Color, far := 36.0, tilt := 0.0, flat := false) -> void:
	parts._text(what, pos, yaw, height, color, far, tilt, false, flat)


## Marker for something to read or take. `at` may be inside something turned (`xf`).
func _spot(group: String, at: Vector3, yaw := 0.0, xf := Transform3D.IDENTITY) -> void:
	k.marker(group, xf * at, l.markers).basis = xf.basis * Basis(Vector3.UP, yaw)


func _mark(group: String, at: Vector3, yaw := 0.0, meta := {}) -> void:
	var m: Marker3D = k.marker(group, at, l.markers)
	m.rotation.y = yaw
	for key: String in meta:
		m.set_meta(key, meta[key])
	_warn_if_blocked(group, at)


## Says so when something would end up inside a wall.
func _warn_if_blocked(what: String, at: Vector3) -> void:
	for body: Node in k._bodies.values():
		for cs: Node in body.get_children():
			var box := (cs as CollisionShape3D).shape as BoxShape3D
			var p: Vector3 = cs.transform.affine_inverse() * (at + Vector3.UP * 0.35)
			if box and absf(p.x) < box.size.x * 0.5 and absf(p.y) < box.size.y * 0.5 and absf(p.z) < box.size.z * 0.5:
				print("lived in: %s at %s is inside something" % [what, at])
				return


## The same for what hangs on a wall: moves it right onto the surface, or says that there is none.
func _wall(p: Vector3, yaw: float) -> Vector3:
	var n := Basis(Vector3.UP, yaw) * Vector3.BACK
	var best := INF
	for body: Node in k._bodies.values():
		for cs: Node in body.get_children():
			var box := (cs as CollisionShape3D).shape as BoxShape3D
			if box == null:
				continue
			var way: Transform3D = cs.transform.affine_inverse()
			var hit: Variant = AABB(-box.size * 0.5, box.size).intersects_segment(way * (p + n * 0.7), way * (p - n * 0.9))
			if hit != null:
				best = minf(best, (cs.transform * (hit as Vector3)).distance_to(p + n * 0.7))
	if best == INF:
		print("lived in: no wall behind %s" % p)
		return p
	return p + n * (0.7 - best + 0.035)


## A wooden box to put things on.
func _crate(p: Vector3, yaw := 0.0, s := Vector3(0.6, 0.5, 0.6)) -> void:
	k.box(s, p + Vector3.UP * s.y * 0.5, "planks", WOOD * 1.3, {"rot": Basis(Vector3.UP, yaw), "solid": true, "foot": 0.7})


func _table(p: Vector3, yaw: float, s: Vector2, h := 0.74) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.box(Vector3(s.x, 0.05, s.y), p + Vector3.UP * h, "planks", WOOD * 1.3, {"rot": r})
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0.05, h, 0.05), p + r * Vector3(x * (s.x * 0.5 - 0.06), h * 0.5, z * (s.y * 0.5 - 0.06)), "planks", WOOD, {"rot": r})
	k.collide(Vector3(s.x, h, s.y), p + Vector3.UP * h * 0.5, &"wood", r)


func _lawn_chair(p: Vector3, yaw: float, tint: Color) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.box(Vector3(0.52, 0.03, 0.46), p + r * Vector3(0, 0.38, 0), "plaster", tint, {"rot": r})
	k.box(Vector3(0.52, 0.6, 0.03), p + r * Vector3(0, 0.68, 0.3), "plaster", tint, {"rot": r * Basis(Vector3.RIGHT, 0.3)})
	for s: float in [-0.27, 0.27]:
		k.pipe(p + r * Vector3(s, 0, 0.26), p + r * Vector3(s, 0.6, -0.2), 0.012, "metal", STEEL, 5)
		k.pipe(p + r * Vector3(s, 0, -0.26), p + r * Vector3(s, 0.6, 0.22), 0.012, "metal", STEEL, 5)


func _bottle(p: Vector3, tint := Color(0.12, 0.2, 0.08), h := 0.24) -> void:
	k.pipe(p, p + Vector3.UP * h * 0.62, 0.034, "plaster", tint, 8)
	k.pipe(p + Vector3.UP * h * 0.62, p + Vector3.UP * h, 0.03, "plaster", tint, 8, 0.012)


func _bedroll(p: Vector3, yaw: float, tint: Color) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.box(Vector3(0.72, 0.09, 1.9), p + Vector3.UP * 0.05, "plaster", tint, {"rot": r})
	k.box(Vector3(0.46, 0.12, 0.26), p + r * Vector3(0, 0.14, -0.76), "plaster", tint * 1.5, {"rot": r})


# ---------------------------------------------------------------- the story

## A shed at the foot of the mast, with somebody in it. The chain is on the outside.
func _hut(c: Vector3) -> void:
	var tin := Color(0.5, 0.52, 0.5)
	var half := Vector2(1.5, 1.9)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(half.x * 2.0, 2.4, 0.08), c + Vector3(0, 1.2, s * half.y), "corrugated", tin, {"solid": true, "foot": 0.6})
	k.box(Vector3(0.08, 2.4, half.y * 2.0), c + Vector3(-half.x, 1.2, 0), "corrugated", tin, {"solid": true, "foot": 0.6})
	for z: float in [-1.2, 1.2]:
		k.box(Vector3(0.08, 2.4, 1.4), c + Vector3(half.x, 1.2, z), "corrugated", tin, {"foot": 0.6})
	k.box(Vector3(0.08, 0.3, 1.0), c + Vector3(half.x, 2.25, 0), "corrugated", tin)
	k.box(Vector3(0.07, 2.1, 1.0), c + Vector3(half.x, 1.05, 0), "planks", Color(0.4, 0.3, 0.22))
	k.collide(Vector3(0.12, 2.4, half.y * 2.0), c + Vector3(half.x, 1.2, 0), &"metal")
	k.box(Vector3(3.5, 0.08, 4.4), c + Vector3(0.1, 2.5, 0), "corrugated", tin * 0.7, {"rot": Basis(Vector3.BACK, 0.07)})
	k.collide(Vector3(3.4, 0.1, 4.2), c + Vector3(0, 2.5, 0), &"metal", Basis.IDENTITY, true)
	var face := c + Vector3(half.x + 0.06, 0, 0)
	for q: Array in [[0.95, -0.6, 1.3, 0.6], [1.3, -0.6, 0.95, 0.6]]:      # chain, crossed
		for i in 9:
			var t := i / 9.0
			var a := face + Vector3(0.0, lerpf(q[0], q[2], t), lerpf(q[1], q[3], t))
			var d := face + Vector3(0.02, lerpf(q[0], q[2], t + 0.085), lerpf(q[1], q[3], t + 0.085))
			k.pipe(a, d, 0.022, "metal", Color(0.55, 0.55, 0.53), 5)
	k.box(Vector3(0.06, 0.13, 0.1), face + Vector3(0.03, 1.1, 0), "metal", Color(0.7, 0.55, 0.2))
	k.box(Vector3(0.05, 0.36, 0.46), c + Vector3(half.x + 0.03, 1.75, 1.2), "neon", Color(0.42, 0.28, 0.12))
	for z: float in [1.08, 1.32]:
		k.pipe(c + Vector3(half.x + 0.07, 1.56, z), c + Vector3(half.x + 0.07, 1.94, z), 0.012, "metal", DARK, 5)
	_text("DO NOT OPEN\nI MEAN IT\n- W.", face + Vector3(0.04, 1.72, 0.0), PI * 0.5, 0.13, Places.SPRAY_WHITE, 26.0, 0.03)
	_text("DAY 1  DAY 2  DAY 3\nDAY 4  DAY 5  DAY 6", c + Vector3(half.x + 0.06, 1.3, -1.2), PI * 0.5, 0.09, DARK, 14.0)
	k.pipe(c + Vector3(-0.6, 2.5, -1.2), c + Vector3(-0.6, 5.2, -1.2), 0.02, "metal", STEEL, 5)
	k.pipe(c + Vector3(-0.6, 5.0, -1.2), Vector3(-168.8, 5.4, -164.4), 0.012, "metal", DARK, 3)
	for i in 7:                 # water bottles, all empty
		_bottle(c + Vector3(half.x + 0.3 + rng.randf() * 0.5, 0.0, 0.9 + rng.randf() * 0.9), Color(0.3, 0.4, 0.45), 0.26)
	_lawn_chair(c + Vector3(half.x + 1.1, 0, -1.5), -0.9, Color(0.3, 0.36, 0.28))
	parts._light(c + Vector3(half.x + 0.9, 2.0, 0.6), Color(1.0, 0.66, 0.34), 0.7, 5.0, true)
	_spot("story_wren", c + Vector3(half.x + 0.25, 0, 0))
	l.no_spawn.append(Rect2(c.x - 3.0, c.z - 3.0, 7.0, 6.0))


func _story() -> void:
	_spot("story_train", Vector3(-16.6, 1.39, -185.02), 0.3)              # on a seat of the first coach
	var fort := Vector3(112, 0, -46)
	_table(fort + Vector3(-13.2, 0, -10.6), 0.05, Vector2(1.5, 0.8))
	k.pipe(fort + Vector3(-13.7, 0.77, -10.7), fort + Vector3(-13.7, 1.0, -10.7), 0.05, "metal", STEEL, 8, 0.07)
	_spot("story_fort", fort + Vector3(-13.1, 0.77, -10.55), 0.1)
	_spot("story_dispatch", Vector3(36.6, 0.81, 120.5), 0.2)              # Wren's desk
	_text("NIGHT DESK\nW. OSTER", Vector3(38.72, 1.95, 118.2), -PI * 0.5, 0.17, GOLD, 16.0)
	_text("OFFICE HOURS\n8 TO 4", Vector3(38.72, 1.5, 118.2), -PI * 0.5, 0.12, Color(0.75, 0.73, 0.68), 14.0)


func _tapes() -> void:
	_spot("note_tape_1", Vector3(-112.9, 0.79, -87.4), 0.4)               # table in the lodge
	_crate(Vector3(-105.6, 0, -16.6), 0.1, Vector3(0.5, 0.5, 0.45))
	_spot("note_tape_2", Vector3(-105.6, 0.51, -16.6), 0.2)
	_spot("note_tape_3", Vector3(82.6, 1.07, 85.4), 2.8)                  # the counter that guesses your weight
	_spot("note_tape_4", Vector3(-62.6, 0.52, 25.6), 1.2)                 # a pew
	_crate(Vector3(15.4, 5.8, 179.2), 0.3, Vector3(0.7, 0.45, 0.5))
	_spot("note_tape_5", Vector3(15.4, 6.26, 179.2), 0.5)
	_crate(Vector3(88.95, 0.02, -147.5), -0.2, Vector3(0.55, 0.6, 0.55))
	_spot("note_tape_6", Vector3(88.95, 0.63, -147.5), 0.0)                # in a corner of the saw room


func _pages() -> void:
	var front := Transform3D(Basis(Vector3.UP, 0.12), Vector3(103, 0, 29))
	k.at = front
	k.box(Vector3(0.42, 0.04, 0.5), Vector3(-1.6, 1.0, 1.22), "plaster", Color(0.62, 0.6, 0.54))         # tray table
	k.box(Vector3(0.04, 0.68, 0.04), Vector3(-1.6, 0.67, 1.22), "metal", STEEL)
	k.at = Transform3D.IDENTITY
	_spot("note_plane", Vector3(-1.6, 1.03, 1.22), 0.0, front)
	_crate(Vector3(-13.2, 5.8, 176.2), 0.5, Vector3(0.6, 0.5, 0.5))
	_spot("note_highway", Vector3(-13.2, 6.31, 176.2), 0.4)
	_spot("note_lodge", Vector3(-109.4, 0.95, -90.6), 1.4)                # the counter
	_spot("note_barn", Vector3(-64.4, 0.88, 82.6), 0.3)                   # a bale of hay
	_table(Vector3(108.0, 0, 119.4), 0.2, Vector2(1.3, 0.7), 0.7)
	_spot("note_trailers", Vector3(108.0, 0.73, 119.4), 0.3)
	_spot("note_cafe", Vector3(-11.6, 0.79, 40.4), 0.8)
	_spot("note_bbq", Vector3(14.5, 0.81, 36.4), 0.4)
	_spot("note_fair", Vector3(76.2, 1.07, 84.0), 0.0)
	_crate(Vector3(-85.4, 0, 108.2), 0.1, Vector3(0.6, 0.7, 0.6))
	_spot("note_drive_in", Vector3(-85.4, 0.71, 108.2), 0.0)


## Lost things. The finder's reward is somebody who turns up when it counts.
func _favours() -> void:
	var trailer := Vector3(112, 0, 116)
	_table(trailer + Vector3(0.4, 0.02, 1.0), 0.0, Vector2(0.9, 0.5), 0.5)
	k.box(Vector3(0.62, 0.4, 0.06), trailer + Vector3(0.4, 0.75, 1.12), "plaster", DARK)
	k.box(Vector3(0.56, 0.33, 0.01), trailer + Vector3(0.4, 0.75, 1.085), "neon", Color(0.05, 0.12, 0.22))
	_text("GAME OVER?", trailer + Vector3(0.4, 0.76, 1.075), PI, 0.09, Color(0.5, 0.62, 0.7), 9.0)
	_spot("favour_moist", trailer + Vector3(0.05, 0.53, 0.88), 0.4)
	_crate(Vector3(96.4, 0, 73.6), 0.2, Vector3(0.6, 0.7, 0.6))
	_spot("favour_bunny", Vector3(96.4, 0.71, 73.6), 2.4)
	var tail := Transform3D(Basis(Vector3.UP, -0.16), Vector3(125, 0, 31.6))
	k.at = tail
	parts._bag(Vector3(3.0, 0.36, -0.2), 0.3, Color(0.35, 0.12, 0.1), 1.0)
	k.at = Transform3D.IDENTITY
	_spot("favour_tdog", Vector3(2.5, 0.36, -0.25), 0.0, tail)
	_spot("favour_affy", Vector3(-26.6, 5.83, 180.6), PI * 0.5 + 0.3)
	_spot("favour_rick", Vector3(-23.0, 1.39, -186.98), 1.7)
	_spot("favour_old_man", Vector3(-60.0, 1.05, 24.2), 0.4)              # the altar
	var screen := Vector3(-87.6, 0, 107.4)                                  # the projector's box
	_crate(screen, -0.3, Vector3(0.7, 0.62, 0.55))
	k.box(Vector3(0.3, 0.34, 0.42), screen + Vector3(-0.75, 0.17, 0.1), "metal", Color(0.24, 0.25, 0.26), {"rot": Basis(Vector3.UP, 0.5)})
	_spot("favour_lapper", screen + Vector3(0, 0.63, 0), 0.7)
	_spot("favour_bd", Vector3(-117.75, 1.58, -91.65), 0.0)                # the mantelpiece


# ---------------------------------------------------------------- gardens

func _yards() -> void:
	# Washing: two posts and a line, behind six houses, two trailers and the farm
	for q: Array in [[-65, -74.6, 0.1, 5.0], [-18.5, -74.2, -0.08, 4.0], [41, -74.8, 0.05, 5.0], [-44, -29.6, 0.0, 4.0], [64, -29.8, 0.06, 5.0], [33, 87.6, 0.2, 4.0], [-34, 88.5, -0.2, 5.0], [101, 121.5, 0.1, 4.0], [-105, 146.6, 1.4, 5.0]]:
		var c := Vector3(q[0], 0, q[1])
		var r := Basis(Vector3.UP, q[2])
		for s: float in [-0.5, 0.5]:
			var p := c + r * Vector3(s * q[3], 0, 0)
			k.pipe(p, p + Vector3.UP * 2.05, 0.04, "planks", WOOD * 0.9, 6)
			k.box(Vector3(0.05, 0.05, 0.8), p + Vector3.UP * 1.95, "planks", WOOD * 0.9, {"rot": r})
			k.collide(Vector3(0.12, 2.0, 0.12), p + Vector3.UP, &"wood")
		for i in 8:
			var t0 := i / 8.0
			var t1 := (i + 1) / 8.0
			var sag := func(t: float) -> Vector3: return Vector3((t - 0.5) * q[3], 1.95 - q[3] * 0.03 * 4.0 * t * (1.0 - t), 0)
			k.pipe(c + r * sag.call(t0), c + r * sag.call(t1), 0.006, "metal", Color(0.6, 0.6, 0.58), 3)
		_mark("cloth", c + Vector3.UP * 1.95, q[2], {"kind": "line", "length": q[3]})
	# Vegetable beds that went on without anybody
	for q: Array in [[-58.6, -74.0], [-36.0, -74.5], [24.0, -74.0], [68.5, -74.6], [-37.6, 89.4]]:
		var c := Vector3(q[0], 0, q[1])
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(2.4, 0.26, 0.06), c + Vector3(0, 0.13, s * 0.6), "planks", WOOD * 0.8)
			k.box(Vector3(0.06, 0.26, 1.2), c + Vector3(s * 1.2, 0.13, 0), "planks", WOOD * 0.8)
		k.box(Vector3(2.3, 0.2, 1.14), c + Vector3(0, 0.1, 0), "plaster", Color(0.13, 0.085, 0.055), {"skip": ["y-"]})
		for i in 8:
			var p := c + Vector3(-1.0 + (i % 4) * 0.66, 0.2, -0.28 + (i / 4) * 0.56)
			if i % 5 == 3:           # something heavier has been planted here
				k.pipe(p + Vector3(0, -0.1, 0), p + Vector3(0.05, 0.16, 0), 0.04, "plaster", Color(0.44, 0.35, 0.28), 6, 0.035)
				for f in 4:
					k.pipe(p + Vector3(0.02 + f * 0.018, 0.14, 0), p + Vector3(0.0 + f * 0.03, 0.25, 0.02), 0.01, "plaster", Color(0.44, 0.35, 0.28), 5, 0.007)
			else:
				k.pipe(p, p + Vector3.UP * 0.05, 0.1, "plaster", [Color(0.5, 0.22, 0.04), Color(0.14, 0.2, 0.06)][i % 2], 8, 0.05)
	# A tyre on a rope, a paddling pool, a barbecue, a trampoline, ladders, a wheelbarrow, gnomes
	for q: Array in [[-44.6, -73.6], [16.4, -73.2]]:
		var p := Vector3(q[0], 0, q[1])
		k.pipe(p + Vector3(-1.5, 0, 0), p + Vector3(-0.2, 2.6, 0), 0.06, "bark", WOOD, 6)
		k.pipe(p + Vector3(1.5, 0, 0), p + Vector3(0.2, 2.6, 0), 0.06, "bark", WOOD, 6)
		k.pipe(p + Vector3(0, 2.5, 0), p + Vector3(0, 0.95, 0), 0.012, "planks", Color(0.6, 0.52, 0.36), 4)
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 1) / 12.0
			k.pipe(p + Vector3(cos(a) * 0.3, 0.65 + sin(a) * 0.3, 0), p + Vector3(cos(b) * 0.3, 0.65 + sin(b) * 0.3, 0), 0.09, "plaster", DARK, 7)
	for q: Array in [[-62.4, -29.0], [22.4, -29.2], [58.0, -73.6]]:
		var p := Vector3(q[0], 0, q[1])          # kettle grill
		for i in 3:
			var a := TAU * i / 3.0
			k.pipe(p + Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), p + Vector3(cos(a) * 0.12, 0.6, sin(a) * 0.12), 0.014, "metal", STEEL, 5)
		k.pipe(p + Vector3.UP * 0.58, p + Vector3.UP * 0.78, 0.12, "metal", DARK, 12, 0.3)
		k.pipe(p + Vector3.UP * 0.8, p + Vector3.UP * 0.92, 0.3, "metal", Color(0.3, 0.05, 0.04), 14, 0.24)
		k.pipe(p + Vector3.UP * 0.92, p + Vector3.UP * 0.99, 0.24, "metal", Color(0.3, 0.05, 0.04), 14, 0.01)
		k.collide(Vector3(0.6, 0.9, 0.6), p + Vector3.UP * 0.45, &"metal")
	for q: Array in [[-71.0, -36.0, 0.0], [48.9, -65.0, 0.0], [-34.7, 82.0, 0.0]]:       # ladder against the wall
		var p := Vector3(q[0], 0, q[1])
		var side := 1.0 if q[0] < -60.0 else -1.0
		for z: float in [-0.2, 0.2]:
			k.pipe(p + Vector3(-side * 0.9, 0, z), p + Vector3(0, 3.3, z), 0.025, "metal", Color(0.66, 0.66, 0.64), 5)
		for i in 9:
			var at := p + Vector3(-side * 0.9 * (1.0 - i / 9.0 - 0.06), 3.3 * (i / 9.0 + 0.06), 0)
			k.pipe(at + Vector3(0, 0, -0.2), at + Vector3(0, 0, 0.2), 0.014, "metal", Color(0.66, 0.66, 0.64), 4)
	for i in 9:                    # gnomes. They all look at the same house
		var home := Vector3(-18, 0, -61)
		var a := PI * (0.12 + i * 0.095)
		var p := home + Vector3(cos(a) * 5.4, 0, sin(a) * 2.6 + 1.6)
		k.pipe(p, p + Vector3.UP * 0.2, 0.08, "plaster", [Color(0.14, 0.24, 0.4), Color(0.2, 0.34, 0.14), Color(0.42, 0.3, 0.12)][i % 3], 8, 0.05)
		k.pipe(p + Vector3.UP * 0.2, p + Vector3.UP * 0.29, 0.05, "plaster", Color(0.62, 0.46, 0.38), 8, 0.045)
		k.pipe(p + Vector3.UP * 0.28, p + Vector3.UP * 0.46, 0.06, "plaster", Color(0.5, 0.06, 0.05), 8, 0.004)
		var to := (home - p).normalized()
		k.pipe(p + Vector3.UP * 0.2 + to * 0.045, p + Vector3.UP * 0.12 + to * 0.075, 0.035, "plaster", Color(0.7, 0.68, 0.64), 6, 0.008)


func _porches() -> void:
	for q: Array in [[-60.6, -61.0, PI], [22.0, -60.2, PI], [44.4, -41.3, 0.0]]:
		_mark("rocking_chair", Vector3(q[0], 0.05, q[1] + (0.9 if q[2] > 1.0 else -0.9)), q[2])
	for q: Array in [[-38.4, 2.62, -58.8], [18.6, 2.62, -58.8], [-65.6, 2.62, -43.0], [-119.4, 2.8, -81.4], [33.0, 2.35, 62.4]]:
		_mark("chimes", Vector3(q[0], q[1], q[2]))


# ---------------------------------------------------------------- people were here

## Where somebody held out for a while, each in their own way.
func _camps() -> void:
	# Two bedrolls in the last garden
	var a := Vector3(72.4, 0, -66.6)
	_bedroll(a + Vector3(0, 0, 0), 0.3, Color(0.2, 0.26, 0.2))
	_bedroll(a + Vector3(1.4, 0, 0.3), -0.1, Color(0.3, 0.16, 0.12))
	for i in 5:
		_bottle(a + Vector3(0.3 + i * 0.17, 0, 1.6 + rng.randf() * 0.3), Color(0.28, 0.16, 0.06))
	_text("WE TAKE TURNS SLEEPING", _wall(Vector3(71.1, 1.4, -65.4), PI * 0.5), PI * 0.5, 0.2, Places.SPRAY_WHITE, 22.0)
	# Chess by the bus shelter. Black had it won
	var c := Vector3(-61.0, 0.06, 6.3)
	_table(c, 0.0, Vector2(0.62, 0.62), 0.6)
	for i in 16:
		var at := c + Vector3(-0.21 + (i % 4) * 0.14, 0.628, -0.21 + (i / 4) * 0.14)
		k.box(Vector3(0.138, 0.004, 0.138), at, "plaster", Color(0.68, 0.62, 0.5) if (i + i / 4) % 2 else Color(0.1, 0.07, 0.05), {"skip": ["y-", "x+", "x-", "z+", "z-"]})
		if i in [1, 4, 6, 9, 11, 14, 15]:
			k.pipe(at, at + Vector3.UP * (0.07 + (i % 3) * 0.025), 0.022, "plaster", Color(0.72, 0.68, 0.58) if i < 8 else Color(0.06, 0.05, 0.05), 7, 0.01)
	_lawn_chair(c + Vector3(0, -0.02, 0.75), 0.0, Color(0.24, 0.3, 0.36))
	_lawn_chair(c + Vector3(0, -0.02, -0.75), PI, Color(0.4, 0.2, 0.14))
	_text("MATE IN TWO\n(HE NEVER CAME BACK)", c + Vector3(0.0, 0.3, 0.315), 0.0, 0.05, Places.PAPER, 7.0)
	# Card table under the water tower
	var t := Vector3(81.0, 0, -88.0)
	_table(t, 0.4, Vector2(0.9, 0.9), 0.7)
	for i in 4:
		var r := Basis(Vector3.UP, 0.4 + i * PI * 0.5)
		_lawn_chair(t + r * Vector3(0, 0, 0.85), 0.4 + i * PI * 0.5, [Color(0.36, 0.3, 0.2), Color(0.2, 0.3, 0.34)][i % 2])
		for j in 5:
			k.box(Vector3(0.055, 0.004, 0.085), t + r * Vector3(-0.12 + j * 0.06, 0.73, 0.28 + rng.randf() * 0.03), "plaster", Color(0.78, 0.76, 0.7), {"rot": r * Basis(Vector3.UP, (j - 2) * 0.14)})
	k.box(Vector3(0.18, 0.05, 0.12), t + Vector3.UP * 0.75, "plaster", Color(0.2, 0.32, 0.18))
	# The raft: somebody planned to leave over the swamp
	var f := Vector3(-150.6, 0, -57.0)
	for i in 6:
		k.pipe(f + Vector3(-1.0 + i * 0.4, 0.18, -1.5), f + Vector3(-1.0 + i * 0.4, 0.18, 1.5), 0.18, "bark", WOOD, 8)
	for z: float in [-1.0, 1.0]:
		k.box(Vector3(2.4, 0.06, 0.2), f + Vector3(0, 0.38, z), "planks", WOOD)
	k.collide(Vector3(2.4, 0.4, 3.0), f + Vector3.UP * 0.2, &"wood")
	k.pipe(f + Vector3(0, 0.3, 0), f + Vector3(0, 2.9, 0), 0.05, "planks", WOOD, 6)
	_mark("cloth", f + Vector3(0.05, 2.75, 0), 0.0, {"kind": "flag", "length": 1.3})
	_text("ARK II", f + Vector3(1.22, 0.42, 0), PI * 0.5, 0.2, Places.SPRAY_WHITE, 20.0)
	# Tarps where a wall used to be
	for q: Array in [[30.4, 2.2, 45.2, 0.0, 3.0], [-84.4, 2.3, 24.4, 0.4, 2.6], [104.0, 2.3, 52.6, 0.2, 3.0]]:
		var p := Vector3(q[0], q[1], q[2])
		var r := Basis(Vector3.UP, q[3])
		for s: float in [-0.5, 0.5]:
			var foot := p + r * Vector3(s * q[4], 0, 0)
			k.pipe(Vector3(foot.x, 0, foot.z), foot, 0.03, "planks", WOOD, 5)
		k.pipe(p + r * Vector3(-q[4] * 0.5, 0, 0), p + r * Vector3(q[4] * 0.5, 0, 0), 0.02, "planks", WOOD, 5)
		_mark("cloth", p, q[3], {"kind": "tarp", "length": q[4]})
		_bedroll(Vector3(p.x, 0, p.z) + r * Vector3(0, 0, -1.2), q[3] + PI * 0.5, [Color(0.2, 0.26, 0.34), Color(0.32, 0.26, 0.16)][rng.randi() % 2])
		_bottle(Vector3(p.x, 0, p.z) + r * Vector3(0.9, 0, -0.6))


## Affy got himself one, too. It runs off a car battery, under a roof that keeps most of the rain out.
func _affys_jukebox() -> void:
	var at := Vector3(-42.5, 0, 8.7)
	var yaw := -0.3
	var r := Basis(Vector3.UP, yaw)
	for x: float in [-0.5, 0.0, 0.5]:
		k.box(Vector3(0.09, 0.09, 0.9), at + r * Vector3(x, 0.045, 0), "planks", WOOD, {"rot": r})
	for i in 6:
		k.box(Vector3(1.16, 0.022, 0.12), at + r * Vector3(0, 0.101, -0.38 + i * 0.152), "planks", WOOD, {"rot": r})
	_mark("jukebox", at + Vector3.UP * 0.112, yaw, {"song": "affa"})
	k.collide(Vector3(0.9, 1.5, 0.55), at + Vector3.UP * 0.75, &"wood", r)
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.75, 0.55]:
			k.pipe(at + r * Vector3(x, 0, z), at + r * Vector3(x, 2.2 if z < 0.0 else 2.0, z), 0.035, "planks", WOOD, 6)
	k.box(Vector3(2.1, 0.03, 1.8), at + r * Vector3(0, 2.13, -0.1), "corrugated", Color(0.62, 0.4, 0.28), {"rot": r * Basis(Vector3.RIGHT, 0.153)})
	k.box(Vector3(1.75, 0.3, 0.025), at + r * Vector3(0, 1.98, -0.8), "planks", WOOD, {"rot": r})
	_text("AFFY'S JAM", at + r * Vector3(0, 1.98, -0.815), yaw + PI, 0.2, Color(1.0, 0.62, 0.16), 30.0)
	var battery := at + r * Vector3(0.75, 0.0, 0.1)
	k.box(Vector3(0.2, 0.2, 0.28), battery + Vector3.UP * 0.1, "plaster", DARK, {"rot": r})
	for z: float in [-0.08, 0.08]:
		var red := z < 0.0
		var from := battery + r * Vector3(0, 0.2, z)
		var to := at + r * Vector3(0.4, 0.3, 0.2 + z * 0.5)
		k.pipe(from, from + Vector3.UP * 0.04, 0.014, "metal", Color(0.6, 0.6, 0.6), 6)
		k.pipe(from + Vector3.UP * 0.03, to, 0.009, "plaster", Color(0.6, 0.05, 0.03) if red else DARK, 5)


## Between the drug store and the police: Lapper, a table, and what is left of the town's network.
func _help_desk() -> void:
	var c := Vector3(43.2, 0, -8.7)
	var green := Color(0.42, 0.86, 0.68)
	var front := func(x: float, y: float, z: float) -> Vector3: return c + Vector3(x, y, z)     # +z = the street
	k.marker("npc_lapper", front.call(0.1, 0.02, 0.0), l.markers).rotation.y = PI
	# Roof: a blue tarp on four posts
	for x: float in [-2.15, 2.15]:
		parts._post(front.call(x, 0.0, 1.5), 2.6)
		parts._post(front.call(x, 0.0, -1.9), 2.95)
	k.box(Vector3(4.6, 0.025, 3.75), front.call(0, 2.8, -0.2), "plaster", Color(0.07, 0.15, 0.24), {"rot": Basis(Vector3.RIGHT, 0.103)})
	k.box(Vector3(3.0, 0.5, 0.04), front.call(0, 2.42, 1.58), "planks", Color(0.16, 0.15, 0.14))
	_text("HELP DESK", front.call(0, 2.45, 1.605), 0.0, 0.34, green, 60.0)
	_text("TAKE A NUMBER", front.call(-1.55, 1.95, 1.55), 0.0, 0.1, Color(0.85, 0.82, 0.74), 14.0)
	# The desk: a door on two crates would do, but he has standards
	_table(front.call(0.0, 0.0, 0.95), 0.0, Vector2(2.6, 0.7), 0.86)
	for q: Array in [[-0.85, 0.35], [0.95, -0.3]]:                 # his screens, seen from behind
		var r := Basis(Vector3.UP, q[1])
		var p: Vector3 = front.call(q[0], 0.885, 0.95)
		k.box(Vector3(0.2, 0.015, 0.16), p, "metal", DARK, {"rot": r})
		k.box(Vector3(0.03, 0.14, 0.03), p + Vector3.UP * 0.07, "metal", DARK, {"rot": r})
		k.box(Vector3(0.54, 0.33, 0.035), p + Vector3.UP * 0.28, "plaster", DARK, {"rot": r})
		k.box(Vector3(0.5, 0.29, 0.006), p + Vector3.UP * 0.28 + r * Vector3(0, 0, -0.02), "neon", Color(0.05, 0.2, 0.15), {"rot": r})
	k.box(Vector3(0.44, 0.02, 0.15), front.call(-0.1, 0.895, 0.78), "plaster", Color(0.12, 0.12, 0.12))
	k.box(Vector3(0.12, 0.1, 0.12), front.call(0.36, 0.93, 1.06), "plaster", Color(0.7, 0.68, 0.62))       # number 409, for four weeks
	_text("409", front.call(0.36, 0.935, 1.125), 0.0, 0.06, Color(0.5, 0.05, 0.03), 7.0)
	for i in 5:                                                     # coffee, coffee, coffee
		var p: Vector3 = front.call(-0.42 + (i % 3) * 0.1, 0.885, 1.06 + (i / 3) * 0.1)
		k.pipe(p, p + Vector3.UP * 0.095, 0.034, "plaster", [Color(0.7, 0.68, 0.6), Color(0.2, 0.34, 0.44), Color(0.5, 0.14, 0.1)][i % 3], 9)
	# The rack
	var rack: Vector3 = front.call(-1.15, 0.0, -1.35)
	k.box(Vector3(0.72, 2.0, 0.7), rack + Vector3.UP * 1.0, "metal", Color(0.1, 0.105, 0.11), {"solid": true, "foot": 0.7})
	for i in 9:
		var y := 0.3 + i * 0.185
		k.box(Vector3(0.62, 0.15, 0.02), rack + Vector3(0, y, 0.355), "metal", Color(0.19, 0.2, 0.21))
		for j in 4:
			if rng.randf() < 0.7:
				k.box(Vector3(0.018, 0.018, 0.006), rack + Vector3(-0.26 + j * 0.045, y + 0.02, 0.37), "neon", [green * 0.8, green * 0.8, Color(0.7, 0.35, 0.05)][rng.randi() % 3])
		k.pipe(rack + Vector3(0.1 + 0.02 * (i % 3), y, 0.37), rack + Vector3(0.36, maxf(y - 0.35, 0.05), 0.45), 0.009, "plaster", [Color(0.06, 0.16, 0.32), Color(0.45, 0.32, 0.05), DARK][i % 3], 4)
	_text("DO NOT TOUCH\nTHIS MEANS YOU, MOIST", rack + Vector3(0, 1.93, 0.36), 0.0, 0.055, Color(0.9, 0.86, 0.7), 9.0)
	# Batteries, a dish and wires to everywhere
	for i in 6:
		var p: Vector3 = front.call(0.75 + (i % 3) * 0.32, 0.12 + (i / 3) * 0.24, -1.45)
		k.box(Vector3(0.28, 0.22, 0.2), p, "plaster", DARK)
		k.pipe(p + Vector3(0.08, 0.11, 0), p + Vector3(0.08, 0.14, 0), 0.014, "metal", Color(0.5, 0.06, 0.04), 6)
	k.collide(Vector3(1.0, 0.5, 0.3), front.call(1.07, 0.25, -1.45), &"metal")
	var dish: Vector3 = front.call(2.15, 2.95, -1.9)
	k.pipe(dish, dish + Vector3(0, 0.35, 0), 0.025, "metal", STEEL, 6)
	k.pipe(dish + Vector3(0, 0.38, 0), dish + Vector3(0.08, 0.5, 0.22), 0.36, "metal", Color(0.6, 0.6, 0.58), 16, 0.06)
	k.pipe(front.call(-1.15, 2.0, -1.35), front.call(-2.9, 3.4, -1.7), 0.012, "plaster", DARK, 4)
	k.pipe(front.call(-1.0, 2.0, -1.35), dish + Vector3(0, 0.2, 0), 0.012, "plaster", DARK, 4)
	# The people who work here, on a whiteboard
	var board: Vector3 = front.call(0.95, 1.55, -1.87)
	k.box(Vector3(1.35, 0.95, 0.03), board, "plaster", Color(0.72, 0.72, 0.69))
	_text("TODAY\n[x] STAY ALIVE\n[x] HEAD COUNT\n[ ] PRINTER", board + Vector3(0, 0.0, 0.02), 0.0, 0.13, Color(0.06, 0.1, 0.28), 12.0)
	parts._sandwich_board(front.call(2.75, 0.06, 2.6), -0.25, "HAVE YOU TRIED\nNOT GETTING\nBITTEN?", green)
	parts._light(front.call(-1.0, 1.7, -0.5), Color(0.55, 0.95, 0.8), 0.25, 2.6)
	_text("NO WIFI. STOP ASKING", _wall(Vector3(60.0, 1.6, -31.9), 0.0), 0.0, 0.2, Color(0.1, 0.34, 0.26), 22.0)


## Paint, paper and opinions.
func _marks_of_the_eight() -> void:
	_affys_jukebox()
	# Affy, who can see what is wrong with every car from here
	for q: Array in [["NO GAS", 13.6, 0.55, 2.2], ["ALSO NO GAS", -50.8, 0.55, 1.4], ["HAD GAS. NOT NO MORE", 30.4, 0.5, -4.4]]:
		_text(q[0], Vector3(q[1], 0.05, q[3] + 1.9), 0.0, 0.42, Color(0.8, 0.5, 0.12), 26.0, rng.randf_range(-0.05, 0.05), true)
	_text("AFFY'S ROAD. YOU'RE WELCOME", Vector3(-9.4, 0.05, 1.0), PI * 0.5, 0.5, Color(0.8, 0.5, 0.12), 34.0, 0.0, true)
	for i in 5:
		var p := Vector3(-34.0 + i * 1.5, 0.0, 5.2 - (i % 2) * 0.5)
		k.pipe(p, p + Vector3.UP * 0.03, 0.2, "plaster", DARK, 8)
		k.pipe(p + Vector3.UP * 0.03, p + Vector3.UP * 0.55, 0.13, "plaster", Color(0.72, 0.26, 0.04), 10, 0.025)
		k.pipe(p + Vector3.UP * 0.25, p + Vector3.UP * 0.36, 0.093, "plaster", Color(0.8, 0.78, 0.72), 10, 0.068)
	# Moist keeps score
	parts._sandwich_board(Vector3(-17.6, 0.06, 7.9), PI - 0.2, "HIGH SCORES\n1 MOIST\n2 MOIST\n3 AFFY (LOL)\n4 MOIST", Color(0.55, 0.72, 0.95))
	_text("CAMPING IS A VALID STRATEGY", _wall(Vector3(-63.4, 1.5, -31.9), 0.0), 0.0, 0.22, Color(0.06, 0.12, 0.3), 24.0)
	# Bunny Lady sees you
	for q: Array in [[-12.0, 1.6, 31.4, PI], [36.5, 1.6, 18.9, PI], [59.86, 1.6, 20.0, -PI * 0.5], [34.1, 1.7, 124.1, 0.0]]:
		var r := Basis(Vector3.UP, q[3])
		var p := _wall(Vector3(q[0], q[1], q[2]), q[3])
		k.box(Vector3(0.62, 0.86, 0.015), p, "plaster", Color(0.78, 0.7, 0.66), {"rot": r})
		k.box(Vector3(0.5, 0.3, 0.02), p + r * Vector3(0, 0.2, 0.002), "plaster", PINK, {"rot": r})
		_text("FLOCK CAM\nSEES YOU, SUGAR", p + r * Vector3(0, 0.2, 0.02), q[3], 0.065, Color(0.95, 0.9, 0.86), 14.0)
		_text("BIG BUNNY BAR\nCOFFEE IS FREE\nSO ARE YOU", p + r * Vector3(0, -0.2, 0.02), q[3], 0.06, DARK, 12.0)
	# TDOG feeds people
	for q: Array in [[-7.5, 0.06, 12.4, PI * 0.5], [7.6, 0.06, -9.4, -0.4], [-126.0, 0, -7.6, 0.3], [30.0, 0, 109.4, 0.0]]:
		parts._sandwich_board(Vector3(q[0], q[1], q[2]), q[3], "HUNGRY?\nTDOGS BBQ\nMAIN & CROSS\nBRING A PLATE\nOR A HAT", GOLD)
	# This Old Man and his wife
	_text("THE WIFE SAYS\nNO REFUNDS", _wall(Vector3(-57.0, 1.6, 12.0), -PI * 0.5), -PI * 0.5, 0.2, Color(0.76, 0.7, 0.56), 18.0)
	for i in 4:
		var p := Vector3(-46.4 + i * 0.5, 0.0, 19.6)
		k.pipe(p, p + Vector3.UP * 0.12, 0.08, "plaster", Color(0.4, 0.2, 0.13), 8, 0.1)
		for j in 3:
			k.pipe(p + Vector3.UP * 0.12, p + Vector3(0.05 * (j - 1), 0.3 + j * 0.03, 0.02), 0.006, "plaster", Color(0.12, 0.2, 0.06), 4)
			k.pipe(p + Vector3(0.05 * (j - 1), 0.3 + j * 0.03, 0.02), p + Vector3(0.05 * (j - 1), 0.33 + j * 0.03, 0.02), 0.03, "plaster", [Color(0.5, 0.08, 0.12), Color(0.7, 0.62, 0.3)][i % 2], 6, 0.01)
	# Rick has standards
	_text("PARKED BY A PROFESSIONAL", Vector3(-6.6, 0.05, 61.6), PI, 0.42, Color(0.5, 0.3, 0.72), 30.0, 0.0, true)
	parts._sandwich_board(Vector3(5.8, 0, 58.0), PI * 0.9, "RICK SAYS\nCOMB YOUR\nGODDAMN HAIR", Color(0.68, 0.5, 0.86))
	# BD. Eyes where there should not be any
	for q: Array in [[103.5, 0.6, -142.9, 0.0], [-19.0, 0.55, -31.9, 0.0], [52.6, 1.5, 52.36, PI], [-118.0, 0.5, -93.1, PI], [-54.9, 0.6, 33.4, PI * 0.5], [-112.8, 0.6, -18.8, PI], [33.8, 0.8, -78.36, 0.0], [116.9, 0.7, 117.0, PI * 0.5]]:
		var r := Basis(Vector3.UP, q[3])
		var eyes := _wall(Vector3(q[0], q[1], q[2]), q[3])
		for s: float in [-0.11, 0.11]:
			var p := eyes + r * Vector3(s, 0, 0)
			k.pipe(p, p + r.z * 0.004, 0.062, "plaster", Color(0.62, 0.6, 0.54), 12, 0.001)
			k.pipe(p + r.z * 0.004 + r * Vector3(0.01, -0.01, 0), p + r.z * 0.008 + r * Vector3(0.01, -0.01, 0), 0.028, "plaster", Color(0.01, 0.01, 0.01), 10, 0.001)
	_text("HI", _wall(Vector3(-19.0, 0.3, -31.9), 0.0), 0.0, 0.11, DARK, 10.0)


func _memorials() -> void:
	# A bench with one name for every night
	var p := Vector3(-5.9, 0.06, -34.0)
	_text("FOR JUNE\nSHE WAS RIGHT", p + Vector3(0.0, 0.0, 0.0) + Vector3.UP * 0.02, PI * 0.5, 0.24, Places.SPRAY_WHITE, 18.0, 0.0, true)
	for i in 11:
		parts._candle(p + Vector3(rng.randf_range(-0.6, 0.6), 0.02, (0.9 if i % 2 else -0.9) + rng.randf_range(-0.25, 0.25)), rng.randf_range(0.06, 0.16))
	parts._light(p + Vector3.UP * 0.7, Color(1.0, 0.6, 0.26), 0.4, 3.5, true)
	# Crosses by the road with what was found next to them
	for q: Array in [[-94.0, 5.6, 0.1], [100.0, -5.8, -0.1], [6.0, -112.0, 1.4], [-134.6, 60.0, 1.6], [134.4, -64.0, 1.5], [60.0, 128.0, 0.0]]:
		var c := Vector3(q[0], 0, q[1])
		var r := Basis(Vector3.UP, q[2]) * Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1))
		k.box(Vector3(0.07, 1.0, 0.04), c + r * Vector3(0, 0.5, 0), "planks", Color(0.72, 0.7, 0.66), {"rot": r})
		k.box(Vector3(0.52, 0.07, 0.04), c + r * Vector3(0, 0.72, 0.01), "planks", Color(0.72, 0.7, 0.66), {"rot": r})
		for i in 6:
			var g := c + Vector3(rng.randf_range(-0.3, 0.3), 0.0, 0.12 + rng.randf() * 0.2)
			k.pipe(g, g + Vector3(rng.randf_range(-0.06, 0.06), 0.18, 0.03), 0.005, "plaster", Color(0.14, 0.18, 0.07), 4)
			k.pipe(g + Vector3.UP * 0.17, g + Vector3.UP * 0.21, 0.03, "plaster", [Color(0.5, 0.4, 0.1), Color(0.42, 0.1, 0.12), Color(0.62, 0.6, 0.56)][i % 3], 6, 0.012)


# ---------------------------------------------------------------- what still moves

func _animals() -> void:
	# Gravy lives behind the barbecue. Naturally
	var h := Vector3(23.6, 0, 38.4)
	var r := Basis(Vector3.UP, 0.35)
	for s: float in [-0.45, 0.45]:
		k.box(Vector3(0.05, 0.7, 1.1), h + r * Vector3(s, 0.35, 0), "planks", Color(0.5, 0.2, 0.14), {"rot": r})
	k.box(Vector3(0.9, 0.7, 0.05), h + r * Vector3(0, 0.35, 0.52), "planks", Color(0.5, 0.2, 0.14), {"rot": r})
	k.box(Vector3(0.9, 0.2, 0.05), h + r * Vector3(0, 0.66, -0.52), "planks", Color(0.5, 0.2, 0.14), {"rot": r})
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.68, 0.05, 1.3), h + r * Vector3(s * 0.27, 0.9, 0), "planks", Color(0.3, 0.3, 0.32), {"rot": r * Basis(Vector3.BACK, -s * 0.65)})
	k.collide(Vector3(1.0, 1.0, 1.2), h + Vector3.UP * 0.5, &"wood", r)
	_text("GRAVY", h + r * Vector3(0, 0.66, -0.55), 0.35 + PI, 0.17, Color(0.85, 0.78, 0.6), 18.0)
	k.pipe(h + r * Vector3(0.75, 0, -0.9), h + r * Vector3(0.75, 0.07, -0.9), 0.1, "metal", Color(0.42, 0.44, 0.46), 10, 0.13)
	_mark("dog_home", h + r * Vector3(-0.15, 0.02, -1.35), 0.35 + 0.5)
	for q: Array in [[-92, -100], [-120, 74], [118, 88], [70, -108], [-30, 112], [168, -60], [-176, -108], [128, -92], [-66, 160], [88, 158]]:
		_mark("deer", Vector3(q[0], 0.02, q[1]))
	for q: Array in [[-33.5, -25.8, 0.0], [44, -25.6, 0.0], [71 - 1.4, -23, -PI * 0.5], [-14.6 + 1.4, 28.0, PI * 0.5], [20.8 + 1.4, 26, PI * 0.5], [-90.0, -8.2, 0.0], [24.4, 121.0, 0.0]]:
		_mark("rats", Vector3(q[0], 0.02, q[1]), q[2])
	for q: Array in [[8, 3.0], [52, 3.6], [-30, -45.2], [21, -2.9], [38, 40.5], [100.0, 23.0], [111.7, -28.4], [83.0, 77.6]]:
		_mark("flies", Vector3(q[0], 0.55, q[1]))
	_mark("circling_birds", Vector3(112, 34, -34))
	_mark("circling_birds", Vector3(-150, 30, -56))
	# Cars that still have something to say
	for q: Array in [["sedan", -21.5, 13.8, 84], ["sedan", 30, -2.4, -96], ["sedan", 1.8, -80, 20], ["van", 24.5, 45, 90], ["sedan", 116, 1.8, 82], ["sedan", -126, 2.0, 84], ["sedan", 44, 139.8, 6]]:
		var size: Array = load("res://assets/models/%s.res" % q[0]).get_meta("info").size
		var b := Basis(Vector3.UP, deg_to_rad(q[3]))
		k.marker("car_alarm", Vector3(q[1], 0.02, q[2]) + b * Vector3(0, 0, -float(size[2]) * 0.5), l.markers).basis = b


func _air() -> void:
	for q: Array in [[-168, -44], [-150, -62], [-92, 50], [-172, 104], [50, -100], [110, 58], [-100, -96], [-60, 100]]:
		_mark("fireflies", Vector3(q[0], 1.2, q[1]))
	for q: Array in [[-9.0, -40], [-52, -48], [30, -48], [62, -54], [-24, -62], [0, 12], [-46, 5], [40, 5], [-70, 24], [-110, -80], [-60, -132], [40, -130], [30, 74], [-116, -6]]:
		_mark("leaves", Vector3(q[0], 2.6, q[1]))
	for q: Array in [[-3.0, 1.0], [41, 1.2], [-49, -1.2], [1.0, -30], [34, -49.2]]:          # manholes
		k.marker("steam", Vector3(q[0], 0.05, q[1]), l.markers).set_meta("speed", 0.7)
	for q: Array in [[-118.6, 7.4, -92.3], [18.5, 5.7, 29.8]]:                                # lodge fire, barbecue
		k.marker("steam", Vector3(q[0], q[1], q[2]), l.markers).set_meta("speed", 1.5)
