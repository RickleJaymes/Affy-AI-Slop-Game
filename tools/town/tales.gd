## What happened here: every building shows one thing without a word, and the town makes noises of its own.
## Nothing new is told by it: people packed, waited, locked themselves in, fell ill, were dragged out. What is laid down
## looks for free floor, so it blocks no way, no job and nothing one has to reach.
extends "res://tools/town/lived_in.gd"

const FLOOR := 0.034
const RED := Color(0.15, 0.016, 0.01, 0.94)          ## indoors it is darker than on the street
const SOOT := Color(0.012, 0.011, 0.01, 0.6)
const CLOTH: Array[Color] = [Color(0.2, 0.07, 0.06), Color(0.08, 0.11, 0.19), Color(0.2, 0.17, 0.12), Color(0.24, 0.14, 0.07), Color(0.13, 0.17, 0.12)]
const PAPER: Array[Color] = [Color(0.36, 0.34, 0.28), Color(0.3, 0.28, 0.23), Color(0.34, 0.28, 0.16)]
const HOMES := [&"packed", &"dragged", &"sickbed", &"dinner", &"shroud", &"leak", &"stand", &"locked_in", &"waited", &"ransacked", &"burnt", &"camp"]
const WORK := [&"ransacked", &"stand", &"camp", &"dragged", &"leak", &"locked_in", &"burnt", &"shroud"]
const FITS := {"Clinic": &"sickbed", "Chapel": &"shroud", "Police": &"stand", "GunStore": &"stand", "Grocery": &"ransacked", "Pharmacy": &"ransacked", "School": &"camp", "Lodge": &"waited", "FireStation": &"packed", "Motel": &"dinner", "Flight": &"dragged", "Tail": &"shroud"}

var _boxes: Array = []                 ## colliders of the building being done: [its transform backwards, half its size]
var _marks: Array[Vector3] = []
var _doors: Array[Vector3] = []
var _gaps: Array[Vector3] = []         ## between two rooms
var _count := {}


func build(layout: RefCounted) -> void:
	l = layout
	k = l.k
	parts.l = l
	parts.k = k
	rng.seed = 1604
	parts.rng.seed = 1605
	var i := 0
	var w := 0
	for f: Dictionary in l.b.footprints:
		var id: String = f.id
		if id.begins_with("Shelter"):
			continue
		_look(f)
		var home: bool = minf(f.size.x, f.size.y) < 10.5 and not f.get("flat", false) or id.begins_with("Trailer")
		var kinds: Array = HOMES if home else WORK
		if id.begins_with("Trailer"):                 # too narrow for anything one can't step over
			kinds = [&"packed", &"dragged", &"shroud", &"leak", &"ransacked", &"burnt"]
		var first := (i * 5) % kinds.size() if home else w % kinds.size()
		if home: i += 1
		else: w += 1
		for name: String in FITS:
			if id.begins_with(name):
				kinds = [FITS[name]] + kinds
				first = 0
		var done := false
		for n in kinds.size():
			var kind: StringName = kinds[(first + n) % kinds.size()]
			k.begin(id + "_Tale", Transform3D(Basis(Vector3.UP, f.yaw), Vector3(f.pos.x, f.pos.y, f.pos.z)))
			if call("_" + kind, f):
				_count[kind] = _count.get(kind, 0) + 1
				if OS.get_cmdline_user_args().has("--solid"):       # a view for tools/fixed_views.gd
					var from: Vector3 = k.at * Vector3(0.5, 1.6, 1.9)
					print("tale %s in %s: %.1f/%.1f/%.1f/%.1f/%.1f/%.1f" % [kind, id, from.x, from.y, from.z, k.at.origin.x, 0.3, k.at.origin.z])
				done = true
				break
		if not done:
			print("tales: no room for one in %s" % id)
		_sounds_of(f)
	_sounds_outside()
	k.at = Transform3D.IDENTITY
	print("tales: %s" % _count)


# ---------------------------------------------------------------- where there is room

