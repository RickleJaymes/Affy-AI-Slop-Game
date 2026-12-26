## The outer ring of the map: Oak Avenue, lumber mill, radio hill, swamp, motel, farmland, school,
## clinic, scrapyard, substation and the airstrip the helicopter lands on.
extends RefCounted

const OLIVE := Color(0.36, 0.38, 0.26)

var l: RefCounted          ## Layout, for its streets, cars and fences
var k: RefCounted
var b: RefCounted


func build(layout: RefCounted, shops: RefCounted, homes: RefCounted) -> void:
	l = layout
	k = l.k
	b = l.b
	k.begin("Street", Transform3D.IDENTITY)
	_roads()
	_houses(homes)
	shops.motel(Vector3(-118, 0, -15), 0)
	shops.school(Vector3(-42, 0, 151), 180)
	shops.clinic(Vector3(36, 0, 149), 180)
	shops.hangar(Vector3(152, 0, 62), 90)
	shops.warehouse(Vector3(102, 0, -153), 0, "Mill", "BRANNOCK LUMBER", Color(0.95, 0.8, 0.62))
	shops.barn(Vector3(-168, 0, 60), 90, "Barn2")
	shops.barn(Vector3(-108, 0, 158), 0, "Barn3")
	k.begin("Outskirts", Transform3D.IDENTITY)
	_airstrip()
	_substation()
	_radio_hill()
	_swamp()
	_scrapyard()
	_farmland()
	_mill_yard()
	_traffic()
	_furniture()
	_job_places()


func _roads() -> void:
	l._road(Vector3(0, 0, -132), Vector2(286, 6.4), false)
	l._road(Vector3(0, 0, 132), Vector2(286, 6.4), false)
	l._road(Vector3(-140, 0, 0), Vector2(264, 6.4), true)
	l._road(Vector3(140, 0, 0), Vector2(264, 6.4), true)
	for z in [-132.0, 132.0]:
		for i in range(-33, 34):
			if absf(i * 4.0) > 6.0:
				k.ground(Vector2(2.0, 0.12), Vector3(i * 4.0, 0.018, z), "paint", l.YELLOW)
	for x in [-140.0, 140.0]:
		for i in range(-31, 32):
			if absf(i * 4.0) > 6.0:
				k.ground(Vector2(0.12, 2.0), Vector3(x, 0.02, i * 4.0), "paint", l.YELLOW)
	for z in [-136.2, -127.8]:
		for r: Array in [[-122.0, -5.0], [5.0, 62.0]]:
			l._sidewalk(Vector3((r[0] + r[1]) * 0.5, 0, z), Vector2(r[1] - r[0], 1.6))
	l._lot(Vector3(-118, 0, -7.4), Vector2(30, 6.4))
	l._lot(Vector3(36, 0, 139.4), Vector2(26, 7.6))
	l._lot(Vector3(-42, 0, 139.0), Vector2(34, 7.0))
	for t: Array in [[Vector3(-153, 0, -147), Vector2(38, 3.6), 0.72], [Vector3(-170, 0, -20), Vector2(56, 3.0), 0.1], [Vector3(-156, 0, 60), Vector2(28, 4.0), 0.0], [Vector3(160, 0, 158), Vector2(40, 4.5), 0.0],
			[Vector3(-108, 0, 141), Vector2(4.0, 16), 0.0], [Vector3(156, 0, -112), Vector2(30, 4.0), 0.0], [Vector3(102, 0, -138), Vector2(30, 9.0), 0.0], [Vector3(-168, 0, 108), Vector2(3.2, 90), 0.05],
			[Vector3(74, 0, 108), Vector2(3.0, 46), -0.3], [Vector3(-80, 0, 114), Vector2(3.0, 34), 0.25], [Vector3(-100, 0, -102), Vector2(3.0, 56), -0.2], [Vector3(100, 0, -108), Vector2(3.0, 42), 0.25]]:
		l.areas.append({"pos": t[0], "yaw": t[2], "size": t[1], "kind": "dirt"})


