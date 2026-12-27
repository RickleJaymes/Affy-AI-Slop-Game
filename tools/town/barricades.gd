## What keeps one from running in a straight line: wrecks, rubble and fallen things across the streets, walls, hedges, fences
## and dead trees across the open land. They form an uneven net over every part of the town. Each side of a mesh has a gap, so
## there are always two ways on; some gaps are loud underfoot, and some fences have a hole that only somebody crouching fits
## through. Measured by tools/run_audit.gd.
extends RefCounted

const Areas := preload("res://scenes/world/sector_map.gd")
const Frontier := preload("res://tools/town/frontier.gd")
const GAP := 2.7                      ## metres, wide enough for a group of them
const HOLE := Vector2(1.1, 1.3)       ## what one crouches through
const RUST: Array[Color] = [Color(0.5, 0.36, 0.28), Color(0.44, 0.42, 0.4), Color(0.4, 0.3, 0.24), Color(0.36, 0.4, 0.38)]
const STONE: Array[Color] = [Color(0.52, 0.5, 0.45), Color(0.44, 0.43, 0.4), Color(0.58, 0.54, 0.47), Color(0.4, 0.41, 0.36)]
const WOOD := Color(0.5, 0.42, 0.34)
const BURNT := Color(0.09, 0.075, 0.07)
## x, z, width, depth: what counts as a street
const STREETS := [[-200, -4.2, 400, 8.4], [-4.2, -200, 8.4, 400], [-143, -135.4, 286, 6.8], [-143, 128.6, 286, 6.8], [-143.4, -132, 6.8, 264], [136.6, -132, 6.8, 264], [-82, -53.4, 164, 6.8], [-82, -53, 6.2, 56], [75.8, -53, 6.2, 56],
		[164.5, -52, 15, 156], [-184, -188, 364, 9]]
## Part of town: its rectangle, how wide a mesh is, and what the lines are made of. Main Street, Elm Street and the fort are done by hand.
const LAND := {
	2: [Rect2(147, -123, 51, 170), 25.0, [&"barrier", &"sandbags", &"sheet", &"barrier", &"rubble"]],
	3: [Rect2(-9, 49, 207, 149), 28.0, [&"boards", &"junk", &"sheet", &"hedge", &"stones", &"boards", &"trunk"]],
	4: [Rect2(-198, 49, 187, 149), 28.0, [&"hedge", &"stones", &"rails", &"hedge", &"bales", &"stones", &"trunk"]],
	5: [Rect2(-198, -75, 105, 122), 27.0, [&"trunk", &"stones", &"thicket", &"boards", &"trunk", &"junk"]],
	8: [Rect2(-198, -169, 343, 92), 27.0, [&"stones", &"trunk", &"thicket", &"hedge", &"boards", &"trunk"]],
	9: [Rect2(-198, -198, 396, 27), 25.0, [&"sheet", &"logs", &"barrier", &"rubble", &"junk"]],
	10: [Rect2(147, -169, 51, 44), 25.0, [&"trunk", &"stones", &"thicket"]],
}

var l: RefCounted
var k: RefCounted
var fr: RefCounted = Frontier.new()
var rng := RandomNumberGenerator.new()
var bushes: Array[Array] = []         ## [x, z, size] for the forest, which plants them
var _solid: Array[AABB] = []
var _keep: Array[Vector3] = []        ## x, z, and how much room it needs
var _why := ""                        ## what the last one didn't fit because of
var _pieces := 0
var _gaps := 0
var _holes := 0


func build(layout: RefCounted) -> void:
	l = layout
	k = l.k
	fr.l = l
	fr.k = k
	fr.b = l.b
	fr.parts = fr.Places.new()
	fr.parts.l = l
	fr.parts.k = k
	rng.seed = 404
	fr.rng.seed = 405
	k.by_hand = true
	_look_around()
	_ruins()
	_main_street()
	_elm_street()
	_gates()
	for part: int in LAND:
		_net(LAND[part][0], LAND[part][1], LAND[part][2])
	_cut_runs()
	k.by_hand = false
	k.at = Transform3D.IDENTITY
	print("barricades: %d pieces, %d gaps, %d holes" % [_pieces, _gaps, _holes])


# ---------------------------------------------------------------- what is there already

func _look_around() -> void:
	for body: Node in k._bodies.values():
		if String(body.name).begins_with("Ground"):
			continue
		for cs: Node in body.get_children():
			var box := (cs as CollisionShape3D).shape as BoxShape3D
			if box == null:
				continue
			var room: AABB = cs.transform * AABB(-box.size * 0.5, box.size)
			if room.size.y > 0.3 and room.position.y < 1.8 and room.end.y > 0.3:
				_solid.append(room)
	for m: Node in l.markers.get_children():
		var need := 1.5
		if m.is_in_group("doorway"):
			need = 2.0
		elif m.is_in_group("breakable"):
			need = 1.2
		elif m.is_in_group("shards") or m.is_in_group("leaves") or m.is_in_group("steam") or m.is_in_group("store_light") or m.is_in_group("fireflies"):
			continue
		elif m.get_groups().any(func(g: StringName) -> bool: return g.begins_with("story_") or g.begins_with("npc_") or g.begins_with("note_") or g.begins_with("job_") or g == &"hide_spot" or g.begins_with("tower")):
			need = 2.6
		_keep.append(Vector3(m.position.x, m.position.z, need))
	for n: Node in k.geo.get_children():
		if n.scene_file_path != "":
			_keep.append(Vector3(n.position.x, n.position.z, 1.6))
	for s: Array in Areas.SHELTERS:
		_keep.append(Vector3(s[0], s[1], 5.6))
	for g: Array in Areas.GATES:
		_keep.append(Vector3(g[0], g[1], 6.5))
	_keep.append(Vector3(Areas.TOWER.x, Areas.TOWER.z, 17.0))
	_keep.append(Vector3(5.0, 0.4, 5.0))          # where everybody wakes up


## What only marks where something may turn up makes room for what is built by hand.
func _clear(c: Vector3, r: Basis, length: float, deep: float) -> void:
	for m: Node in l.markers.get_children():
		if not ["zombie_spawn", "zombie_lurk", "zombie_feast", "loot_spawn", "breakable"].any(func(g: String) -> bool: return m.is_in_group(g)):
			continue
		var p: Vector3 = r.inverse() * (m.position - c)
		if absf(p.x) < length * 0.5 + 0.8 and absf(p.z) < deep * 0.5 + 1.0:
			_keep.erase(Vector3(m.position.x, m.position.z, 1.2 if m.is_in_group("breakable") else 1.5))
			if m.is_in_group("breakable"):
				continue
			m.position += r * Vector3(0, 0, (deep * 0.5 + 1.2) * (1.0 if p.z > 0.0 else -1.0) - p.z)
			_keep.append(Vector3(m.position.x, m.position.z, 1.5))


func _is_street(x: float, z: float) -> bool:
	return STREETS.any(func(s: Array) -> bool: return x > s[0] and x < s[0] + s[2] and z > s[1] and z < s[1] + s[3])


