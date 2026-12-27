## The wall: ninety-six metres of concrete around the whole town, the tower that goes up against it, with the scaffolding on the inside. Then the
## fences that cut the town into nine parts with one gate from each to the next, a shelter in each, and what
## lies about to be picked up or broken up.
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
const WORDS := ["DON'T RUN. THEY HEAR IT.", "NO MORE FOOD HERE\nWE LOOKED", "IT'S FOUR O'CLOCK\nASK ME AGAIN", "QUIET = ALIVE", "IF BITTEN\nSAY SO", "WHO BRICKED UP\nMY KITCHEN", "DAY 41\nDAY 41\nDAY 41",
		"IT KNOWS\nMY NAME", "DON'T LOOK AT\nTHE FACE", "THAT'S MY HANDWRITING\nI DIDN'T WRITE THAT", "COUNT YOUR BULLETS\nKEEP ONE", "WHO DO WE TELL?", "PAY THE SHELF", "THE BOXES ARE\nNOT FOR US"]
## On the big wall itself, all the way around.
const ON_THE_WALL := ["THIS WASN'T HERE\nYESTERDAY", "HELLO?\nHELLO?", "THE SCAFFOLD IS\nON OUR SIDE", "I HEARD A CAR", "I HEARD A DOG", "WHO POURED THIS", "MY OWN BOOT PRINT\nIN THE CONCRETE", "46 LADDERS"]
## Where scaffolding still stands: place along the wall, and which side of town (0 north, 1 south, 2 west, 3 east).
const SCAFFOLDS := [[-120, 0], [-44, 0], [96, 0], [160, 0], [-150, 1], [-70, 1], [64, 1], [130, 1], [-150, 2], [-30, 2], [40, 2], [110, 2], [-100, 3], [-30, 3], [30, 3], [120, 3]]
## By the crew, on the back wall of the hardware store: name, x, height, size, tilt.
const NAMES := [["RICK", -3.4, 1.95, 0.2, 0.02], ["TDOG", -1.5, 2.2, 0.27, -0.05], ["AFFY", 0.2, 1.6, 0.19, 0.08], ["Big Bunny Bar", -5.2, 2.35, 0.17, 0.03], ["This Old Man", -4.9, 1.05, 0.12, 0.0], ["BD", 1.5, 0.95, 0.3, 0.0],
		["lapper", -1.9, 0.72, 0.1, 0.0], ["ZAMLZ", 1.2, 2.3, 0.2, 0.12], ["JUICY", -6.4, 1.6, 0.24, -0.1], ["Gob", -0.2, 0.75, 0.16, 0.04], ["BIG MOIST", -3.2, 1.35, 0.2, -0.03]]
const STORE := Vector3(-46, 0, -14.3)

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
	k.begin("Bigwall", Transform3D.IDENTITY)
	_big_wall()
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
	k.marker("story_strip", _marked("extraction_radio"), l.markers)
	k.marker("story_power", _marked("job_power"), l.markers)
	k.marker("story_crate", Vector3(-31.0, 0.1, 9.0), l.markers)              # the lot in front of the gas station
	k.marker("story_street", Vector3(2.0, 0.1, -2.0), l.markers)
	_hardware_store()
	_way_over(30.0)
	_tower()
	k.begin("Quarantine", Transform3D.IDENTITY)
	k.marker("story_motel", _marked("note_motel"), l.markers)
	# The kitchen table of the last house on Elm Street, laid for two
	var table: Marker3D = null
	for m: Node in l.markers.get_children():
		if m.is_in_group("breakable") and m.get_meta("kind") == &"table" and m.position.distance_to(Vector3(-63, 0, -36.5)) < 7.0 and m.has_meta("size") and m.get_meta("size").z == m.get_meta("size").x:
			table = m
	table.set_meta("fixed", true)
	k.marker("story_home", table.position + Vector3(0, table.get_meta("size").y + 0.02, 0), l.markers)
	for s: float in [-1.0, 1.0]:
		k.pipe(table.position + Vector3(s * 0.28, 0.77, 0.2), table.position + Vector3(s * 0.28, 0.87, 0.2), 0.04, "plaster", Color(0.75, 0.72, 0.66), 9)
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