func _houses(homes: RefCounted) -> void:
	var i := 0
	for x: float in [-112.0, -88.0, -64.0, -40.0, -18.0, 18.0, 42.0]:
		for north in [true, false]:
			i += 1
			var id := "Oak%d" % i
			if (i + int(x > 0)) % 2 == 0:
				homes.family(id, Vector3(x, 0, -147.0 if north else -118.5), 0 if north else 180, (i * 5) % 6, i % 3 == 0)
			else:
				homes.bungalow(id, Vector3(x, 0, -147.5 if north else -119.0), 0 if north else 180, (i * 7) % 6)
	homes.cabin("Cabin3", Vector3(-158, 0, -98), 70)
	homes.cabin("Cabin4", Vector3(-182, 0, 8), 60)
	homes.cabin("Cabin5", Vector3(176, 0, -168), -20)
	homes.family("Farmhouse2", Vector3(-158, 0, 146), 180, 3)
	homes.trailer("Trailer5", Vector3(112, 0, 116), 180, 1)
	homes.trailer("Trailer6", Vector3(96, 0, 148), 10, 3)
	homes.trailer("Trailer7", Vector3(160, 0, 146), 178, 2)
	k.begin("Outskirts", Transform3D.IDENTITY)
	for x: float in [-112.0, -88.0, -64.0, -40.0, -18.0, 18.0, 42.0]:
		for side: float in [-137.8, -126.4]:
			l._picket(Vector3(x - 9.0, 0, side), Vector3(x - 1.8, 0, side))
			l._picket(Vector3(x + 3.0, 0, side), Vector3(x + 9.0, 0, side))
	for x: float in [-100.0, -76.0, -52.0, 30.0]:
		l._boards(Vector3(x, 0, -141.0), Vector3(x, 0, -160.0))


# ---------------------------------------------------------------- places

## Old runway east of town. This is where the helicopter comes down.
func _airstrip() -> void:
	k.ground(Vector2(17, 170), Vector3(174, 0.012, 28), "asphalt", Color(0.8, 0.8, 0.8), 0.0, true)
	l.areas.append({"pos": Vector3(174, 0, 28), "yaw": 0.0, "size": Vector2(17, 170), "kind": "clear"})
	l.areas.append({"pos": Vector3(174, 0, 28), "yaw": 0.0, "size": Vector2(34, 176), "kind": "dirt"})
	k.ground(Vector2(8, 6), Vector3(162, 0.014, 62), "concrete", Color(0.7, 0.7, 0.68))
	for i in 12:
		if absf(-48 + i * 14.0 - 28.0) > 12.0:
			k.ground(Vector2(0.5, 7.0), Vector3(174, 0.02, -48 + i * 14.0), "paint", l.PAINT)
	# The landing circle with its H
	var pad := Vector3(174, 0.022, 28)
	for i in 28:
		var a := TAU * i / 28.0
		k.ground(Vector2(1.45, 0.4), pad + Vector3(cos(a), 0, sin(a)) * 6.4, "paint", l.PAINT, -a + PI * 0.5)
	k.ground(Vector2(0.7, 5.0), pad + Vector3(-1.6, 0, 0), "paint", l.PAINT)
	k.ground(Vector2(0.7, 5.0), pad + Vector3(1.6, 0, 0), "paint", l.PAINT)
	k.ground(Vector2(2.6, 0.7), pad, "paint", l.PAINT)
	k.marker("extraction_pad", Vector3(174, 0, 28), l.markers)
	# Command post beside it: tents, sandbags, and the radio.
	for z in [10.0, 43.0]:
		_tent(Vector3(188, 0, z))
	for q: Array in [[164.0, 18.0, 70], [163.6, 22.0, 90], [184.6, 36.0, 90], [184.4, 20.0, 80], [168.0, 41.0, 15], [180.0, 41.5, -10], [168.4, 14.6, -8], [180.4, 14.8, 8]]:
		k.prop("sandbags", Vector3(q[0], 0.0, q[1]), deg_to_rad(q[2]), Color.WHITE, Vector3(2.4, 0.9, 0.7), "prop", 80.0)
	var post := Vector3(163.4, 0, 28)
	k.box(Vector3(0.9, 0.95, 0.6), post + Vector3.UP * 0.48, "metal", OLIVE, {"solid": true})
	k.box(Vector3(0.5, 0.34, 0.3), post + Vector3.UP * 1.12, "metal", Color(0.12, 0.13, 0.11))
	k.pipe(post + Vector3(0.3, 0.95, -0.2), post + Vector3(0.3, 4.6, -0.2), 0.02, "metal", Color(0.4, 0.4, 0.4), 5, 0.008)
	k.marker("extraction_radio", post, l.markers)
	l._car("van", Vector3(162, 0, 6), 0.4, true)
	l._car("pickup", Vector3(186, 0, -18), 2.6, true)
	k.container("crate", Vector3(187.6, 0, 27), -PI * 0.5)
	k.container("locker", Vector3(187.8, 0, 24.6), -PI * 0.5)
	for q: Array in [[166.6, 25.0], [183.0, 31.0], [170, -20], [178, 80]]:
		k.prop("covered_body", Vector3(q[0], 0.03, q[1]), k.rng.randf() * TAU, Color.WHITE, Vector3.ZERO, "prop", 45.0)
	# A small plane that didn't make it
	_plane(Vector3(178, 0, 92), 0.6)
	for z in range(-50, 111, 32):      # runway edge lamps
		for x in [164.6, 183.4]:
			k.box(Vector3(0.18, 0.22, 0.18), Vector3(x, 0.11, z), "metal", Color(0.75, 0.5, 0.1))