## Room for something `length` long and `deep` wide, turned by `r`?
func _fits(c: Vector3, r: Basis, length: float, deep: float, from_houses := 2.0) -> bool:
	_why = "edge"
	if maxf(absf(c.x), absf(c.z)) > 197.6:
		return false
	var steps := maxi(2, ceili(length))
	for i in steps + 1:
		var p := c + r * Vector3((float(i) / steps - 0.5) * length, 0, 0)
		for f: Dictionary in l.b.footprints:
			var q := (p - f.pos as Vector3).rotated(Vector3.UP, -f.yaw)
			if absf(q.x) < f.size.x * 0.5 + from_houses and absf(q.z) < f.size.y * 0.5 + from_houses:
				_why = String(f.id)
				return false
		for n in _keep:
			if Vector2(p.x - n.x, p.z - n.y).length_squared() < (n.z + deep * 0.5) * (n.z + deep * 0.5):
				_why = "marker at %.1f %.1f" % [n.x, n.y]
				return false
	var room: AABB = Transform3D(r, c + Vector3.UP * 0.9) * AABB(Vector3(-length * 0.5, -0.5, -deep * 0.5), Vector3(length, 1.0, deep))
	for b in _solid:
		if b.intersects(room.grow(0.05)):
			_why = "%s, %s" % [b.position.snappedf(0.1), b.size.snappedf(0.1)]
			return false
	return true


func _begin(c: Vector3, r: Basis) -> void:
	k.begin("Barricade_%d_%d" % [floori(c.x / 40.0) + 5, floori(c.z / 40.0) + 5], Transform3D(r, c))
	_pieces += 1


## Nothing grows there, and what is built later keeps away.
func _take(c: Vector3, r: Basis, length: float, deep: float, kind := "clear") -> void:
	l.areas.append({"pos": Vector3(c.x, 0, c.z), "yaw": r.get_euler().y, "size": Vector2(length, deep), "kind": kind})
	_solid.append(Transform3D(r, c + Vector3.UP) * AABB(Vector3(-length * 0.5, -1.0, -deep * 0.5), Vector3(length, 2.0, deep)))


# ---------------------------------------------------------------- lines and nets

## An uneven net: its knots are moved about, each of its lines is made of one thing and has one gap.
func _net(area: Rect2, mesh: float, kinds: Array) -> void:
	var nx := maxi(1, roundi(area.size.x / mesh))
	var nz := maxi(1, roundi(area.size.y / mesh))
	var knots := {}
	for i in nx + 1:
		for j in nz + 1:
			var p := Vector3(area.position.x + area.size.x * i / nx, 0, area.position.y + area.size.y * j / nz)
			if i > 0 and i < nx:
				p.x += rng.randf_range(-0.22, 0.22) * mesh
			if j > 0 and j < nz:
				p.z += rng.randf_range(-0.22, 0.22) * mesh
			knots[Vector2i(i, j)] = p
	for i in nx + 1:
		for j in nz + 1:
			if i > 0 and i < nx and j < nz:
				line(knots[Vector2i(i, j)], knots[Vector2i(i, j + 1)], kinds[rng.randi() % kinds.size()])
			if j > 0 and j < nz and i < nx:
				line(knots[Vector2i(i, j)], knots[Vector2i(i + 1, j)], kinds[rng.randi() % kinds.size()])
	for i in nx:                                 # and something in the middle of every mesh
		for j in nz:
			var mid: Vector3 = (knots[Vector2i(i, j)] + knots[Vector2i(i + 1, j)] + knots[Vector2i(i, j + 1)] + knots[Vector2i(i + 1, j + 1)]) * 0.25
			var turn := rng.randf() * PI
			for s: float in [-1.0, 1.0]:
				var r := Basis(Vector3.UP, turn + s * 0.5)
				var c := mid + Basis(Vector3.UP, turn) * Vector3(s * 4.6, 0, 0) + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
				_fill(c - r * Vector3(3, 0, 0), r * Vector3.RIGHT, r, 0.0, 6.0, kinds[rng.randi() % kinds.size()])


## From `a` to `c`, all of one kind, with a gap somewhere. Where it crosses a street something stands that belongs there.
func line(a: Vector3, c: Vector3, kind: StringName, gap := -1.0) -> void:
	var whole := a.distance_to(c)
	var dir := (c - a) / whole
	var r := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	var on_street := []
	for i in int(whole) + 1:
		var p := a + dir * i
		if _is_street(p.x, p.z):
			on_street.append(float(i))
	if on_street.size() > 3 and on_street.size() < 16:            # the gap is on the street
		var from: float = on_street[0] - 0.5
		var to: float = on_street[-1] + 0.5
		_across(a + dir * (from + to) * 0.5, r, to - from)
		_fill(a, dir, r, 0.0, from - 0.2, kind)
		_fill(a, dir, r, to + 0.2, whole, kind)
		return
	if gap < 0.0:
		gap = rng.randf_range(0.2, 0.8) * whole
	_fill(a, dir, r, 0.0, gap - GAP * 0.5, kind)
	_fill(a, dir, r, gap + GAP * 0.5, whole, kind)
	_gaps += 1
	if rng.randf() < 0.42:
		_loud(a + dir * gap, r, GAP)


## What is in the way is left out, the line closes up to it on both sides.
func _fill(a: Vector3, dir: Vector3, r: Basis, from: float, to: float, kind: StringName) -> void:
	const STEP := 0.5
	var start := -1.0
	var x := from
	while x <= to + 0.01:
		var c := a + dir * (x + STEP * 0.5)
		var free := x + STEP <= to + 0.01 and not _is_street(c.x, c.z) and _fits(c, r, STEP, 0.7)
		if free and start < 0.0:
			start = x
		elif not free and start >= 0.0:
			_stretch(a, dir, r, start, x, kind)
			start = -1.0
		x += STEP


func _stretch(a: Vector3, dir: Vector3, r: Basis, from: float, to: float, kind: StringName) -> void:
	var left := to - from
	if left < 1.0:
		return
	var n := maxi(1, roundi(left / (7.0 if kind == &"trunk" else 3.6)))
	var hole := rng.randi() % n if rng.randf() < 0.4 else -1
	for i in n:
		_piece(kind, a + dir * (from + (i + 0.5) * left / n), r, left / n, i == hole)


func _piece(kind: StringName, c: Vector3, r: Basis, length: float, hole := false) -> void:
	if kind == &"trunk" and length < 3.0:
		kind = &"stones"
	_begin(c, r)
	match kind:
		&"stones": _stones(length)
		&"hedge", &"thicket": _hedge(c, r, length, kind == &"thicket")
		&"boards": _fence(length, "planks", hole)
		&"sheet": _fence(length, "corrugated", hole)
		&"rails": _rails(length)
		&"bales": _bales(length)
		&"trunk": _trunk(length)
		&"junk": _junk(length)
		&"logs": _logs(length)
		&"barrier": _blocks(length)
		&"sandbags": _bags(length)
		&"rubble": _rubble(length, 2.0, 1.3)
	_take(c, r, length, 1.0)


## What lies across a street, `width` metres of it, with a gap on one side.
func _across(c: Vector3, r: Basis, width: float) -> void:
	var s := -1.0 if rng.randi() % 2 else 1.0
	var long := width - GAP
	var mid := c + r * Vector3(s * GAP * 0.5, 0, 0)
	if not _fits(mid, r, long, 1.4, 0.5):        # around what stands there already
		var x := -long * 0.5
		while x < long * 0.5:
			var part := minf(1.5, long * 0.5 - x)
			var at := mid + r * Vector3(x + part * 0.5, 0, 0)
			if part > 0.8 and _fits(at, r, part, 0.7, 0.5):
				_piece([&"rubble", &"barrier", &"junk"][rng.randi() % 3], at, r, part)
			x += 1.5
		return
	_take(mid, r, long, 2.2)
	_begin(mid, r)
	match rng.randi() % 5:
		0:
			_wreck(mid, r, long)
		1: _rubble(long, 2.4, 1.5)
		2: _trunk(long)
		3: _blocks(long)
		4: _junk(long)
	_gaps += 1
	_loud(c - r * Vector3(s * (width - GAP) * 0.5, 0, 0), r, GAP)