# ---------------------------------------------------------------- the wall

## Ninety-six metres of it, poured in panels (see wall.gdshader), with a buttress every forty metres and a lip along the
## top that hides whatever is up there. Seen from everywhere, so it is kept out of the chunks.
func _big_wall() -> void:
	const GREY := Color(0.66, 0.65, 0.63)
	var h := Areas.WALL_HEIGHT
	k.layer = "big_wall"
	for side in 4:
		var r := Basis(Vector3.UP, [0.0, PI, PI * 0.5, -PI * 0.5][side])             # +Z looks into town
		var foot := r * Vector3(0, 0, -Areas.WALL)                                     # the face
		for i in 4:
			k.layer_number = side * 4 + i
			var x := (i - 1.5) * Areas.WALL * 0.5
			var long := Areas.WALL * 0.5
			k.box(Vector3(long, h, 0.6), foot + r * Vector3(x, h * 0.5, -0.3), "bigwall", GREY, {"rot": r, "skip": ["z-", "y-", "y+", "x-", "x+"]})
			for ledge in [24.0, 48.0, 72.0]:         # where they stopped for the night
				k.box(Vector3(long, 0.5, 0.5), foot + r * Vector3(x, ledge, 0.2), "bigwall", GREY * 0.8, {"rot": r, "skip": ["z-", "x-", "x+"]})
			k.box(Vector3(long, 3.2, 2.7), foot + r * Vector3(x, h - 1.6, 1.3 if side != 3 or i < 1 or i > 2 else -1.5), "bigwall", GREY * 0.86, {"rot": r, "skip": ["z-", "x-", "x+"]})
			if side == 3 and (i == 1 or i == 2):      # the lip is broken away over the tower
				var s := -1.0 if i == 1 else 1.0
				k.box(Vector3(long - 9.0, 3.2, 2.7), foot + r * Vector3(s * (9.0 + (long - 9.0) * 0.5), h - 1.6, 1.3), "bigwall", GREY * 0.86, {"rot": r, "skip": ["z-"]})
				for q in 9:
					var from := foot + r * Vector3(s * rng.randf_range(8.0, 9.2), h - rng.randf_range(0.3, 2.9), 0.7)
					k.pipe(from, from + r * Vector3(-s * rng.randf_range(0.5, 1.8), rng.randf_range(-0.7, 0.3), rng.randf_range(-0.3, 0.4)), 0.035, "metal", Color(0.36, 0.2, 0.12), 4)
		for i in 10:
			var x := -180.0 + i * 40.0
			k.layer_number = side * 4 + clampi(i * 4 / 10, 0, 3)
			k.box(Vector3(3.4, h - 3.2, 2.2), foot + r * Vector3(x, (h - 3.2) * 0.5, 1.1), "bigwall", GREY * rng.randf_range(0.84, 0.95), {"rot": r, "skip": ["z-", "y-", "y+"], "foot": 0.6})
			k.box(Vector3(5.2, 16.0, 2.9), foot + r * Vector3(x, 8.0, 1.45), "bigwall", GREY * rng.randf_range(0.76, 0.86), {"rot": r, "skip": ["z-", "y-"], "foot": 0.6, "solid": true})
			for lamp in 3:                            # floodlights that never came on
				k.box(Vector3(0.8, 0.6, 0.35), foot + r * Vector3(x - 1.2 + lamp * 1.2, h + 0.5, 2.4), "metal", DARK * 1.4, {"rot": r * Basis(Vector3.RIGHT, 0.5)})
			parts._text("%02d" % (side * 10 + i + 1), foot + r * Vector3(x, 20.0, 2.24), r.get_euler().y, 2.6, Color(0.1, 0.1, 0.1, 0.8), 330.0)
		for i in 9:
			var x := -160.0 + i * 40.0 + rng.randf_range(-9, 9)
			parts._text(ON_THE_WALL[(i * 3 + side * 5) % ON_THE_WALL.size()], foot + r * Vector3(x, rng.randf_range(1.8, 2.3), 0.04), r.get_euler().y, rng.randf_range(0.45, 0.7), [Places.SPRAY_WHITE, Places.SPRAY_RED, Color(0.09, 0.08, 0.08)][rng.randi() % 3], 55.0, rng.randf_range(-0.05, 0.05))
		_crown(side, r, foot)
		var slab := MeshInstance3D.new()              # what throws the shadow
		slab.name = "WallShade"
		slab.mesh = BoxMesh.new()
		(slab.mesh as BoxMesh).size = Vector3(Areas.WALL * 2.0 + 12.0, h, 4.0)
		slab.transform = Transform3D(r, foot + r * Vector3(0, h * 0.5, -2.2))
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		k.add(k.visuals, slab)
		k.occlude(Vector3(Areas.WALL * 2.0, h, 0.4) if side < 2 else Vector3(0.4, h, Areas.WALL * 2.0), foot + r * Vector3(0, h * 0.5, -1.0))
	k.layer = ""
	for s: Array in SCAFFOLDS:
		var r := Basis(Vector3.UP, [0.0, PI, PI * 0.5, -PI * 0.5][s[1]])
		_scaffold(Transform3D(r, r * Vector3(s[0], 0, -(Areas.WALL - 0.45))), 3, rng.randi_range(1, 3), true)


