## The quarantine: walls that cut the town into nine sectors with one gate from each to the next, a
## shelter right behind every gate, and what lies about to be picked up or broken up.
## The rectangles themselves are in scenes/world/sector_map.gd.
extends RefCounted

const Places := preload("res://tools/town/places.gd")
const Areas := preload("res://scenes/world/sector_map.gd")
const HIGH := 3.4
const STEEL := Color(0.4, 0.41, 0.42)
const DARK := Color(0.12, 0.11, 0.1)
const RUST: Array[Color] = [Color(0.52, 0.47, 0.42), Color(0.44, 0.43, 0.41), Color(0.56, 0.46, 0.36), Color(0.38, 0.4, 0.4), Color(0.5, 0.5, 0.48)]
## Where the walls run. Gates cut themselves out.
const WALLS := [[-10, 48, -10, 200], [-200, 48, 200, 48], [146, -124, 146, 48], [-92, -76, -92, 48], [-200, -76, 146, -76], [-92, -27, 88, -27],
		[88, -76, 88, -20], [88, -20, 146, -20], [-200, -170, 146, -170], [146, -124, 200, -124], [146, -170, 146, -124]]
## Who had a spray can and something to say. By the wall that it is on, in turn.
const WORDS := ["DON'T RUN. THEY HEAR IT.", "NO MORE FOOD HERE\nWE LOOKED", "THEY CLOSED IT\nWITH US INSIDE", "QUIET = ALIVE", "IF BITTEN\nSAY SO", "MY WIFE IS NOT\nONE OF THEM", "STILL HERE  DAY 41",
		"SHE WAS STILL\nTALKING", "GOD CAN'T HEAR YOU\nTHEY CAN", "I ATE THE DOG\nI'M SORRY, PAL", "COUNT YOUR BULLETS\nKEEP ONE", "WHO DO WE TELL?", "DON'T OPEN FOR\nCRYING", "SECTOR SEALED\nSTATE GUARD"]

var l: RefCounted
var k: RefCounted
var parts: RefCounted
var rng := RandomNumberGenerator.new()
var _said := 0


func build(layout: RefCounted) -> void:
	l = layout
	k = layout.k
	parts = Places.new()
	parts.l = layout
	parts.k = layout.k
	rng.seed = 77
	_clear_markers()
	k.begin("Quarantine", Transform3D.IDENTITY)
	for w: Array in WALLS:
		_wall(Vector3(w[0], 0, w[1]), Vector3(w[2], 0, w[3]))
	_across_highway()
	for i in Areas.GATES.size():
		_gate(i, Areas.GATES[i])
	for i in Areas.SHELTERS.size():
		_shelter(i, Areas.SHELTERS[i])
	k.begin("Quarantine", Transform3D.IDENTITY)
	_places()


## Where the campaign goes, besides the pages that lie in the buildings.
func _places() -> void:
	k.marker("story_yard", Vector3(-162, 0.1, 71), l.markers)
	var pad := _marked("extraction_radio")
	k.marker("story_strip", pad, l.markers)
	k.marker("story_power", _marked("job_power"), l.markers)
	k.marker("story_platform", Vector3(-12.5, 0.05, -181.8), l.markers)
	k.marker("story_engine", Vector3(14.6, 0.1, -182.6), l.markers)
	k.marker("story_motel", _marked("note_motel"), l.markers)
	# The kitchen table of the last house on Elm Street: two cups, and a scarf on the back of the chair
	var table: Marker3D = null
	for m: Node in l.markers.get_children():
		if m.is_in_group("breakable") and m.get_meta("kind") == &"table" and m.position.distance_to(Vector3(-63, 0, -36.5)) < 7.0 and m.has_meta("size") and m.get_meta("size").z == m.get_meta("size").x:
			table = m
	table.set_meta("fixed", true)
	k.marker("story_home", table.position + Vector3(0, table.get_meta("size").y + 0.02, 0), l.markers)
	for s: float in [-1.0, 1.0]:
		k.pipe(table.position + Vector3(s * 0.28, 0.77, 0.2), table.position + Vector3(s * 0.28, 0.87, 0.2), 0.04, "plaster", Color(0.75, 0.72, 0.66), 9)
	# Under the pear tree
	var grave := Vector3(-68.5, 0, -29.6)
	k.box(Vector3(0.9, 0.22, 2.0), grave + Vector3.UP * 0.08, "plaster", Color(0.15, 0.1, 0.065))
	k.box(Vector3(0.08, 1.0, 0.08), grave + Vector3(0, 0.5, -1.15), "planks", Color(0.6, 0.5, 0.4))
	k.box(Vector3(0.6, 0.08, 0.06), grave + Vector3(0, 0.75, -1.15), "planks", Color(0.6, 0.5, 0.4))
	parts._text("WALT", grave + Vector3(0, 0.75, -1.11), 0.0, 0.1, Color(0.1, 0.08, 0.07), 14.0)
	for m: Node in l.markers.get_children():          # pages on a table: it can't be broken from under them
		if m.is_in_group("breakable") and m.get_meta("kind") == &"table" and l.markers.get_children().any(func(o: Node) -> bool: return o.get_groups().any(func(g: StringName) -> bool: return g.begins_with("story_") or g.begins_with("note_")) and Vector2(o.position.x - m.position.x, o.position.z - m.position.z).length() < 1.2):
			m.set_meta("fixed", true)