func _tent(c: Vector3) -> void:
	for s in [-1.0, 1.0]:
		k.box(Vector3(4.02, 0.04, 6.0), c + Vector3(s * 1.4, 1.5, 0), "plaster", OLIVE, {"rot": Basis(Vector3.BACK, -s * 0.8), "soft": true})
		k.collide(Vector3(1.9, 0.06, 6.0), c + Vector3(s * 2.1, 0.78, 0), &"wood", Basis(Vector3.BACK, -s * 0.8))      # bent double at the sides, upright in the middle
	for z in [-2.8, 2.8]:
		k.collide(Vector3(0.1, 2.4, 0.1), c + Vector3(0, 1.2, z), &"metal")
		k.pipe(c + Vector3(0, 0, z), c + Vector3(0, 2.88, z), 0.05, "metal", Color(0.5, 0.5, 0.45))
	k.container("crate", c + Vector3(-0.8, 0, -1.4), 0.1)
	k.container("medbox", c + Vector3(0.7, 0, -1.8), 0.0)
	k.marker("loot_spawn", c + Vector3(0, 0.1, 0.8), l.markers)
	l.areas.append({"pos": c, "yaw": 0.0, "size": Vector2(4.5, 6), "kind": "clear"})


## Nose down in the grass at the end of the runway.
func _plane(pos: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.12)
	var white := Color(1.05, 1.03, 0.98)
	k.pipe(pos + r * Vector3(0, 1.1, -2.6), pos + r * Vector3(0, 1.25, 1.2), 0.62, "metal", white, 12, 0.72)
	k.pipe(pos + r * Vector3(0, 1.25, 1.2), pos + r * Vector3(0, 1.75, 5.6), 0.72, "metal", white, 12, 0.18)
	k.pipe(pos + r * Vector3(0, 1.1, -3.1), pos + r * Vector3(0, 1.1, -2.6), 0.2, "metal", Color(0.6, 0.12, 0.08), 10, 0.62)
	k.box(Vector3(9.6, 0.14, 1.4), pos + r * Vector3(0.4, 1.95, -0.3), "metal", white, {"rot": r * Basis(Vector3.BACK, 0.07)})
	k.box(Vector3(3.4, 0.08, 0.8), pos + r * Vector3(0, 1.8, 5.2), "metal", white, {"rot": r})
	k.box(Vector3(0.09, 1.5, 0.9), pos + r * Vector3(0, 2.5, 5.4), "metal", Color(0.6, 0.12, 0.08), {"rot": r})
	k.box(Vector3(0.12, 2.0, 0.16), pos + r * Vector3(0, 1.1, -3.12), "metal", Color(0.1, 0.1, 0.1), {"rot": r * Basis(Vector3.BACK, 0.6)})
	k.box(Vector3(1.1, 0.42, 1.2), pos + r * Vector3(0, 1.72, -0.9), "glass", Color.WHITE, {"rot": r})
	k.collide(Vector3(1.5, 2.0, 7.6), pos + r * Vector3(0, 1.0, 1.2), &"metal", r)
	k.container("crate", pos + Basis(Vector3.UP, yaw) * Vector3(-3.0, 0, 2.6), yaw + PI * 0.5)
	l.areas.append({"pos": pos, "yaw": yaw, "size": Vector2(10, 12), "kind": "dirt"})