# ---------------------------------------------------------------- what is still too long

const CELL := 0.5
const TOO_LONG := 42.0
var _grid := PackedByteArray()


## Looks along every line somebody could run, as tools/run_audit.gd does, and puts something across the long ones. Whoever
## runs there still gets past it, on either side.
func _cut_runs() -> void:
	const N := int(400.0 / CELL)
	_grid.resize(N * N)
	for body: Node in k._bodies.values():
		if String(body.name).begins_with("Ground"):
			continue
		for cs: Node in body.get_children():
			if (cs as CollisionShape3D).shape is BoxShape3D:
				_mark(cs.transform, cs.shape.size)
	var cuts := 0
	for turn in 4:
		var runs := []
		for i in 50:
			for j in 50:
				var p := Vector3(-196.0 + i * 8.0 + (turn % 2) * 4.0, 0, -196.0 + j * 8.0 + (turn / 2) * 4.0)
				if _blocked(p) or l.b.footprints.any(func(f: Dictionary) -> bool: return Vector2(p.x - f.pos.x, p.z - f.pos.z).length() < maxf(f.size.x, f.size.y) * 0.5):
					continue
				for a in 12:
					var dir := Vector3.RIGHT.rotated(Vector3.UP, (a + turn * 0.25) * PI / 12.0)
					var from := _reach(p, -dir)
					var to := _reach(p, dir)
					if from + to > TOO_LONG:
						runs.append([from + to, p - dir * from, dir])
		runs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for q: Array in runs:
			var from: Vector3 = q[1]
			var dir: Vector3 = q[2]
			if _reach(from + dir, dir) + 1.0 < TOO_LONG:      # something stands there by now
				continue
			var done := false
			for i in 5:
				if done:
					break
				var c: Vector3 = from + dir * q[0] * ([0.5, 0.42, 0.58, 0.34, 0.66][i] + rng.randf_range(-0.03, 0.03))
				var r := Basis(Vector3.UP, atan2(-dir.z, dir.x) + PI * 0.5 + rng.randf_range(-0.35, 0.35))
				var long := rng.randf_range(3.4, 5.0)
				if _fits(c, r, long + 3.4, 0.9, 2.4):
					var kind := &"rubble"
					if _is_street(c.x, c.z):
						kind = [&"rubble", &"barrier", &"junk", &"sandbags"][rng.randi() % 4]
					else:
						for part: int in LAND:
							if (LAND[part][0] as Rect2).has_point(Vector2(c.x, c.z)):
								kind = LAND[part][2][rng.randi() % LAND[part][2].size()]
					_piece(kind, c, r, long)
					_mark(Transform3D(r, c + Vector3.UP * 0.75), Vector3(long, 1.5, 0.6))
					cuts += 1
					done = true
				else:                                      # a lane: from one side of it, and one squeezes past on the other
					r = Basis(Vector3.UP, atan2(-dir.z, dir.x) + PI * 0.5)
					var left := _reach(c, r * Vector3.LEFT)
					var right := _reach(c, r * Vector3.RIGHT)
					var side := 1.0 if (i + cuts) % 2 else -1.0
					long = left + right + 0.7 - 2.3
					c += r * Vector3((right - left) * 0.5 + side * 1.15, 0, 0)
					if long > 1.1 and long < 7.0 and _fits(c, r, long - 0.5, 0.7, 0.1):
						_piece([&"junk", &"rubble", &"junk", &"sandbags"][rng.randi() % 4], c, r, long - 0.3)
						_mark(Transform3D(r, c + Vector3.UP * 0.75), Vector3(long, 1.5, 0.6))
						cuts += 1
						done = true
	print("barricades: %d long runs cut" % cuts)


func _mark(at: Transform3D, size: Vector3) -> void:
	var room: AABB = at * AABB(-size * 0.5, size)
	if room.end.y < 0.4 or room.position.y > 1.1:
		return
	var back := at.affine_inverse()
	for x in range(maxi(0, floori((room.position.x + 199.6) / CELL)), mini(799, ceili((room.end.x + 200.4) / CELL)) + 1):
		for z in range(maxi(0, floori((room.position.z + 199.6) / CELL)), mini(799, ceili((room.end.z + 200.4) / CELL)) + 1):
			var p := back * Vector3((x + 0.5) * CELL - 200.0, at.origin.y, (z + 0.5) * CELL - 200.0)
			if absf(p.x) < size.x * 0.5 + 0.38 and absf(p.z) < size.z * 0.5 + 0.38:
				_grid[x * 800 + z] = 1


func _blocked(p: Vector3) -> bool:
	return maxf(absf(p.x), absf(p.z)) > 198.6 or _grid[int((p.x + 200.0) / CELL) * 800 + int((p.z + 200.0) / CELL)] == 1


func _reach(p: Vector3, dir: Vector3) -> float:
	var far := 0.0
	while far < 300.0 and not _blocked(p + dir * far):
		far += CELL
	return far


# ---------------------------------------------------------------- what they are made of; X along the line, in the space of the piece

## Laid without mortar, waist-high: cover, and one can jump it.
func _stones(length: float) -> void:
	var fallen := rng.randf_range(-0.4, 0.4) * length if rng.randf() < 0.35 else INF
	for row in 3:
		var x := -length * 0.5 + rng.randf() * 0.2
		while x < length * 0.5:
			var w := rng.randf_range(0.34, 0.72)
			var top := absf(x - fallen) < 0.9 and row > 0
			if not top:
				k.box(Vector3(w * 1.02, 0.36, rng.randf_range(0.4, 0.56) - row * 0.05), Vector3(x + w * 0.5, 0.15 + row * 0.31, rng.randf_range(-0.04, 0.04)), "concrete", STONE[rng.randi() % 4] * rng.randf_range(0.75, 1.1),
						{"rot": Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), "soft": true, "skip": ["y-"], "uv": Vector2(rng.randf(), rng.randf())})
			x += w
	if fallen != INF:
		for i in 5:
			k.box(Vector3.ONE * rng.randf_range(0.2, 0.36), Vector3(fallen + rng.randf_range(-0.6, 0.6), 0.1, rng.randf_range(0.4, 0.9)), "concrete", STONE[i % 4] * 0.9, {"rot": Basis(Vector3(0.3, 1, 0.2).normalized(), rng.randf() * TAU), "soft": true})
	k.collide(Vector3(length, 1.02, 0.5), Vector3(0, 0.51, 0))


## The forest plants the leaves, see Land. Nobody sees through it, and nobody gets through.
func _hedge(c: Vector3, r: Basis, length: float, wild: bool) -> void:
	var n := maxi(2, roundi(length / (1.0 if wild else 0.8)))
	for i in n:
		var p := c + r * Vector3(((i + 0.5) / n - 0.5) * length, 0, rng.randf_range(-0.2, 0.2) * (2.0 if wild else 0.6))
		bushes.append([p.x, p.z, rng.randf_range(1.15, 1.6) if wild else rng.randf_range(1.3, 1.45)])
	k.collide(Vector3(length, 1.5, 0.8), Vector3(0, 0.75, 0), &"wood")


