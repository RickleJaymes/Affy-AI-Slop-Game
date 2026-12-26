## Where everything in the town goes: streets, buildings, wrecks, yards and spawn points.
extends RefCounted

const Buildings := preload("res://tools/town/buildings.gd")
const Homes := preload("res://tools/town/homes.gd")
const Shops := preload("res://tools/town/shops.gd")
const LivedIn := preload("res://tools/town/lived_in.gd")
const Litter := preload("res://tools/town/litter.gd")
const Outskirts := preload("res://tools/town/outskirts.gd")
const Dressing := preload("res://tools/town/dressing.gd")
const Frontier := preload("res://tools/town/frontier.gd")
const Places := preload("res://tools/town/places.gd")
const Quarantine := preload("res://tools/town/quarantine.gd")
const PAINT := Color(0.85, 0.84, 0.8)
const YELLOW := Color(0.85, 0.64, 0.18)
const CAR_COLORS: Array[Color] = [Color(0.42, 0.1, 0.08), Color(0.14, 0.22, 0.32), Color(0.62, 0.6, 0.55), Color(0.2, 0.28, 0.2), Color(0.55, 0.46, 0.28), Color(0.12, 0.12, 0.13), Color(0.36, 0.45, 0.5)]

var k: RefCounted
var b: RefCounted
var markers: Node3D
var quarantine: RefCounted = Quarantine.new()
## Shapes painted into the ground mask: {rect: Rect2, yaw, kind: "road"/"dirt"/"clear"/"field"}
var areas: Array[Dictionary] = []
var no_spawn: Array[Rect2] = []       ## where zombies must not appear out of thin air


func build(kit: RefCounted, probes: Node3D, p_markers: Node3D) -> void:
	k = kit
	markers = p_markers
	b = Buildings.new()
	b.k = kit
	b.probes = probes
	b.spots = markers
	_streets()
	_buildings()
	k.begin("Street", Transform3D.IDENTITY)
	_vehicles()
	_affy()
	_street_furniture()
	_yards()
	_checkpoint()
	_landmarks()
	_wild_loot()
	Frontier.new().build(self)
	Dressing.new().build(self)
	_spawns()
	Places.new().build(self)
	LivedIn.new().build(self)
	Litter.new().build(self)
	quarantine.build(self)
	for f in b.footprints:
		areas.append({"pos": f.pos, "yaw": f.yaw, "size": f.size + Vector2(0.4, 0.4), "kind": "clear", "wood": f.wood})
		areas.append({"pos": f.pos, "yaw": f.yaw, "size": f.size + Vector2(2.2, 2.2), "kind": "dirt"})


# ---------------------------------------------------------------- streets

func _streets() -> void:
	k.begin("Street", Transform3D.IDENTITY)
	_road(Vector3(0, 0, 0), Vector2(440, 8), false)
	_road(Vector3(0, 0, 0), Vector2(440, 8), true)
	_road(Vector3(0, 0, -50), Vector2(164, 6.4), false)
	_road(Vector3(-79, 0, -25), Vector2(56, 6.0), true)
	_road(Vector3(79, 0, -25), Vector2(56, 6.0), true)
	# Sidewalks along the centre of town, broken where streets cross.
	for z in [-5.6, 5.6]:
		for r: Array in [[-73.0, -5.0], [5.0, 73.0]]:
			_sidewalk(Vector3((r[0] + r[1]) * 0.5, 0, z), Vector2(r[1] - r[0], 3.0))
	for x in [-5.6, 5.6]:
		_sidewalk(Vector3(x, 0, -27.0), Vector2(3.0, 39.6))
		_sidewalk(Vector3(x, 0, 24.0), Vector2(3.0, 33.8))
	for z in [-54.2, -45.8]:
		for r: Array in [[-74.0, -5.0], [5.0, 74.0]]:
			_sidewalk(Vector3((r[0] + r[1]) * 0.5, 0, z), Vector2(r[1] - r[0], 1.6))
	# Markings
	for along in [false, true]:
		for i in range(-54, 55):
			var c := i * 4.0
			if absf(c) < 7.0 or absf(absf(c) - (132.0 if along else 140.0)) < 5.0 or (along and absf(c + 50.0) < 5.0):
				continue
			var p := Vector3(0, 0.018, c) if along else Vector3(c, 0.018, 0)
			k.ground(Vector2(0.14, 2.0) if along else Vector2(2.0, 0.14), p, "paint", YELLOW)
	for s in [-1.0, 1.0]:                       # crossings
		for i in 8:
			var o := -3.4 + i * 0.97
			k.ground(Vector2(2.2, 0.5), Vector3(s * 6.4, 0.018, o), "paint", PAINT)
			k.ground(Vector2(0.5, 2.2), Vector3(o, 0.018, s * 6.4), "paint", PAINT)
	# Parking bays and forecourts
	_lot(Vector3(-28.8, 0, 13.5), Vector2(20.4, 13))
	_lot(Vector3(52, 0, -4.0 - 0.0), Vector2(0.1, 0.1))
	_lot(Vector3(38, 0, 13.0), Vector2(34, 11))
	_lot(Vector3(30, 0, 45.5), Vector2(26, 12))
	for i in 9:
		k.ground(Vector2(0.12, 4.6), Vector3(24.0 + i * 3.2, 0.03, 10.4), "paint", PAINT)
	areas.append({"pos": Vector3(-20, 0, -29), "yaw": 0.0, "size": Vector2(108, 4.5), "kind": "dirt"})   # back alley
	areas.append({"pos": Vector3(38, 0, -29), "yaw": 0.0, "size": Vector2(66, 4.5), "kind": "dirt"})
	for t: Array in [[Vector3(-34, 0, 72), Vector2(68, 4.0), 0.12], [Vector3(38, 0, 74), Vector2(70, 4.0), -0.05], [Vector3(24, 0, -88), Vector2(48, 3.0), 0.18],
			[Vector3(-28, 0, -86), Vector2(50, 2.6), -0.3], [Vector3(-60, 0, 14), Vector2(3.0, 20), 0.0], [Vector3(-54, 0, 40), Vector2(3.0, 46), 0.2]]:
		areas.append({"pos": t[0], "yaw": t[2], "size": t[1], "kind": "dirt"})