func _marked(group: String) -> Vector3:
	for m: Node in l.markers.get_children():
		if m.is_in_group(group):
			return m.position
	push_error("no " + group)
	return Vector3.ZERO


## Nothing may turn up inside a wall or a shelter.
func _clear_markers() -> void:
	for m: Node in l.markers.get_children():
		if not ["zombie_spawn", "zombie_lurk", "loot_spawn"].any(func(g: String) -> bool: return m.is_in_group(g)):
			continue
		var at := Vector2(m.position.x, m.position.z)
		var bad := false
		for w: Array in WALLS:
			bad = bad or Geometry2D.get_closest_point_to_segment(at, Vector2(w[0], w[1]), Vector2(w[2], w[3])).distance_to(at) < 1.3
		for s: Array in Areas.SHELTERS:
			bad = bad or at.distance_to(Vector2(s[0], s[1])) < 6.0
		if bad:
			m.free()
	for m: Node in k.root.get_children():
		if m.is_in_group("player_spawn"):
			var first: Array = Areas.SHELTERS[0]
			m.position = Vector3(first[0], 0.1, first[1])
			m.rotation.y = deg_to_rad(first[2]) + PI


# ---------------------------------------------------------------- walls

func _wall(a: Vector3, z: Vector3) -> void:
	var dir := (z - a).normalized()
	var gaps: Array = []
	for g: Array in Areas.GATES:
		var p := Vector3(g[0], 0, g[1])
		var along := (p - a).dot(dir)
		if (a + dir * along).distance_to(p) < 0.1 and along > 0.0 and along < a.distance_to(z):
			gaps.append(along)
	gaps.sort()
	var from := 0.0
	for g: float in gaps + [a.distance_to(z) + Areas.GATE_WIDTH * 0.5]:
		_run(a + dir * from, a + dir * (g - Areas.GATE_WIDTH * 0.5))
		from = g + Areas.GATE_WIDTH * 0.5


## The wall along x = -10 goes on up on the highway.
func _across_highway() -> void:
	const DECK := 5.8
	for i in 4:
		var c := Vector3(-10, DECK, 178.0 + (i - 1.5) * 2.45)
		k.box(Vector3(0.6, 0.85, 2.4), c + Vector3.UP * 0.42, "concrete", Color(0.7, 0.69, 0.66) * rng.randf_range(0.85, 1.0))
		k.box(Vector3(0.07, HIGH - 0.85, 2.43), c + Vector3.UP * (HIGH + 0.85) * 0.5, "corrugated", RUST[i], {"skip": ["y-"]})
	k.collide(Vector3(0.6, HIGH, 9.8), Vector3(-10, DECK + HIGH * 0.5, 178.0), &"metal")