func _look(f: Dictionary) -> void:
	var home := Transform3D(Basis(Vector3.UP, f.yaw), f.pos)
	var back := home.affine_inverse()
	var reach: float = f.size.length() * 0.5 + 1.0
	_boxes.clear()
	_marks.clear()
	_doors.clear()
	_gaps.clear()
	for body: Node in k._bodies.values():
		if String(body.name).begins_with("Ground"):
			continue
		for cs: Node in body.get_children():
			var box := (cs as CollisionShape3D).shape as BoxShape3D
			if box and cs.position.distance_to(f.pos) < reach + box.size.length() * 0.5:
				var room: AABB = cs.transform * AABB(-box.size * 0.5, box.size)
				if room.end.y > f.pos.y + 0.15 and room.position.y < f.pos.y + 1.9:
					_boxes.append([cs.transform.affine_inverse() * home, box.size * 0.5])
				elif absf(maxf(box.size.x, box.size.z) - 1.3) < 0.02 and minf(box.size.x, box.size.z) < 0.2:      # what is above such a gap
					_gaps.append((back * cs.position) * Vector3(1, 0, 1))
	for m: Node in l.markers.get_children() + l.b.spots.get_children() + k.geo.get_children():
		if not m is Node3D or m is MeshInstance3D or m.position.distance_to(f.pos) > reach:
			continue
		var p: Vector3 = back * m.position
		if m.is_in_group("doorway"):
			_doors.append(p)
		elif m.is_in_group("breakable"):
			_boxes.append([(m.transform as Transform3D).affine_inverse() * home, Vector3(0.5, 1.0, 0.5) if String(m.get_meta("kind", "")) == "chair" else Vector3(1.05, 1.0, 1.05)])
		elif m is Marker3D and not m.is_in_group("shards") and not m.is_in_group("store_light"):
			_marks.append(p)
		elif m.scene_file_path != "":
			_boxes.append([(m.transform as Transform3D).affine_inverse() * home, Vector3(0.65, 1.0, 0.65)])


func _solid_at(p: Vector3) -> bool:
	for q: Array in _boxes:
		var c: Vector3 = (q[0] as Transform3D) * p
		if absf(c.x) < q[1].x and absf(c.y) < q[1].y + 0.5 and absf(c.z) < q[1].z:
			return true
	return false


## A free piece of floor, `w` wide and `d` deep; null when there is none. Its back (-Z) is at a wall, if `wall`.
func _room(f: Dictionary, w: float, d: float, wall := true, door := 1.0) -> Variant:
	for i in 260:
		var r := Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5)
		var c := Vector3(rng.randf_range(-0.5, 0.5) * (f.size.x - 0.7), 0.6, rng.randf_range(-0.5, 0.5) * (f.size.y - 0.7))
		if wall:                                 # back until something is behind it
			var steps := 0
			while steps < 40 and not _solid_at(c + r * Vector3(0, 0, -d * 0.5 - 0.08)):
				c -= r * Vector3(0, 0, 0.08)
				steps += 1
			if steps == 40 or not _solid_at(c + r * Vector3(-w * 0.4, 0, -d * 0.5 - 0.12)) or not _solid_at(c + r * Vector3(w * 0.4, 0, -d * 0.5 - 0.12)):
				continue
		if absf(c.x) > f.size.x * 0.5 - 0.2 or absf(c.z) > f.size.y * 0.5 - 0.2:
			continue
		var free := true
		for x in 7:
			for z in 7:
				free = free and not _solid_at(c + r * Vector3((x / 6.0 - 0.5) * w, 0, (z / 6.0 - 0.5) * d))
		for m in _marks + _doors + _gaps:
			var q := r.inverse() * (m - c)
			var more := door if m in _doors else 0.8 if m in _gaps else 0.35
			free = free and not (absf(q.x) < w * 0.5 + more and absf(q.z) < d * 0.5 + more)
		if free:
			_boxes.append([Transform3D(r, c).affine_inverse(), Vector3(w * 0.5, 1.0, d * 0.5)])
			return Transform3D(r, Vector3(c.x, FLOOR, c.z))
	return null


## Goes on building inside of `spot`, which _room() found.
func _at(f: Dictionary, spot: Transform3D) -> void:
	k.at = Transform3D(Basis(Vector3.UP, f.yaw), f.pos) * spot


# ---------------------------------------------------------------- things, on the floor of the spot

