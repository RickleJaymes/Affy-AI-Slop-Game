## Shops, public buildings and industry. Each function builds and furnishes one.
extends RefCounted

const DARK := Color(0.32, 0.33, 0.35)

var b: RefCounted      ## Buildings


func _init(buildings: RefCounted) -> void:
	b = buildings


func _w(at: float, w := 1.4, s := "", bottom := 1.0) -> Dictionary:
	var o := {"t": "window", "at": at, "w": w, "bottom": bottom, "top": 2.3}
	if s != "":
		o.s = s
	return o


func _shop(at: float, w: float, s := "broken") -> Dictionary:
	return {"t": "shop", "at": at, "w": w, "bottom": 0.45, "top": 2.7, "s": s}


func _d(at: float, leaf := 75.0, w := 1.2, tint := Color(0.35, 0.36, 0.38)) -> Dictionary:
	return {"t": "door", "at": at, "w": w, "bottom": 0.0, "top": 2.25, "leaf": leaf, "tint": tint}


func _gap(at: float, w := 2.0, top := 2.4) -> Dictionary:
	return {"t": "gap", "at": at, "w": w, "bottom": 0.0, "top": top}


func _awning(x: float, z: float, w: float, tint: Color) -> void:
	var n := int(w / 0.5)
	for i in n:
		b.k.box(Vector3(w / n, 0.04, 1.5), b.p(x - w * 0.5 + (i + 0.5) * w / n, z + 0.7, 2.95), "plaster", tint if i % 2 == 0 else Color(0.9, 0.87, 0.8), {"rot": Basis(Vector3.RIGHT, 0.35)})


func grocery(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Grocery", "pos": pos, "yaw": yaw, "size": Vector2(20, 14), "height": 3.7, "roof": "flat", "wall": "brick", "parapet": 0.9, "floor": "tiles",
			"inner_tint": Color(0.82, 0.84, 0.78), "trim": Color(0.4, 0.42, 0.4),
			"openings": {"front": [_shop(-5.8, 6.4), _gap(0.0), _shop(5.8, 6.4, "clean")], "back": [_d(7.0, 80.0)], "left": [_w(3.0, 1.4, "boarded")]}})
	b.sign_board("HALVORSEN'S GROCERY", 0, 3.95, 7.0, 11, 1.0, Color(0.2, 0.36, 0.26), Color(0.95, 0.9, 0.75))
	_awning(-5.8, 7.0, 7.0, Color(0.25, 0.42, 0.3))
	_awning(5.8, 7.0, 7.0, Color(0.25, 0.42, 0.3))
	b.divider(true, -3.6, -9.76, 9.76, 3.7, [-6.0, 7.0], Color(0.82, 0.84, 0.78))
	for x in [-7.6, -5.0, -2.4]:
		b.shelf(x, 0.6, 5.0, true, 1.7, 0.6, true, 0.45)
	b.shelf(3.0, -3.2, 5.0, false, 1.9, 0.5, true, 0.5)
	b.shelf(9.4, 0.0, 5.0, true, 1.9, 0.5, true, 0.5)
	b.counter(4.6, 2.6, 3.0, true, Color(0.6, 0.62, 0.55))
	b.k.box(Vector3(0.4, 0.3, 0.4), b.p(4.6, 1.8, 1.08), "metal", DARK)
	b.chest("fridge", -9.2, 5.6, 90)
	b.chest("fridge", -9.2, -1.6 - 0.6, 90)
	b.chest("fridge", 0.2, -3.05, 0)
	b.chest("crate", -8.4, -5.9, 0)
	b.chest("crate", -3.0, -6.1, 0)
	b.shelf(2.0, -6.5, 4.0, false, 2.4, 0.6, true, 0.6)
	b.chest("cabinet", 9.2, -5.6, -90)
	b.thing("trash_bags", 5.0, -5.6, 30)
	for q: Array in [[-6.3, 3.4], [-1.0, 1.0], [6.6, -1.4], [2.0, 5.0], [0.0, -5.2]]:
		b.loot(q[0], q[1])
	for q: Array in [[-3.7, 0.0], [6.8, 1.0], [-5.0, -5.0]]:
		b.lurker(q[0], q[1])