func _road(pos: Vector3, size: Vector2, along_z: bool) -> void:
	var s := Vector2(size.y, size.x) if along_z else size
	k.ground(s, pos + Vector3.UP * (0.012 if along_z else 0.01), "asphalt", Color.WHITE, 0.0, along_z)
	areas.append({"pos": pos, "yaw": 0.0, "size": s, "kind": "clear"})
	areas.append({"pos": pos, "yaw": 0.0, "size": s + Vector2(2.4, 2.4), "kind": "dirt"})


func _sidewalk(pos: Vector3, size: Vector2) -> void:
	k.box(Vector3(size.x, 0.16, size.y), pos + Vector3.UP * -0.02, "concrete", Color(0.92, 0.91, 0.88), {"skip": ["y-"]})
	k.collide(Vector3(size.x, 0.2, size.y), pos + Vector3.UP * -0.04)
	areas.append({"pos": pos, "yaw": 0.0, "size": size, "kind": "clear"})


func _lot(pos: Vector3, size: Vector2) -> void:
	if size.x < 1.0:
		return
	k.ground(size, pos + Vector3.UP * 0.014, "concrete", Color(0.72, 0.71, 0.69))
	areas.append({"pos": pos, "yaw": 0.0, "size": size, "kind": "clear"})


# ---------------------------------------------------------------- buildings

func _buildings() -> void:
	var shops := Shops.new(b)
	var homes := Homes.new(b)
	shops.hardware(Vector3(-46, 0, -14.3), 0)
	shops.grocery(Vector3(-21, 0, -14.3), 0)
	shops.diner(Vector3(16.5, 0, -12.3), 0)
	shops.pharmacy(Vector3(33, 0, -13.3), 0)
	shops.police(Vector3(55, 0, -14.3), 0)
	shops.gas_station(Vector3(-26, 0, 25), 180)
	shops.warehouse(Vector3(38, 0, 29), 180)
	shops.chapel(Vector3(-60, 0, 30), -90)
	shops.barn(Vector3(-70, 0, 78), 90)
	# South side of Elm Street, facing it.
	homes.family("House1", Vector3(-63, 0, -36.5), 180, 0)
	homes.bungalow("House2", Vector3(-41, 0, -37), 180, 1)
	homes.family("House3", Vector3(-19, 0, -36.5), 180, 2, true)
	homes.bungalow("House4", Vector3(20, 0, -37), 180, 3)
	homes.family("House5", Vector3(42, 0, -36.5), 180, 4)
	homes.bungalow("House6", Vector3(64, 0, -37), 180, 5)
	# North side
	homes.bungalow("House7", Vector3(-62, 0, -65), 0, 4)
	homes.family("House8", Vector3(-40, 0, -65), 0, 3, true)
	homes.bungalow("House9", Vector3(-18, 0, -65.5), 0, 2)
	homes.family("House10", Vector3(20, 0, -65), 0, 1)
	homes.bungalow("House11", Vector3(43, 0, -65.5), 0, 0)
	homes.family("House12", Vector3(65, 0, -65), 0, 5)
	# Edge of town
	homes.family("Farmhouse", Vector3(-42, 0, 82), 180, 0)
	homes.trailer("Trailer1", Vector3(24, 0, 80), 175, 0)
	homes.trailer("Trailer2", Vector3(40, 0, 83), 190, 1)
	homes.trailer("Trailer3", Vector3(57, 0, 80), 170, 2)
	homes.trailer("Trailer4", Vector3(33, 0, 65), 8, 4)
	homes.cabin("Cabin", Vector3(50, 0, -94), 12)
	homes.cabin("Cabin2", Vector3(-56, 0, -96), -35)
	shops.turret_store(Vector3(-52, 0, 13.8), 180)
	shops.taco_shop(Vector3(-12.6, 0, 14.6), 180)
	shops.bunny_cafe(Vector3(-14.2, 0, 37), 90)
	shops.bbq(Vector3(14.2, 0, 33), -90)
	shops.bar(Vector3(13.2, 0, 14.8), 180)
	shops.gun_store(Vector3(-65.4, 0, -13.0), 0)
	shops.sports_store(Vector3(67.4, 0, 14.6), 180)
	Outskirts.new().build(self, shops, homes)