func _sheet(p: Vector3, size: Vector2, tint: Color, curl := 0.15) -> void:
	var r := Basis(Vector3.UP, rng.randf() * TAU)
	var c := p + Vector3.UP * rng.randf_range(0.016, 0.03)
	var lift := size.x * curl * rng.randf()
	k.polygon([c + r * Vector3(-size.x, 0, size.y) * 0.5, c + r * Vector3(size.x, lift * 2.0, size.y) * 0.5, c + r * Vector3(size.x, 0, -size.y) * 0.5, c + r * Vector3(-size.x, lift * 2.0, -size.y) * 0.5] as Array[Vector3],
			[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO] as Array[Vector2], "litter", tint, [1.0, 1.0, 1.0, 1.0], Vector3.UP, Vector3.RIGHT)


func _clothes(p: Vector3, reach: float, n: int) -> void:
	for i in n:
		var tint := CLOTH[rng.randi() % CLOTH.size()]
		var c := p + Vector3(rng.randf_range(-reach, reach), 0, rng.randf_range(-reach, reach))
		for j in 6:
			_sheet(c + Vector3(rng.randf_range(-0.13, 0.13), j * 0.012, rng.randf_range(-0.13, 0.13)), Vector2(rng.randf_range(0.14, 0.24), rng.randf_range(0.2, 0.34)), tint * rng.randf_range(0.7, 1.25), 0.45)


func _papers(p: Vector3, reach: float, n: int) -> void:
	for i in n:
		_sheet(p + Vector3(rng.randfn(0, 0.5) * reach, 0, rng.randfn(0, 0.5) * reach), Vector2(0.15, 0.21), PAPER[rng.randi() % 3], 0.12)


func _tins(p: Vector3, reach: float, n: int) -> void:
	for i in n:
		var c := p + Vector3(rng.randf_range(-reach, reach), 0, rng.randf_range(-reach, reach))
		var tint: Color = [Color(0.42, 0.42, 0.4), Color(0.4, 0.12, 0.08), Color(0.2, 0.3, 0.2), Color(0.45, 0.36, 0.14)][rng.randi() % 4]
		if rng.randf() < 0.6:
			k.pipe(c, c + Vector3.UP * 0.11, 0.038, "litter", tint, 8)
		else:
			var a := rng.randf() * TAU
			k.pipe(c + Vector3.UP * 0.038, c + Vector3(cos(a) * 0.11, 0.038, sin(a) * 0.11), 0.038, "litter", tint, 8)


func _suitcase(p: Vector3, yaw: float, tint: Color, open: bool) -> void:
	var r := Basis(Vector3.UP, yaw)
	if not open:
		parts._bag(p, yaw, tint, rng.randf_range(0.95, 1.2))
		return
	k.box(Vector3(0.66, 0.14, 0.46), p + Vector3.UP * 0.07, "plaster", tint, {"rot": r, "soft": true})
	k.box(Vector3(0.58, 0.02, 0.38), p + Vector3.UP * 0.145, "plaster", tint * 0.35, {"rot": r, "soft": true})
	k.box(Vector3(0.66, 0.05, 0.46), p + r * Vector3(0, 0.24, -0.33), "plaster", tint * 0.9, {"rot": r * Basis(Vector3.RIGHT, 1.25), "soft": true})
	_clothes(p + Vector3.UP * 0.15, 0.16, 2)
	_clothes(p + r * Vector3(0.1, 0, 0.45), 0.25, 2)


func _bucket(p: Vector3, water: bool) -> void:
	k.pipe(p, p + Vector3.UP * 0.27, 0.115, "metal", Color(0.4, 0.42, 0.44), 12, 0.15)
	k.pipe(p + Vector3.UP * 0.24, p + Vector3.UP * 0.241, 0.14, "plaster", Color(0.05, 0.06, 0.06) if water else Color(0.12, 0.05, 0.03), 12, 0.005)


func _blood(p: Vector3, size: float) -> void:
	k.stain(p + Vector3.UP * 0.018, Vector2.ONE * size, rng.randf() * TAU, rng.randi() % 4, RED)


func _brass(p: Vector3, reach: float, n: int) -> void:
	for i in n:
		var c := p + Vector3(rng.randfn(0, 0.5) * reach, 0.007, rng.randfn(0, 0.5) * reach)
		var a := rng.randf() * TAU
		k.pipe(c, c + Vector3(cos(a), 0, sin(a)) * 0.034, 0.0065, "litter", Color(0.55, 0.4, 0.12), 5)