func diner(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Diner", "pos": pos, "yaw": yaw, "size": Vector2(14, 10), "height": 3.3, "roof": "flat", "wall": "corrugated", "wall_tint": Color(1.05, 1.08, 1.1), "parapet": 0.6,
			"floor": "tiles", "floor_tint": Color(1, 0.9, 0.85), "inner_tint": Color(0.55, 0.72, 0.7), "trim": Color(0.62, 0.16, 0.13),
			"openings": {"front": [_shop(-4.2, 4.4, "clean"), _gap(0.0, 1.5), _shop(4.2, 4.4)], "back": [_d(-4.6, 70.0), _w(3.6, 1.0)], "right": [_shop(1.8, 3.6, "clean")]}})
	b.sign_board("THE LATE SHIFT  DINER", 0, 3.75, 5.0, 8.5, 0.85, Color(0.55, 0.12, 0.1), Color(1.0, 0.93, 0.8))
	b.divider(true, -2.4, -6.76, 6.76, 3.3, [-3.4], Color(0.55, 0.72, 0.7))
	b.counter(1.6, -0.5, 6.6, false, Color(0.6, 0.2, 0.17), 1.05)
	for i in 6:
		b.k.pipe(b.p(-1.2 + i * 1.1, 0.4), b.p(-1.2 + i * 1.1, 0.4, 0.62), 0.04, "metal", Color(0.8, 0.8, 0.82))
		b.k.pipe(b.p(-1.2 + i * 1.1, 0.4, 0.62), b.p(-1.2 + i * 1.1, 0.4, 0.72), 0.19, "plaster", Color(0.6, 0.15, 0.12), 10)
		b.k.box(Vector3(0.27, 0.01, 0.27), b.p(-1.2 + i * 1.1, 0.4, 0.725), "plaster", Color(0.6, 0.15, 0.12))
	for x in [-5.6, -3.2, 3.4, 5.6]:
		b.table(x, 3.0, 0.8, 1.2, 0.76, Color(0.9, 0.88, 0.85))
		for s in [-1.0, 1.0]:
			b.k.box(Vector3(0.45, 0.45, 1.2), b.p(x + s * 0.72, 3.0, 0.24), "plaster", Color(0.55, 0.14, 0.12), {"solid": true})
			b.k.box(Vector3(0.12, 0.6, 1.2), b.p(x + s * 0.92, 3.0, 0.72), "plaster", Color(0.55, 0.14, 0.12))
	b.counter(2.0, -4.4, 5.0, false, Color(0.7, 0.72, 0.74))
	b.chest("fridge", -1.4, -4.35)
	b.chest("fridge", 6.3, -3.4, -90)
	b.chest("cabinet", -6.45, -3.6, 90)
	b.chest("cabinet", 0.6, -2.0 + 0.0, 0)
	for q: Array in [[-1.6, 1.8], [2.5, -3.4], [4.5, 1.6]]:
		b.loot(q[0], q[1])
	b.lurker(-5.0, 0.6)
	b.lurker(0.5, -3.4)


func pharmacy(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Pharmacy", "pos": pos, "yaw": yaw, "size": Vector2(11, 12), "height": 3.5, "roof": "flat", "wall": "plaster", "wall_tint": Color(0.95, 0.94, 0.9), "parapet": 0.8,
			"floor": "tiles", "inner_tint": Color(0.88, 0.92, 0.9), "trim": Color(0.35, 0.45, 0.42),
			"openings": {"front": [_shop(-3.2, 3.6), _gap(0.6, 1.7), _shop(3.7, 2.6)], "back": [_d(3.4, 60.0)], "left": [_w(0.0, 1.4, "boarded")]}})
	b.sign_board("+  CEDAR PHARMACY", 0, 3.85, 6.0, 8.0, 0.9, Color(0.86, 0.88, 0.84), Color(0.12, 0.42, 0.28))
	b.divider(true, -2.4, -5.26, 5.26, 3.5, [3.4], Color(0.88, 0.92, 0.9))
	b.shelf(-3.6, 1.6, 4.0, true, 1.6, 0.6, true, 0.4)
	b.shelf(-1.2, 1.6, 4.0, true, 1.6, 0.6, true, 0.4)
	b.counter(-1.6, -1.5, 3.6, false, Color(0.75, 0.82, 0.78), 1.05)
	b.chest("medbox", 4.95, 1.0, -90)
	b.chest("medbox", 4.95, 3.0, -90)
	b.chest("medbox", -4.9, -4.2, 90)
	b.chest("medbox", -3.0, -5.45)
	b.chest("cabinet", 0.4, -5.35)
	b.shelf(-1.4, -3.0 + 0.1, 3.0, false, 2.2, 0.5, true, 0.7)
	for q: Array in [[0.9, 3.0], [1.4, -4.0], [-2.4, 4.6]]:
		b.loot(q[0], q[1])
	b.lurker(1.6, 0.4)
	b.lurker(-2.0, -4.2)