## What stands on top: the heads of the buttresses, watchtowers nobody sits in, a rail, and bare iron where the lip
## has crumbled. Far too high to touch, so none of it is solid. Has its own dice.
func _crown(side: int, r: Basis, foot: Vector3) -> void:
	const GREY := Color(0.62, 0.61, 0.59)
	var dice := RandomNumberGenerator.new()
	dice.seed = 960 + side
	var h := Areas.WALL_HEIGHT
	var part := func(x: float) -> void: k.layer_number = side * 4 + clampi(floori((x + Areas.WALL) / (Areas.WALL * 0.5)), 0, 3)
	for i in 10:
		var x := -180.0 + i * 40.0
		part.call(x)
		k.box(Vector3(4.2, 2.6, 3.4), foot + r * Vector3(x, h + 0.9, 0.9), "bigwall", GREY * dice.randf_range(0.9, 1.05), {"rot": r, "skip": ["y-"]})
		k.box(Vector3(4.8, 0.4, 4.0), foot + r * Vector3(x, h + 2.4, 0.9), "bigwall", GREY * 0.8, {"rot": r})
	for x: float in [-140.0, -60.0, 60.0, 140.0]:
		part.call(x)
		var at := foot + r * Vector3(x + dice.randf_range(-6, 6), h, -1.4)
		var steel := Color(0.34, 0.35, 0.35)
		for sx: float in [-1.7, 1.7]:
			for sz: float in [-1.7, 1.7]:
				k.pipe(at + r * Vector3(sx, 0, sz), at + r * Vector3(sx * 0.92, 5.2, sz * 0.92), 0.14, "metal", steel, 6)
		for s: float in [-1.0, 1.0]:
			k.pipe(at + r * Vector3(-1.7 * s, 0.4, 1.7), at + r * Vector3(1.6 * s, 4.9, 1.6), 0.07, "metal", steel * 0.9, 5)
		k.box(Vector3(5.0, 0.3, 5.0), at + r * Vector3(0, 5.3, 0), "metal", steel * 0.8, {"rot": r})
		k.box(Vector3(4.0, 1.2, 4.0), at + r * Vector3(0, 6.0, 0), "metal", Color(0.42, 0.43, 0.41), {"rot": r})
		k.box(Vector3(3.8, 1.2, 3.8), at + r * Vector3(0, 7.2, 0), "metal", Color(0.05, 0.06, 0.065), {"rot": r})
		for sx: float in [-1.9, 1.9]:
			for sz: float in [-1.9, 1.9]:
				k.pipe(at + r * Vector3(sx, 6.6, sz), at + r * Vector3(sx, 7.8, sz), 0.08, "metal", steel, 5)
		k.box(Vector3(5.2, 0.35, 5.2), at + r * Vector3(0, 7.95, 0), "metal", Color(0.36, 0.36, 0.35), {"rot": r})
		k.pipe(at + r * Vector3(1.2, 8.1, 0.6), at + r * Vector3(1.2, 12.2, 0.6), 0.05, "metal", steel, 5)
		for s: float in [-2.45, 2.45]:                # rail
			k.pipe(at + r * Vector3(-2.45, 6.4, s), at + r * Vector3(2.45, 6.4, s), 0.04, "metal", steel, 4)
			k.pipe(at + r * Vector3(s, 6.4, -2.45), at + r * Vector3(s, 6.4, 2.45), 0.04, "metal", steel, 4)
	for i in 14:                                      # iron where the lip has crumbled
		var x := dice.randf_range(-190, 190)
		if side == 3 and absf(x) < 24.0:
			continue
		part.call(x)
		for q in dice.randi_range(4, 8):
			var from := foot + r * Vector3(x + dice.randf_range(-1.6, 1.6), h - dice.randf_range(0.0, 0.5), dice.randf_range(0.4, 2.5))
			k.pipe(from, from + r * Vector3(dice.randf_range(-0.4, 0.4), dice.randf_range(0.6, 1.7), dice.randf_range(-0.2, 0.5)), 0.04, "metal", Color(0.36, 0.2, 0.12), 4)