## Humming once, dead now. Mending it brings the street lamps back.
func _substation() -> void:
	var c := Vector3(172, 0, -112)
	k.ground(Vector2(20, 16), c + Vector3.UP * 0.013, "concrete", Color(0.7, 0.7, 0.68))
	l.areas.append({"pos": c, "yaw": 0.0, "size": Vector2(20, 16), "kind": "clear"})
	l.areas.append({"pos": c, "yaw": 0.0, "size": Vector2(24, 20), "kind": "dirt"})
	for x in [-6.0, 0.0, 6.0]:
		var p := c + Vector3(x, 0, -3.6)
		k.box(Vector3(2.4, 2.2, 1.8), p + Vector3.UP * 1.3, "metal", Color(0.6, 0.66, 0.62), {"solid": true, "foot": 0.7})
		k.box(Vector3(2.8, 0.3, 2.2), p + Vector3.UP * 0.15, "concrete", Color.WHITE)
		for i in 5:
			k.box(Vector3(0.05, 1.7, 0.5), p + Vector3(-0.9 + i * 0.45, 1.3, 1.1), "metal", Color(0.45, 0.5, 0.47))
		for i in 3:
			k.pipe(p + Vector3(-0.7 + i * 0.7, 2.4, 0), p + Vector3(-0.7 + i * 0.7, 3.3, 0), 0.09, "plaster", Color(0.5, 0.28, 0.18), 8, 0.05)
			k.pipe(p + Vector3(-0.7 + i * 0.7, 3.3, 0), p + Vector3(-0.7 + i * 0.7, 5.8, 2.6), 0.018, "metal", Color(0.08, 0.08, 0.08), 3)
	for x in [-8.0, 8.0]:
		for z in [-0.6, -1.4]:
			k.pipe(c + Vector3(x, 0, z), c + Vector3(x, 6.6, -1.0), 0.09, "metal", Color(0.6, 0.62, 0.62), 6, 0.05)
		k.collide(Vector3(0.4, 4, 1.0), c + Vector3(x, 2, -1.0), &"metal")
	k.box(Vector3(16.4, 0.2, 0.2), c + Vector3(0, 5.9, -1.0), "metal", Color(0.6, 0.62, 0.62))
	# Switchboard: the job happens here.
	k.box(Vector3(1.3, 1.9, 0.6), c + Vector3(4.0, 0.95, 4.2), "metal", Color(0.5, 0.58, 0.5), {"solid": true})
	k.box(Vector3(0.5, 0.4, 0.03), c + Vector3(4.0, 1.4, 4.52), "metal", Color(0.8, 0.62, 0.1))
	k.marker("job_power", c + Vector3(4.0, 0, 4.9), l.markers)
	l._boards(c + Vector3(-11, 0, -9), c + Vector3(11, 0, -9), "corrugated", 2.4)
	l._boards(c + Vector3(-11, 0, -9), c + Vector3(-11, 0, 9), "corrugated", 2.4)
	l._boards(c + Vector3(11, 0, -9), c + Vector3(11, 0, 9), "corrugated", 2.4)
	l._boards(c + Vector3(-11, 0, 9), c + Vector3(-5, 0, 9), "corrugated", 2.4)
	l._boards(c + Vector3(1, 0, 9), c + Vector3(11, 0, 9), "corrugated", 2.4)
	k.container("toolbox", c + Vector3(-8.8, 0, 5.0), PI * 0.5)
	k.container("toolbox", c + Vector3(8.8, 0, 4.0), -PI * 0.5)
	k.marker("loot_spawn", c + Vector3(-3, 0.1, 5), l.markers)


## A mast that can be seen from half the map, with the transmitter at its foot.
func _radio_hill() -> void:
	var c := Vector3(-168, 0, -164)
	var top := 46.0
	var legs: Array[Vector3] = []
	for i in 3:
		legs.append(Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)))
	for i in 3:
		var n := legs[(i + 1) % 3]
		k.pipe(c + legs[i] * 1.5, c + legs[i] * 0.4 + Vector3.UP * top, 0.09, "metal", Color(0.7, 0.2, 0.14), 6, 0.05)
		for s in 12:
			var t0 := s / 12.0
			var t1 := (s + 1) / 12.0
			k.pipe(c + legs[i] * lerpf(1.5, 0.4, t0) + Vector3.UP * top * t0, c + n * lerpf(1.5, 0.4, t1) + Vector3.UP * top * t1, 0.035, "metal", Color(0.75, 0.74, 0.7) if s % 2 else Color(0.7, 0.2, 0.14), 4)
		k.pipe(c + Vector3.UP * 32.0, c + legs[i] * 17.0, 0.02, "metal", Color(0.2, 0.2, 0.2), 3)
		k.box(Vector3(0.7, 0.5, 0.7), c + legs[i] * 17.0 + Vector3.UP * 0.2, "concrete", Color.WHITE, {"solid": true})
	k.collide(Vector3(2.4, 6.0, 2.4), c + Vector3.UP * 3.0, &"metal")
	k.pipe(c + Vector3.UP * top, c + Vector3.UP * (top + 4.0), 0.03, "metal", Color(0.8, 0.8, 0.8), 4)
	k.marker("beacon_lamp", c + Vector3.UP * (top + 0.6), l.markers)
	var desk := c + Vector3(3.6, 0, 3.4)
	k.box(Vector3(1.0, 1.5, 0.55), desk + Vector3.UP * 0.75, "metal", Color(0.42, 0.46, 0.48), {"solid": true})
	k.box(Vector3(0.7, 0.34, 0.03), desk + Vector3(0, 1.15, 0.28), "metal", Color(0.08, 0.1, 0.08))
	k.marker("job_radio", desk + Vector3(0, 0, 0.7), l.markers)
	k.container("toolbox", c + Vector3(-3.4, 0, 3.0), 0.5)
	k.container("crate", c + Vector3(5.8, 0, -2.4), -1.2)
	k.marker("loot_spawn", c + Vector3(1.0, 0.1, 5.4), l.markers)
	l.areas.append({"pos": c, "yaw": 0.5, "size": Vector2(20, 20), "kind": "dirt"})
	l._rails(c + Vector3(-12, 0, 12), c + Vector3(-12, 0, -12))
	l._rails(c + Vector3(-12, 0, -12), c + Vector3(12, 0, -12))