func police(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Police", "pos": pos, "yaw": yaw, "size": Vector2(18, 14), "height": 3.6, "roof": "flat", "wall": "brick", "wall_tint": Color(0.8, 0.8, 0.85), "parapet": 0.8,
			"floor": "tiles", "floor_tint": Color(0.8, 0.82, 0.85), "inner_tint": Color(0.62, 0.68, 0.74), "trim": Color(0.75, 0.76, 0.78),
			"openings": {"front": [_w(-6.4, 1.6), _w(-3.4, 1.6), _gap(0.0, 1.8), _w(3.6, 1.6, "boarded"), _w(6.6, 1.6, "boarded")], "back": [_d(-6.0, 65.0), _w(5.0, 1.0, "boarded", 1.5)],
			"left": [_w(3.0), _w(-3.0)], "right": [_w(3.0, 1.4, "boarded")]}})
	b.sign_board("COUNTY SHERIFF", 0, 3.95, 7.0, 8.0, 0.85, Color(0.16, 0.2, 0.3), Color(0.92, 0.88, 0.7))
	var tint := Color(0.62, 0.68, 0.74)
	b.divider(true, -0.8, -8.76, 8.76, 3.6, [-6.0, 0.0, 6.2], tint)
	b.divider(false, 2.2, -6.76, -0.8, 3.6, [-3.6], tint)
	b.counter(0.0, 2.0, 5.0, false, Color(0.45, 0.35, 0.26), 1.1)
	b.table(-6.4, 3.4, 1.7, 0.9)
	b.thing("chair", -6.3, 2.4, 10)
	b.table(6.0, 3.6, 1.7, 0.9)
	b.thing("chair", 6.4, 4.7, 190)
	b.thing("chair", -2.0, 5.9, 200)
	for z in [-6.3, -3.1]:            # cells
		for i in 13:
			b.k.pipe(b.p(-3.4 + 0.0, z + i * 0.18 - 0.2, 0), b.p(-3.4, z + i * 0.18 - 0.2, 2.6), 0.018, "metal", DARK, 5)
		b.k.collide(Vector3(0.08, 2.6, 2.4), b.p(-3.4, z + 0.9, 1.3), &"metal")
	b.k.box(Vector3(5.2, 2.6, 0.12), b.p(-0.8 - 0.05, -3.75, 1.3), "plaster", tint, {"solid": true})
	b.thing("bed", 0.6, -5.4, 0, Color(0.4, 0.42, 0.45), Vector3(1.5, 0.6, 2.1))
	b.chest("locker", 4.0, -6.4)
	b.chest("locker", 5.0, -6.4)
	b.chest("locker", 6.0, -6.4)
	b.chest("crate", 8.1, -5.0, -90)
	b.chest("locker", -8.4, 5.6, 90)
	b.chest("medbox", 8.4, 5.6, -90)
	b.thing("covered_body", -7.0, -3.4, 30)
	for q: Array in [[-4.6, 5.0], [5.0, -3.0], [-6.0, -4.8], [3.0, 1.0]]:
		b.loot(q[0], q[1])
	for q: Array in [[4.6, 1.4], [-6.4, -2.0], [5.6, -2.6], [1.0, -2.2]]:
		b.lurker(q[0], q[1])