func _run(a: Vector3, z: Vector3) -> void:
	var length := a.distance_to(z)
	if length < 0.5:
		return
	var dir := (z - a) / length
	var r := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	var side := r * Vector3.BACK
	var mid := (a + z) * 0.5
	_check(a, z)
	var n := maxi(1, roundi(length / 4.0))
	var step := length / n
	for i in n:
		var c := a + dir * (i + 0.5) * step
		var tint := RUST[rng.randi() % RUST.size()] * rng.randf_range(0.85, 1.1)
		k.box(Vector3(step - 0.04, 0.85, 0.6), c + Vector3.UP * 0.42, "concrete", Color(0.72, 0.71, 0.68) * rng.randf_range(0.85, 1.0), {"rot": r, "foot": 0.5})
		k.box(Vector3(step - 0.02, HIGH - 0.85, 0.07), c + Vector3.UP * (HIGH + 0.85) * 0.5, "corrugated", tint, {"rot": r, "skip": ["y-"]})
		k.box(Vector3(0.14, HIGH + 0.1, 0.2), a + dir * i * step + Vector3.UP * (HIGH + 0.1) * 0.5, "painted", STEEL * 0.8, {"rot": r, "skip": ["y-"]})
		if i % 2 == 0:          # wire on arms, leaning to one side
			for s: float in [0.16, 0.38]:
				k.pipe(a + dir * i * step + side * s + Vector3.UP * (HIGH + s), a + dir * minf((i + 2) * step, length) + side * s + Vector3.UP * (HIGH + s), 0.012, "painted", DARK * 2.0, 3)
			k.box(Vector3(0.05, 0.62, 0.05), a + dir * i * step + side * 0.2 + Vector3.UP * (HIGH + 0.22), "painted", STEEL * 0.7, {"rot": r * Basis(Vector3.RIGHT, 0.78)})
	k.collide(Vector3(length, HIGH, 0.6), mid + Vector3.UP * HIGH * 0.5, &"metal", r)
	k.collide(Vector3(length, 9.0, 0.3), mid + Vector3.UP * (HIGH + 4.5), &"metal", r, true)       # nobody climbs over
	if absf(dir.x) > 0.5:
		k.occlude(Vector3(length, HIGH - 0.1, 0.2), mid + Vector3.UP * HIGH * 0.5)
	else:
		k.occlude(Vector3(0.2, HIGH - 0.1, length), mid + Vector3.UP * HIGH * 0.5)
	l.areas.append({"pos": mid, "yaw": 0.0, "size": Vector2(length, 1.4) if absf(dir.x) > 0.5 else Vector2(1.4, length), "kind": "mud"})
	var spots := floori(length / 26.0)
	for i in spots:
		var c := a + dir * (i + 0.5 + rng.randf_range(-0.2, 0.2)) * length / spots
		var flip := -1.0 if (i + _said) % 2 else 1.0
		parts._text(WORDS[_said % WORDS.size()], c + side * flip * 0.06 + Vector3.UP * rng.randf_range(1.75, 2.2), r.get_euler().y + (0.0 if flip > 0 else PI), 0.42,
				[Places.SPRAY_WHITE, Places.SPRAY_RED, Color(0.09, 0.08, 0.08)][rng.randi() % 3], 34.0, rng.randf_range(-0.05, 0.05))
		_said += 1


## Says what a wall would cut through.
func _check(a: Vector3, z: Vector3) -> void:
	var strip := AABB(a, Vector3.ZERO).expand(z).grow(0.25)
	var hit := {}
	for body: Node in k._bodies.values():
		if body.name.begins_with("Quarantine"):
			continue
		for cs: Node in body.get_children():
			var size: Vector3 = (cs as CollisionShape3D).shape.size
			var box: AABB = cs.transform * AABB(-size * 0.5, size)
			if size.y > 0.3 and box.position.y < 2.0 and box.intersects(strip):
				var id := String(body.name)
				hit[id] = hit.get(id, 0) + 1
				if size.y > 1.2 or id != "Street_wood":
					hit[id + " at"] = box.get_center().snapped(Vector3.ONE)
	if not hit.is_empty():
		print("wall %s - %s crosses %s" % [a, z, hit])