# ---------------------------------------------------------------- the tower

## What the players build over the whole game: eight stages of twelve metres, each saved in two halves that
## stay hidden until they are built (see Tower). A stair goes up inside, two flights to a half.
func _tower() -> void:
	var r := Basis(Vector3.UP, -PI * 0.5)
	var at := Transform3D(r, Areas.TOWER)               # +Z looks back down Main Street, x runs along the wall
	k.begin("TowerFoot", at)
	k.ground(Vector2(17, 11), Vector3(0, 0.02, 5.2), "concrete", Color(0.6, 0.59, 0.56))
	parts._text("UP", at * Vector3(-3.4, 3.6, 0.12), r.get_euler().y, 3.0, Color(0.4, 0.39, 0.36), 90.0, 0.04)      # faded: bright letters hang in front of a wall the haze hides
	parts._text("BUILD IT HIGHER\nTHAN LAST TIME", at * Vector3(4.3, 2.6, 0.12), r.get_euler().y, 0.6, Places.SPRAY_RED, 90.0, -0.03)
	for i in 7:                                          # marks of where the others stood
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.28, 0.12, 0.28), Vector3(-5.4 + i * 1.7 + rng.randf_range(-0.2, 0.2), 0.05, 2.4 + s * 2.0), "planks", Color(0.4, 0.32, 0.25) * rng.randf_range(0.6, 1.0), {"rot": Basis(Vector3.UP, rng.randf())})
	k.marker("tower_site", Vector3(0, 0.1, 6.6), l.markers)
	k.marker("story_top", Vector3(0.0, Areas.WALL_HEIGHT + 0.1, -2.2), l.markers)
	for i in 6:                                          # to begin with
		k.breakable(&"pallet", Vector3(-7.4 + (i % 2) * 1.6, 0.0, 6.0 + (i / 2) * 1.9), rng.randf_range(-0.3, 0.3), l.markers)
	l.no_spawn.append(Rect2(Areas.TOWER.x - 16, -14, 18, 28))
	for number in Areas.STAGES * 2:
		_half_stage(at, number)
	# The top of the wall, as far as anybody can walk on it
	k.layer = ""
	k.begin("WallTop", at)
	var h := Areas.WALL_HEIGHT
	k.box(Vector3(30, 0.4, 5.0), Vector3(0, h - 0.2, -2.6), "concrete", Color(0.6, 0.59, 0.57), {"solid": true})
	k.collide(Vector3(30, 4, 0.4), Vector3(0, h + 2, -5.0), &"concrete", Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		k.collide(Vector3(0.4, 4, 5.4), Vector3(s * 14.0, h + 2, -2.4), &"concrete", Basis.IDENTITY, true)
		k.collide(Vector3(7.0, 4, 0.3), Vector3(s * 10.4, h + 2, 0.0), &"concrete", Basis.IDENTITY, true)
	# "Then where's the arm?"
	k.layer = "big_wall"
	k.layer_number = 13
	var arm := Vector3(7.4, h - 0.5, 0.25)
	k.pipe(arm + Vector3(0, 0.5, -0.1), arm + Vector3(0, -0.45, 0), 0.06, "plaster", Color(0.1, 0.34, 0.32), 8, 0.075)
	k.box(Vector3(0.11, 0.16, 0.07), arm + Vector3(0, -0.52, 0), "plaster", Color(0.5, 0.42, 0.36))
	k.stain(arm + Vector3(0, -2.6, -0.12), Vector2(0.9, 3.6), 0.0, 1, Color(0.2, 0.02, 0.02), Basis(Vector3.RIGHT, PI * 0.5))
	k.layer = ""


## Six metres of it: posts out of whatever stood around, two flights and their landings, and doors, sheet
## metal and curtains nailed to the outside. Even halves start on the left, and both end there.
func _half_stage(at: Transform3D, number: int) -> void:
	k.layer = "tower"
	k.layer_number = number + 1
	k.begin("Tower%02d" % (number + 1), at)
	const LANES := [[0.55, 2.15], [2.35, 3.95]]        # z from - to
	const WOOD: Array[Color] = [Color(0.62, 0.5, 0.38), Color(0.5, 0.42, 0.34), Color(0.72, 0.62, 0.5), Color(0.42, 0.35, 0.3), Color(0.56, 0.5, 0.44)]
	var y := number * 6.0
	var wood := func() -> Color: return WOOD[rng.randi() % WOOD.size()] * rng.randf_range(0.8, 1.1)
	for x: float in [-5.1, -3.0, 0.0, 3.0, 5.1]:
		for z: float in [0.35, 2.25, 4.15]:
			if x == 0.0 and z == 2.25:
				continue
			var steel := (number + int(x * 3.0 + z)) % 4 == 0
			var up := 6.0 + (rng.randf_range(0.2, 1.1) if number < Areas.STAGES * 2 - 1 else 0.0)
			if steel:
				k.pipe(Vector3(x, y, z), Vector3(x + rng.randf_range(-0.05, 0.05), y + up, z), 0.045, "metal", STEEL * rng.randf_range(0.7, 1.1), 6)
			else:
				k.box(Vector3(0.15, up, 0.13), Vector3(x, y + up * 0.5, z), "planks", wood.call(), {"rot": Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, rng.randf_range(-0.008, 0.008)), "uv": Vector2(rng.randf(), rng.randf())})
			if number == 0:
				k.collide(Vector3(0.18, 2.4, 0.18), Vector3(x, 1.2, z), &"wood")
			if rng.randf() < 0.5:                        # rope
				k.box(Vector3(0.21, 0.2, 0.19), Vector3(x, y + rng.randf_range(0.1, 0.4) + 3.0 * (rng.randi() % 2), z), "plaster", Color(0.55, 0.45, 0.3))
	for floor_y: float in [3.0, 6.0]:
		for z: float in [0.3, 4.2]:
			k.box(Vector3(10.6, 0.16, 0.07), Vector3(rng.randf_range(-0.2, 0.2), y + floor_y - 0.12, z), "planks", wood.call(), {"rot": Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012)), "uv": Vector2(rng.randf(), rng.randf())})
		for x: float in [-5.15, -3.0, 3.0, 5.15]:
			k.box(Vector3(0.07, 0.16, 4.1), Vector3(x, y + floor_y - 0.12, 2.25), "planks", wood.call(), {"uv": Vector2(rng.randf(), rng.randf())})
	for i in 2:                                          # braces across the front
		var s := 1.0 if (i + number) % 2 else -1.0
		k.box(Vector3(0.05, 6.6, 0.12), Vector3(-1.5 + i * 3.0, y + 3.0, 4.27), "planks", wood.call(), {"rot": Basis(Vector3.BACK, s * 0.44)})
	# Two flights
	for f in 2:
		var lane: Array = LANES[f]
		var z: float = (lane[0] + lane[1]) * 0.5
		var wide: float = lane[1] - lane[0]
		var s := 1.0 if f == 0 else -1.0               # goes up towards +x, then back
		var from := y + f * 3.0
		var tilt := Basis(Vector3.BACK, s * atan2(3.0, 6.0))
		k.collide(Vector3(sqrt(45.0) + 0.1, 0.12, wide), Vector3(0, from + 1.5 - 0.06, z), &"wood", tilt)
		for e: float in [-1.0, 1.0]:
			k.box(Vector3(sqrt(45.0) + 0.3, 0.2, 0.06), Vector3(0, from + 1.36, z + e * (wide * 0.5 - 0.1)), "planks", wood.call(), {"rot": tilt})
		for q in 15:
			var t := (q + 0.5) / 15.0
			if number % 3 == 1 and q == 9:
				continue                                  # one is missing
			k.box(Vector3(0.36, 0.045, wide - rng.randf_range(0.0, 0.12)), Vector3(s * (t * 6.0 - 3.0), from + t * 3.0 + 0.01, z), "planks", wood.call(), {"rot": Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), "uv": Vector2(rng.randf(), rng.randf())})
		# The landing it ends on
		var top := from + 3.0
		for q in 5:
			k.box(Vector3(0.4, 0.05, 3.75 + rng.randf_range(-0.1, 0.25)), Vector3(s * (3.22 + q * 0.42), top - 0.02, 2.25), "planks", wood.call(), {"uv": Vector2(rng.randf(), rng.randf())})
		k.collide(Vector3(2.2, 0.12, 3.7), Vector3(s * 4.1, top - 0.06, 2.25), &"wood")
		var last := number == Areas.STAGES * 2 - 1 and f == 1
		for rail: Array in [[Vector3(s * 5.15, top + 1.0, 2.25), Vector3(0.05, 0.1, 3.9)], [Vector3(s * 4.1, top + 1.0, 4.2), Vector3(2.3, 0.1, 0.05)], [Vector3(0, from + 2.45, 4.2), Vector3(6.6, 0.1, 0.05)]]:
			k.box(rail[1], rail[0], "planks", wood.call(), {"rot": tilt if rail[1].x > 6.0 else Basis.IDENTITY})
		k.collide(Vector3(0.08, 1.15, 3.9), Vector3(s * 5.15, top + 0.57, 2.25), &"wood")
		k.collide(Vector3(2.3, 1.15, 0.08), Vector3(s * 4.1, top + 0.57, 4.2), &"wood")
		if not last:
			k.collide(Vector3(2.3, 1.15, 0.08), Vector3(s * 4.1, top + 0.57, 0.3), &"wood")
		k.collide(Vector3(6.4, 4.2, 0.08), Vector3(0, from + 2.4, 4.2 if f == 1 else 0.3), &"wood")
	if number == Areas.STAGES * 2 - 1:                   # and across onto the wall
		for q in 4:
			k.box(Vector3(0.42, 0.05, 1.5), Vector3(-4.9 + q * 0.46, Areas.WALL_HEIGHT + 0.03, 0.0), "planks", wood.call())
	# Whatever kept the wind out
	for i in 5:
		var pick := rng.randi() % 5
		var c := Vector3([-4.05, -1.5, 1.5, 4.05][rng.randi() % 4], y + 1.5 + (i % 2) * 3.0, 4.32)
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.09, 0.09))
		match pick:
			0, 1:
				k.box(Vector3(0.9, 2.0, 0.05), c, "painted", [Color(0.42, 0.16, 0.12), Color(0.2, 0.3, 0.32), Color(0.62, 0.6, 0.54)][rng.randi() % 3], {"rot": lean})
				k.box(Vector3(0.06, 0.06, 0.08), c + lean * Vector3(0.36, -0.05, 0.04), "metal", STEEL)
			2, 3:
				k.box(Vector3(rng.randf_range(1.4, 2.1), rng.randf_range(1.2, 2.2), 0.03), c, "corrugated", RUST[rng.randi() % RUST.size()], {"rot": lean})
			4:
				k.box(Vector3(1.5, 1.9, 0.02), c, "plaster", [Color(0.36, 0.38, 0.3), Color(0.5, 0.42, 0.3), Color(0.24, 0.27, 0.36)][rng.randi() % 3], {"rot": lean})
	k.layer = ""