func _fence(length: float, mat: String, hole: bool) -> void:
	var high := 2.0 if mat == "planks" else 2.3
	var n := maxi(1, roundi(length / 2.2))
	var at_hole := rng.randi() % n if hole and length / n > HOLE.x + 0.5 else -1
	for i in n + 1:
		k.box(Vector3(0.12, high + 0.1, 0.12), Vector3((float(i) / n - 0.5) * length, high * 0.5, 0), "planks", WOOD * 1.1, {"soft": true})
	var wide := length / n
	for i in n:
		var x := ((i + 0.5) / n - 0.5) * length
		var tint: Color = (WOOD * 1.6 if mat == "planks" else RUST[rng.randi() % 4] * 1.4) * rng.randf_range(0.8, 1.05)
		var tilt := Basis(Vector3.BACK, rng.randf_range(-0.015, 0.015))
		if i == at_hole:
			var side := (wide - HOLE.x) * 0.5
			k.box(Vector3(wide, high - HOLE.y, 0.05), Vector3(x, HOLE.y + (high - HOLE.y) * 0.5, 0), mat, tint, {"rot": tilt, "soft": true, "uv": Vector2(i * 0.7, 0)})
			k.collide(Vector3(wide, high - HOLE.y, 0.12), Vector3(x, HOLE.y + (high - HOLE.y) * 0.5, 0), &"wood")
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(side, HOLE.y, 0.05), Vector3(x + s * (wide - side) * 0.5, HOLE.y * 0.5, 0), mat, tint, {"soft": true, "foot": 0.5, "uv": Vector2(i * 0.7 + s * 0.4, 0)})
				k.collide(Vector3(side, HOLE.y, 0.12), Vector3(x + s * (wide - side) * 0.5, HOLE.y * 0.5, 0), &"wood")
			k.box(Vector3(0.9, 1.0, 0.04), Vector3(x + 0.3, 0.05, 0.8), mat, tint * 0.8, {"rot": Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI * 0.5 - 0.06), "soft": true})        # what was kicked out of it
			_holes += 1
			k.marker("crouch_hole", Vector3(x, 0.05, 0), l.markers)
			continue
		if mat == "planks":                    # single boards, a few of them gone or loose
			var m := maxi(2, roundi(wide / 0.44))
			for j in m:
				if rng.randf() < 0.07:
					continue
				k.box(Vector3(wide / m - 0.02, high - rng.randf_range(0.05, 0.3), 0.03), Vector3(x + ((j + 0.5) / m - 0.5) * wide, high * 0.5 - 0.04, 0.03), mat, tint * rng.randf_range(0.8, 1.05),
						{"rot": Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03)), "soft": true, "foot": 0.5, "uv": Vector2(j * 0.31 + i, rng.randf())})
			for y: float in [0.4, 1.5]:
				k.box(Vector3(wide, 0.1, 0.04), Vector3(x, y, -0.02), mat, tint * 0.8, {"soft": true})
		else:
			k.box(Vector3(wide * 1.02, high, 0.05), Vector3(x, high * 0.5, rng.randf_range(-0.03, 0.03)), mat, tint, {"rot": tilt, "soft": true, "foot": 0.5, "uv": Vector2(i * 0.7, 0)})
		k.collide(Vector3(wide, high, 0.12), Vector3(x, high * 0.5, 0), &"wood" if mat == "planks" else &"metal")


func _rails(length: float) -> void:
	var n := maxi(1, roundi(length / 1.8))
	for i in n + 1:
		k.box(Vector3(0.14, 1.2, 0.14), Vector3((float(i) / n - 0.5) * length, 0.58, 0), "planks", WOOD * 1.1, {"soft": true, "rot": Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06))})
	for y: float in [0.38, 0.68, 0.98]:
		k.box(Vector3(length, 0.11, 0.05), Vector3(0, y, 0.05), "planks", WOOD * 1.2, {"soft": true, "rot": Basis(Vector3.BACK, rng.randf_range(-0.02, 0.02))})
	k.collide(Vector3(length, 1.05, 0.14), Vector3(0, 0.52, 0), &"wood")


func _bales(length: float) -> void:
	var n := maxi(1, int(length / 1.45))
	for i in n:
		var x := ((i + 0.5) / n - 0.5) * length
		var tint := Color(0.62, 0.48, 0.24) * rng.randf_range(0.7, 0.95)
		var turn := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))
		k.pipe(Vector3(x, 0.72, 0) + turn * Vector3(0, 0, -0.6), Vector3(x, 0.72, 0) + turn * Vector3(0, 0, 0.6), 0.74, "bark", tint, 12)
		for s: float in [-1.0, 1.0]:
			k.pipe(Vector3(x, 0.72, 0) + turn * Vector3(0, 0, s * 0.6), Vector3(x, 0.72, 0) + turn * Vector3(0, 0, s * 0.61), 0.74, "bark", tint * 1.1, 12, 0.01)

	k.collide(Vector3(length, 1.4, 1.2), Vector3(0, 0.7, 0), &"dirt")