func hardware(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Hardware", "pos": pos, "yaw": yaw, "size": Vector2(16, 14), "height": 3.8, "roof": "flat", "wall": "brick", "wall_tint": Color(1.1, 0.95, 0.8), "parapet": 0.8,
			"floor": "concrete", "inner_tint": Color(0.78, 0.72, 0.6), "trim": Color(0.5, 0.36, 0.2),
			"openings": {"front": [_shop(-4.6, 4.8), _gap(0.0), _shop(4.6, 4.8)], "back": [_gap(4.5, 3.0, 2.9)], "right": [_w(-3.0, 1.4, "boarded")]}})
	b.sign_board("RUSK & SONS HARDWARE", 0, 4.0, 7.0, 10.0, 0.95, Color(0.62, 0.36, 0.12), Color(0.98, 0.94, 0.84))
	b.divider(true, -3.0, -7.76, 7.76, 3.8, [-4.5, 4.5], Color(0.78, 0.72, 0.6))
	for x in [-5.4, -2.8]:
		b.shelf(x, 1.4, 5.0, true, 2.0, 0.6, true, 0.5)
	b.shelf(7.4, 1.0, 5.0, true, 2.2, 0.5, true, 0.6)
	b.counter(3.6, 1.6, 3.0, true, Color(0.55, 0.42, 0.28))
	b.chest("toolbox", -7.3, 4.6, 90)
	b.chest("toolbox", -7.3, -1.0, 90)
	b.chest("toolbox", 0.4, -2.5)
	b.chest("toolbox", -6.0, -6.4)
	b.chest("crate", -1.6, -6.2)
	b.chest("crate", 0.2, -6.2)
	for i in 5:
		b.k.box(Vector3(2.8, 0.09, 0.35), b.p(-4.0 + (i % 2) * 0.1, -4.4 + (i % 2) * 0.02, 0.08 + i * 0.1), "planks", Color(1.0, 0.92, 0.8))
	b.k.collide(Vector3(2.8, 0.55, 0.5), b.p(-4.0, -4.4, 0.27), &"wood")
	for q: Array in [[-4.1, 4.0], [1.4, 3.4], [5.4, -0.6], [2.4, -4.6]]:
		b.loot(q[0], q[1])
	for q: Array in [[1.0, 0.0], [-6.4, -4.4], [5.6, 4.0]]:
		b.lurker(q[0], q[1])


func gas_station(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "GasStation", "pos": pos, "yaw": yaw, "size": Vector2(12, 8), "height": 3.2, "roof": "flat", "wall": "plaster", "wall_tint": Color(0.92, 0.9, 0.84), "parapet": 0.5,
			"floor": "tiles", "inner_tint": Color(0.85, 0.85, 0.78), "trim": Color(0.62, 0.2, 0.14),
			"openings": {"front": [_shop(-3.4, 4.4), _gap(0.4, 1.6), _shop(3.8, 3.0, "clean")], "back": [_d(-4.0, 70.0)], "right": [_w(0.0, 1.2, "boarded")]}})
	b.sign_board("GAS  ·  SNACKS  ·  BAIT", 0, 3.35, 4.0, 7.0, 0.7, Color(0.62, 0.2, 0.14), Color(0.96, 0.92, 0.8))
	b.divider(true, -1.7, -5.76, 5.76, 3.2, [-3.0], Color(0.85, 0.85, 0.78))
	b.shelf(-3.6, 1.0, 3.2, true, 1.5, 0.5, true, 0.5)
	b.shelf(-1.6, 1.0, 3.2, true, 1.5, 0.5, true, 0.5)
	b.counter(4.0, 0.2, 2.4, true, Color(0.6, 0.55, 0.45), 1.0)
	b.chest("fridge", 0.6, -1.15)
	b.chest("fridge", 1.6, -1.15)
	b.chest("toolbox", 1.6, -3.5)
	b.chest("crate", 4.4, -3.3)
	b.loot(2.4, 2.4)
	b.loot(-1.0, -3.0)
	b.loot(-4.8, 1.2)
	b.lurker(1.0, 0.6)
	# Forecourt canopy
	for x in [-5.0, 5.0]:
		for z in [8.6, 13.4]:
			b.k.box(Vector3(0.3, 4.4, 0.3), b.p(x, z, 2.2), "metal", Color(0.85, 0.84, 0.8), {"solid": true, "foot": 0.5})
	b.k.box(Vector3(13.5, 0.55, 8.0), b.p(0, 11, 4.65), "metal", Color(0.9, 0.88, 0.82))
	b.k.box(Vector3(13.56, 0.28, 8.06), b.p(0, 11, 4.65), "metal", Color(0.62, 0.17, 0.12))
	b.k.collide(Vector3(13.5, 0.55, 8.0), b.p(0, 11, 4.65), &"metal", Basis.IDENTITY, true)
	for x in [-2.8, 2.8]:
		b.k.box(Vector3(3.6, 0.16, 1.3), b.p(x, 11, 0.08), "concrete", Color(0.95, 0.95, 0.92), {"solid": true})
		b.k.prop("gas_pump", b.p(x - 0.8, 11, 0.16), 0, Color(0.6, 0.18, 0.14), Vector3(0.7, 1.7, 0.5))
		b.k.prop("gas_pump", b.p(x + 0.8, 11, 0.16), PI, Color(0.6, 0.18, 0.14), Vector3(0.7, 1.7, 0.5))
	b.k.pipe(b.p(-9.5, 14), b.p(-9.5, 14, 6.5), 0.12, "metal", Color(0.8, 0.8, 0.78))
	b.sign_board("GAS", -9.5, 6.4, 14, 2.6, 1.7, Color(0.62, 0.17, 0.12), Color(0.97, 0.94, 0.86))
	b.k.collide(Vector3(0.3, 4, 0.3), b.p(-9.5, 14, 2), &"metal")