## Steel poles and planks against the wall: `bays` wide, `floors` that still have planks. The lowest ladder is gone.
func _scaffold(at: Transform3D, bays: int, floors: int, broken: bool) -> void:
	var saved: Transform3D = k.at
	k.at = at
	var w := 2.4
	var tall := 9.7
	for i in bays + 1:
		var x := (i - bays * 0.5) * w
		for z: float in [-0.35, 0.75]:
			var up := tall if not broken else rng.randf_range(tall * 0.45, tall)
			k.pipe(Vector3(x, 0, z), Vector3(x, up, z), 0.035, "metal", STEEL * 1.1, 6)
			k.collide(Vector3(0.12, 2.4, 0.12), Vector3(x, 1.2, z), &"metal")
	for f in 3:
		var y := 2.9 + f * 2.9
		for z: float in [-0.35, 0.75]:
			if not broken or rng.randf() < 0.75:
				k.pipe(Vector3(-bays * 0.5 * w, y, z), Vector3(bays * 0.5 * w, y, z), 0.028, "metal", STEEL, 5)
		if f < floors:
			for i in bays:
				if broken and rng.randf() < 0.3:
					continue
				k.box(Vector3(w - 0.06, 0.05, 1.0), Vector3((i + 0.5 - bays * 0.5) * w, y + 0.05, 0.2), "planks", Color(0.72, 0.62, 0.5) * rng.randf_range(0.75, 1.0), {"rot": Basis(Vector3.BACK, rng.randf_range(-0.03, 0.03) if broken else 0.0)})
	for i in bays:
		if (i + floors) % 2 == 0:
			k.pipe(Vector3((i - bays * 0.5) * w, 0.2, 0.75), Vector3((i + 1 - bays * 0.5) * w, 2.8, 0.75), 0.022, "metal", STEEL * 0.8, 5)
	k.collide(Vector3(bays * w, 7.0, 1.4), Vector3(0, 6.0, 0.2), &"metal", Basis.IDENTITY, true)
	k.at = saved