## Black water between dead trees.
func _swamp() -> void:
	for q: Array in [[-176, -52, 40, 26, 0.3], [-164, -34, 24, 18, -0.5], [-184, -72, 22, 26, 0.9], [-162, -66, 20, 15, 0.1]]:
		var pos := Vector3(q[0], 0, q[1])
		var pts: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for i in 20:
			var a := -TAU * i / 20.0
			var wob := 1.0 + 0.13 * sin(a * 3.0 + q[4] * 7.0) + 0.08 * sin(a * 5.0 + q[4])
			var p := pos + Basis(Vector3.UP, q[4]) * Vector3(cos(a) * q[2] * 0.5 * wob, 0.03, sin(a) * q[3] * 0.5 * wob)
			p.y = 0.035
			pts.append(p)
			uvs.append(Vector2(p.x, p.z) * 0.12)
		for i in 20:
			var j := (i + 1) % 20
			k.polygon([pos + Vector3.UP * 0.03, pts[i], pts[j]] as Array[Vector3], [Vector2(pos.x, pos.z) * 0.12, uvs[i], uvs[j]] as Array[Vector2], "water", Color.WHITE, [1.0, 1.0, 1.0], Vector3.UP, Vector3.RIGHT)
		l.areas.append({"pos": pos, "yaw": q[4], "size": Vector2(q[2], q[3]) * 0.86, "kind": "mud"})
		l.areas.append({"pos": pos, "yaw": q[4], "size": Vector2(q[2], q[3]) * 1.25, "kind": "field"})
	# A plank path across, and a boat nobody will row again
	for i in 26:
		var at := Vector3(-157.0 - i * 1.25, 0.1, -42.0 - i * 0.55 + sin(i * 0.7) * 0.3)
		k.box(Vector3(1.0, 0.06, 1.7), at, "planks", Color(0.5, 0.44, 0.38) * k.rng.randf_range(0.8, 1.1), {"rot": Basis(Vector3.UP, 0.42 + k.rng.randf_range(-0.08, 0.08))})
	var boat := Vector3(-172, 0.05, -60)
	var r := Basis(Vector3.UP, 1.1) * Basis(Vector3.BACK, 0.16)
	for s in [-1.0, 1.0]:
		k.box(Vector3(0.06, 0.45, 3.0), boat + r * Vector3(s * 0.6, 0.25, 0), "planks", Color(0.42, 0.4, 0.36), {"rot": r * Basis(Vector3.BACK, -s * 0.25)})
	k.box(Vector3(1.1, 0.06, 2.9), boat + r * Vector3(0, 0.08, 0), "planks", Color(0.4, 0.38, 0.33), {"rot": r})
	k.collide(Vector3(1.3, 0.5, 3.0), boat + Vector3.UP * 0.25, &"wood", Basis(Vector3.UP, 1.1))
	k.container("crate", Vector3(-190, 0, -48), PI * 0.5)
	k.marker("loot_spawn", Vector3(-189, 0.1, -44), l.markers)
	k.marker("loot_spawn", Vector3(-160, 0.1, -50), l.markers)