func warehouse(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Warehouse", "pos": pos, "yaw": yaw, "size": Vector2(28, 20), "height": 6.2, "wall": "corrugated", "wall_tint": Color(0.75, 0.85, 0.9), "roof_mat": "corrugated",
			"roof_tint": Color(0.75, 0.7, 0.66), "rise": 2.0, "floor": "concrete", "inner_tint": Color(0.6, 0.62, 0.6), "trim": Color(0.45, 0.5, 0.52),
			"openings": {"front": [_w(-11.0, 1.6), _gap(-4.0, 4.4, 4.4), _gap(7.0, 4.4, 4.4)], "back": [_d(-10.0, 80.0), _gap(6.0, 4.4, 4.4)],
			"left": [_w(5.0, 1.6), _w(-5.0, 1.6)], "right": [_w(4.0, 1.6, "boarded", 1.4)]}})
	b.sign_board("KESTREL FREIGHT", -4.0, 5.3, 10.0, 9.0, 1.0, Color(0.2, 0.28, 0.34), Color(0.9, 0.9, 0.86))
	b.divider(true, 4.6, -13.76, -8.0, 3.0, [-10.0], Color(0.7, 0.7, 0.66))
	b.divider(false, -8.0, 4.6, 9.76, 3.0, [], Color(0.7, 0.7, 0.66))
	b.table(-12.4, 7.6, 1.0, 1.8)
	b.thing("chair", -11.3, 7.6, -80)
	b.chest("locker", -9.0, 9.4, 180)
	for z in [-6.8, -1.6]:
		for x in [-9.0, -3.2]:
			b.shelf(x, z, 5.4, false, 3.6, 1.1, true, 0.35)
	for q: Array in [[4.0, -3.0, 0.0], [5.4, -3.2, 12.0], [11.8, 2.0, 80.0], [11.6, 6.5, 95.0], [-1.4, 7.6, 180.0], [0.2, 8.0, 190.0], [12.4, -7.8, -90.0]]:
		b.chest("crate", q[0], q[1], q[2])
	for q: Array in [[7.8, -4.6, 1.6], [9.7, -4.3, 1.4], [8.6, -4.5, 1.2, 1.6], [3.0, 2.0, 1.5], [-12.4, -8.2, 1.6], [12.4, -1.5, 1.5]]:
		var s: float = q[2]
		var y: float = q[3] if q.size() > 3 else 0.0
		b.k.box(Vector3.ONE * s, b.p(q[0], q[1], y + s * 0.5), "planks", Color(0.9, 0.82, 0.7), {"solid": true, "foot": 0.7, "rot": Basis(Vector3.UP, q[0])})
	b.chest("toolbox", -13.3, 1.0, 90)
	b.chest("toolbox", 13.4, 9.0, 180)
	b.thing("tyres", 10.0, 8.4, 20, Color.WHITE, Vector3(1.2, 0.7, 1.2))
	for q: Array in [[-6.0, 2.6], [1.6, 4.0], [9.0, 4.0], [-6.0, -4.2], [6.0, -7.6], [-10.5, 6.4]]:
		b.loot(q[0], q[1])
	for q: Array in [[0.0, 0.0], [10.0, -7.0], [-10.0, 2.0], [-6.0, -4.2], [6.0, 6.0]]:
		b.lurker(q[0], q[1])