## A chair on its back.
func _fallen_chair(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var tint := WOOD * 1.9
	k.box(Vector3(0.42, 0.04, 0.42), p + r * Vector3(0, 0.23, 0.45), "planks", tint, {"rot": r * Basis(Vector3.RIGHT, PI * 0.5), "soft": true})
	k.box(Vector3(0.42, 0.03, 0.46), p + r * Vector3(0, 0.03, 0.22), "planks", tint, {"rot": r, "soft": true})
	for x: float in [-0.18, 0.18]:
		for y: float in [0.05, 0.41]:
			k.box(Vector3(0.035, 0.035, 0.42), p + r * Vector3(x, y, 0.67), "planks", tint * 0.9, {"rot": r, "soft": true})


# ---------------------------------------------------------------- the tales; false when there was no room

## Ready to go, and then they didn't.
func _packed(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.9, 0.9, true, 0.75)
	if spot == null:
		return false
	_at(f, spot)
	_suitcase(Vector3(-0.6, 0, -0.2), 0.1, Color(0.24, 0.13, 0.08), false)
	_suitcase(Vector3(-0.1, 0, -0.26), -0.15, Color(0.1, 0.13, 0.2), false)
	_suitcase(Vector3(0.6, 0, 0.0), 0.2, Color(0.3, 0.1, 0.09), true)
	_clothes(Vector3(0.2, 0, 0.5), 0.5, 3)
	return true


## A pool, and a trail out of the nearest door.
func _dragged(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.3, 1.3, false, 0.6)
	if spot == null or _doors.is_empty():
		return false
	_at(f, Transform3D(Basis.IDENTITY, (spot as Transform3D).origin))
	_blood(Vector3.ZERO, 1.5)
	_blood(Vector3(0.3, 0, 0.2), 0.9)
	var from: Vector3 = spot.origin
	_doors.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(from) < b.distance_to(from))
	var way: Vector3 = (_doors[0] - from) * Vector3(1, 0, 1)
	var far := way.length()
	way = way.normalized()
	var x := 0.6
	while x < far:
		var p := way * x + way.cross(Vector3.UP) * sin(x * 1.7) * 0.12
		if not _solid_at(from + p + Vector3.UP * 0.5):
			k.stain(p + Vector3.UP * 0.018, Vector2(1.1, rng.randf_range(0.3, 0.5)), atan2(-way.z, way.x) + rng.randf_range(-0.12, 0.12), rng.randi() % 4, Color(RED, 0.9 - 0.35 * x / far))
		x += 0.62
	_sheet(Vector3(-0.5, 0, 0.3), Vector2(0.11, 0.28), Color(0.12, 0.1, 0.09), 0.5)         # one shoe
	return true


## Somebody was looked after here for a long time.
func _sickbed(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.9, 2.0)
	if spot == null:
		return false
	_at(f, spot)
	_bedroll(Vector3(-0.35, 0, 0.0), 0.0, Color(0.42, 0.4, 0.36))
	_blood(Vector3(-0.35, 0.1, -0.3), 0.55)
	_bucket(Vector3(0.45, 0, -0.55), false)
	for i in 5:
		_sheet(Vector3(0.4 + rng.randf_range(-0.2, 0.3), 0, 0.1 + rng.randf_range(-0.3, 0.6)), Vector2(0.24, 0.34), Color(0.55, 0.5, 0.46) if i % 2 else Color(0.32, 0.1, 0.08), 0.3)
	for i in 4:
		_bottle(Vector3(0.25 + i * 0.1, 0, -0.85), [Color(0.35, 0.16, 0.04), Color(0.55, 0.55, 0.52)][i % 2], 0.13)
	return true