## Rows of wrecks behind a sheet metal fence.
func _scrapyard() -> void:
	var c := Vector3(166, 0, 172)
	l._boards(c + Vector3(-20, 0, -14), c + Vector3(-20, 0, 18), "corrugated", 2.4)
	l._boards(c + Vector3(-20, 0, 18), c + Vector3(24, 0, 18), "corrugated", 2.4)
	l._boards(c + Vector3(24, 0, -14), c + Vector3(24, 0, 18), "corrugated", 2.4)
	l._boards(c + Vector3(0, 0, -14), c + Vector3(24, 0, -14), "corrugated", 2.4)
	var kinds := ["sedan", "pickup", "sedan", "van", "sedan", "pickup"]
	for i in 12:
		var p := c + Vector3(-14 + (i % 6) * 6.4, 0, 1.5 + (i / 6) * 9.0)
		l._car(kinds[(i * 5) % 6], p, k.rng.randf_range(-0.2, 0.2) + PI * (i % 2), i % 4 == 0)
		if i % 3 != 2:             # another one on top
			k.prop("sedan", p + Vector3(k.rng.randf_range(-0.2, 0.2), 1.32 if kinds[(i * 5) % 6] == "sedan" else 1.62, 0), k.rng.randf_range(-0.3, 0.3), l.CAR_COLORS[k.rng.randi() % 7] * 0.7, Vector3.ZERO, "vehicle", 90.0).add_to_group("car_body", true)
			k.collide(Vector3(1.7, 1.2, 4.2), p + Vector3.UP * 2.1, &"metal", Basis.IDENTITY, false, true)
	for q: Array in [[-17, -8], [20, -9], [18, 14], [-6, -9]]:
		k.prop("tyres", c + Vector3(q[0], 0, q[1]), k.rng.randf() * TAU, Color.WHITE, Vector3(1.1, 0.7, 1.1), "prop", 55.0)
	k.container("toolbox", c + Vector3(22.6, 0, -4), -PI * 0.5)
	k.container("crate", c + Vector3(22.4, 0, 0), -PI * 0.5)
	k.container("toolbox", c + Vector3(-18.6, 0, -4), PI * 0.5)
	k.marker("loot_spawn", c + Vector3(2, 0.1, -10), l.markers)
	k.marker("campfire", c + Vector3(-9, 0, -10), l.markers)
	_barrel(c + Vector3(-9, 0, -10))
	l.areas.append({"pos": c + Vector3(2, 0, 2), "yaw": 0.0, "size": Vector2(46, 34), "kind": "dirt"})


func _farmland() -> void:
	for a: Array in [[-172, 110, 40, 70], [-132, 168, 26, 46], [-182, 172, 24, 36], [110, 52, 34, 32], [74, 172, 40, 34]]:
		l.areas.append({"pos": Vector3(a[0], 0, a[1]), "yaw": 0.0, "size": Vector2(a[2], a[3]), "kind": "field"})
	for r: Array in [[-150, 76, -150, 126], [-192, 74, -150, 74], [-120, 146, -120, 190], [92, 36, 92, 60], [50, 166, 50, 192]]:
		l._rails(Vector3(r[0], 0, r[1]), Vector3(r[2], 0, r[3]))
	# Scarecrows. At least, that is what they look like from here.
	for q: Array in [[-168, 96], [126, 52], [70, 176], [-90, 46]]:
		var p := Vector3(q[0], 0, q[1])
		var r := Basis(Vector3.UP, k.rng.randf() * TAU)
		k.pipe(p, p + Vector3.UP * 1.9, 0.045, "planks", Color(0.5, 0.42, 0.34), 5)
		k.pipe(p + r * Vector3(-0.8, 1.5, 0), p + r * Vector3(0.8, 1.42, 0), 0.035, "planks", Color(0.5, 0.42, 0.34), 5)
		k.box(Vector3(0.5, 0.75, 0.22), p + Vector3.UP * 1.18, "plaster", Color(0.3, 0.16, 0.12), {"rot": r, "foot": 0.5})
		k.box(Vector3(1.35, 0.15, 0.14), p + Vector3.UP * 1.46, "plaster", Color(0.3, 0.16, 0.12), {"rot": r * Basis(Vector3.BACK, -0.05)})
		k.pipe(p + Vector3.UP * 1.62, p + Vector3.UP * 1.95, 0.13, "plaster", Color(0.62, 0.52, 0.34), 8, 0.12)
		k.pipe(p + Vector3.UP * 1.93, p + Vector3.UP * 1.95, 0.28, "plaster", Color(0.2, 0.16, 0.1), 10)
		k.pipe(p + Vector3.UP * 1.95, p + Vector3.UP * 2.15, 0.14, "plaster", Color(0.2, 0.16, 0.1), 8, 0.08)
		k.collide(Vector3(0.3, 1.9, 0.3), p + Vector3.UP * 0.95, &"wood")