## Posts and a beam; the doors themselves move, see SectorGate.
func _gate(i: int, g: Array) -> void:
	var r := Basis(Vector3.UP, deg_to_rad(g[2]))
	var at := Vector3(g[0], 0, g[1])
	var half := Areas.GATE_WIDTH * 0.5
	k.begin("Quarantine", Transform3D(r, at))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.7, 5.2, 0.9), Vector3(s * (half + 0.05), 2.6, 0), "concrete", Color(0.66, 0.65, 0.62), {"solid": true, "foot": 0.5})
		for y in 6:
			k.box(Vector3(0.72, 0.2, 0.92), Vector3(s * (half + 0.05), 0.5 + y * 0.4, 0), "painted", Color(0.62, 0.48, 0.1) if y % 2 else DARK)
	k.box(Vector3(half * 2.0 + 1.4, 0.7, 0.5), Vector3(0, 4.75, 0), "painted", Color(0.24, 0.27, 0.22))
	k.collide(Vector3(half * 2.0 + 1.4, 8.0, 0.5), Vector3(0, 8.4, 0), &"metal", Basis.IDENTITY, true)
	var turn := deg_to_rad(g[2])
	parts._text("SECTOR %d   %s" % [i + 2, Areas.NAMES[i + 1].to_upper()], at + r * Vector3(0, 4.75, -0.27), turn + PI, 0.42, Color(0.85, 0.8, 0.6), 70.0)
	parts._text("SECTOR %d   %s" % [i + 1, Areas.NAMES[i].to_upper()], at + r * Vector3(0, 4.75, 0.27), turn, 0.42, Color(0.85, 0.8, 0.6), 70.0)
	k.box(Vector3(0.5, 0.9, 0.3), Vector3(half + 0.05, 1.2, -0.6), "painted", Color(0.4, 0.12, 0.08), {"solid": true})
	k.pipe(Vector3(half + 0.05, 1.65, -0.6), Vector3(half + 0.05, 4.4, -0.4), 0.03, "metal", DARK, 6)
	var m: Marker3D = k.marker("sector_gate", Vector3(0, 0, 0), l.markers)
	m.basis = r
	m.set_meta("index", i)
	l.areas.append({"pos": at, "yaw": 0.0, "size": Vector2(11, 7) if absf(r.z.z) > 0.5 else Vector2(7, 11), "kind": "dirt"})
	l.no_spawn.append(Rect2(at.x - 6, at.z - 6, 12, 12))


# ---------------------------------------------------------------- shelters

## One room of concrete with a steel door: 5.2 x 4.2 m, the door in the +Z wall. See Shelter for what is in it.
func _shelter(i: int, s: Array) -> void:
	var at := Vector3(s[0], 0, s[1])
	var r := Basis(Vector3.UP, deg_to_rad(s[2]))
	k.begin("Shelter%d" % (i + 1), Transform3D(r, at))
	var grey := Color(0.7, 0.69, 0.66)
	var w := 5.2
	var d := 4.2
	var h := 2.5
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(0.24, h, d), Vector3(x * (w * 0.5 - 0.12), h * 0.5, 0), "concrete", grey, {"solid": true, "foot": 0.5})
	k.box(Vector3(w - 0.48, h, 0.24), Vector3(0, h * 0.5, -d * 0.5 + 0.12), "concrete", grey, {"solid": true, "foot": 0.5})
	# Front: door from x = -1.7 to -0.6
	k.box(Vector3(0.66, h, 0.24), Vector3(-2.03, h * 0.5, d * 0.5 - 0.12), "concrete", grey, {"solid": true, "foot": 0.5})
	k.box(Vector3(2.96, h, 0.24), Vector3(0.88, h * 0.5, d * 0.5 - 0.12), "concrete", grey, {"solid": true, "foot": 0.5})
	k.box(Vector3(1.1, h - 2.1, 0.24), Vector3(-1.15, (h + 2.1) * 0.5, d * 0.5 - 0.12), "concrete", grey, {"solid": true})
	k.box(Vector3(w - 0.1, 0.04, d - 0.1), Vector3(0, 0.005, 0), "planks", Color(0.7, 0.66, 0.6), {"skip": ["y-"]})
	k.box(Vector3(w + 0.4, 0.2, d + 0.5), Vector3(0, h + 0.1, 0), "corrugated", RUST[i % RUST.size()], {"solid": true, "overhead": true})
	for x in 4:                    # sandbags on the roof hold it down
		k.box(Vector3(0.6, 0.18, 0.35), Vector3(-1.9 + x * 1.25, h + 0.28, 1.6 - (x % 2) * 0.9), "plaster", Color(0.44, 0.39, 0.28), {"rot": Basis(Vector3.UP, x * 0.4)})
	k.pipe(Vector3(-2.0, h, -1.6), Vector3(-2.0, h + 1.3, -1.6), 0.07, "metal", DARK, 8)
	# A shelf with what is left of other people
	k.box(Vector3(1.3, 0.04, 0.3), Vector3(0.3, 1.5, -d * 0.5 + 0.4), "planks", Color(0.8, 0.7, 0.6))
	for q in 5:
		k.pipe(Vector3(-0.2 + q * 0.24, 1.52, -1.72), Vector3(-0.2 + q * 0.24, 1.52 + 0.08 + (q * 7 % 3) * 0.03, -1.72), 0.035, "metal", RUST[q] * 0.9, 7)
	k.container("medbox", Vector3(1.0, 0, -1.65), 0.0)
	var out := at + r * Vector3(0.9, 1.75, d * 0.5 + 0.03)
	parts._text(Areas.SHELTER_WORDS[i], out, r.get_euler().y, 0.24, Places.SPRAY_WHITE, 30.0, 0.03)
	parts._light(at + r * Vector3(0.4, 2.1, 0.0), Color(1.0, 0.68, 0.38), 1.0, 5.5)
	parts._light(at + r * Vector3(-1.15, 2.35, d * 0.5 + 0.5), Color(1.0, 0.6, 0.3), 0.6, 5.0, true)
	var m: Marker3D = k.marker("shelter", Vector3.ZERO, l.markers)
	m.basis = r
	m.set_meta("index", i)
	var page: Marker3D = k.marker("story_shelter_%d" % (i + 1), Vector3(1.9, 0.84, -0.4), l.markers)
	page.basis = r * Basis(Vector3.UP, -1.2)
	l.b.footprints.append({"id": "Shelter%d" % (i + 1), "pos": at, "yaw": deg_to_rad(s[2]), "size": Vector2(w, d), "height": h, "wood": true, "flat": true})
	l.no_spawn.append(Rect2(at.x - 5, at.z - 5, 10, 10))
	_check_hut(at)