# ---------------------------------------------------------------- cars

func _vehicles() -> void:
	# model, x, z, yaw, searchable, and how full the tank is for those that still drive
	for v: Array in [
			["sedan", -11, 2.2, 95, true], ["pickup", -34, -2.0, -80, true], ["sedan", -52, 1.6, 82, false], ["van", 21.0, -3.5, 100, true],
			["sedan", 30, -2.4, -96, true], ["sedan", 38.5, -2.6, -78, false], ["police", 49, -2.2, -84, true, 0.7], ["police", 59.5, 2.6, 60, true], ["van", 72, 1.8, 88, false],
			["sedan", 1.9, 17, 4, true, 0.45], ["pickup", -2.2, 31, 176, true], ["sedan", 2.4, -22, 12, false], ["sedan", -1.6, -34, 186, true], ["van", 2.2, 47, 8, true],
			["sedan", -30, -51.6, -88, true], ["pickup", 27, -48.6, 92, true, 0.3], ["sedan", 57, -51.4, -100, false], ["sedan", -66, -48.4, 85, true],
			["sedan", 26.0, 10.6, 180, true], ["pickup", 32.2, 10.4, 3, true], ["van", 48.0, 15.2, 200, true, 0.35], ["sedan", 54.6, 11.0, 184, false],
			["sedan", -21.5, 13.8, 84, true], ["van", 24.5, 45, 90, true], ["pickup", -58, 66, 60, true, 0.6], ["sedan", 44, 72, 30, true],
			["sedan", -88, 2.0, 78, true, 0.25], ["sedan", 1.8, -80, 20, true], ["sedan", 79, -30, 176, true], ["sedan", -79.4, -18, 8, false]]:
		car(v)


## Affy's pickup, out of gas between the pumps and the turret shop.
func _affy() -> void:
	var at := Vector3(-38.6, 0, 10.6)
	var yaw := deg_to_rad(150)
	k.marker("affy_truck", at, markers).rotation.y = yaw          # the truck itself drives: see MotorPool
	drivable("pickup", at, yaw, 0.0).add_to_group("affy_pickup", true)
	k.marker("npc_affy", Vector3(-40.6, 0.02, 7.7), markers).rotation.y = 0.35


## One line of a list of cars.
func car(v: Array) -> void:
	if v.size() > 5:
		drivable(v[0], Vector3(v[1], 0, v[2]), deg_to_rad(v[3]), v[5])
	else:
		_car(v[0], Vector3(v[1], 0, v[2]), deg_to_rad(v[3]), v[4])


## Only a place in the map; MotorPool puts the car there.
func drivable(id: String, pos: Vector3, yaw: float, gas: float) -> Marker3D:
	var m: Marker3D = k.marker("car_spot", pos, markers)
	m.rotation.y = yaw
	m.set_meta("kind", id)
	m.set_meta("gas", gas)
	m.set_meta("paint", CAR_COLORS[k.rng.randi() % CAR_COLORS.size()])
	return m


func _car(id: String, pos: Vector3, yaw: float, trunk: bool, paint := Color.TRANSPARENT) -> void:
	var info: Dictionary = load("res://assets/models/%s.res" % id).get_meta("info")
	var s := Vector3(info.size[0], info.size[1], info.size[2])
	var basis := Basis(Vector3.UP, yaw)
	k.prop(id, pos + Vector3.UP * 0.01, yaw, paint if paint.a > 0.0 else CAR_COLORS[k.rng.randi() % CAR_COLORS.size()], Vector3.ZERO, "vehicle", 130.0)
	# Body plus cabin, so bullets pass over the hood.
	k.collide(Vector3(s.x * 0.94, s.y * 0.6, s.z * 0.97), pos + Vector3.UP * s.y * 0.34, &"metal", basis, false, true)
	if id == "van":
		k.collide(Vector3(s.x * 0.92, s.y * 0.5, s.z * 0.8), pos + basis * Vector3(0, s.y * 0.72, s.z * 0.08), &"metal", basis, false, true)
	else:
		k.collide(Vector3(s.x * 0.8, s.y * 0.4, s.z * 0.42), pos + basis * Vector3(0, s.y * 0.78, s.z * 0.04), &"metal", basis, false, true)
	if trunk:
		k.container("trunk", pos + basis * Vector3(0, 0, s.z * 0.5), yaw)
	areas.append({"pos": pos, "yaw": yaw, "size": Vector2(s.x + 0.2, s.z + 0.2), "kind": "clear"})