## A dead tree that came down, with its roots in the air. It is climbed over with a jump at the thin end.
func _trunk(length: float) -> void:
	var s := -1.0 if rng.randi() % 2 else 1.0
	var thick := rng.randf_range(0.36, 0.46)
	var foot := Vector3(-s * length * 0.5, thick * 0.9, 0)
	var tip := Vector3(s * length * 0.5, thick * 0.75, 0)
	var tint := Color(1.0, 0.92, 0.82) * rng.randf_range(0.8, 1.1)
	k.begin(k._body_name, k.at)
	var bend := [foot]
	for i in 3:
		bend.append(foot.lerp(tip, (i + 1) * 0.25) + Vector3(0, rng.randf_range(-0.05, 0.1), rng.randf_range(-0.13, 0.13)))
	bend.append(tip)
	for i in 4:
		k.pipe(bend[i], bend[i + 1], thick * (1.0 - i * 0.12), "bark", tint, 11, thick * (0.88 - i * 0.12))
	k.pipe(foot, foot - Vector3(s * 0.02, 0, 0), thick, "bark", tint * 1.3, 10, 0.01)
	for i in 7:                         # roots
		var way := Vector3(-s * 0.35, sin(i * 0.9), cos(i * 0.9)).normalized()
		k.pipe(foot, foot + way * rng.randf_range(0.6, 1.0), 0.09, "bark", tint * 0.7, 5, 0.015)
	for i in int(length * 1.1):           # and branches
		var x := rng.randf_range(-0.1, 0.5) * length * s
		var way := Vector3(s * 0.6, rng.randf_range(0.2, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		k.pipe(Vector3(x, thick, 0), Vector3(x, thick, 0) + way * rng.randf_range(0.7, 1.7), 0.05, "bark", tint * 0.8, 4, 0.008)
	k.collide(Vector3(length, thick * 1.9, thick * 1.7), Vector3(0, thick * 0.95, 0), &"wood")


## Whatever could be carried out of the houses, on a heap.
func _junk(length: float) -> void:
	var x := -length * 0.5
	while x < length * 0.5 - 0.5:
		var left := length * 0.5 - x
		var what := rng.randi() % 6
		var w := 1.0
		match what:
			0:
				w = minf(1.9, left)
				if w > 1.7:
					k.prop("sofa", Vector3(x + w * 0.5, 0.0, 0), rng.randf_range(-0.12, 0.12), Color.from_hsv(rng.randf(), 0.3, 0.4), Vector3.ZERO, "prop", 70.0)
					k.box(Vector3(1.5, 0.22, 0.9), Vector3(x + w * 0.5, 0.98, 0), "plaster", Color(0.5, 0.47, 0.4), {"rot": Basis(Vector3.BACK, 0.12), "soft": true})
				else:
					k.box(Vector3(w, 1.1, 0.7), Vector3(x + w * 0.5, 0.55, 0), "planks", WOOD, {"soft": true})
			1:                                        # a fridge on its side with a door on top
				w = minf(1.6, left)
				k.box(Vector3(w, 0.7, 0.68), Vector3(x + w * 0.5, 0.35, 0), "painted", Color(0.72, 0.72, 0.68), {"soft": true, "foot": 0.6})
				k.box(Vector3(w * 1.1, 0.05, 0.85), Vector3(x + w * 0.5, 0.78, 0), "trim", Color(0.5, 0.3, 0.22), {"rot": Basis(Vector3.BACK, 0.05), "soft": true})
				k.box(Vector3(0.5, 0.45, 0.4), Vector3(x + w * 0.4, 1.03, 0), "planks", WOOD * 1.2, {"rot": Basis(Vector3.UP, 0.4), "soft": true})
			2:
				w = minf(1.1, left)
				k.prop("tyres", Vector3(x + w * 0.5, 0.0, 0), rng.randf() * TAU, Color.WHITE, Vector3.ZERO, "prop", 60.0)
				k.box(Vector3(w, 0.9, 0.4), Vector3(x + w * 0.5, 0.45, -0.1), "planks", WOOD * 0.7, {"soft": true})
			3:                                        # wardrobe
				w = minf(1.2, left)
				var tint: Color = [Color(0.62, 0.42, 0.28), Color(0.8, 0.74, 0.62)][rng.randi() % 2]
				var lean := Basis(Vector3.BACK, rng.randf_range(-0.09, 0.09)) * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12))
				var mid := Vector3(x + w * 0.5, 0.94, 0)
				k.box(Vector3(w, 1.82, 0.52), mid, "planks", tint, {"rot": lean, "soft": true, "foot": 0.6})
				k.box(Vector3(w * 1.06, 0.08, 0.6), mid + lean * Vector3(0, 0.93, 0), "planks", tint * 0.8, {"rot": lean, "soft": true})
				for q: float in [-1.0, 1.0]:                # its doors, one ajar
					for side: float in [-0.25, 0.25]:
						k.box(Vector3(w * 0.42, 1.5, 0.03), mid + lean * Vector3(side * w, -0.02, q * 0.275), "trim", tint * 0.85, {"rot": lean, "soft": true})
						k.box(Vector3(0.03, 0.12, 0.03), mid + lean * Vector3(side * w * 0.25, 0, q * 0.3), "metal", Color(0.4, 0.36, 0.26), {"rot": lean, "soft": true})
			4:                                        # a mattress held up by a table
				w = minf(1.9, left)
				var lean := Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, rng.randf_range(-0.08, 0.08))
				for q in 5:                                 # sagging, quilted
					k.box(Vector3(w / 5.0 - 0.012, 1.3 - absf(q - 2.0) * 0.03, 0.17), Vector3(x + (q + 0.5) * w / 5.0, 0.67, 0.12), "plaster", Color(0.62, 0.56, 0.47) * (0.9 if q % 2 else 1.0), {"rot": lean, "soft": true, "foot": 0.5})
				k.box(Vector3(w * 0.8, 0.05, 0.75), Vector3(x + w * 0.5, 0.55, -0.22), "planks", WOOD * 1.3, {"rot": Basis(Vector3.RIGHT, PI * 0.5 - 0.25), "soft": true})
				for q: float in [-0.34, 0.34]:              # legs of the table
					for y: float in [0.25, 0.85]:
						k.box(Vector3(0.06, 0.06, 0.62), Vector3(x + w * (0.5 + q), y, -0.55), "planks", WOOD * 1.1, {"rot": Basis(Vector3.RIGHT, 0.25), "soft": true})
			5:
				w = minf(1.3, left)
				k.box(Vector3(w, 0.62, 0.7), Vector3(x + w * 0.5, 0.31, 0), "planks", WOOD * 1.3, {"soft": true, "foot": 0.6})
				k.box(Vector3(w * 0.7, 0.5, 0.55), Vector3(x + w * 0.45, 0.87, 0), "planks", WOOD * 1.1, {"rot": Basis(Vector3.UP, 0.2), "soft": true})
		k.collide(Vector3(w, 1.9 if what == 3 else 1.25, 0.75), Vector3(x + w * 0.5, 0.95 if what == 3 else 0.62, 0), &"wood")
		x += w


func _logs(length: float) -> void:                  # sleepers, stacked
	for row in 4:
		for j in 3:
			k.box(Vector3(length, 0.26, 0.28), Vector3(rng.randf_range(-0.1, 0.1), 0.14 + row * 0.29, (j - 1) * 0.31), "planks", Color(0.26, 0.2, 0.16) * rng.randf_range(0.7, 1.2), {"soft": true, "uv": Vector2(rng.randf() * 3.0, row * 0.3)})
	k.collide(Vector3(length, 1.18, 0.95), Vector3(0, 0.59, 0), &"wood")


func _blocks(length: float) -> void:                # what the guard had left
	var n := maxi(1, roundi(length / 2.4))
	for i in n:
		var x := ((i + 0.5) / n - 0.5) * length
		var turn := Basis(Vector3.UP, rng.randf_range(-0.1, 0.1))
		var grey := Color(0.9, 0.88, 0.84) * rng.randf_range(0.75, 1.0)
		var w := length / n - 0.02
		k.box(Vector3(w, 0.3, 0.6), Vector3(x, 0.15, 0), "concrete", grey, {"rot": turn, "soft": true, "foot": 0.5})
		k.box(Vector3(w, 0.72, 0.26), Vector3(x, 0.66, 0), "concrete", grey, {"rot": turn, "soft": true})
		k.collide(Vector3(w, 1.02, 0.45), Vector3(x, 0.51, 0), &"concrete", turn)
		if i % 2 == 0:                              # sheet metal on posts behind it
			k.box(Vector3(w * 0.94, 1.0, 0.04), Vector3(x, 1.5, -0.12), "corrugated", RUST[rng.randi() % 4] * 1.4, {"rot": turn * Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)), "soft": true})
			k.collide(Vector3(w * 0.94, 0.95, 0.1), Vector3(x, 1.5, -0.12), &"metal", turn)


func _bags(length: float) -> void:
	var n := maxi(1, roundi(length / 2.3))
	for i in n:
		k.prop("sandbags", Vector3(((i + 0.5) / n - 0.5) * length, 0, 0), rng.randf_range(-0.05, 0.05), Color.WHITE, Vector3(length / n, 1.0, 0.7), "prop", 80.0, length / n / 2.4)