## By the tracks: where they tried it with ladders, over and over.
func _way_over(x: float) -> void:
	var at := Transform3D(Basis.IDENTITY, Vector3(x, 0, -(Areas.WALL - 0.9)))
	_scaffold(at, 2, 2, true)
	# Forty-six ladders
	var heap := Vector3(x + 9.5, 0, -(Areas.WALL - 2.6))
	for i in 15:
		var r := Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		var c := heap + Vector3(rng.randf_range(-1.6, 1.6), 0.1 + i * 0.07, rng.randf_range(-0.7, 0.7))
		var long := rng.randf_range(1.6, 4.4)
		for s: float in [-0.2, 0.2]:
			k.box(Vector3(long, 0.05, 0.07), c + r * Vector3(0, 0, s), "planks", Color(0.66, 0.56, 0.44) * rng.randf_range(0.7, 1.1), {"rot": r})
		for q in int(long / 0.4):
			k.box(Vector3(0.05, 0.035, 0.4), c + r * Vector3(-long * 0.5 + 0.2 + q * 0.4, 0, 0), "planks", Color(0.6, 0.5, 0.4), {"rot": r})
	k.collide(Vector3(4.6, 1.1, 2.2), heap + Vector3.UP * 0.55, &"wood")
	k.marker("story_ladders", heap + Vector3(-3.4, 0.9, 0.5), l.markers)
	k.box(Vector3(0.7, 0.04, 0.5), heap + Vector3(-3.4, 0.86, 0.5), "planks", Color(0.7, 0.6, 0.5))
	k.box(Vector3(0.5, 0.84, 0.4), heap + Vector3(-3.4, 0.42, 0.5), "concrete", Color(0.7, 0.69, 0.66), {"solid": true})