## The table is still laid.
func _dinner(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.9, 1.7)
	if spot == null:
		return false
	_at(f, spot)
	_table(Vector3(-0.2, 0, -0.32), 0.0, Vector2(1.3, 0.75))
	for x: float in [-0.55, -0.1, 0.2]:
		k.pipe(Vector3(x, 0.77, -0.3), Vector3(x, 0.782, -0.3), 0.1, "plaster", Color(0.62, 0.6, 0.55), 12, 0.115)
		k.pipe(Vector3(x, 0.783, -0.3), Vector3(x, 0.79, -0.3), 0.07, "plaster", Color(0.08, 0.07, 0.03), 9, 0.04)
	parts._candle(Vector3(-0.33, 0.77, -0.52), 0.04)
	_bottle(Vector3(0.36, 0.77, -0.5))
	_fallen_chair(Vector3(0.55, 0, 0.15), 1.1)
	_fallen_chair(Vector3(-0.6, 0, 0.3), -0.3)
	return true


## Covered up, with candles. Somebody had time for that.
func _shroud(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 2.3, 1.2)
	if spot == null:
		return false
	_at(f, spot)
	k.prop("covered_body", Vector3(0, 0.0, -0.1), PI * 0.5, Color(0.8, 0.77, 0.7), Vector3.ZERO, "prop", 45.0)
	for x: float in [-1.0, -0.85, 0.9, 1.02]:
		parts._candle(Vector3(x, 0, 0.35 + rng.randf() * 0.15), rng.randf_range(0.03, 0.11))
	for i in 6:                                      # flowers, once
		var c := Vector3(rng.randf_range(-0.4, 0.4), 0.012, 0.5)
		k.pipe(c, c + Vector3(0.24, 0.01, rng.randf_range(-0.1, 0.1)), 0.005, "litter", Color(0.12, 0.13, 0.05), 3)
		_sheet(c, Vector2(0.06, 0.06), Color(0.3, 0.13, 0.12), 0.9)
	return true


## Rain comes in. The bucket was full long ago.
func _leak(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.6, 1.6, false)
	if spot == null:
		return false
	_at(f, spot)
	var wet := Color(0.02, 0.018, 0.013, 0.72)
	k.stain(Vector3(0, 0.018, 0), Vector2(2.1, 1.9), 0.4, 1, wet)
	k.stain(Vector3(0.4, 0.02, 0.3), Vector2(1.2, 1.3), 1.4, 2, wet)
	k.stain(Vector3(0, f.height - FLOOR - 0.012, 0), Vector2(1.9, 1.7), 0.9, 1, Color(0.1, 0.065, 0.03, 0.75), Basis(Vector3.RIGHT, PI))
	_bucket(Vector3(0.05, 0, 0.02), true)
	for i in 5:                                     # what came down from the ceiling
		k.box(Vector3(rng.randf_range(0.14, 0.4), 0.03, rng.randf_range(0.12, 0.3)), Vector3(rng.randf_range(-0.7, 0.7), 0.02, rng.randf_range(-0.7, 0.7)), "plaster", Color(0.55, 0.52, 0.45), {"rot": Basis(Vector3.UP, rng.randf() * 3.0), "soft": true})
	_noise("drip", Vector3(0.05, 0.25, 0.02))
	return true


## They turned the table over and shot at the door until there was nothing left to shoot.
func _stand(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.7, 1.5)
	if spot == null:
		return false
	_at(f, spot)
	k.box(Vector3(1.4, 0.8, 0.05), Vector3(0, 0.4, 0.45), "planks", WOOD * 2.0, {"rot": Basis(Vector3.RIGHT, 0.05), "soft": true})
	for x: float in [-0.6, 0.6]:
		for y: float in [0.1, 0.7]:
			k.box(Vector3(0.05, 0.05, 0.6), Vector3(x, y, 0.15), "planks", WOOD, {"soft": true})
	k.collide(Vector3(1.4, 0.8, 0.12), Vector3(0, 0.4, 0.45), &"wood")
	_brass(Vector3(0, 0, -0.1), 0.55, 26)
	k.box(Vector3(0.24, 0.13, 0.17), Vector3(-0.5, 0.065, -0.3), "painted", Color(0.2, 0.24, 0.13), {"soft": true})
	_blood(Vector3(0.4, 0, -0.2), 0.9)
	k.stain(Vector3(0.35, 1.0, -0.72), Vector2(0.9, 1.1), 0.3, 3, Color(RED, 0.8), Basis(Vector3.RIGHT, PI * 0.5))
	return true