## Bricks, slabs, beams and bent steel on a heap of dust. `deep`: how far it spreads across the line.
## `wide`: drawn that much wider than it stops people, to run into the heap next to it.
func _rubble(length: float, deep: float, high: float, brick := false, wide := 0.0) -> void:
	var solid := length
	length += wide
	var grey := Color(0.6, 0.57, 0.53)
	var nx := maxi(5, roundi(length / 0.5))
	var nz := 8
	var spread := deep * 0.62
	var heights := {}
	for i in nx + 1:
		for j in nz + 1:
			var u := float(i) / nx * 2.0 - 1.0
			var v := float(j) / nz * 2.0 - 1.0
			var h := high * pow(maxf(0.0, 1.0 - absf(v) * 1.02), 0.75) * minf(1.0, (1.03 - absf(u)) * (3.0 if length > 3.5 else 1.6)) * rng.randf_range(0.68, 1.05)
			heights[Vector2i(i, j)] = Vector3(u * length * 0.52 + rng.randf_range(-0.1, 0.1), maxf(h, 0.0) - 0.02, v * spread + rng.randf_range(-0.07, 0.07))
	var dust := Color(0.42, 0.33, 0.28) if brick else Color(0.44, 0.42, 0.38)
	for i in nx:
		for j in nz:
			var a: Vector3 = heights[Vector2i(i, j)]
			var b: Vector3 = heights[Vector2i(i, j + 1)]
			var c: Vector3 = heights[Vector2i(i + 1, j + 1)]
			var d: Vector3 = heights[Vector2i(i + 1, j)]
			for t: Array in [[a, b, c], [a, c, d]]:
				var uv: Array[Vector2] = []
				var tri: Array[Vector3] = []
				for q: Vector3 in t:
					tri.append(q)
					uv.append(Vector2(q.x, q.z + q.y) * 1.3)
				k.polygon(tri, uv, "concrete", dust * rng.randf_range(0.75, 1.1), [1.0, 1.0, 1.0])
	var top := func(x: float, z: float) -> float:
		return (heights[Vector2i(clampi(roundi((x / (length * 1.04) + 0.5) * nx), 0, nx), clampi(roundi((z / spread * 0.5 + 0.5) * nz), 0, nz))] as Vector3).y
	for i in int(length * deep * 3.6):                    # bricks and lumps
		var x := rng.randf_range(-0.52, 0.52) * length
		var z := clampf(rng.randfn(0.0, 0.42), -1.15, 1.15) * spread
		var lump := i % 3 == 0 or not brick
		var size := Vector3(0.23, 0.08, 0.11) if not lump else Vector3(rng.randf_range(0.18, 0.5), rng.randf_range(0.1, 0.24), rng.randf_range(0.15, 0.38))
		for j in 1 if lump else 3:                          # bricks lie in clusters
			k.box(size, Vector3(x + rng.randf_range(-0.2, 0.2) * j, top.call(x, z) + size.y * 0.3 + 0.02, z + rng.randf_range(-0.2, 0.2) * j), "brick" if not lump else "concrete", (Color(0.8, 0.7, 0.66) if not lump else grey) * rng.randf_range(0.6, 1.1),
					{"rot": Basis(Vector3(rng.randf_range(-0.6, 0.6), 1, rng.randf_range(-0.6, 0.6)).normalized(), rng.randf() * TAU), "soft": true, "uv": Vector2(rng.randf(), rng.randf())})
	for i in maxi(1, int(length / 1.7)):                    # pieces of wall and ceiling that came down whole
		var x := rng.randf_range(-0.4, 0.4) * length
		var z := rng.randf_range(-0.3, 0.3) * spread
		var size := Vector3(rng.randf_range(0.7, 1.5), 0.2, rng.randf_range(0.6, 1.2))
		k.box(size, Vector3(x, top.call(x, z) + 0.08, z), "brick" if brick and i % 2 == 0 else "concrete", grey * rng.randf_range(0.7, 1.05),
				{"rot": Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.75)), "soft": true, "uv": Vector2(rng.randf(), rng.randf())})
	for i in int(length * 0.9):                           # beams and rebar
		var x := rng.randf_range(-0.45, 0.45) * length
		var z := rng.randf_range(-0.4, 0.4) * spread
		var p := Vector3(x, top.call(x, z), z)
		var way := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 0.8), rng.randf_range(-1, 1)).normalized()
		if i % 2:
			k.pipe(p, p + way * rng.randf_range(0.5, 1.1), 0.014, "metal", Color(0.4, 0.22, 0.14), 4)
		else:
			k.box(Vector3(rng.randf_range(1.0, 2.2), 0.13, 0.09), p + Vector3.UP * 0.1, "planks", WOOD * rng.randf_range(0.6, 1.0), {"rot": Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.45, 0.45)), "soft": true})
	k.collide(Vector3(solid, high * 0.84, deep * 0.42), Vector3(0, high * 0.42, 0))
	k.collide(Vector3(solid * 0.98, high * 0.45, deep * 0.8), Vector3(0, high * 0.22, 0))
	k.collide(Vector3(length * 0.96, high * 0.32, deep * 0.5), Vector3(0, high * 0.16, 0))


## One or two burnt cars across the way.
func _wreck(c: Vector3, r: Basis, length: float) -> void:
	var n := 1 if length < 6.4 else 2
	var yaw := r.get_euler().y + PI * 0.5
	for i in n:
		var p := c + r * Vector3((i - (n - 1) * 0.5) * 4.7, 0, rng.randf_range(-0.3, 0.3))
		l._car(["sedan", "pickup", "van"][rng.randi() % 3], p, yaw + rng.randf_range(-0.2, 0.2), false, BURNT * rng.randf_range(0.8, 2.2) if rng.randf() < 0.6 else l.CAR_COLORS[rng.randi() % 7])
	k.at = Transform3D(r, c)
	if length > n * 4.7 + 1.2:                       # what is left is closed with tyres
		for s: float in [-1.0, 1.0]:
			k.prop("tyres", Vector3(s * (length * 0.5 - 0.4), 0, 0), rng.randf() * TAU, Color.WHITE, Vector3(0.9, 0.9, 0.9), "prop", 60.0)


## A gap that tells on whoever takes it: glass, sheet metal or dry boards.
func _loud(c: Vector3, r: Basis, width: float, what := -1) -> void:
	if not _fits(c, r, 0.5, 0.5, 0.6):
		return
	k.begin("Loose_%d_%d" % [floori(c.x / 40.0) + 5, floori(c.z / 40.0) + 5], Transform3D(r, c))
	match rng.randi() % 3 if what < 0 else what:
		0:
			for z: float in [-0.7, 0.35]:
				k.shards(Vector3(0, 0, z), width * 0.5, true)
		1:
			for i in 3:
				var p := Vector3(rng.randf_range(-0.3, 0.3), 0.03 + i * 0.012, (i - 1) * 0.95)
				var turn := Basis(Vector3.UP, rng.randf_range(-0.25, 0.25))
				k.box(Vector3(width * 0.95, 0.03, 1.05), p, "corrugated", RUST[i] * 1.3, {"rot": turn * Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012)), "soft": true})
				k.collide(Vector3(width * 0.95, 0.05, 1.05), p, &"metal", turn)
		2:
			for i in 7:
				var turn := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5))
				k.box(Vector3(width * rng.randf_range(0.6, 1.0), 0.035, 0.17), Vector3(rng.randf_range(-0.3, 0.3), 0.03 + (i % 2) * 0.02, (i - 3) * 0.32), "planks", WOOD * rng.randf_range(0.8, 1.4), {"rot": turn, "soft": true, "uv": Vector2(rng.randf(), i * 0.2)})
			k.collide(Vector3(width, 0.05, 2.2), Vector3(0, 0.03, 0), &"wood")


# ---------------------------------------------------------------- by hand