## Rusk & Sons: somebody has been living in the back room, and counting.
func _hardware_store() -> void:
	var back := STORE.z - 6.74
	for n: Array in NAMES:
		parts._text(n[0], Vector3(STORE.x + n[1], n[2], back + 0.02), 0.0, n[3], Color(0.88, 0.85, 0.78) if n[0] != "BD" else Color(0.6, 0.1, 0.07), 22.0, n[4])
	k.marker("tally_wall", Vector3(STORE.x - 2.4, 1.45, back + 0.015), l.markers)
	k.marker("story_tally", Vector3(STORE.x - 2.4, 1.4, back + 0.05), l.markers)
	k.marker("story_barricade", Vector3(STORE.x, 0.1, STORE.z + 6.0), l.markers)
	k.marker("story_drop", Vector3(STORE.x + 0.9, 0.05, STORE.z - 5.2), l.markers)
	k.box(Vector3(1.1, 0.05, 0.34), Vector3(STORE.x + 2.3, 1.05, back + 0.18), "planks", Color(0.62, 0.5, 0.38), {"solid": true})
	for s: float in [-0.42, 0.42]:
		k.box(Vector3(0.05, 0.24, 0.26), Vector3(STORE.x + 2.3 + s, 0.92, back + 0.14), "metal", STEEL)
	k.marker("blank_shelf", Vector3(STORE.x + 2.3, 1.08, back + 0.18), l.markers)
	parts._light(Vector3(STORE.x - 1.8, 2.6, STORE.z - 4.9), Color(1.0, 0.72, 0.42), 0.9, 6.5, true)
	# Sleeping bags, cans, and a bucket that nobody wants to look into
	for q: Array in [[-6.9, -5.6, 0.1, Color(0.2, 0.26, 0.18)], [-5.7, -5.7, -0.12, Color(0.3, 0.14, 0.1)], [6.9, -4.4, 0.05, Color(0.16, 0.2, 0.3)]]:
		k.box(Vector3(0.75, 0.13, 1.9), STORE + Vector3(q[0], 0.08, q[1]), "plaster", q[3], {"rot": Basis(Vector3.UP, q[2])})
		k.box(Vector3(0.5, 0.12, 0.3), STORE + Vector3(q[0], 0.17, q[1] - 0.75), "plaster", q[3] * 1.3, {"rot": Basis(Vector3.UP, q[2])})
	for i in 11:
		var c := STORE + Vector3(-6.3 + rng.randf_range(-1.0, 1.0), 0.03, -4.2 + rng.randf_range(-0.4, 0.4))
		k.pipe(c, c + Vector3.UP * 0.11, 0.037, "metal", RUST[i % 5], 7)
	k.pipe(STORE + Vector3(7.4, 0.02, -6.3), STORE + Vector3(7.4, 0.34, -6.3), 0.13, "metal", STEEL, 10, 0.16)