func _check_hut(at: Vector3) -> void:
	var room := AABB(at - Vector3(2.4, 0, 2.4), Vector3(4.8, 2.5, 4.8))
	for body: Node in k._bodies.values():
		if body.name.begins_with("Shelter"):
			continue
		for cs: Node in body.get_children():
			var size: Vector3 = (cs as CollisionShape3D).shape.size
			var box: AABB = cs.transform * AABB(-size * 0.5, size)
			if size.y > 0.3 and box.position.y < 2.0 and box.intersects(room):
				print("shelter at %s: %s stands in it at %s" % [at, body.name, box.get_center()])


# ---------------------------------------------------------------- to be broken up or picked up

## After the forest is planted. Bushes, branches and stones in the open, pallets and junk along the walls of houses, but not in front.
func scatter(land: RefCounted) -> void:
	k.begin("Scatter", Transform3D.IDENTITY)
	var solid: Array[AABB] = []
	for body: Node in k._bodies.values():
		if body.name.begins_with("Ground"):
			continue
		for cs: Node in body.get_children():
			var shape := (cs as CollisionShape3D).shape
			var size: Vector3 = shape.size if shape is BoxShape3D else (Vector3(shape.radius * 2.0, shape.height, shape.radius * 2.0) if shape is CylinderShape3D else Vector3.ZERO)
			var box: AABB = cs.transform * AABB(-size * 0.5, size)
			if size.y > 0.25 and box.position.y < 1.0 and box.size.x < 60.0:
				solid.append(box.grow(0.5))
	var placed: Array[Vector3] = []
	for what: Array in [[&"log", 62, 9.0], [&"herbs", 46, 12.0], [&"hips", 40, 14.0], [&"stones", 44, 11.0]]:
		_sow(what[0], what[1], what[2], placed, solid, func() -> Vector3:
			var p := Vector3(rng.randf_range(-190, 190), 0, rng.randf_range(-186, 190))
			return Vector3.INF if land._blocked(p.x, p.z) else p)
	for what: Array in [[&"pallet", 34, 8.0], [&"junk", 44, 7.0]]:
		_sow(what[0], what[1], what[2], placed, solid, func() -> Vector3:
			var f: Dictionary = l.b.footprints[rng.randi() % l.b.footprints.size()]
			var side := rng.randi() % 4
			var h: Vector2 = f.size * 0.5
			var p := Vector3(rng.randf_range(-h.x, h.x), 0, (h.y + 1.3) * -1) if side < 2 else Vector3((h.x + 1.3) * (1 if side == 2 else -1), 0, rng.randf_range(-h.y, h.y))
			return f.pos + Basis(Vector3.UP, f.yaw) * p)
	print("scattered %d things" % placed.size())


func _sow(kind: StringName, count: int, apart: float, placed: Array[Vector3], solid: Array[AABB], find: Callable) -> void:
	for i in count * 14:
		if count <= 0:
			return
		var p: Vector3 = find.call()
		if not p.is_finite() or absf(p.x) > 193 or absf(p.z) > 193 or placed.any(func(o: Vector3) -> bool: return o.distance_to(p) < apart):
			continue
		if solid.any(func(b: AABB) -> bool: return p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z):
			continue
		placed.append(p)
		count -= 1
		k.breakable(kind, p, rng.randf() * TAU, l.markers)