## Stacks of logs and boards in front of the mill.
func _mill_yard() -> void:
	for q: Array in [[76, -146, 0.1], [77, -156, -0.05], [126, -150, 0.0], [127, -162, 0.12]]:
		var p := Vector3(q[0], 0, q[1])
		var r := Basis(Vector3.UP, q[2])
		var n := 5
		for row in 3:
			for i in n - row:
				var o := Vector3((i - (n - row - 1) * 0.5) * 0.62, 0.3 + row * 0.53, 0)
				k.pipe(p + r * (o + Vector3(0, 0, -3.2)), p + r * (o + Vector3(0, 0, 3.2)), 0.3, "bark", Color(0.9, 0.85, 0.78), 9)
		k.collide(Vector3(3.2, 1.7, 6.4), p + Vector3.UP * 0.85, &"wood", r)
	l._car("pickup", Vector3(86, 0, -139), 1.3, true)
	l._car("van", Vector3(118, 0, -138), 1.7, true)


# ---------------------------------------------------------------- odds and ends

func _traffic() -> void:
	for v: Array in [["sedan", -126, 2.0, 84, true], ["van", -152, -1.8, 95, true], ["pickup", -180, 1.6, 70, false], ["sedan", -140.6, 44, 6, true], ["sedan", -138.8, -58, 186, false], ["pickup", -141.4, 100, 172, true],
			["sedan", -112, -8.0, 4, true], ["sedan", -106, -7.6, 176, true], ["sedan", 116, 1.8, 82, true], ["police", 128, -2.0, 118, true], ["van", 152, 2.0, 96, false], ["sedan", 141.6, -44, 8, true], ["pickup", 138.4, 88, 178, true],
			["sedan", 139, 34, 30, false], ["sedan", -98, -133.4, 88, true], ["pickup", -52, -130.4, -84, true], ["sedan", -8, -133.6, 70, true], ["van", 30, -130.6, 92, true], ["sedan", 72, -133.2, -95, false], ["sedan", 1.8, -104, 8, true],
			["pickup", -2.0, -166, 178, true], ["sedan", 2.0, 108, 14, false], ["van", -1.8, 160, 172, true], ["sedan", 26, 139.6, 2, true], ["van", 32, 139.4, 178, true], ["sedan", 44, 139.8, 6, false], ["sedan", 74, 130.6, 86, true],
			["pickup", -86, 133.4, -92, true], ["sedan", -110, 130.8, 95, false], ["van", -36, 139.4, 92, true], ["sedan", 118, 133.2, 80, true], ["sedan", 2.0, -190, 184, false], ["sedan", 190, -1.8, 88, true], ["pickup", 104, 121, 60, false]]:
		l.car(v)


func _furniture() -> void:
	for x: float in [-128.0, -104.0, -84.0, 82.0, 108.0, 126.0]:
		l._lamp(Vector3(x, 0, 4.9), PI)
	for x: float in [-100.0, -52.0, -30.0, 30.0, 54.0]:
		l._lamp(Vector3(x, 0, -135.4), 0.0)
	for x: float in [-56.0, -28.0, 24.0, 48.0]:
		l._lamp(Vector3(x, 0, 128.2), 0.0)
	for z: float in [-90.0, -30.0, 30.0, 90.0]:
		l._lamp(Vector3(-136.4, 0, z), -PI * 0.5)
		l._lamp(Vector3(136.4, 0, z), PI * 0.5)
	var last := Vector3.INF
	for z in range(-126, 127, 28):
		last = l._pole(Vector3(144.6, 0, z), last)
	last = Vector3.INF
	for z in range(-126, 127, 28):
		last = l._pole(Vector3(-144.6, 0, z), last)
	for q: Array in [[118, -4.6, 95], [120, 3.2, 80], [-136, -7, 20], [-6, 128, 10], [6.8, -126, 90], [134, 8, 0], [-132.6, 126, 45]]:
		l._barrier(Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
	for q: Array in [[-108, 9.4], [-22, 124], [58, 126.4], [-122, -125], [66, -139], [148, -30], [-150, 30], [128, 126]]:
		_barrel(Vector3(q[0], 0, q[1]))
		k.marker("campfire", Vector3(q[0], 0.55, q[1]), l.markers)
	for q: Array in [[-102.4, -24, 0], [-58, 158, 90], [54, 156, 0], [88, -166, 90], [148, 50.3, 0]]:
		k.prop("dumpster", Vector3(q[0], 0.01, q[1]), deg_to_rad(q[2]), Color(0.2, 0.26, 0.34), Vector3(1.9, 1.3, 1.1), "prop", 70.0)
	for q: Array in [[-116, -6.0, 20], [-114.6, -5.2, 70], [32, 137.0, 0], [34, 136.4, 0], [36, 137.0, 0], [38, 136.6, 0], [40, 137.0, 0], [-44, 138, 40], [101, -141, 10], [122, 0.6, 60], [124.6, -1.0, 0], [-90, -131, 0]]:
		k.prop("covered_body", Vector3(q[0], 0.03, q[1]), deg_to_rad(q[2]), Color.WHITE, Vector3.ZERO, "prop", 45.0)
	for q: Array in [[-128, 7.8], [-112, -28], [60, -152], [-150, -104], [110, 108], [186, 60], [-60, 122], [14, 160], [128, -120], [-96, 122], [85.6, 105.4], [-184, 20], [184, -60], [-20, 172], [60, 160], [-196 + 8, 190 - 8],
			[120, 90], [-150, -120], [30, -172], [-70, -174], [140, -178], [8, -112], [-124, 60], [116, -72], [186, 120]]:
		k.marker("loot_spawn", Vector3(q[0], 0.1, q[1]), l.markers)
	for q: Array in [[-131, -20, 90], [62, 120, 0], [130, -90, -90], [-186, 40, 0], [10, 176, 90], [-30, -176, 0], [150, 118, 0]]:
		k.container("crate", Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))