## Boards, nails and scrape marks: they had shut themselves in, and then opened up again.
func _locked_in(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.9, 1.2, true, 0.5)
	if spot == null:
		return false
	_at(f, spot)
	k.box(Vector3(1.1, 1.75, 0.42), Vector3(-0.35, 0.875, -0.34), "planks", Color(0.85, 0.58, 0.38), {"rot": Basis(Vector3.UP, 0.12), "solid": true, "foot": 0.6})
	for i in 4:
		k.stain(Vector3(0.0 + i * 0.12, 0.018, 0.25), Vector2(0.12, 1.1), 0.2 + i * 0.04, i % 4, Color(0.3, 0.26, 0.2, 0.8))
	for i in 5:
		k.box(Vector3(rng.randf_range(0.8, 1.3), 0.03, 0.14), Vector3(0.3 + rng.randf_range(-0.3, 0.3), 0.02 + i * 0.028, 0.1 + rng.randf_range(-0.25, 0.3)), "planks", WOOD * rng.randf_range(1.1, 1.6), {"rot": Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), "soft": true})
	k.box(Vector3(0.03, 0.03, 0.3), Vector3(0.75, 0.02, 0.4), "planks", WOOD, {"rot": Basis(Vector3.UP, 0.7), "soft": true})       # hammer
	k.box(Vector3(0.11, 0.035, 0.035), Vector3(0.65, 0.025, 0.29), "metal", STEEL * 0.7, {"rot": Basis(Vector3.UP, 0.7), "soft": true})
	return true


## One chair, facing the door, and what was eaten and drunk in the meantime.
func _waited(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.5, 1.4, true)
	if spot == null:
		return false
	_at(f, spot)
	_lawn_chair(Vector3(0, 0, -0.1), PI, Color(0.2, 0.28, 0.22))
	k.collide(Vector3(0.5, 0.75, 0.5), Vector3(0, 0.38, -0.1), &"metal")
	_tins(Vector3(0.52, 0, 0.0), 0.2, 9)
	for i in 4:
		_bottle(Vector3(-0.42 - (i % 2) * 0.12, 0, -0.2 + i * 0.13))
	_sheet(Vector3(0, 0.4, -0.12), Vector2(0.4, 0.5), Color(0.2, 0.1, 0.08), 0.1)
	_papers(Vector3(0, 0, 0.45), 0.4, 3)
	return true


## Every drawer is out.
func _ransacked(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 2.0, 1.5, false, 0.5)
	if spot == null:
		spot = _room(f, 1.4, 1.1, false, 0.4)
	if spot == null:
		return false
	_at(f, spot)
	for i in 4:
		var c := Vector3((i - 1.5) * 0.45, 0, rng.randf_range(-0.4, 0.4))
		var r := Basis(Vector3.UP, rng.randf_range(-0.8, 0.8)) * (Basis(Vector3.BACK, PI) if i == 2 else Basis.IDENTITY)
		var up := 0.15 if i == 2 else 0.0
		var tint := WOOD * rng.randf_range(1.5, 2.2)
		k.box(Vector3(0.44, 0.015, 0.36), c + r * Vector3(0, 0.01, 0) + Vector3.UP * up, "planks", tint, {"rot": r, "soft": true})
		for q: Array in [[Vector3(0, 0.07, 0.18), Vector3(0.48, 0.15, 0.02)], [Vector3(0, 0.07, -0.18), Vector3(0.44, 0.13, 0.015)], [Vector3(-0.22, 0.07, 0), Vector3(0.015, 0.13, 0.36)], [Vector3(0.22, 0.07, 0), Vector3(0.015, 0.13, 0.36)]]:
			k.box(q[1], c + r * (q[0] as Vector3) + Vector3.UP * up, "planks", tint * 0.9, {"rot": r, "soft": true})
	_papers(Vector3.ZERO, 0.9, 12)
	_clothes(Vector3.ZERO, 0.7, 4)
	_tins(Vector3.ZERO, 0.8, 4)
	return true