## Exactly this, exactly there. Says so when something is in the way.
func _put(kind: StringName, x: float, z: float, degrees: float, length: float, extra := 0.0, extra_2 := 0.0) -> void:
	var c := Vector3(x, 0, z)
	var r := Basis(Vector3.UP, deg_to_rad(degrees))
	if kind != &"loud":
		_clear(c, r, length, 4.4 if kind == &"heap" else 0.6)
		var deep := 2.6 if kind == &"bus" or kind == &"box" else 0.6
		for d: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.4, -2.4, 3.0, -3.0, 3.6, -3.6]:
			c = Vector3(x, 0, z) + r * Vector3(0, 0, d)
			if _fits(c, r, length, deep, 0.0):
				break
	if kind != &"loud" and not _fits(c, r, length, 0.6, 0.0):
		print("barricades: no room for %s at (%.1f, %.1f): %s" % [kind, x, z, _why])
		return
	if kind == &"loud":
		_loud(c, r, length, int(extra))
		return
	_begin(c, r)
	match kind:
		&"heap": _rubble(length, extra, extra_2, true, 1.8)
		&"wreck": _wreck(c, r, length)
		&"bus":
			fr._bus(Vector3(c.x, 1.5, c.z - 178.0), r * Basis(Vector3.UP, PI * 0.5))
		&"box":                                    # shipping container
			k.box(Vector3(6.1, 2.6, 2.44), Vector3(0, 1.31, 0), "corrugated", RUST[int(extra)] * 1.7, {"solid": true, "foot": 0.7})
		&"pole":                                   # a power pole across the street, wires and all
			k.pipe(Vector3(-length * 0.5, 0.9, 0), Vector3(length * 0.5, 0.35, 0.3), 0.15, "bark", Color(0.5, 0.42, 0.36), 9)
			k.pipe(Vector3(length * 0.36, 0.5, -1.1), Vector3(length * 0.36, 0.5, 1.5), 0.06, "planks", WOOD, 5)
			for i in 3:
				k.pipe(Vector3(length * 0.36, 0.5, -0.9 + i), Vector3(length * 0.36 - 4.5 + i, 0.03, -2.8 + i * 1.7), 0.012, "metal", Color(0.1, 0.1, 0.1), 3)
			k.collide(Vector3(length, 1.0, 0.36), Vector3(0, 0.5, 0.1), &"wood")
		_:
			_piece(kind, c, r, length, extra > 0.0)
			return
	_take(c, r, length, 2.6)


func _main_street() -> void:
	for q: Array in [
			# West end: the way in from the motel
			[&"trunk", -77.5, 1.4, 86, 7.6], [&"loud", -77.6, -3.9, 90, 2.4, 2], [&"boards", -77.0, -13.6, 90, 9.0, 1.0], [&"sheet", -76.5, 13.4, 90, 9.0, 1.0],
			# Between the gun store and the turret shop the fronts came down: nobody gets through here. Round the back, on either side
			[&"heap", -58.9, -4.4, 90, 5.0, 4.2, 2.3], [&"heap", -59.4, 0.8, 90, 4.4, 4.6, 2.5], [&"heap", -59.0, 5.8, 90, 4.8, 4.0, 2.2],
			[&"loud", -57.0, -9.0, 0, 3.6, 0], [&"junk", -61.6, 12.4, 0, 3.4], [&"boards", -57.0, -24.2, 90, 3.0, 1.0],
			# The bus got as far as the gas station
			[&"bus", -27.0, -1.0, 78, 9.6], [&"loud", -26.4, -6.4, 90, 2.4, 0], [&"barrier", -33.6, 6.4, 90, 2.4], [&"boards", -34.6, -23.9, 90, 3.6, 1.0], [&"sheet", -36.0, 20.0, 0, 6.0, 1.0],
			# The crossing: everybody's first minute
			[&"wreck", 0.6, 11.0, 6, 4.8], [&"loud", -4.6, 11.4, 0, 2.4, 0], [&"stones", 4.9, 11.6, 0, 1.6], [&"trunk", -1.2, -12.6, 4, 7.4], [&"loud", 4.2, -12.4, 0, 2.6, 2],
			[&"rubble", -15.0, -2.9, 90, 4.6], [&"sandbags", -15.4, 5.6, 90, 2.4], [&"loud", -15.0, 1.6, 90, 3.0, 1],
			# Down to the south gate of nothing
			[&"trunk", 1.4, 27.4, -6, 7.2], [&"loud", -4.4, 27.2, 0, 2.4, 2], [&"junk", -2.0, 39.4, 0, 5.4], [&"loud", 3.0, 39.6, 0, 2.6, 0],
			# East: cars, then the pharmacy corner
			[&"sandbags", 15.4, 5.7, 90, 2.4], [&"barrier", 15.0, 1.5, 84, 4.8], [&"loud", 15.0, -2.6, 90, 2.8, 0], [&"box", 25.2, -12.4, 90, 6.0, 1], [&"junk", 35.4, 4.2, 90, 5.0], [&"loud", 35.4, -0.6, 90, 2.6, 0],
			[&"sheet", 24.4, -24.0, 90, 3.2, 1.0], [&"boards", 42.0, -24.0, 90, 3.0, 1.0], [&"barrier", 46.4, 3.6, 90, 4.8],
			# The corner of the police station lies in the street, up to the sports store. Behind the station, or through the fence
			[&"heap", 68.2, -5.0, 90, 5.0, 4.4, 2.6], [&"heap", 68.0, 0.3, 90, 4.6, 4.8, 2.5], [&"heap", 68.4, 5.4, 90, 4.6, 4.2, 2.3], [&"loud", 66.4, -11.0, 0, 3.4, 1], [&"boards", 66.0, -24.0, 90, 2.8, 1.0],
			# To the checkpoint and on
			[&"pole", 81.0, 0.9, 84, 9.0], [&"loud", 81.2, -5.2, 90, 2.4, 0], [&"stones", 80.4, 11.2, 90, 6.0], [&"boards", 81.0, 21.0, 96, 8.0, 1.0], [&"hedge", 86.6, 33.0, 0, 7.0],
			[&"wreck", 108.4, -1.6, 86, 6.0], [&"loud", 108.4, 3.4, 90, 2.8, 1], [&"stones", 108.0, 11.0, 80, 8.0], [&"trunk", 107.0, -12.6, 94, 8.6],
			[&"barrier", 126.0, -11.6, 88, 9.0], [&"rubble", 133.0, 1.6, 90, 5.0], [&"loud", 133.2, -2.6, 90, 2.6, 0], [&"boards", 131.4, 16.0, 84, 7.0, 1.0], [&"stones", 115.0, 18.2, 4, 7.0],
			# South of the shops
			[&"hedge", -46.0, 25.0, 88, 8.0], [&"hedge", -38.6, 34.6, 0, 7.6], [&"boards", -45.8, 40.6, 90, 8.0, 1.0], [&"stones", -28.0, 36.4, 86, 9.0], [&"boards", -29.0, 45.0, 90, 4.0, 1.0], [&"stones", -67.8, 43.0, 0, 6.0],
			[&"hedge", 66.4, 27.6, 0, 8.0], [&"stones", 74.6, 34.4, 90, 9.0], [&"hedge", 98.4, 41.0, 90, 8.0], [&"stones", 84.6, 43.2, 90, 6.4], [&"junk", 22.0, 24.0, 0, 3.0], [&"sheet", 21.6, 43.0, 90, 4.0, 1.0]]:
		_put.callv(q)