## Oil drum with a fire in it (the fire itself is added at run time).
func _barrel(p: Vector3) -> void:
	k.pipe(p, p + Vector3.UP * 0.86, 0.29, "metal", Color(0.4, 0.2, 0.12), 12)
	for y in [0.28, 0.58]:
		k.pipe(p + Vector3.UP * y, p + Vector3.UP * (y + 0.03), 0.305, "metal", Color(0.36, 0.18, 0.1), 12)
	k.collide(Vector3(0.55, 0.86, 0.55), p + Vector3.UP * 0.43, &"metal")


func _job_places() -> void:
	# The valve at the foot of the water tower
	var v := Vector3(86, 0, -78.6)
	k.pipe(v + Vector3(0, 0, -5.4), v, 0.14, "metal", Color(0.34, 0.4, 0.42), 10)
	k.pipe(v, v + Vector3.UP * 0.95, 0.14, "metal", Color(0.34, 0.4, 0.42), 10)
	k.pipe(v + Vector3.UP * 0.95, v + Vector3.UP * 1.15, 0.04, "metal", Color(0.7, 0.7, 0.7), 8)
	for i in 14:
		var a := TAU * i / 14.0
		var c := TAU * (i + 1) / 14.0
		k.pipe(v + Vector3(cos(a) * 0.27, 1.12, sin(a) * 0.27), v + Vector3(cos(c) * 0.27, 1.12, sin(c) * 0.27), 0.024, "metal", Color(0.75, 0.12, 0.08), 6)
		if i % 4 == 0:
			k.pipe(v + Vector3.UP * 1.12, v + Vector3(cos(a) * 0.27, 1.12, sin(a) * 0.27), 0.018, "metal", Color(0.75, 0.12, 0.08), 6)
	k.collide(Vector3(0.5, 1.2, 0.5), v + Vector3.UP * 0.6, &"metal")
	k.marker("story_valve", v, l.markers)
	for q: Array in [[-90, 24], [70, 24], [-14, 100], [96, 52], [-118, 40], [150, 24], [-60, 176], [66, 116], [-150, -76], [120, -40], [14, -98], [-88, -90], [76, -112], [-118, 96], [130, 160]]:
		k.marker("job_supply", Vector3(q[0], 0.1, q[1]), l.markers)
	for q: Array in [[38, 48], [-118, -8], [-42, 138], [36, 139], [102, -138], [166, 162], [-20, -29], [41, 73], [-76, 24], [-160, 60], [164, 60], [-64, -132], [95, 4], [-108, 142]]:
		k.marker("job_nest", Vector3(q[0], 0.1, q[1]), l.markers)
	for q: Array in [[-30.5, 16.0], [22.5, 41.0], [-59.5, 73.5], [58, 86], [-104, -24.5], [66, -56], [148, 48], [150, 168], [90, -142], [-28, 142], [-140, 146], [-146, -92]]:
		k.marker("gas_can", Vector3(q[0], 0.02, q[1]), l.markers)