## It burned in one corner and went out by itself.
func _burnt(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 1.6, 1.2)
	if spot == null:
		return false
	_at(f, spot)
	for i in 5:
		k.stain(Vector3(rng.randf_range(-0.2, 0.2), 0.018 + i * 0.002, rng.randf_range(-0.2, 0.2)), Vector2.ONE * rng.randf_range(1.8, 3.0), i * 1.3, i % 4, SOOT)
		k.stain(Vector3((i - 2) * 0.24, 0.7 + (i % 3) * 0.5, -0.585 + i * 0.003), Vector2(2.4 - (i % 3) * 0.5, 2.3), i * 0.7, i % 4, SOOT, Basis(Vector3.RIGHT, PI * 0.5))
	for i in 9:
		k.box(Vector3(rng.randf_range(0.25, 0.8), 0.05, 0.06), Vector3(rng.randf_range(-0.35, 0.35), 0.05 + i * 0.025, rng.randf_range(-0.3, 0.2)), "planks", Color(0.03, 0.028, 0.026) * rng.randf_range(0.8, 2.0),
				{"rot": Basis(Vector3.UP, rng.randf() * 3.0) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)), "soft": true})
	_papers(Vector3(0.4, 0, 0.4), 0.5, 4)
	return true


## Several slept here, close together, away from the door.
func _camp(f: Dictionary) -> bool:
	var spot: Variant = _room(f, 2.7, 2.1)
	var beds := 3
	if spot == null:
		spot = _room(f, 1.8, 2.0)
		beds = 2
	if spot == null:
		return false
	_at(f, spot)
	for i in beds:
		_bedroll(Vector3((i - (beds - 1) * 0.5) * 0.88, 0, rng.randf_range(-0.05, 0.05)), rng.randf_range(-0.08, 0.08), CLOTH[(i + 1) % 5] * 1.3)
	_tins(Vector3(0.0, 0, 0.98), 0.25, 5)
	parts._candle(Vector3(0.44, 0, -0.7), 0.03)
	parts._bag(Vector3(-(beds - 1) * 0.44 + 0.44, 0, -0.85), 0.2, Color(0.16, 0.2, 0.12), 0.8)
	return true


# ---------------------------------------------------------------- noises, see scenes/world/place_sounds.gd

func _noise(what: String, at: Vector3) -> void:
	k.marker("place_sound", at, l.markers).set_meta("sound", what)


func _sounds_of(f: Dictionary) -> void:
	k.at = Transform3D(Basis(Vector3.UP, f.yaw), f.pos)
	var c := Vector3(rng.randf_range(-0.3, 0.3) * f.size.x, f.height - 0.3, rng.randf_range(-0.3, 0.3) * f.size.y)
	if f.id in ["Flight", "Tail"] or (f.get("flat", false) and rng.randf() < 0.6):
		_noise("sheet", c * Vector3(1, 0, 1) + Vector3.UP * (f.height + 0.3))
	elif rng.randf() < 0.6:
		_noise("creak", c)


func _sounds_outside() -> void:
	k.at = Transform3D.IDENTITY
	var tubes: Array[Vector3] = []
	for m: Node in l.b.spots.get_children() + l.markers.get_children():
		if m.is_in_group("store_light") and tubes.all(func(p: Vector3) -> bool: return p.distance_to(m.position) > 9.0):
			tubes.append(m.position)
			_noise("hum", m.position)
	for f: Dictionary in l.b.footprints:            # where a flag used to be
		if String(f.id).begins_with("School") or String(f.id).begins_with("Police") or String(f.id).begins_with("FireStation"):
			_noise("rope", f.pos + Basis(Vector3.UP, f.yaw) * Vector3(f.size.x * 0.5 - 1.0, 0, f.size.y * 0.5 + 0.6) + Vector3.UP * (f.height + 1.0))
	for q: Array in [["rope", 112, 6.0, -46], ["tarp", 104, 2.5, -58], ["tarp", 188, 2.0, 40], ["tarp", 112, 2.2, 22], ["creak", 199, 16.0, 6], ["creak", 60, 6, -100], ["sheet", -10, 3.2, 90], ["sheet", 88, 3.2, -40], ["sheet", -92, 3.2, 20], ["sheet", 0, 3.2, -166],
			["creak", -40, 2.5, -186], ["creak", 30, 2.5, -186], ["sheet", 60, 2.5, -186], ["flies", 9, 0.5, 2.6], ["flies", 15, 0.5, 5.0], ["flies", -30, 0.6, 128], ["flies", 100, 0.6, 5], ["flies", -150, 0.6, -20]]:
		_noise(q[0], Vector3(q[1], q[2], q[3]))