func _elm_street() -> void:
	for q: Array in [
			[&"trunk", -79.0, -47.0, 90, 7.4], [&"wreck", -71.4, -50.6, 90, 4.8], [&"loud", -71.4, -46.6, 90, 2.2, 0],
			[&"heap", -52.6, -51.6, 88, 5.0, 3.6, 2.1], [&"loud", -52.0, -47.2, 90, 2.8, 2], [&"boards", -30.2, -49.0, 90, 4.8, 1.0], [&"loud", -30.4, -52.8, 90, 2.4, 0],
			[&"junk", -9.8, -51.2, 90, 5.2], [&"loud", -10.0, -47.0, 90, 2.8, 2], [&"wreck", 0.4, -42.6, 0, 4.8], [&"stones", 0.6, -61.0, 0, 6.6], [&"loud", 4.8, -61.0, 0, 2.2, 0], [&"trunk", -0.8, -70.6, 0, 7.6],
			[&"pole", 12.4, -49.4, 88, 7.6], [&"loud", 12.0, -54.4, 90, 2.6, 0], [&"heap", 31.6, -48.6, 92, 5.0, 3.6, 2.1], [&"loud", 31.8, -52.8, 90, 2.8, 2], [&"barrier", 53.4, -51.4, 90, 4.8], [&"loud", 53.2, -47.4, 90, 2.6, 1],
			[&"sheet", 71.6, -49.0, 90, 4.8, 1.0], [&"trunk", 80.0, -38.0, 0, 7.0], [&"boards", -73.4, -60.6, 90, 8.0, 1.0], [&"boards", -73.0, -38.6, 90, 8.0, 1.0], [&"hedge", 75.0, -61.8, 90, 8.4], [&"hedge", 74.6, -37.6, 90, 8.4],
			[&"stones", -9.0, -60.4, 90, 8.0], [&"stones", 9.0, -40.0, 90, 8.0], [&"hedge", 10.0, -72.6, 90, 6.0], [&"boards", -8.0, -39.4, 88, 7.0, 1.0], [&"stones", 80.4, -68.0, 0, 9.0]]:
		_put.callv(q)


## Behind every gate stands something, so that nobody sees or runs right through.
func _gates() -> void:
	for g: Array in Areas.GATES:
		var r := Basis(Vector3.UP, deg_to_rad(g[2]))
		for s: float in [-1.0, 1.0]:
			var c := Vector3(g[0], 0, g[1]) + r * Vector3(rng.randf_range(-1.0, 1.0), 0, s * 12.5)
			if _fits(c, r, 7.6, 1.2):
				_piece([&"barrier", &"junk", &"sheet", &"rubble"][rng.randi() % 4], c, r, 7.6)


# ---------------------------------------------------------------- houses that came down

func _ruins() -> void:
	# x, z, degrees, width, depth, brick
	for q: Array in [[78.0, -13.4, 0, 9.0, 7.0, true], [-26.0, -84.0, 0, 9.0, 8.0, false], [64.0, -120.0, 180, 9.0, 8.0, false], [-88.0, 112.0, 90, 10.0, 8.0, false], [88.0, 146.0, 0, 11.0, 8.0, true], [-128.0, 22.0, 90, 9.0, 7.0, true],
			[12.0, 62.0, -90, 9.0, 7.0, false], [-66.0, -148.0, 0, 9.0, 8.0, false], [168.0, -96.0, 90, 10.0, 8.0, true], [118.0, 78.0, 0, 9.0, 8.0, false], [-44.0, 112.0, 0, 9.0, 8.0, true]]:
		var c := Vector3.ZERO
		var r := Basis(Vector3.UP, deg_to_rad(q[2]))
		var free := false
		for i in 60:                               # in a spiral around the place
			c = Vector3(q[0], 0, q[1]) + Vector3(sqrt(i) * 2.0, 0, 0).rotated(Vector3.UP, i * 2.4)
			free = not _is_street(c.x, c.z)
			for s: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				free = free and _fits(c + r * Vector3(0, 0, s * (q[4] + 3.0)), r, q[3] + 3.0, 0.8, 2.0)
			if free:
				break
		if not free:
			print("barricades: no room for a ruin at (%.0f, %.0f): %s" % [q[0], q[1], _why])
			continue
		_begin(c, r)
		_ruin(q[3], q[4], q[5])
		for s: float in [-1.0, 1.0]:
			_take(c + r * Vector3(0, 0, s * q[4] * 0.25), r, q[3] + 1.0, q[4] * 0.5 + 0.5)


## One corner still stands. The roof lies in the rooms, and the rest is a heap one gets around, or over it where it is low.
func _ruin(w: float, d: float, brick: bool) -> void:
	var mat := "brick" if brick else "siding"
	var tint := Color(0.85, 0.8, 0.76) if brick else [Color(0.72, 0.74, 0.62), Color(0.62, 0.68, 0.7), Color(0.75, 0.66, 0.5)][rng.randi() % 3] as Color
	k.box(Vector3(w, 0.1, d), Vector3(0, 0.0, 0), "planks", WOOD * 0.9, {"skip": ["y-"], "soft": true})
	k.collide(Vector3(w, 0.12, d), Vector3(0, -0.01, 0), &"wood")
	var stand := func(from: Vector3, to: Vector3, high_from: float, high_to: float) -> void:
		var n := maxi(2, roundi(from.distance_to(to) / 0.8))
		var turn := Basis(Vector3.UP, 0.0 if absf(to.x - from.x) > absf(to.z - from.z) else PI * 0.5)
		for i in n:
			var h := maxf(0.25, lerpf(high_from, high_to, (i + 0.5) / n) + rng.randf_range(-0.3, 0.3))
			var p := from.lerp(to, (i + 0.5) / n)
			k.box(Vector3(from.distance_to(to) / n + 0.01, h, 0.24), p + Vector3.UP * h * 0.5, mat, tint * rng.randf_range(0.85, 1.0), {"rot": turn, "foot": 0.6, "soft": h < 0.4, "solid": h >= 0.4, "skip": ["y-"], "uv": Vector2(i * 0.8, 0)})
	var x := w * 0.5
	var z := d * 0.5
	stand.call(Vector3(-x, 0, -z), Vector3(x, 0, -z), 3.1, 1.3)
	stand.call(Vector3(-x, 0, -z), Vector3(-x, 0, z), 3.1, 0.6)
	stand.call(Vector3(x, 0, -z), Vector3(x, 0, -z * 0.1), 1.3, 0.4)
	stand.call(Vector3(-x, 0, z), Vector3(-x * 0.35, 0, z), 0.9, 0.5)
	# Half of the roof, one edge on the ground, the other on the corner that stands
	var slab := Basis(Vector3.BACK, -0.42)
	k.box(Vector3(w * 0.55, 0.14, d * 0.66), Vector3(-w * 0.16, 1.32, -d * 0.12), "shingles", Color(0.6, 0.52, 0.48), {"rot": slab, "soft": true})
	k.collide(Vector3(w * 0.55, 0.2, d * 0.66), Vector3(-w * 0.16, 1.32, -d * 0.12), &"wood", slab, true)
	for i in 4:
		k.box(Vector3(w * 0.6, 0.12, 0.07), Vector3(-w * 0.14, 1.2, -d * 0.4 + i * d * 0.19), "planks", WOOD * 0.8, {"rot": slab, "soft": true})
	var home: Transform3D = k.at
	k.at = home * Transform3D(Basis(Vector3.UP, 0.5), Vector3(w * 0.27, 0, -d * 0.2))
	_rubble(w * 0.42, 2.4, 1.25, brick)
	k.at = home * Transform3D(Basis(Vector3.UP, 1.3), Vector3(-w * 0.22, 0, z + 1.1))
	_rubble(2.6, 1.8, 0.8, brick)
	k.at = home
	k.box(Vector3(1.4, 0.5, 2.0), Vector3(-w * 0.39, 0.3, -d * 0.28), "plaster", Color(0.46, 0.42, 0.36), {"rot": Basis(Vector3.BACK, 0.12), "solid": true})       # somebody's bed
	k.marker("loot_spawn", Vector3(w * 0.12, 0.12, d * 0.3), l.markers)
	k.marker("zombie_lurk", Vector3(w * 0.36, 0.12, d * 0.34), l.markers)
	k.shards(Vector3(-w * 0.28, 0.1, d * 0.44), 0.8, true)