# ---------------------------------------------------------------- street furniture

func _street_furniture() -> void:
	for x in [-66.0, -44.0, -22.0, 12.0, 34.0, 56.0]:
		_lamp(Vector3(x, 0, 4.7), PI)
	for x in [-56.0, -33.0, -10.0, 23.0, 45.0, 66.0]:
		_lamp(Vector3(x, 0, -4.7), 0.0)
	for x in [-60.0, -30.0, 30.0, 60.0]:
		_lamp(Vector3(x, 0, -46.2), PI)
	for z in [-36.0, -20.0, 20.0, 36.0]:
		_lamp(Vector3(4.7 * signf(z), 0, z), -PI * 0.5 if z > 0 else PI * 0.5)
	# Power line along Main Street and the northern road.
	var last := Vector3.INF
	for x in range(-196, 197, 28):
		last = _pole(Vector3(x if x != 0 else 8, 0, 8.4 if absf(x) < 80 else 6.5), last)
	last = Vector3.INF
	for x in range(-84, 85, 28):
		last = _pole(Vector3(x, 0, -56.4), last)
	for q: Array in [[-13, 6.6], [22, 6.7], [48, -6.6], [-58, -6.5], [36, -46.0], [-24, -54.6]]:
		k.prop("hydrant", Vector3(q[0], 0.06, q[1]), k.rng.randf() * TAU, Color(0.6, 0.16, 0.1), Vector3(0.35, 0.8, 0.35), "prop", 45.0)
	for q: Array in [[-33.5, -27.2, 0], [-8, -26.5, 90], [25.5, -26.4, 0], [44, -27.0, 180], [20.8, 26, 90], [-14.6, 28.0, 90], [71, -23, 90]]:
		k.prop("dumpster", Vector3(q[0], 0.01, q[1]), deg_to_rad(q[2]), [Color(0.16, 0.3, 0.2), Color(0.2, 0.26, 0.34)][k.rng.randi() % 2], Vector3(1.9, 1.3, 1.1), "prop", 70.0)
	for i in 26:
		var spot: Vector2 = [Vector2(-30, -26.5), Vector2(-10, -25), Vector2(24, -25), Vector2(43, -25.5), Vector2(-70, -40), Vector2(-52, -52.0), Vector2(30, -52), Vector2(24, 7.4),
				Vector2(-40, 6.3), Vector2(62, 6.2), Vector2(-6.4, -30), Vector2(6.3, 40), Vector2(50, 78)][i % 13]
		k.prop("trash_bags", Vector3(spot.x + k.rng.randf_range(-3, 3), 0.02, spot.y + k.rng.randf_range(-0.6, 0.6)), k.rng.randf() * TAU, Color.WHITE, Vector3.ZERO, "prop", 45.0, k.rng.randf_range(0.8, 1.15))
	for q: Array in [[8, 3.0, 20], [-7.6, -2.2, 80], [9.2, 5.8, 130], [52, 3.6, 10], [53.8, 4.4, 50], [-30, -45.2, 0], [21, -2.9, 90], [-1.0, 24, 40], [38, 40.5, 70]]:
		k.prop("covered_body", Vector3(q[0], 0.03 if absf(q[1]) < 4.2 else 0.075, q[1]), deg_to_rad(q[2]), Color.WHITE, Vector3.ZERO, "prop", 45.0)
	for q: Array in [[-17, 27.5], [-18.4, 27.3], [55, 27], [-61, 71], [52, 73]]:
		k.prop("tyres", Vector3(q[0], 0.0, q[1]), k.rng.randf() * TAU, Color.WHITE, Vector3(1.1, 0.7, 1.1), "prop", 55.0)
	# Concrete barriers half-blocking the middle of town.
	for q: Array in [[8.6, -1.6, 82], [9.0, 1.9, 98], [-9.0, 7.0, 5], [44.0, 2.6, 75], [44.6, -0.6, 100], [1.6, 9.8, 6], [-3.0, -9.4, -10]]:
		_barrier(Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
	# Bus shelter and benches
	k.box(Vector3(3.6, 0.1, 1.5), Vector3(-65, 2.5, 6.4), "metal", Color(0.4, 0.45, 0.45))
	k.box(Vector3(3.5, 2.0, 0.05), Vector3(-65, 1.4, 7.05), "glass")
	for x in [-66.7, -63.3]:
		k.box(Vector3(0.08, 2.5, 0.08), Vector3(x, 1.25, 7.0), "metal", Color(0.4, 0.45, 0.45), {"solid": true})
		k.box(Vector3(0.08, 2.5, 0.08), Vector3(x, 1.25, 5.8), "metal", Color(0.4, 0.45, 0.45), {"solid": true})
	for q: Array in [[-65, 6.7, 0.0], [20, -6.5, 0.0], [66, 6.7, 0.0], [-6.7, 30, PI * 0.5]]:
		var r := Basis(Vector3.UP, q[2])
		for i in 3:
			k.box(Vector3(1.8, 0.05, 0.13), Vector3(q[0], 0.5, q[1]) + r * Vector3(0, 0, -0.16 + i * 0.16), "planks", Color(0.7, 0.55, 0.4), {"rot": r})
		for sx in [-0.75, 0.75]:
			k.box(Vector3(0.06, 0.48, 0.42), Vector3(q[0], 0.25, q[1]) + r * Vector3(sx, 0, 0), "metal", Color(0.3, 0.3, 0.3), {"rot": r})


func _lamp(pos: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.pipe(pos, pos + Vector3.UP * 0.5, 0.13, "metal", Color(0.42, 0.45, 0.44), 8)
	k.pipe(pos + Vector3.UP * 0.5, pos + Vector3.UP * 6.2, 0.075, "metal", Color(0.42, 0.45, 0.44), 7, 0.05)
	k.pipe(pos + Vector3.UP * 6.15, pos + Vector3.UP * 6.55 + r * Vector3(0, 0, 1.6), 0.04, "metal", Color(0.42, 0.45, 0.44), 6)
	var head := pos + Vector3.UP * 6.52 + r * Vector3(0, 0, 1.9)
	k.box(Vector3(0.3, 0.13, 0.75), head, "metal", Color(0.42, 0.45, 0.44), {"rot": r})
	k.collide(Vector3(0.22, 4.0, 0.22), pos + Vector3.UP * 2.0, &"metal")
	k.marker("street_lamp", head - Vector3.UP * 0.1, markers)


func _pole(pos: Vector3, last: Vector3) -> Vector3:
	k.pipe(pos + Vector3.DOWN * 0.2, pos + Vector3.UP * 8.6, 0.15, "bark", Color(0.75, 0.7, 0.62), 8, 0.1)
	k.box(Vector3(0.12, 0.14, 2.2), pos + Vector3.UP * 8.0, "planks", Color(0.5, 0.45, 0.4))
	k.box(Vector3(0.12, 0.12, 1.6), pos + Vector3.UP * 7.2, "planks", Color(0.5, 0.45, 0.4))
	k.collide(Vector3(0.28, 5.0, 0.28), pos + Vector3.UP * 2.5, &"wood")
	if last != Vector3.INF:
		for o in [-1.0, 0.0, 1.0]:
			var a: Vector3 = last + Vector3(0, 8.12, o)
			var c: Vector3 = pos + Vector3(0, 8.12, o)
			for i in 7:
				var t0 := i / 7.0
				var t1 := (i + 1) / 7.0
				k.pipe(a.lerp(c, t0) + Vector3.DOWN * 4.4 * t0 * (1 - t0), a.lerp(c, t1) + Vector3.DOWN * 4.4 * t1 * (1 - t1), 0.016, "metal", Color(0.07, 0.07, 0.07), 3)
	return pos


func _barrier(pos: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.box(Vector3(2.4, 0.3, 0.6), pos + Vector3.UP * 0.15, "concrete", Color(1.0, 0.98, 0.94), {"rot": r})
	k.box(Vector3(2.4, 0.6, 0.26), pos + Vector3.UP * 0.6, "concrete", Color(1.0, 0.98, 0.94), {"rot": r})
	k.collide(Vector3(2.4, 0.9, 0.5), pos + Vector3.UP * 0.45, &"concrete", r)


# ---------------------------------------------------------------- yards

func _yards() -> void:
	# Picket fences in front, board fences between back gardens; gaps where paths run.
	for x in [-63.0, -41.0, -19.0, 20.0, 42.0, 64.0]:
		for side: Array in [[-44.4, 1.0], [-55.8, -1.0]]:
			_picket(Vector3(x - 9.0, 0, side[0]), Vector3(x - 1.4, 0, side[0]))
			_picket(Vector3(x + 2.6, 0, side[0]), Vector3(x + 9.0, 0, side[0]))
	for x in [-52.0, -30.0, 31.0, 53.0]:
		_boards(Vector3(x, 0, -43.5), Vector3(x, 0, -34.0))
		_boards(Vector3(x, 0, -58.5), Vector3(x, 0, -78.0))
	for r: Array in [[-73.0, -55.0], [-50.0, -31.0], [32.0, 50.0], [55.0, 72.0]]:
		_boards(Vector3(r[0], 0, -78.5), Vector3(r[1], 0, -78.5))
	# Freight yard
	_boards(Vector3(60, 0, 8), Vector3(60, 0, 50), "corrugated", 2.4)
	_boards(Vector3(18, 0, 52.5), Vector3(34, 0, 52.5), "corrugated", 2.4)
	_boards(Vector3(41, 0, 52.5), Vector3(60, 0, 52.5), "corrugated", 2.4)
	for q: Array in [[22.0, 48.0, 0.0, Color(0.6, 0.25, 0.17)], [22.2, 48.0, 2.62, Color(0.25, 0.4, 0.5)], [50.0, 47.6, 0.0, Color(0.32, 0.45, 0.3)]]:   # shipping containers
		k.box(Vector3(6.1, 2.6, 2.44), Vector3(q[0], q[2] + 1.31, q[1]), "corrugated", q[3] * 1.5, {"solid": true, "foot": 0.7})
	# Field crop rows are drawn as tall grass by the ground mask.
	areas.append({"pos": Vector3(-90, 0, 50), "yaw": 0.0, "size": Vector2(34, 40), "kind": "field"})
	areas.append({"pos": Vector3(80, 0, 54), "yaw": 0.0, "size": Vector2(28, 28), "kind": "field"})
	for r: Array in [[Vector3(-106, 0, 29), Vector3(-73, 0, 29)], [Vector3(-73, 0, 29), Vector3(-73, 0, 62)], [Vector3(-90, 0, 98), Vector3(-52, 0, 98)], [Vector3(66, 0, 40), Vector3(66, 0, 72)]]:
		_rails(r[0], r[1])
	# Graves beside the chapel
	for i in 14:
		var p := Vector3(-76 + (i % 4) * 2.4 + k.rng.randf_range(-0.2, 0.2), 0, 20 + (i / 4) * 2.8)
		var lean := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, k.rng.randf_range(-0.12, 0.12))
		k.box(Vector3(0.65, 0.95, 0.14), p + Vector3.UP * 0.42, "concrete", Color(0.78, 0.79, 0.76), {"rot": lean, "solid": true, "foot": 0.5})
		areas.append({"pos": p + Vector3(0.9, 0, 0), "yaw": 0.0, "size": Vector2(1.7, 0.8), "kind": "dirt"})


func _picket(a: Vector3, c: Vector3) -> void:
	var length := a.distance_to(c)
	var n := int(length / 0.17)
	for y in [0.32, 0.78]:
		k.box(Vector3(length, 0.07, 0.03), (a + c) * 0.5 + Vector3.UP * y, "trim", Color(0.95, 0.94, 0.9), {"uv": Vector2(0, 0.03)})
	for i in n:
		if k.rng.randf() < 0.13:
			continue
		var p := a.lerp(c, (i + 0.5) / n)
		k.box(Vector3(0.09, 1.0, 0.02), p + Vector3(0, 0.5, 0.025), "trim", Color(0.95, 0.94, 0.9), {"skip": ["y-", "x+", "x-"], "rot": Basis(Vector3.BACK, k.rng.randf_range(-0.03, 0.03)), "uv": Vector2(i * 0.11, 0.03)})
	k.collide(Vector3(length, 1.0, 0.08), (a + c) * 0.5 + Vector3.UP * 0.5, &"wood")


func _boards(a: Vector3, c: Vector3, mat := "planks", h := 1.9) -> void:
	var length := a.distance_to(c)
	var r := Basis(Vector3.UP, atan2(-(c.z - a.z), c.x - a.x))
	var n := maxi(1, roundi(length / 2.4))
	for i in n + 1:
		k.box(Vector3(0.12, h + 0.1, 0.12), a.lerp(c, float(i) / n) + Vector3.UP * h * 0.5, "planks", Color(0.55, 0.48, 0.42))
	for i in n:
		var mid := a.lerp(c, (i + 0.5) / n)
		var tone: float = k.rng.randf_range(0.72, 0.95)
		k.box(Vector3(length / n, h - 0.12, 0.05), mid + Vector3.UP * (h * 0.5 + 0.04 + k.rng.randf_range(-0.03, 0.03)), mat, Color(tone, tone * 0.94, tone * 0.88), {"rot": r, "foot": 0.5, "uv": Vector2(i * 0.7, 0)})
	k.collide(Vector3(length, h, 0.14), (a + c) * 0.5 + Vector3.UP * h * 0.5, &"wood" if mat == "planks" else &"metal", r)


func _rails(a: Vector3, c: Vector3) -> void:
	var length := a.distance_to(c)
	var r := Basis(Vector3.UP, atan2(-(c.z - a.z), c.x - a.x))
	var n := int(length / 3.0)
	for i in n + 1:
		k.box(Vector3(0.14, 1.25, 0.14), a.lerp(c, float(i) / n) + Vector3.UP * 0.6, "planks", Color(0.6, 0.52, 0.45), {"solid": true})
	for i in n:
		if k.rng.randf() < 0.18:
			continue
		for y in [0.45, 0.95]:
			k.box(Vector3(length / n, 0.12, 0.05), a.lerp(c, (i + 0.5) / n) + Vector3.UP * y, "planks", Color(0.62, 0.54, 0.46), {"rot": r * Basis(Vector3.BACK, k.rng.randf_range(-0.03, 0.03))})


# ---------------------------------------------------------------- set pieces

## Abandoned roadblock where Main Street leaves town to the east.
func _checkpoint() -> void:
	for q: Array in [[94, -5.2, 90], [94, -2.6, 90], [94, 5.4, 90], [96.5, 8.6, 20]]:
		_barrier(Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
	for q: Array in [[91.0, 7.0, 0], [88.6, 8.2, 90], [91.0, -7.4, 180], [97.6, 2.2, 90]]:
		k.prop("sandbags", Vector3(q[0], 0.0, q[1]), deg_to_rad(q[2]), Color.WHITE, Vector3(2.4, 0.9, 0.7), "prop", 80.0)
	_car("police", Vector3(90, 0, 2.4), 0.5, true)
	_car("van", Vector3(101, 0, -3.0), 1.75, true)
	for z in [-13.0, 13.5]:       # tents
		var c := Vector3(95, 0, z)
		for s in [-1.0, 1.0]:
			var r := Basis(Vector3.BACK, -s * 0.95)
			k.box(Vector3(3.1, 0.04, 6.0), c + Vector3(s * 1.45, 1.35 + 0.15, 0), "plaster", Color(0.36, 0.38, 0.26), {"rot": Basis(Vector3.BACK, -s * 0.8)})
		k.collide(Vector3(0.1, 2.4, 0.1), c + Vector3(0, 1.2, 2.8), &"metal")
		k.collide(Vector3(0.1, 2.4, 0.1), c + Vector3(0, 1.2, -2.8), &"metal")
		k.pipe(c + Vector3(0, 0, 2.8), c + Vector3(0, 2.6, 2.8), 0.05, "metal", Color(0.5, 0.5, 0.45))
		k.pipe(c + Vector3(0, 0, -2.8), c + Vector3(0, 2.6, -2.8), 0.05, "metal", Color(0.5, 0.5, 0.45))
		k.container("crate", c + Vector3(-0.8, 0, -1.4), 0.1)
		k.container("medbox" if z > 0 else "locker", c + Vector3(0.7, 0, -1.8), 0.0)
		k.prop("covered_body", c + Vector3(-0.8, 0.02, 1.4), 0.1, Color.WHITE, Vector3.ZERO, "prop", 45.0)
		areas.append({"pos": c, "yaw": 0.0, "size": Vector2(6, 8), "kind": "dirt"})
		areas.append({"pos": c, "yaw": 0.0, "size": Vector2(4.5, 6), "kind": "clear"})
	k.marker("loot_spawn", Vector3(92, 0.1, -10), markers)
	k.marker("loot_spawn", Vector3(98, 0.1, 6), markers)
	k.marker("loot_spawn", Vector3(95, 0.1, 13), markers)


## The water tower can be seen from everywhere, so it helps with finding the way.
func _landmarks() -> void:
	var c := Vector3(86, 0, -84)
	var legs: Array[Vector3] = []
	for i in 6:
		var a := TAU * i / 6.0
		legs.append(Vector3(cos(a), 0, sin(a)))
	for i in 6:
		var p := c + legs[i] * 4.6
		var q := c + legs[i] * 3.4 + Vector3.UP * 17
		k.pipe(p, q, 0.2, "metal", Color(0.8, 0.82, 0.82), 8)
		k.collide(Vector3(0.45, 4, 0.45), p + Vector3.UP * 2, &"metal")
		var n := legs[(i + 1) % 6]
		for y in [0.0, 8.5]:
			var t0: float = y / 17.0
			var t1: float = (y + 8.5) / 17.0
			k.pipe(c + legs[i] * lerpf(4.6, 3.4, t0) + Vector3.UP * y, c + n * lerpf(4.6, 3.4, t1) + Vector3.UP * (y + 8.5), 0.05, "metal", Color(0.65, 0.66, 0.66), 5)
			k.pipe(c + legs[i] * lerpf(4.6, 3.4, t1) + Vector3.UP * (y + 8.5), c + n * lerpf(4.6, 3.4, t1) + Vector3.UP * (y + 8.5), 0.07, "metal", Color(0.65, 0.66, 0.66), 5)
	k.pipe(c, c + Vector3.UP * 18, 0.4, "metal", Color(0.75, 0.77, 0.78), 10)
	k.pipe(c + Vector3.UP * 17, c + Vector3.UP * 18.6, 3.2, "metal", Color(0.75, 0.86, 0.86), 24, 5.0)
	k.pipe(c + Vector3.UP * 18.6, c + Vector3.UP * 23.6, 5.0, "metal", Color(0.75, 0.86, 0.86), 24, 5.0)
	k.pipe(c + Vector3.UP * 23.6, c + Vector3.UP * 26.0, 5.1, "metal", Color(0.62, 0.3, 0.22), 24, 0.3)
	k.container("toolbox", c + Vector3(0.9, 0, 0), 0.4)
	k.container("crate", c + Vector3(-1.4, 0, 1.0), -0.4)
	k.marker("loot_spawn", c + Vector3(1.5, 0.1, 2.2), markers)
	areas.append({"pos": c, "yaw": 0.3, "size": Vector2(12, 12), "kind": "dirt"})
	# Playground on the empty corner by the crossing (its swings move, see scenes/world/haunts/)
	var g := Vector3(-12, 0, 56)
	for x in [-1.8, 1.8]:
		k.pipe(g + Vector3(x, 0, -1), g + Vector3(x, 2.4, 0), 0.05, "metal", Color(0.65, 0.25, 0.18), 6)
		k.pipe(g + Vector3(x, 0, 1), g + Vector3(x, 2.4, 0), 0.05, "metal", Color(0.65, 0.25, 0.18), 6)
		k.collide(Vector3(0.2, 2.2, 1.6), g + Vector3(x, 1.1, 0), &"metal")
	k.pipe(g + Vector3(-1.8, 2.4, 0), g + Vector3(1.8, 2.4, 0), 0.05, "metal", Color(0.65, 0.25, 0.18), 6)
	areas.append({"pos": g, "yaw": 0.0, "size": Vector2(9, 7), "kind": "dirt"})
	k.marker("loot_spawn", g + Vector3(0, 0.1, 2), markers)
	# Camp in the south-western woods
	var camp := Vector3(-94, 0, -40)
	for i in 9:
		var a := TAU * i / 9.0
		k.prop("rock_a", camp + Vector3(cos(a), -0.05, sin(a)) * 0.7, a, Color(0.6, 0.58, 0.55), Vector3.ZERO, "prop", 40.0, 0.22)
	k.container("crate", camp + Vector3(2.2, 0, 0.6), -1.0)
	k.container("medbox", camp + Vector3(-1.6, 0, 1.8), 2.4)
	k.marker("loot_spawn", camp + Vector3(0.4, 0.1, 2.0), markers)
	k.marker("campfire", camp, markers)
	areas.append({"pos": camp, "yaw": 0.4, "size": Vector2(8, 7), "kind": "dirt"})


## Loose things lying about outdoors.
func _wild_loot() -> void:
	for q: Array in [[-60, 8.2], [20, 7.6], [70, -8], [-8, 40], [9, 58], [-33, -28.6], [27, -28.2], [48, -29], [-55, -30], [-74, -60], [75, -58], [31, -86], [-30, -88], [-66, 58],
			[-28, 66], [48, 90], [20, 74], [66, 24], [-100, 12], [104, 4], [-20.5, 19], [36, 47], [-88, -80], [88, 40]]:
		k.marker("loot_spawn", Vector3(q[0], 0.1, q[1]), markers)
	for q: Array in [[-78, 3.8, 90], [20.6, 32, 90], [58, 42, -90], [-30, 90, 0]]:
		k.container("crate", Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))


func _spawns() -> void:
	var spawn: Marker3D = k.marker("player_spawn", Vector3(5.0, 0.1, 0.4), k.root)
	spawn.rotation.y = -PI * 0.5              # down Main Street, to the wall at the end of it
	spawn.name = "PlayerSpawn"
	# Horde entry points: the woods all around, road ends, and a few gaps inside the town.
	for gx in 11:
		for gz in 11:
			var at := Vector3(-185 + gx * 37.0 + k.rng.randf_range(-7, 7), 0.1, -185 + gz * 37.0 + k.rng.randf_range(-7, 7))
			if maxf(absf(at.x), absf(at.z)) > 100.0 and _is_open(at) and not no_spawn.any(func(r: Rect2) -> bool: return r.has_point(Vector2(at.x, at.z))):
				k.marker("zombie_spawn", at, markers)
	for q: Array in [[-70, 14], [70, 34], [0, 70], [0, -72], [-88, -26], [88, -26], [10, 62], [-46, 56], [74, -40], [-10, -28.5], [70, 6]]:
		k.marker("zombie_spawn", Vector3(q[0], 0.1, q[1]), markers)


## Not in or right beside a building, a parked car or a yard fence.
func _is_open(at: Vector3) -> bool:
	for f in b.footprints:
		if Vector2(at.x - f.pos.x, at.z - f.pos.z).length() < f.size.length() * 0.5 + 2.0:
			return false
	return true


# ---------------------------------------------------------------- under a roof

## Things standing inside a building go on their own render layer (Graphics.INDOORS).
func mark_indoors() -> void:
	var count := 0
	for n: Node3D in k.visuals.get_children() + k.geo.get_children():
		var is_box: bool = n.scene_file_path != ""          # containers build their mesh when the game runs
		if not (n is MeshInstance3D or is_box) or not _is_indoors(n.position):
			continue
		count += 1
		if is_box:
			n.set_meta("indoors", true)
		else:
			n.layers = 2
			n.visibility_range_end = minf(n.visibility_range_end, 45.0)
	print("indoors: %d things" % count)


func _is_indoors(at: Vector3) -> bool:
	for f in b.footprints:
		var local: Vector3 = (at - f.pos).rotated(Vector3.UP, -f.yaw)
		if absf(local.x) < f.size.x * 0.5 and absf(local.z) < f.size.y * 0.5 and at.y < f.height - 0.2:
			return true
	return false