# ---------------------------------------------------------------- fences between the parts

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
	var sides: Array[int] = Areas.gate_sides(i)
	parts._text(Areas.NAMES[sides[1] - 1].to_upper(), at + r * Vector3(0, 4.75, -0.27), turn + PI, 0.42, Color(0.85, 0.8, 0.6), 70.0)
	parts._text(Areas.NAMES[sides[0] - 1].to_upper(), at + r * Vector3(0, 4.75, 0.27), turn, 0.42, Color(0.85, 0.8, 0.6), 70.0)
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
	k.box(Vector3(1.3, 0.04, 0.3), Vector3(0.3, 1.5, -d * 0.5 + 0.4), "planks", Color(0.8, 0.7, 0.6), {"soft": true})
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
	k.at = Transform3D.IDENTITY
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
	_uses(solid)
	print("scattered %d things" % placed.size())


## Bodies in the open are fed on, and a dumpster has room for one.
func _uses(solid: Array[AABB]) -> void:
	var feasts := 0
	var bins := 0
	for mi: Node in k.visuals.get_children():
		if not mi is MeshInstance3D:
			continue
		var at: Transform3D = mi.transform
		if String(mi.name).begins_with("CoveredBody"):
			var m: Marker3D = k.marker("zombie_feast", at.origin, l.markers)
			m.basis = at.basis.orthonormalized()
			k.stain(at.origin + Vector3.UP * 0.012, Vector2.ONE * rng.randf_range(1.6, 2.4), rng.randf() * TAU, rng.randi() % 4, Color(0.2, 0.02, 0.015))
			feasts += 1
		elif String(mi.name).begins_with("Dumpster"):
			for s: float in [1.0, -1.0]:
				var spot := at.origin + at.basis.orthonormalized().z * s * 1.05
				if solid.any(func(b: AABB) -> bool: return b.grow(-0.35).has_point(Vector3(spot.x, b.get_center().y, spot.z))):
					continue
				var m: Marker3D = k.marker("hide_spot", spot, l.markers)
				m.basis = at.basis.orthonormalized() * Basis(Vector3.UP, 0.0 if s < 0.0 else PI)
				m.set_meta("what", "dumpster")
				bins += 1
				break
	print("%d bodies to feed on, %d dumpsters to hide in" % [feasts, bins])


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