func chapel(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Chapel", "pos": pos, "yaw": yaw, "size": Vector2(17, 10), "height": 4.2, "rise": 4.2, "wall": "siding", "wall_tint": Color(1.0, 0.99, 0.95),
			"roof_tint": Color(0.5, 0.52, 0.56), "inner_tint": Color(0.88, 0.84, 0.74),
			"openings": {"left": [_gap(0.0, 1.8, 2.8)], "front": [_w(-5.0, 1.0), _w(-1.6, 1.0), _w(1.8, 1.0, "boarded"), _w(5.2, 1.0)], "back": [_w(-5.0, 1.0, "boarded"), _w(-1.6, 1.0), _w(1.8, 1.0), _d(6.4, 60.0)]}})
	# Steeple over the entrance
	b.k.box(Vector3(2.6, 9.6, 2.6), b.p(-7.4, 0, 8.6), "siding", Color(1, 0.99, 0.95), {})
	b.k.box(Vector3(2.9, 0.2, 2.9), b.p(-7.4, 0, 13.4), "trim", b.TRIM)
	for s: Array in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
		var n := Vector3(s[0], 0, s[1])
		var t := Vector3.UP.cross(n)
		var c: Vector3 = b.p(-7.4, 0, 13.5)
		var pts: Array[Vector3] = [c + n * 1.5 - t * 1.5, c + n * 1.5 + t * 1.5, c + Vector3.UP * 5.0]
		b.k.polygon(pts, [Vector2(0, 0), Vector2(3, 0), Vector2(1.5, -5)] as Array[Vector2], "shingles", Color(0.5, 0.52, 0.56), [1, 1, 1])
	b.k.box(Vector3(0.12, 1.5, 0.12), b.p(-7.4, 0, 19.1), "metal", DARK)
	b.k.box(Vector3(0.12, 0.12, 0.8), b.p(-7.4, 0, 19.4), "metal", DARK)
	for i in 5:
		for s in [-1.0, 1.0]:
			if i == 2 and s > 0:
				continue
			var x := -4.6 + i * 1.9
			b.k.box(Vector3(0.42, 0.08, 3.0), b.p(x, s * 2.7, 0.45), "planks", Color(0.7, 0.55, 0.42))
			b.k.box(Vector3(0.07, 0.95, 3.0), b.p(x - 0.22, s * 2.7, 0.5), "planks", Color(0.7, 0.55, 0.42))
			b.k.collide(Vector3(0.5, 0.95, 3.0), b.p(x, s * 2.7, 0.48), &"wood")
	b.table(6.4, 0.0, 1.0, 2.4, 1.0, Color(0.75, 0.6, 0.45))
	b.thing("covered_body", 1.0, 2.6, 85)
	b.thing("covered_body", 4.6, 3.4, 95)
	b.thing("covered_body", 4.7, -3.0, 80)
	b.chest("crate", 7.6, 3.6, -90)
	b.chest("medbox", 7.6, -3.8, -90)
	b.loot(5.0, 1.0)
	b.loot(-6.0, 3.6)
	b.lurker(0.0, 0.0)
	b.lurker(6.0, -2.4)


func barn(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Barn", "pos": pos, "yaw": yaw, "size": Vector2(12, 16), "height": 4.4, "rise": 3.4, "wall": "planks", "wall_tint": Color(0.85, 0.36, 0.28), "roof_mat": "corrugated",
			"roof_tint": Color(0.8, 0.72, 0.66), "floor": "planks", "floor_tint": Color(0.7, 0.62, 0.5), "inner_tint": Color(0.6, 0.48, 0.36), "trim": Color(0.92, 0.9, 0.85),
			"openings": {"front": [_gap(0.0, 3.6, 3.4)], "back": [_gap(0.0, 2.4, 2.8)], "left": [_w(3.0, 1.0)], "right": [_w(-3.0, 1.0)]}})
	for q: Array in [[-4.6, 5.6, 0.0], [-4.6, 4.2, 0.0], [-4.5, 4.9, 0.85], [4.6, -5.8, 0.0], [4.5, -4.4, 0.0], [-4.7, -6.2, 0.0]]:
		b.k.box(Vector3(1.5, 0.85, 1.1), b.p(q[0], q[1], q[2] + 0.43), "planks", Color(1.5, 1.25, 0.6), {"solid": true, "foot": 0.7})   # hay
	for z in [-4.0, 0.0, 4.0]:
		for x in [-3.0, 3.0]:
			b.k.box(Vector3(0.22, 4.4, 0.22), b.p(x, z, 2.2), "planks", Color(0.6, 0.5, 0.4), {"solid": true})
	b.chest("toolbox", 5.4, 2.0, -90)
	b.chest("toolbox", -5.4, -2.0, 90)
	b.chest("crate", 4.6, 6.4, -90)
	b.loot(-1.4, -3.0)
	b.loot(1.8, 3.0)
	b.lurker(0.0, -1.0)
	b.lurker(-1.6, 3.0)
