## Shops, public buildings and industry. Each function builds and furnishes one.
extends RefCounted

const DARK := Color(0.32, 0.33, 0.35)

const Fittings := preload("res://tools/town/fittings.gd")

var b: RefCounted      ## Buildings
var f: RefCounted      ## Fittings


func _init(buildings: RefCounted) -> void:
	b = buildings
	f = Fittings.new(buildings)


## Something to read: part of the story ("story_<id>") or a stray page ("note_<id>").
func _page(id: String, x: float, z: float, y: float) -> void:
	b.k.marker(id, b.p(x, z, y), b.spots).rotation.y = b.k.at.basis.get_euler().y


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
	b.shell({"id": "Grocery", "loot": "grocery", "pos": pos, "yaw": yaw, "size": Vector2(20, 14), "height": 3.7, "roof": "flat", "wall": "brick", "parapet": 0.9, "floor": "tiles",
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
	f.checkout(3.4, 3.4)
	f.checkout(5.6, 3.4)
	f.label("2", 5.25, 2.3, 2.3, 0.16, Color(0.6, 0.1, 0.06))
	f.label("1", 3.05, 2.3, 2.3, 0.16, Color(0.6, 0.1, 0.06))
	f.produce(-5.4, 5.0, 4.2)
	f.produce(8.9, 4.2, 3.0, -90)
	f.freezer(4.4, -0.4, 4.4)
	f.cart(0.6, 4.6, 25)
	f.cart(-1.0, 6.0, 100, true)
	f.cart(8.0, 6.2, 80)
	for q: Array in [[-7.6, "CANNED GOODS"], [-5.0, "CEREAL  ·  BREAD"], [-2.4, "SODA  ·  SNACKS"]]:
		b.k.box(Vector3(1.6, 0.36, 0.04), b.p(q[0], 3.3, 2.75), "plaster", Color(0.16, 0.32, 0.22))
		f.label(q[1], q[0], 2.75, 3.33, 0.13, Color(0.95, 0.9, 0.75))
	f.lamp(-5.0, 1.0, 3.2, Color(0.75, 0.95, 0.75), 0.55, 8.0, true)
	f.lamp(4.6, 2.0, 3.2, Color(0.8, 0.95, 0.8), 0.5, 7.0)
	_page("note_grocery", 5.55, 4.4, 0.92)
	b.chest("fridge", -9.2, 5.6, 90)
	b.chest("fridge", -9.2, -1.6 - 0.6, 90)
	b.chest("fridge", 0.2, -3.05, 0)
	b.chest("crate", -8.4, -5.9, 0)
	b.chest("crate", -3.0, -6.1, 0)
	b.shelf(2.0, -6.5, 4.0, false, 2.4, 0.6, true, 0.6)
	b.chest("cabinet", 9.2, -5.6, -90)
	b.thing("trash_bags", 5.0, -5.6, 30, Color.WHITE, Vector3(1.3, 0.55, 1.0))
	for q: Array in [[-6.3, 3.4], [-1.0, 1.0], [6.6, -1.4], [2.0, 5.0], [0.0, -5.2]]:
		b.loot(q[0], q[1])
	for q: Array in [[-3.7, 0.0], [6.8, 1.0], [-5.0, -5.0]]:
		b.lurker(q[0], q[1])


func diner(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Diner", "loot": "kitchen", "pos": pos, "yaw": yaw, "size": Vector2(14, 10), "height": 3.3, "roof": "flat", "wall": "corrugated", "wall_tint": Color(1.05, 1.08, 1.1), "parapet": 0.6,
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
	f.jukebox(-6.3, 0.6, 90)
	f.neon("EAT", -5.6, 2.6, 5.12, 0.5, f.PINK)
	f.frame(-5.6, 2.6, 5.1, 1.7, 0.75, f.CYAN)
	f.board(["MEATLOAF  6.50", "EGGS ANY WAY  4", "PIE  3", "COFFEE  FREE"], 2.6, 2.3, -2.3, 2.6, 1.0, Color(0.07, 0.09, 0.08), Color(0.9, 0.88, 0.75))
	for z in [-0.4, 1.4, 3.2]:           # checkerboard down the aisle
		for x in 12:
			b.k.box(Vector3(0.6, 0.008, 0.6), b.p(-6.2 + x * 1.2 + (0.6 if z == 1.4 else 0.0), z + 0.9, 0.034), "tiles", Color(0.12, 0.12, 0.13), {"skip": ["y-", "x+", "x-", "z+", "z-"]})
	f.lamp(-4.0, 2.4, 2.8, Color(1.0, 0.45, 0.5), 0.5, 6.0)
	b.chest("fridge", -1.4, -4.35)
	b.chest("fridge", 6.3, -3.4, -90)
	b.chest("cabinet", -6.45, -3.6, 90)
	b.chest("cabinet", 0.6, -2.0 + 0.0, 0)
	for q: Array in [[-1.6, 1.8], [2.5, -3.4], [4.5, 1.6]]:
		b.loot(q[0], q[1])
	b.lurker(-5.0, 0.6)
	var bd: Marker3D = b.k.marker("npc_bd", b.p(2.6, -1.5, 0.03), b.spots)      # behind the counter
	bd.rotation.y = b.k.at.basis.get_euler().y + PI


func pharmacy(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Pharmacy", "loot": "pharmacy", "goods": [Color(0.9, 0.92, 0.92), Color(0.75, 0.85, 0.82), Color(0.25, 0.5, 0.42), Color(0.7, 0.2, 0.2), Color(0.85, 0.7, 0.4)], "pos": pos, "yaw": yaw, "size": Vector2(11, 12), "height": 3.5, "roof": "flat", "wall": "plaster", "wall_tint": Color(0.95, 0.94, 0.9), "parapet": 0.8,
			"floor": "tiles", "inner_tint": Color(0.88, 0.92, 0.9), "trim": Color(0.35, 0.45, 0.42),
			"openings": {"front": [_shop(-3.2, 3.6), _gap(0.6, 1.7), _shop(3.7, 2.6)], "back": [_d(3.4, 60.0)], "left": [_w(0.0, 1.4, "boarded")]}})
	b.sign_board("+  CEDAR PHARMACY", 0, 3.85, 6.0, 8.0, 0.9, Color(0.86, 0.88, 0.84), Color(0.12, 0.42, 0.28))
	b.divider(true, -2.4, -5.26, 5.26, 3.5, [3.4], Color(0.88, 0.92, 0.9))
	b.shelf(-3.6, 1.6, 4.0, true, 1.6, 0.6, true, 0.4)
	b.shelf(-1.2, 1.6, 4.0, true, 1.6, 0.6, true, 0.4)
	b.counter(-1.6, -1.5, 3.6, false, Color(0.75, 0.82, 0.78), 1.05)
	f.till(-0.6, -1.5, 1.08)
	f.frame(4.4, 2.95, 6.08, 0.9, 0.9, f.GREEN)
	f.neon("+", 4.4, 2.98, 6.1, 0.9, f.GREEN)
	b.k.box(Vector3(3.4, 0.4, 0.05), b.p(-1.6, -2.28, 2.75), "plaster", Color(0.12, 0.42, 0.28))
	f.label("PRESCRIPTIONS", -1.6, 2.75, -2.24, 0.24, Color(0.95, 0.95, 0.9))
	for x in [2.4, 3.1, 3.8]:
		b.thing("chair", x, 0.0, 0)
	f.poster(-5.24, 1.7, 0.0, 0.7, 1.0, Color(0.5, 0.75, 0.75), 90)
	f.poster(-5.24, 1.7, 3.2, 0.7, 1.0, Color(0.85, 0.75, 0.5), 90)
	f.lamp(0.0, 2.0, 3.0, Color(0.7, 1.0, 0.85), 0.55, 7.0, true)
	_page("story_pharmacy", -2.4, -1.45, 1.1)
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
	b.shell({"id": "Police", "loot": "police", "pos": pos, "yaw": yaw, "size": Vector2(18, 14), "height": 3.6, "roof": "flat", "wall": "brick", "wall_tint": Color(0.8, 0.8, 0.85), "parapet": 0.8,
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
		var bars := 7 if z < -5.0 else 13          # the door of the one at the back stands open
		for i in bars:
			b.k.pipe(b.p(-3.4 + 0.0, z + i * 0.18 - 0.2, 0), b.p(-3.4, z + i * 0.18 - 0.2, 2.6), 0.018, "metal", DARK, 5)
		b.k.collide(Vector3(0.08, 2.6, bars * 0.18 + 0.06), b.p(-3.4, z - 0.29 + bars * 0.09, 1.3), &"metal")
		if bars == 7:
			var hinge: float = z + 6 * 0.18 - 0.2
			for i in range(1, 7):
				b.k.pipe(b.p(-3.4 - i * 0.18, hinge, 0.05), b.p(-3.4 - i * 0.18, hinge, 2.3), 0.018, "metal", DARK, 5)
			for y: float in [0.05, 2.3]:
				b.k.pipe(b.p(-3.4, hinge, y), b.p(-4.5, hinge, y), 0.024, "metal", DARK, 5)
			b.k.collide(Vector3(1.1, 2.3, 0.08), b.p(-3.95, hinge, 1.17), &"metal")
	b.k.box(Vector3(5.2, 2.6, 0.12), b.p(-0.8 - 0.05, -3.75, 1.3), "plaster", tint, {"solid": true})
	b.thing("bed", 0.6, -6.0, 90, Color(0.4, 0.42, 0.45), Vector3(1.5, 0.6, 2.1))
	b.chest("locker", 4.0, -6.4)
	b.chest("locker", 5.0, -6.4)
	b.chest("locker", 6.0, -6.4)
	b.chest("crate", 8.1, -5.0, -90)
	b.chest("locker", -8.4, 5.6, 90)
	b.chest("medbox", 8.4, 5.6, -90)
	f.rack(5.0, -6.72, 2.9, 0, ["shotgun", "rifle", "spas"], Color(0.22, 0.25, 0.3), 2.65, 1.0)
	f.board(["MISSING", "BRANNOCK NIGHT SHIFT", "11 MEN", "SINCE THURSDAY"], -8.72, 1.8, 0.7, 1.7, 1.1, Color(0.5, 0.38, 0.24), Color(0.95, 0.92, 0.82), 90)
	for i in 5:
		f.poster(-8.7, 1.5 + (i % 2) * 0.5, -1.4 - i * 0.62, 0.36, 0.5, [Color(0.8, 0.78, 0.7), Color(0.6, 0.62, 0.66)][i % 2], 90)
	f.poster(2.12, 1.7, -2.2, 0.8, 1.1, Color(0.2, 0.3, 0.5), -90)
	f.lamp(0.0, 3.6, 3.1, Color(0.6, 0.75, 1.0), 0.6, 8.0)
	f.lamp(5.4, -4.0, 3.1, Color(1.0, 0.3, 0.2), 0.5, 6.0, true)
	_page("story_police", -6.6, 3.5, 0.8)
	_page("note_cell", 0.6, -5.8, 0.62)
	b.thing("covered_body", -7.0, -3.4, 30)
	for q: Array in [[-4.6, 5.0], [5.0, -3.0], [-6.0, -4.8], [3.0, 1.0]]:
		b.loot(q[0], q[1])
	for q: Array in [[4.6, 1.4], [-6.4, -2.0], [5.6, -2.6], [1.0, -2.2]]:
		b.lurker(q[0], q[1])


func hardware(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Hardware", "loot": "hardware", "goods": [Color(0.75, 0.38, 0.08), Color(0.3, 0.32, 0.34), Color(0.55, 0.45, 0.3), Color(0.65, 0.55, 0.1), Color(0.5, 0.12, 0.08)], "pos": pos, "yaw": yaw, "size": Vector2(16, 14), "height": 3.8, "roof": "flat", "wall": "brick", "wall_tint": Color(1.1, 0.95, 0.8), "parapet": 0.8,
			"floor": "concrete", "inner_mat": "brick", "inner_tint": Color(1.15, 1.0, 0.82), "trim": Color(0.5, 0.36, 0.2),
			"openings": {"front": [_shop(-4.6, 4.8), _gap(0.0), _shop(4.6, 4.8)], "back": [_gap(4.5, 3.0, 2.9)], "right": [_w(-3.0, 1.4, "boarded")]}})
	b.sign_board("RUSK & SONS HARDWARE", 0, 4.0, 7.0, 10.0, 0.95, Color(0.62, 0.36, 0.12), Color(0.98, 0.94, 0.84))
	b.divider(true, -3.0, -7.76, 7.76, 3.8, [-4.5, 4.5], Color(1.15, 1.0, 0.82))
	for x in [-5.4, -2.8]:
		b.shelf(x, 1.4, 5.0, true, 2.0, 0.6, true, 0.5)
	b.shelf(7.4, 1.0, 5.0, true, 2.2, 0.5, true, 0.6)
	b.counter(3.6, 1.6, 3.0, true, Color(0.55, 0.42, 0.28))
	f.till(3.6, 0.9, 0.95, -90)
	f.rack(-7.7, 2.0, 3.6, 90, ["axe", "crowbar", "sledge", "machete", "axe", "crowbar", "sledge"], Color(0.85, 0.68, 0.45))
	f.rack(1.9, -2.9, 3.0, 0, ["axe", "sledge", "crowbar", "axe", "crowbar"], Color(0.85, 0.68, 0.45))
	f.paint_shelf(-0.4, 1.4, 4.2, 90)
	for i in 7:           # lumber leaning in the corner
		b.k.box(Vector3(0.14, 3.1, 0.045), b.p(6.3 + i * 0.17, -2.72, 1.5), "planks", Color(1.0, 0.9, 0.72) * (0.8 + 0.05 * i), {"rot": Basis(Vector3.RIGHT, -0.12)})
	b.k.box(Vector3(2.6, 0.4, 0.05), b.p(-4.6, -2.88, 3.0), "plaster", Color(0.62, 0.36, 0.12))
	f.label("LUMBER  ·  NAILS", -4.6, 3.0, -2.84, 0.22, Color(0.98, 0.94, 0.84))
	f.lamp(-1.6, 2.0, 3.3, Color(1.0, 0.72, 0.4), 0.6, 8.0)
	_page("note_hardware", 3.6, 2.4, 0.97)
	b.chest("toolbox", -7.3, 4.6, 90)
	b.chest("toolbox", -7.3, -1.0, 90)
	b.chest("toolbox", 0.4, -2.5)
	b.chest("toolbox", -7.3, -3.7, 90)
	b.chest("crate", 7.3, -5.0, -90)
	for i in 5:
		b.k.box(Vector3(2.8, 0.09, 0.35), b.p(-4.0 + (i % 2) * 0.1, -4.4 + (i % 2) * 0.02, 0.08 + i * 0.1), "planks", Color(1.0, 0.92, 0.8))
	b.k.collide(Vector3(2.8, 0.55, 0.5), b.p(-4.0, -4.4, 0.27), &"wood")
	for q: Array in [[-4.1, 4.0], [1.4, 3.4], [5.4, -0.6], [2.4, -4.6]]:
		b.loot(q[0], q[1])
	for q: Array in [[1.0, 0.0], [-6.4, -4.4], [5.6, 4.0]]:
		b.lurker(q[0], q[1])


func gas_station(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "GasStation", "loot": "garage", "pos": pos, "yaw": yaw, "size": Vector2(12, 8), "height": 3.2, "roof": "flat", "wall": "plaster", "wall_tint": Color(0.92, 0.9, 0.84), "parapet": 0.5,
			"floor": "tiles", "inner_tint": Color(0.85, 0.85, 0.78), "trim": Color(0.62, 0.2, 0.14),
			"openings": {"front": [_shop(-3.4, 4.4), _gap(0.4, 1.6), _shop(3.8, 3.0, "clean")], "back": [_d(-4.0, 70.0)], "right": [_w(0.0, 1.2, "boarded")]}})
	b.sign_board("GAS  ·  SNACKS  ·  BAIT", 0, 3.35, 4.0, 7.0, 0.7, Color(0.62, 0.2, 0.14), Color(0.96, 0.92, 0.8))
	b.divider(true, -1.7, -5.76, 5.76, 3.2, [-3.0], Color(0.85, 0.85, 0.78))
	b.shelf(-3.6, 1.0, 3.2, true, 1.5, 0.5, true, 0.5)
	b.shelf(-1.6, 1.0, 3.2, true, 1.5, 0.5, true, 0.5)
	b.counter(4.0, 0.2, 2.4, true, Color(0.6, 0.55, 0.45), 1.0)
	f.till(4.0, 0.7, 1.03, -90)
	f.neon("OPEN", 3.8, 1.9, 4.1, 0.36, f.RED)
	f.frame(3.8, 1.9, 4.09, 1.35, 0.5, f.CYAN)
	f.freezer(-5.2, 0.8, 2.4, 90)
	f.lamp(0.0, 1.2, 2.9, Color(0.85, 0.95, 1.0), 0.5, 6.0, true)
	_page("note_gas", 4.0, -0.4, 1.03)
	b.chest("fridge", 0.6, -1.15)
	b.chest("fridge", 1.6, -1.15)
	b.chest("toolbox", 1.6, -3.5)
	b.chest("crate", 4.4, -3.3)
	b.loot(2.4, 2.4)
	b.loot(-1.0, -3.0)
	b.loot(-4.6, 3.3)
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
		b.k.marker("fuel_pump", b.p(x, 11, 0.16), b.spots)
		b.k.prop("gas_pump", b.p(x - 0.8, 11, 0.16), 0, Color(0.6, 0.18, 0.14), Vector3(0.7, 1.7, 0.5))
		b.k.prop("gas_pump", b.p(x + 0.8, 11, 0.16), PI, Color(0.6, 0.18, 0.14), Vector3(0.7, 1.7, 0.5))
	b.k.pipe(b.p(8.4, 15.4), b.p(8.4, 15.4, 6.5), 0.12, "metal", Color(0.8, 0.8, 0.78))
	b.sign_board("GAS", 8.4, 6.4, 15.4, 2.6, 1.7, Color(0.62, 0.17, 0.12), Color(0.97, 0.94, 0.86))
	b.k.collide(Vector3(0.3, 4, 0.3), b.p(8.4, 15.4, 2), &"metal")


func warehouse(pos: Vector3, yaw: float, id := "Warehouse", title := "KESTREL FREIGHT", tint := Color(0.75, 0.85, 0.9)) -> void:
	b.shell({"id": id, "pos": pos, "yaw": yaw, "size": Vector2(28, 20), "height": 6.2, "wall": "corrugated", "wall_tint": tint, "roof_mat": "corrugated",
			"roof_tint": Color(0.75, 0.7, 0.66), "rise": 2.0, "floor": "concrete", "inner_tint": Color(0.6, 0.62, 0.6), "trim": Color(0.45, 0.5, 0.52),
			"openings": {"front": [_w(-11.0, 1.6), _gap(-4.0, 4.4, 4.4), _gap(7.0, 4.4, 4.4)], "back": [_d(-10.0, 80.0), _gap(6.0, 4.4, 4.4)],
			"left": [_w(5.0, 1.6), _w(-5.0, 1.6)], "right": [_w(4.0, 1.6, "boarded", 1.4)]}})
	b.sign_board(title, -4.0, 5.3, 10.0, 9.0, 1.0, Color(0.2, 0.28, 0.34), Color(0.9, 0.9, 0.86))
	b.divider(true, 4.6, -13.76, -8.0, 3.0, [-10.0], Color(0.7, 0.7, 0.66))
	b.divider(false, -8.0, 4.6, 9.76, 3.0, [], Color(0.7, 0.7, 0.66))
	b.table(-12.4, 7.6, 1.0, 1.8)
	b.thing("chair", -11.3, 7.6, -80)
	if id == "Mill":
		_page("story_mill", -12.4, 7.5, 0.8)
		f.board(["DAYS WITHOUT", "AN ACCIDENT", "0"], -8.1, 1.9, 7.4, 1.5, 1.1, Color(0.85, 0.75, 0.2), Color(0.1, 0.1, 0.1), -90)
		f.lamp(-10.8, 7.0, 2.7, Color(1.0, 0.6, 0.3), 0.6, 6.0, true)
	else:
		_page("note_freight", -12.4, 7.5, 0.8)
	b.chest("locker", -9.0, 9.4, 180)
	for z in [-6.8, -1.6]:
		for x in [-9.0, -3.2]:
			b.shelf(x, z, 5.4, false, 3.6, 1.1, true, 0.35)
	for q: Array in [[4.0, -3.0, 0.0], [5.4, -3.2, 12.0], [11.8, 2.0, 80.0], [11.6, 6.5, 95.0], [-1.4, 7.6, 180.0], [0.2, 8.0, 190.0], [12.4, -7.8, -90.0]]:
		b.chest("crate", q[0], q[1], q[2])
	for q: Array in [[7.8, -4.6, 1.6], [9.7, -4.3, 1.4], [8.6, -4.5, 1.2, 1.6], [3.0, 2.0, 1.5], [-12.4, -8.6, 1.6], [12.4, -1.5, 1.5]]:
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
	_page("note_chapel", 6.4, 0.4, 1.03)
	f.lamp(5.6, 0.0, 2.6, Color(1.0, 0.62, 0.3), 0.5, 6.0, true)
	b.chest("crate", 7.6, 3.6, -90)
	b.chest("medbox", 7.6, -3.8, -90)
	b.loot(5.0, 1.0)
	b.loot(-6.0, 3.6)
	b.lurker(0.0, 0.0)
	b.lurker(6.0, -2.4)


func barn(pos: Vector3, yaw: float, id := "Barn") -> void:
	b.shell({"id": id, "pos": pos, "yaw": yaw, "size": Vector2(12, 16), "height": 4.4, "rise": 3.4, "wall": "planks", "wall_tint": Color(0.85, 0.36, 0.28), "roof_mat": "corrugated",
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


## This Old Man's shop on Main Street: guns in the window and one on a pedestal.
func turret_store(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "TurretStore", "loot": "hardware", "goods": [Color(0.25, 0.3, 0.2), Color(0.35, 0.35, 0.33), Color(0.5, 0.42, 0.2)], "pos": pos, "yaw": yaw, "size": Vector2(12, 10), "height": 3.5, "roof": "flat", "wall": "brick", "wall_tint": Color(0.72, 0.66, 0.62), "parapet": 0.9,
			"floor": "planks", "floor_tint": Color(0.7, 0.6, 0.5), "inner_tint": Color(0.5, 0.42, 0.34), "trim": Color(0.28, 0.3, 0.26),
			"openings": {"front": [_shop(-3.5, 3.8, "clean"), _gap(0.0, 1.7), _shop(3.5, 3.8, "clean")], "back": [_d(-4.4, 70.0)], "left": [_w(0.0, 1.2, "boarded")]}})
	b.sign_board("THIS OLD MAN'S TURRETS", 0, 3.85, 5.0, 9.6, 0.9, Color(0.2, 0.22, 0.18), Color(0.95, 0.7, 0.25))
	var wood := Color(0.62, 0.48, 0.36)
	for x in [-3.6, 3.6]:        # shop window platforms
		b.k.box(Vector3(3.4, 0.32, 1.3), b.p(x, 3.8, 0.18), "planks", wood, {"solid": true})
		for dx in [-0.9, 0.9]:
			b.k.marker("turret_display", b.p(x + dx, 3.8, 0.34), b.spots).rotation.y = b.k.at.basis.get_euler().y + PI + dx * 0.3
	b.counter(2.4, -1.6, 3.4, false, Color(0.42, 0.32, 0.22), 1.02)
	b.k.marker("turret_counter", b.p(2.4, -1.4, 1.05), b.spots)
	b.shelf(3.4, -4.4, 4.4, false, 2.2, 0.5, true, 0.7)
	b.shelf(5.5, 0.6, 3.4, true, 1.9, 0.45, true, 0.6)
	b.chest("toolbox", -5.4, 1.8, 90)
	b.chest("crate", -1.6, -4.3)
	b.chest("toolbox", 0.2, -4.4)
	# The pedestal, with a rug, a rope and a little sign
	b.rug(-3.6, -1.6, 2.2, 2.2, Color(0.34, 0.07, 0.08))
	b.k.box(Vector3(1.2, 0.3, 1.2), b.p(-3.6, -1.6, 0.19), "planks", Color(0.4, 0.28, 0.2), {"solid": true})
	b.k.marker("turret_wife", b.p(-3.6, -1.6, 0.34), b.spots).rotation.y = b.k.at.basis.get_euler().y + PI
	for sx in [-1.0, 1.0]:
		b.k.pipe(b.p(-3.6 + sx * 1.05, -0.5), b.p(-3.6 + sx * 1.05, -0.5, 0.9), 0.025, "metal", Color(0.85, 0.65, 0.25), 8)
	b.k.pipe(b.p(-4.65, -0.5, 0.84), b.p(-3.6, -0.5, 0.66), 0.018, "plaster", Color(0.5, 0.06, 0.08), 6)
	b.k.pipe(b.p(-3.6, -0.5, 0.66), b.p(-2.55, -0.5, 0.84), 0.018, "plaster", Color(0.5, 0.06, 0.08), 6)
	b.sign_board("NOT FOR SALE", -3.6, 2.2, -4.7, 1.9, 0.34, Color(0.4, 0.3, 0.2), Color(0.95, 0.88, 0.7))
	var man: Marker3D = b.k.marker("npc_old_man", b.p(0.0, -1.8, 0.03), b.spots)
	man.rotation.y = b.k.at.basis.get_euler().y + PI
	b.loot(4.4, 1.6)


## A row of rooms, each with its own door to the car park.
func motel(pos: Vector3, yaw: float) -> void:
	var front := []
	for i in 5:
		front.append(_d(-10.6 + i * 5.2, 70.0 if i != 3 else 20.0, 1.15, Color(0.2, 0.36, 0.36)))
		front.append(_w(-8.8 + i * 5.2, 1.3))
	b.shell({"id": "Motel", "pos": pos, "yaw": yaw, "size": Vector2(26.4, 7.4), "height": 3.0, "roof": "flat", "wall": "plaster", "wall_tint": Color(0.86, 0.74, 0.62), "parapet": 0.4,
			"floor": "planks", "inner_tint": Color(0.62, 0.62, 0.52), "trim": Color(0.24, 0.4, 0.4), "openings": {"front": front, "back": [_w(-7.6, 0.8), _w(2.6, 0.8), _w(8.0, 0.8)]}})
	b.sign_board("PINE REST MOTEL", 0, 3.3, 3.7, 9.0, 0.8, Color(0.15, 0.3, 0.3), Color(1.0, 0.86, 0.6))
	b.k.box(Vector3(26.4, 0.1, 1.7), b.p(0, 4.4, 2.75), "corrugated", Color(0.6, 0.6, 0.58))
	for i in 6:
		b.k.box(Vector3(0.12, 2.7, 0.12), b.p(-13.0 + i * 5.2, 5.1, 1.35), "trim", Color(0.24, 0.4, 0.4), {"solid": true})
	for i in 5:
		var x := -10.4 + i * 5.2
		if i > 0:
			b.divider(false, x - 2.6, -3.46, 3.46, 3.0, [-2.4] if i == 2 else [], Color(0.62, 0.62, 0.52))
		b.thing("bed", x + 1.1, -2.2, 0, [Color(0.5, 0.2, 0.18), Color(0.2, 0.3, 0.36), Color(0.45, 0.4, 0.22)][i % 3], Vector3(1.5, 0.6, 2.1))
		b.chest(["cabinet", "medbox", "cabinet", "locker", "cabinet"][i], x - 1.7, -3.15)
		b.lurker(x - 0.8, 0.4 if i % 2 else -0.4)
	b.k.box(Vector3(0.46, 0.55, 0.42), b.p(0.0, -3.1, 0.275), "planks", Color(0.45, 0.34, 0.26), {"solid": true})
	_page("note_motel", 0.0, -3.05, 0.56)
	b.loot(-10.8, 0.8)
	b.loot(5.0, 0.8)
	b.loot(-5.6, 1.0)


func school(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "School", "loot": "school", "pos": pos, "yaw": yaw, "size": Vector2(30, 16), "height": 3.8, "roof": "flat", "wall": "brick", "wall_tint": Color(1.05, 0.9, 0.82), "parapet": 0.8,
			"floor": "tiles", "floor_tint": Color(0.85, 0.9, 0.82), "inner_tint": Color(0.7, 0.78, 0.7), "trim": Color(0.8, 0.8, 0.76),
			"openings": {"front": [_w(-12.4, 2.0), _w(-9.0, 2.0), _w(-5.6, 2.0), _gap(0.0, 2.6), _w(5.6, 2.0), _w(9.0, 2.0), _w(12.4, 2.0)],
			"back": [_w(-11.0, 2.0), _w(-7.0, 2.0), _gap(0.0, 2.0), _w(7.0, 2.0), _w(11.0, 2.0)], "left": [_d(0.0, 80.0)], "right": [_d(0.0, 80.0)]}})
	b.sign_board("CEDAR FALLS ELEMENTARY", 0, 4.15, 8.0, 13.0, 0.95, Color(0.24, 0.3, 0.22), Color(0.95, 0.92, 0.8))
	var tint := Color(0.7, 0.78, 0.7)
	b.divider(true, 1.6, -14.76, -2.2, 3.8, [-12.6, -4.6], tint)        # hall runs left to right
	b.divider(true, 1.6, 2.2, 14.76, 3.8, [4.6, 12.6], tint)
	b.divider(true, -1.6, -14.76, -2.2, 3.8, [-4.6, -12.6], tint)
	b.divider(true, -1.6, 2.2, 14.76, 3.8, [4.6, 12.6], tint)
	for x in [-2.2, 2.2]:
		b.divider(false, x, 1.6, 7.76, 3.8, [], tint)
		b.divider(false, x, -7.76, -1.6, 3.8, [], tint)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for i in 6:
				var x: float = sx * (6.0 + (i % 3) * 2.5)
				var z: float = sz * (3.9 + (i / 3) * 2.0)
				if b.k.rng.randf() < 0.8:
					b.table(x, z, 0.8, 0.5, 0.68, Color(0.9, 0.8, 0.62))
					b.thing("chair", x + 0.1, z + 0.62 * sz, 180 if sz < 0 else 0)
			b.k.box(Vector3(0.05, 1.2, 3.0), b.p(sx * 14.7, sz * 4.8, 1.7), "plaster", Color(0.1, 0.17, 0.12))
	_page("story_school", -7.4, 3.9, 0.72)
	f.lamp(-7.4, 4.4, 3.2, Color(1.0, 0.8, 0.55), 0.55, 7.0)
	for i in 5:
		f.poster(-13.6 + i * 2.1, 1.7, 1.51, 0.6, 0.45, Color.from_hsv(i * 0.19, 0.5, 0.75), 180)
		f.poster(4.6 + i * 1.9, 1.8, -1.51, 0.6, 0.45, Color.from_hsv(i * 0.23 + 0.1, 0.5, 0.75), 0)
	for i in 6:
		b.chest("locker" if i % 2 == 0 else "cabinet", -10.4 + i * 0.9, 1.05 + 0.0, 180)
	b.chest("locker", 8.0, -1.05)
	b.chest("locker", 9.0, -1.05)
	b.chest("medbox", 14.4, 6.8, -90)
	b.chest("crate", -14.0, -6.9, 90)
	for q: Array in [[-1.0, 0.0], [12.0, 0.2], [-13.2, 3.0], [5.0, -6.9], [4.2, 6.9]]:
		b.loot(q[0], q[1])
	for q: Array in [[0.0, 5.0], [-7.0, 0.0], [6.0, 0.0], [-4.2, 3.0], [4.2, -3.0], [-10.6, -6.9], [10.6, 6.9], [0.0, -5.0]]:
		b.lurker(q[0], q[1])


func clinic(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Clinic", "loot": "medical", "pos": pos, "yaw": yaw, "size": Vector2(20, 13), "height": 3.6, "roof": "flat", "wall": "plaster", "wall_tint": Color(0.86, 0.9, 0.9), "parapet": 0.7,
			"floor": "tiles", "inner_tint": Color(0.78, 0.86, 0.86), "trim": Color(0.3, 0.42, 0.46),
			"openings": {"front": [_shop(-6.0, 4.4), _gap(0.0, 2.4), _w(5.0, 1.6), _w(8.0, 1.6, "boarded")], "back": [_w(-7.0), _d(-1.2, 70.0), _w(4.0), _w(8.0)], "left": [_w(-3.0)]}})
	b.sign_board("COUNTY CLINIC  +", 0, 3.95, 6.5, 9.0, 0.95, Color(0.8, 0.84, 0.84), Color(0.62, 0.1, 0.1))
	var tint := Color(0.78, 0.86, 0.86)
	b.divider(true, 0.0, -9.76, 9.76, 3.6, [-6.6, 0.0, 7.0], tint)
	for x in [-3.4, 3.4]:
		b.divider(false, x, -6.26, 0.0, 3.6, [-2.0], tint)
	b.counter(4.6, 2.6, 3.6, false, Color(0.7, 0.78, 0.8), 1.05)
	for q: Array in [[-7.6, -4.6, 0], [-5.0, -4.6, 0], [6.0, -4.6, 0], [8.6, -4.6, 0]]:
		b.thing("bed", q[0], q[1], q[2], Color(0.55, 0.66, 0.68), Vector3(1.5, 0.6, 2.1))
	for x in [-8.6, -7.4, -6.2]:
		b.thing("chair", x, 1.0, 0)
	for q: Array in [[-1.6, -5.9, 0], [0.4 + 1.2, -5.9, 0], [9.4, 1.2, -90], [9.4, 3.0, -90], [-9.4, -1.2, 90]]:
		b.chest("medbox", q[0], q[1], q[2])
	_page("story_clinic", 4.0, 2.6, 1.08)
	f.lamp(4.6, 3.6, 3.1, Color(0.7, 0.95, 1.0), 0.6, 8.0, true)
	f.lamp(-6.0, -3.4, 3.1, Color(0.7, 0.95, 1.0), 0.5, 7.0)
	b.chest("cabinet", 5.0, 0.75)
	b.chest("fridge", 2.7, -5.7)
	b.thing("covered_body", -2.0, 3.6, 40)
	b.thing("covered_body", 5.4, -2.2, 90)
	for q: Array in [[0.2, 3.4], [-6.0, -2.0], [7.0, -2.2], [0.4, -3.4]]:
		b.loot(q[0], q[1])
	for q: Array in [[-3.0, 2.2], [0.0, -2.6], [-6.4, -2.2], [7.4, -1.6], [7.0, 4.6]]:
		b.lurker(q[0], q[1])


func hangar(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Hangar", "loot": "garage", "pos": pos, "yaw": yaw, "size": Vector2(22, 14), "height": 5.6, "rise": 2.4, "wall": "corrugated", "wall_tint": Color(0.82, 0.84, 0.78), "roof_mat": "corrugated", "roof_tint": Color(0.62, 0.64, 0.6),
			"floor": "concrete", "inner_tint": Color(0.56, 0.58, 0.55), "trim": Color(0.4, 0.42, 0.38), "openings": {"front": [_gap(0.0, 13.0, 4.6)], "back": [_d(-8.0, 70.0), _w(4.0, 1.6)], "left": [_w(0.0, 1.6)]}})
	b.sign_board("FIELD 7", 0, 5.15, 7.0, 4.6, 0.8, Color(0.24, 0.27, 0.2), Color(0.9, 0.88, 0.74))
	for q: Array in [[-9.6, -4.6, 1.5], [-8.0, -5.4, 1.1], [9.6, 3.6, 1.4], [9.4, -5.6, 1.6]]:
		b.k.box(Vector3.ONE * q[2], b.p(q[0], q[1], q[2] * 0.5), "planks", Color(0.62, 0.62, 0.46), {"solid": true, "foot": 0.7, "rot": Basis(Vector3.UP, q[0])})
	b.table(4.0, -5.6, 2.6, 0.9, 0.86)
	b.shelf(-3.6, -6.2, 5.0, false, 2.4, 0.7, true, 0.5)
	b.chest("toolbox", -10.3, 1.0, 90)
	b.chest("toolbox", 7.0, -6.2)
	b.chest("crate", 10.0, 0.6, -90)
	b.chest("locker", 10.3, -2.4, -90)
	b.chest("locker", 10.3, -3.4, -90)
	b.thing("tyres", -9.0, 5.0, 40, Color.WHITE, Vector3(1.2, 0.7, 1.2))
	for q: Array in [[0.0, 0.0], [6.0, 3.0], [-6.0, -2.0]]:
		b.loot(q[0], q[1])
	for q: Array in [[-4.0, 1.0], [3.0, -3.0], [7.6, -0.6]]:
		b.lurker(q[0], q[1])


## Big Moist's place on the corner: a giant taco on the roof, a hot kitchen and one arcade machine.
func taco_shop(pos: Vector3, yaw: float) -> void:
	var teal := Color(0.08, 0.42, 0.4)
	var orange := Color(0.82, 0.4, 0.14)
	b.shell({"id": "TacoShop", "loot": "taco", "goods": [Color(0.75, 0.15, 0.08), Color(0.8, 0.55, 0.1), Color(0.25, 0.4, 0.12), Color(0.85, 0.8, 0.65)], "pos": pos, "yaw": yaw, "size": Vector2(11, 10), "height": 3.4,
			"roof": "flat", "wall": "plaster", "wall_tint": Color(0.88, 0.5, 0.26), "parapet": 0.7, "floor": "tiles", "floor_tint": Color(1.0, 0.72, 0.5), "inner_tint": Color(0.85, 0.66, 0.36), "trim": teal,
			"openings": {"front": [_shop(-3.4, 3.4, "clean"), _gap(0.0, 1.6), _shop(3.4, 3.4)], "back": [_d(4.0, 70.0, 1.1, teal)], "left": [_shop(1.8, 3.2, "clean")]}})
	b.sign_board("BIG MOIST'S TACOS", 0, 3.75, 5.06, 7.4, 0.95, Color(0.4, 0.07, 0.06), Color(1.0, 0.82, 0.35), true)
	f.frame(0, 3.75, 5.14, 7.6, 1.1, f.AMBER)
	f.taco(0.0, 3.4, 4.95, 2.0)
	_awning(-3.4, 5.0, 3.8, teal)
	_awning(3.4, 5.0, 3.8, teal)
	b.divider(true, -2.6, -5.26, 5.26, 3.4, [4.0], Color(0.85, 0.66, 0.36))
	b.k.box(Vector3(10.4, 0.9, 0.02), b.p(0, -2.51, 0.48), "tiles", teal * 1.6)
	b.counter(-1.4, -0.5, 5.4, false, orange, 1.06, 0.7)
	b.counter(1.0, -1.4, 1.2, true, orange, 1.06, 0.6)
	f.till(0.4, -0.5, 1.09)
	for i in 5:           # salsa bar
		b.k.box(Vector3(0.24, 0.1, 0.24), b.p(-3.6 + i * 0.32, -0.42, 1.11), "metal", f.STEEL)
		b.k.box(Vector3(0.2, 0.02, 0.2), b.p(-3.6 + i * 0.32, -0.42, 1.165), "plaster", [Color(0.6, 0.06, 0.03), Color(0.2, 0.38, 0.08), Color(0.75, 0.4, 0.05), Color(0.9, 0.88, 0.8), Color(0.3, 0.1, 0.05)][i])
	f.board(["TACO  2", "TACO GRANDE  4", "THE MOIST ONE  9", "NO REFUNDS"], -2.6, 2.5, -2.45, 3.2, 1.2, Color(0.08, 0.1, 0.09), Color(1.0, 0.85, 0.45))
	f.neon("TACOS", 1.6, 2.6, -2.45, 0.55, f.PINK)
	f.frame(1.6, 2.6, -2.47, 2.1, 0.85, f.GREEN)
	f.booth(-3.6, 3.0, Color(0.6, 0.12, 0.08), Color(0.95, 0.85, 0.6))
	f.booth(3.7, 3.0, teal, Color(0.95, 0.85, 0.6))
	for x in [-3.2, -2.0, -0.8]:
		f.stool(x, 0.5, Color(0.65, 0.14, 0.08))
	f.arcade(4.85, 0.1, -90, Color(0.2, 0.1, 0.35))
	for z in [1.2, 2.8, 4.2]:
		f.paper_flags(-5.2, 5.2, z, 3.2)
	f.cactus(-4.95, 1.35)
	f.cactus(1.5, 4.4, 0.8)
	b.rug(0.0, 2.6, 1.7, 3.2, Color(0.45, 0.1, 0.06))
	# Kitchen
	b.counter(-2.4, -4.5, 4.4, false, Color(0.7, 0.72, 0.74))
	b.k.box(Vector3(1.6, 0.06, 0.55), b.p(-3.2, -4.45, 0.98), "metal", Color(0.09, 0.09, 0.1))
	b.k.box(Vector3(2.0, 0.5, 0.8), b.p(-3.2, -4.4, 2.4), "metal", f.STEEL)
	b.k.box(Vector3(0.5, 1.0, 0.5), b.p(-3.2, -4.5, 3.0), "metal", f.STEEL * 0.9)
	b.chest("fridge", 0.5, -4.45)
	# The walk-in: nobody chains a man to a fridge for no reason
	b.k.box(Vector3(1.5, 2.2, 0.1), b.p(1.98, -4.72, 1.1), "metal", Color(0.3, 0.32, 0.34))
	for x: float in [1.27, 2.69]:
		b.k.box(Vector3(0.08, 2.2, 0.8), b.p(x, -4.3, 1.1), "metal", Color(0.62, 0.64, 0.66), {"solid": true})
	b.k.box(Vector3(1.5, 0.08, 0.8), b.p(1.98, -4.3, 2.2), "metal", Color(0.62, 0.64, 0.66), {"solid": true})
	b.k.box(Vector3(0.8, 0.45, 0.45), b.p(1.98, -4.42, 0.28), "planks", Color(0.5, 0.4, 0.3), {"solid": true})
	b.k.box(Vector3(0.5, 0.36, 0.3), b.p(1.98, -4.46, 0.7), "plaster", Color(0.12, 0.12, 0.13))
	b.k.box(Vector3(0.3, 0.2, 0.2), b.p(2.42, -4.1, 0.13), "metal", Color(0.12, 0.13, 0.16))
	b.k.pipe(b.p(2.42, -4.1, 0.24), b.p(2.1, -4.3, 0.52), 0.012, "metal", Color(0.4, 0.05, 0.04), 5)
	f.neon("DAY 47", 1.98, 0.72, -4.3, 0.09, f.GREEN)
	b.k.marker("story_freezer", b.p(1.98, -4.1, 0.7), b.spots)
	b.k.marker("kyle", b.p(2.0, -3.55, 0.03), b.spots).rotation.y = b.k.at.basis.get_euler().y
	b.chest("cabinet", -4.95, -3.3, 90)
	b.chest("crate", 4.7, -3.45, -90)
	f.lamp(0.0, 2.4, 2.9, Color(1.0, 0.62, 0.3), 0.8, 7.5)
	f.lamp(-2.4, -3.8, 2.6, Color(1.0, 0.5, 0.25), 0.5, 5.0)
	_page("note_taco", 0.95, -0.4, 1.09)
	for q: Array in [[0.4, 1.4], [-1.0, -3.4], [-2.0, 1.6]]:
		b.loot(q[0], q[1])
	b.k.marker("npc_moist", b.p(-0.9, -1.5, 0.03), b.spots).rotation.y = b.k.at.basis.get_euler().y + PI


## Barred windows and a wall of guns. Worth the fight.
func gun_store(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "GunStore", "loot": "gun_store", "goods": [Color(0.3, 0.34, 0.2), Color(0.55, 0.45, 0.2), Color(0.25, 0.25, 0.26), Color(0.6, 0.25, 0.1)], "pos": pos, "yaw": yaw, "size": Vector2(12, 11), "height": 3.5,
			"roof": "flat", "wall": "brick", "wall_tint": Color(0.62, 0.56, 0.52), "parapet": 0.9, "floor": "planks", "floor_tint": Color(0.55, 0.45, 0.36), "inner_mat": "planks", "inner_tint": Color(0.62, 0.56, 0.44), "trim": Color(0.16, 0.18, 0.14),
			"openings": {"front": [_shop(-3.7, 3.4), _gap(0.0, 1.5), _shop(3.7, 3.4)], "back": [_d(4.6, 50.0)]}})
	b.sign_board("DEAD AIM  GUNS & AMMO", 0, 3.85, 5.56, 9.0, 0.9, Color(0.14, 0.15, 0.12), Color(0.9, 0.3, 0.12))
	for x in [-3.7, 3.7]:           # bars, one set torn open
		for i in 12:
			if x > 0 and i in [4, 5, 6, 7]:
				continue
			b.k.pipe(b.p(x - 1.6 + i * 0.29, 5.6, 0.5), b.p(x - 1.6 + i * 0.29, 5.6, 2.7), 0.016, "metal", DARK, 5)
		for q: Array in ([[0.0, 3.3]] if x < 0 else [[-1.16, 0.95], [1.16, 0.95]]):
			b.k.pane(Vector3(q[1], 2.2, 0.08), b.p(x + q[0], 5.6, 1.6))
	b.divider(true, -3.0, -5.76, 5.76, 3.5, [4.6], Color(0.62, 0.56, 0.44))
	f.rack(-3.3, -2.9, 3.4, 0, ["rifle", "shotgun", "sniper", "spas", "lmg", "smg"], Color(0.72, 0.6, 0.42), 1.95, 1.5)
	f.rack(0.6, -2.9, 3.0, 0, ["shotgun", "rifle", "crossbow", "rifle"], Color(0.72, 0.6, 0.42), 1.95, 1.5)
	f.rack(-5.72, 0.8, 3.2, 90, ["rifle", "sniper", "smg", "shotgun"], Color(0.72, 0.6, 0.42), 1.9, 1.4)
	f.gun_case(-1.4, -1.2, 5.6)
	f.till(1.0, -1.2, 0.98)
	f.neon("AMMO", 3.7, 2.35, 5.3, 0.4, f.AMBER)
	f.neon("AMMO", 4.4, 2.6, -2.88, 0.36, f.AMBER)
	f.ammo_pile(-4.4, 3.8, 20)
	f.ammo_pile(3.0, 2.4, 95)
	b.shelf(5.4, 0.8, 4.0, true, 1.9, 0.5, true, 0.65)
	b.shelf(0.0, 2.4, 2.4, true, 1.3, 0.6, true, 0.6)
	for i in 3:
		f.target(-5.73, 2.1, 3.4 + i * 0.7, 0.55, 90)
	b.chest("locker", -5.0, -5.1)
	b.chest("locker", -4.1, -5.1)
	b.chest("locker", -3.2, -5.1)
	b.chest("crate", 2.6, -4.9)
	b.chest("crate", 1.4, -4.9)
	b.k.box(Vector3(1.7, 0.9, 0.8), b.p(-1.0, -3.7, 0.45), "planks", Color(0.5, 0.4, 0.3), {"solid": true})      # workbench
	f.lamp(-1.6, 0.2, 2.5, Color(1.0, 0.78, 0.5), 1.1, 8.0)
	f.lamp(3.0, 2.6, 2.7, Color(1.0, 0.7, 0.4), 0.7, 6.0)
	f.lamp(-2.6, -4.0, 2.9, Color(1.0, 0.25, 0.15), 0.6, 6.0)
	_page("note_guns", -0.2, -1.2, 0.98)
	for q: Array in [[1.6, 0.6], [-3.4, 1.6], [0.6, -4.2], [3.6, 4.0]]:
		b.loot(q[0], q[1])
	for q: Array in [[2.4, 1.6], [-2.2, 1.0], [2.6, -3.8], [-4.0, 3.0]]:
		b.lurker(q[0], q[1])


## Dark wood, bottles lit from below, and nobody left to serve.
func bar(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "Bar", "loot": "bar", "pos": pos, "yaw": yaw, "size": Vector2(10.4, 11), "height": 3.3, "roof": "flat", "wall": "planks", "wall_tint": Color(0.42, 0.32, 0.26), "parapet": 0.8,
			"floor": "planks", "floor_tint": Color(0.42, 0.32, 0.25), "inner_mat": "planks", "inner_tint": Color(0.5, 0.3, 0.24), "trim": Color(0.2, 0.12, 0.08),
			"openings": {"front": [_w(-3.2, 2.2), _d(0.0, 80.0, 1.3, Color(0.4, 0.1, 0.08)), _w(3.2, 2.2, "boarded")], "back": [_d(-3.6, 60.0)], "right": [_w(-1.0, 1.0, "boarded", 1.4)]}})
	b.sign_board("THE LAST ROUND", 0, 3.65, 5.56, 6.4, 0.85, Color(0.1, 0.07, 0.06), Color(0.95, 0.75, 0.4))
	f.neon("BAR", -3.9, 2.75, 5.7, 0.55, f.PINK)
	f.frame(-3.9, 2.75, 5.68, 1.35, 0.8, f.CYAN)
	f.back_bar(1.4, -4.9, 5.6, f.AMBER)
	b.counter(1.4, -3.0, 5.8, false, Color(0.4, 0.22, 0.14), 1.1, 0.6)
	for i in 5:
		f.stool(-0.9 + i * 1.15, -2.2, Color(0.45, 0.08, 0.06), 0.78)
	f.pool_table(-2.2, 1.6, 90)
	b.k.box(Vector3(0.7, 0.2, 1.5), b.p(-2.2, 1.6, 2.2), "metal", Color(0.1, 0.3, 0.18))
	b.k.box(Vector3(0.5, 0.02, 1.3), b.p(-2.2, 1.6, 2.09), "neon", Color(0.75, 0.68, 0.45))
	f.target(-5.06, 1.8, 3.8, 0.7, 90)
	f.jukebox(4.7, 1.8, -90)
	f.arcade(4.75, 3.4, -90, Color(0.5, 0.1, 0.08), "INSERT\nCOIN")
	b.table(2.4, 1.0, 0.8, 0.8, 0.78, Color(0.6, 0.42, 0.3))
	b.table(2.2, 3.6, 0.8, 0.8, 0.78, Color(0.6, 0.42, 0.3))
	for q: Array in [[1.7, 1.0, 90], [3.1, 1.1, -100], [2.2, 4.3, 170], [1.5, 3.5, 80]]:
		b.thing("chair", q[0], q[1], q[2])
	b.chest("fridge", -1.9, -4.95)
	b.chest("cabinet", 4.7, -3.8, -90)
	b.chest("crate", -4.6, -2.6, 90)
	f.lamp(-2.2, 1.6, 2.0, Color(1.0, 0.85, 0.55), 0.7, 5.0)
	f.lamp(1.4, -4.2, 1.9, Color(1.0, 0.5, 0.2), 0.7, 5.5)
	f.lamp(3.6, 2.6, 2.4, Color(1.0, 0.25, 0.6), 0.45, 5.0)
	_page("note_bar", 0.6, -2.95, 1.13)
	for q: Array in [[-3.6, 4.2], [2.8, -3.9], [0.0, 2.0]]:
		b.loot(q[0], q[1])
	for q: Array in [[3.4, -0.6], [-3.8, -0.8], [0.0, 3.4]]:
		b.lurker(q[0], q[1])


## Bunny cafe: rabbits have the floor, coffee on the counter, and nothing goes unrecorded.
func bunny_cafe(pos: Vector3, yaw: float) -> void:
	var rose := Color(0.5, 0.2, 0.27)
	var cream := Color(0.82, 0.76, 0.66)
	b.shell({"id": "BunnyCafe", "loot": "kitchen", "goods": [Color(0.4, 0.24, 0.14), Color(0.8, 0.74, 0.62), Color(0.5, 0.2, 0.27), Color(0.16, 0.3, 0.2)], "pos": pos, "yaw": yaw, "size": Vector2(11, 10), "height": 3.4,
			"roof": "flat", "wall": "plaster", "wall_tint": Color(0.66, 0.46, 0.46), "parapet": 0.7, "floor": "planks", "floor_tint": Color(0.62, 0.46, 0.34), "inner_tint": cream, "trim": rose,
			"openings": {"front": [_shop(-3.4, 3.4, "clean"), _d(0.0, 80.0, 1.4, rose), _shop(3.4, 3.4, "clean")], "left": [_w(1.0, 1.6)]}})
	b.sign_board("BIG BUNNY BAR", 0, 3.75, 5.06, 7.0, 0.95, Color(0.16, 0.07, 0.1), Color(0.95, 0.78, 0.72), true)
	f.frame(0, 3.75, 5.14, 7.2, 1.1, f.PINK)
	b.k.prop("bunny", b.p(0, 3.2, 3.5), b.yaw(180.0), Color(0.86, 0.84, 0.8), Vector3.ZERO, "prop", 160.0, 11.0)
	_awning(-3.4, 5.0, 3.8, rose)
	_awning(3.4, 5.0, 3.8, rose)
	# Counter, coffee and the wall of screens
	b.counter(-0.3, -2.2, 6.6, false, Color(0.42, 0.26, 0.17), 1.06, 0.7)
	f.till(-2.4, -2.2, 1.09)
	_coffee_machine(1.7, -2.3, 1.07)
	b.counter(-1.8, -4.45, 5.6, false, Color(0.42, 0.26, 0.17), 0.92, 0.55)
	for i in 8:
		var x := -4.2 + (i % 4) * 0.98
		var y := 2.62 - (i / 4) * 0.68
		_screen(x, -4.72, y, i)
	f.board(["COFFEE  FREE", "BUNNIES  NOT FOR SALE", "YOU ARE ON CAMERA"], 2.35, 2.5, -4.7, 3.4, 1.1, Color(0.07, 0.06, 0.06), Color(0.92, 0.82, 0.7))
	b.chest("fridge", 1.7, -4.4)
	b.chest("cabinet", 4.9, -3.6, -90)
	b.k.marker("npc_bunny", b.p(-0.4, -3.15, 0.03), b.spots).rotation.y = b.k.at.basis.get_euler().y + PI
	b.k.marker("cafe_coffee", b.p(1.7, -2.2, 1.1), b.spots)
	# Tables, and what the rabbits need
	for q: Array in [[-3.6, 2.6], [3.5, 2.4], [3.6, -0.2]]:
		b.table(q[0], q[1], 0.8, 0.8, 0.76, Color(0.7, 0.5, 0.36))
		b.thing("chair", q[0] - 0.85, q[1] + 0.1, 80)
		b.thing("chair", q[0] + 0.85, q[1] - 0.05, -95)
		_cup(q[0] + 0.15, q[1] - 0.1, 0.77)
	b.rug(0.0, 1.6, 2.6, 3.0, Color(0.36, 0.13, 0.17))
	_hutch(-4.75, -0.6)
	for q: Array in [["bbb", -1.6], ["wher", 1.08]]:      # the machines themselves: scenes/world/jukebox.gd
		var juke: Marker3D = b.k.marker("jukebox", b.p(4.93, q[1], 0.03), b.spots)
		juke.rotation.y = b.k.at.basis.get_euler().y + b.yaw(90.0)
		juke.set_meta("song", q[0])
		b.k.collide(Vector3(0.52, 1.4, 0.88), b.p(4.93, q[1], 0.72), &"wood")
	for q: Array in [[-1.6, 3.6], [1.7, 0.4]]:
		b.k.pipe(b.p(q[0], q[1], 0.03), b.p(q[0], q[1], 0.08), 0.15, "plaster", rose, 12, 0.17)
		b.k.pipe(b.p(q[0], q[1], 0.08), b.p(q[0], q[1], 0.085), 0.14, "plaster", Color(0.12, 0.2, 0.05), 12)
	for q: Array in [[-0.7, 2.7, 20], [0.9, 1.5, 130], [-1.5, 0.2, 250], [2.0, 3.4, 70]]:      # carrots
		var dir := Basis(Vector3.UP, deg_to_rad(q[2])) * Vector3(0.16, 0, 0)
		var c: Vector3 = b.p(q[0], q[1], 0.05)
		b.k.pipe(c, c + dir, 0.022, "plaster", Color(0.8, 0.3, 0.05), 7, 0.004)
		b.k.pipe(c, c - dir * 0.6, 0.012, "plaster", Color(0.15, 0.35, 0.08), 5, 0.02)
	var room: Marker3D = b.k.marker("cafe_room", b.p(0, 1.35, 0.04), b.spots)
	room.rotation.y = b.k.at.basis.get_euler().y
	room.set_meta("size", Vector2(9.6, 5.7))
	# Every corner is covered. So is every other bit of wall.
	for q: Array in [[-5.0, -4.74, 180], [0.55, -4.74, 180], [5.0, -4.74, 180], [-5.0, 4.74, 0], [-1.2, 4.74, 0], [1.2, 4.74, 0], [5.0, 4.74, 0],
			[-5.24, -2.6, -90], [-5.24, 2.6, -90], [5.24, -1.6, 90], [5.24, 1.0, 90], [5.24, 3.4, 90], [-5.2, 5.08, 180], [-1.35, 5.08, 180], [1.35, 5.08, 180], [5.2, 5.08, 180]]:
		b.k.marker("cctv", b.p(q[0], q[1], 3.05), b.spots).rotation.y = b.k.at.basis.get_euler().y + b.yaw(q[2])
	f.label("SMILE", 0.0, 2.55, 4.72, 0.3, rose, 180.0)
	f.lamp(0.0, 2.0, 2.9, Color(1.0, 0.72, 0.48), 1.1, 8.5)
	f.lamp(-0.6, -3.4, 2.7, Color(1.0, 0.68, 0.5), 0.6, 5.5)
	for q: Array in [[-2.6, 0.9], [4.4, 3.9]]:
		b.loot(q[0], q[1])


func _coffee_machine(x: float, z: float, y: float) -> void:
	b.k.box(Vector3(0.62, 0.1, 0.46), b.p(x, z, y + 0.05), "metal", f.STEEL * 0.6)
	b.k.box(Vector3(0.62, 0.34, 0.2), b.p(x, z - 0.13, y + 0.27), "metal", f.STEEL)
	b.k.box(Vector3(0.66, 0.16, 0.46), b.p(x, z, y + 0.5), "metal", Color(0.5, 0.2, 0.27))
	for s: float in [-0.15, 0.15]:
		b.k.pipe(b.p(x + s, z + 0.1, y + 0.42), b.p(x + s, z + 0.1, y + 0.34), 0.035, "metal", f.STEEL * 0.5, 10)
		b.k.pipe(b.p(x + s, z + 0.1, y + 0.36), b.p(x + s, z + 0.27, y + 0.35), 0.013, "metal", Color(0.05, 0.04, 0.04), 7)
		_cup(x + s, z + 0.1, y + 0.1)
	for i in 6:
		_cup(x - 0.22 + (i % 3) * 0.2, z - 0.1 + (i / 3) * 0.16, y + 0.58)


func _cup(x: float, z: float, y: float) -> void:
	b.k.pipe(b.p(x, z, y), b.p(x, z, y + 0.085), 0.032, "plaster", Color(0.85, 0.82, 0.76), 10, 0.042)
	b.k.pipe(b.p(x, z, y + 0.07), b.p(x, z, y + 0.087), 0.036, "plaster", Color(0.06, 0.03, 0.015), 10)


## One of the monitors: somebody's rabbit, live. Or a customer.
func _screen(x: float, z: float, y: float, i: int, facing_back := false) -> void:
	var out := -1.0 if facing_back else 1.0
	var glow := [Color(0.1, 0.17, 0.16), Color(0.11, 0.15, 0.2)][i % 2] as Color
	b.k.box(Vector3(0.9, 0.6, 0.06), b.p(x, z, y), "metal", Color(0.05, 0.05, 0.055))
	b.k.box(Vector3(0.82, 0.52, 0.01), b.p(x, z + out * 0.034, y), "neon", glow)
	b.k.box(Vector3(0.82, 0.16, 0.004), b.p(x, z + out * 0.041, y - 0.18), "neon", glow * 1.7)
	var bx := x - 0.24 + fmod(i * 0.37, 0.48)
	var fur := glow * 4.2
	if facing_back:          # a customer
		b.k.box(Vector3(0.07, 0.17, 0.004), b.p(bx, z + out * 0.045, y - 0.06), "neon", fur * 0.7)
		b.k.box(Vector3(0.055, 0.06, 0.004), b.p(bx, z + out * 0.045, y + 0.065), "neon", fur)
	else:
		b.k.box(Vector3(0.13, 0.08, 0.004), b.p(bx, z + out * 0.045, y - 0.09), "neon", fur)
		b.k.box(Vector3(0.06, 0.06, 0.004), b.p(bx + 0.07, z + out * 0.045, y - 0.035), "neon", fur)
		for e: float in [0.055, 0.085]:
			b.k.box(Vector3(0.014, 0.075, 0.004), b.p(bx + e, z + out * 0.045, y + 0.03), "neon", fur)
	b.k.box(Vector3(0.022, 0.022, 0.004), b.p(x - 0.36 * out, z + out * 0.045, y + 0.21), "neon", Color(0.8, 0.05, 0.03))
	f.label("CAM %d" % (i + 1), x - 0.18 * out, y + 0.21, z + out * 0.045, 0.05, Color(0.6, 0.7, 0.66), 180.0 if facing_back else 0.0)


## Wooden rabbit house with straw, along the side wall.
func _hutch(x: float, z: float) -> void:
	var wood := Color(0.62, 0.44, 0.3)
	for y: float in [0.06, 0.62, 1.18]:
		b.k.box(Vector3(0.7, 0.05, 1.6), b.p(x, z, y), "planks", wood)
	for s: float in [-0.78, 0.0, 0.78]:
		b.k.box(Vector3(0.7, 1.2, 0.05), b.p(x, z + s, 0.6), "planks", wood * 0.85)
	b.k.box(Vector3(0.04, 1.2, 1.6), b.p(x - 0.33, z, 0.6), "planks", wood * 0.7)
	for y: float in [0.11, 0.67]:
		b.k.box(Vector3(0.6, 0.07, 1.46), b.p(x, z, y), "plaster", Color(0.55, 0.43, 0.2))
	b.k.collide(Vector3(0.7, 1.2, 1.6), b.p(x, z, 0.6), &"wood")


## TDOG's smokehouse: four trays on the counter, meat over the coals, Christmas all year, and cameras in every direction.
func bbq(pos: Vector3, yaw: float) -> void:
	var red := Color(0.46, 0.08, 0.05)
	var wood := Color(0.44, 0.3, 0.2)
	b.shell({"id": "TdogsBbq", "loot": "kitchen", "goods": [Color(0.42, 0.1, 0.05), Color(0.2, 0.32, 0.1), Color(0.66, 0.5, 0.26), Color(0.6, 0.08, 0.04)], "pos": pos, "yaw": yaw, "size": Vector2(11, 10), "height": 3.4,
			"roof": "flat", "wall": "planks", "wall_tint": wood, "parapet": 0.7, "floor": "planks", "floor_tint": Color(0.5, 0.38, 0.28), "inner_mat": "planks", "inner_tint": Color(0.62, 0.42, 0.28), "trim": red,
			"openings": {"front": [_shop(-3.4, 3.4, "clean"), _d(0.0, 80.0, 1.4, red), _shop(3.4, 3.4, "clean")], "right": [_w(1.0, 1.6)]}})
	b.sign_board("TDOGS BBQ", 0, 3.75, 5.06, 6.4, 0.95, Color(0.3, 0.05, 0.03), Color(1.0, 0.84, 0.5), true)
	f.frame(0, 3.75, 5.14, 6.6, 1.1, f.AMBER)
	_tomato(0.0, 3.4, 3.4, 1.35)
	_awning(-3.4, 5.0, 3.8, red)
	_awning(3.4, 5.0, 3.8, red)
	_smoker(-6.5, 3.2, 90)
	b.k.pipe(b.p(3.2, -4.3, 3.0), b.p(3.2, -4.3, 5.4), 0.17, "metal", f.DARK * 2.0, 10)
	b.k.pipe(b.p(3.2, -4.3, 5.4), b.p(3.2, -4.3, 5.55), 0.27, "metal", f.DARK * 2.0, 10, 0.08)
	# Beans, greens, potato, tomato
	b.counter(-0.3, -2.2, 7.4, false, red, 1.06, 0.8)
	b.k.box(Vector3(7.0, 0.5, 0.02), b.p(-0.3, -1.76, 0.52), "planks", wood)
	for i in 4:
		_tray(-2.9 + i * 0.86, -2.2, 1.09, i)
	f.till(2.9, -2.2, 1.09)
	for i in 4:           # sauce
		b.k.pipe(b.p(2.1 + i * 0.1, -1.95, 1.09), b.p(2.1 + i * 0.1, -1.95, 1.27), 0.034, "plaster", [Color(0.4, 0.05, 0.02), Color(0.65, 0.42, 0.05), Color(0.12, 0.03, 0.02), Color(0.55, 0.12, 0.03)][i], 9)
		b.k.pipe(b.p(2.1 + i * 0.1, -1.95, 1.27), b.p(2.1 + i * 0.1, -1.95, 1.33), 0.02, "plaster", Color(0.85, 0.82, 0.75), 7, 0.006)
	for i in 3:
		_plate(1.0 + i * 0.3, -2.2 + (i % 2) * 0.12, 1.09)
	b.k.marker("bbq_plate", b.p(1.3, -2.2, 1.1), b.spots)
	b.k.marker("npc_tdog", b.p(-0.3, -3.3, 0.03), b.spots).rotation.y = b.k.at.basis.get_euler().y + PI
	f.board(["BEANS", "GREENS", "POTATO", "TOMATO"], 1.25, 2.2, -4.7, 2.0, 1.5, Color(0.07, 0.06, 0.05), Color(1.0, 0.84, 0.55))
	f.neon("BBQ", 0.0, 2.68, 4.72, 0.4, f.RED, 180.0)
	# The pit, with what hangs over it
	b.k.box(Vector3(2.0, 0.9, 0.8), b.p(3.6, -4.35, 0.45), "brick", Color(0.85, 0.6, 0.5), {"solid": true})
	b.k.box(Vector3(1.7, 0.03, 0.6), b.p(3.6, -4.32, 0.915), "neon", Color(0.75, 0.16, 0.03))
	for i in 9:
		b.k.pipe(b.p(2.8 + i * 0.2, -4.65, 1.0), b.p(2.8 + i * 0.2, -4.0, 1.0), 0.01, "metal", f.STEEL * 0.5, 5)
	for i in 3:
		_ribs(3.0 + i * 0.6, -4.33, 1.03)
	b.k.box(Vector3(2.2, 0.55, 1.0), b.p(3.6, -4.3, 2.75), "metal", f.STEEL * 0.55)
	b.k.pipe(b.p(-4.6, -4.4, 2.5), b.p(-1.0, -4.4, 2.5), 0.02, "metal", f.STEEL * 0.6, 7)
	for i in 8:
		var x := -4.4 + i * 0.46
		if i % 3 == 0:          # hams
			b.k.pipe(b.p(x, -4.4, 2.48), b.p(x, -4.4, 2.2), 0.02, "plaster", Color(0.7, 0.62, 0.5), 6, 0.05)
			b.k.pipe(b.p(x, -4.4, 2.2), b.p(x, -4.4, 1.95), 0.05, "plaster", Color(0.36, 0.1, 0.05), 10, 0.14)
			b.k.pipe(b.p(x, -4.4, 1.95), b.p(x, -4.4, 1.78), 0.14, "plaster", Color(0.36, 0.1, 0.05), 10, 0.05)
		else:                   # sausages
			for j in 4:
				b.k.pipe(b.p(x + (j % 2) * 0.03, -4.4, 2.46 - j * 0.19), b.p(x + 0.03 - (j % 2) * 0.03, -4.4, 2.29 - j * 0.19), 0.026, "plaster", Color(0.34, 0.08, 0.04), 7)
	b.chest("fridge", -4.7, -4.35)
	b.chest("cabinet", -4.95, -3.0, 90)
	for i in 4:
		_screen(-4.77 + (i % 2) * 0.98, 4.72, 2.72 - (i / 2) * 0.68, i, true)
	# Tables with red and white cloth
	for q: Array in [[-3.5, 1.9], [-3.4, -0.2], [3.5, 0.2]]:
		b.table(q[0], q[1], 1.3, 0.8, 0.76, wood * 1.4)
		for i in 32:
			b.k.box(Vector3(0.164, 0.006, 0.2), b.p(q[0] - 0.574 + (i % 8) * 0.164, q[1] - 0.3 + (i / 8) * 0.2, 0.789), "plaster", Color(0.6, 0.07, 0.05) if (i + i / 8) % 2 else Color(0.82, 0.79, 0.72), {"skip": ["y-", "x+", "x-", "z+", "z-"]})
		b.thing("chair", q[0] - 0.35, q[1] + 0.75, 175)
		b.thing("chair", q[0] + 0.4, q[1] - 0.72, 10)
		_plate(q[0] - 0.3, q[1] + 0.15, 0.795)
	b.rug(0.0, 2.0, 1.8, 3.4, Color(0.3, 0.05, 0.05))
	_christmas_tree(4.2, 3.3)
	for q: Array in [[-5.2, -4.7, 5.2, -4.7], [-5.2, 4.7, 5.2, 4.7], [-5.2, -4.7, -5.2, 4.7], [5.2, -4.7, 5.2, 4.7]]:
		_fairy_lights(b.p(q[0], q[1], 3.3), b.p(q[2], q[3], 3.3))
	# No blind spots
	for x: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:
		_camera(x, -4.74, 180)
		_camera(x if x != 0.0 else 1.1, 4.74, 0)
		if x != 0.0:
			_camera(x, 5.08, 180)
	for z: float in [-3.4, -1.2, 1.0, 3.2]:
		_camera(-5.24, z, -90)
		_camera(5.24, z, 90)
	f.lamp(0.0, 1.8, 2.9, Color(1.0, 0.66, 0.38), 1.1, 8.5)
	f.lamp(3.4, -3.6, 1.6, Color(1.0, 0.36, 0.12), 0.9, 5.0, true)
	for q: Array in [[-1.6, 0.8], [2.2, 3.6]]:
		b.loot(q[0], q[1])


func _camera(x: float, z: float, deg: float) -> void:
	b.k.marker("cctv", b.p(x, z, 3.05), b.spots).rotation.y = b.k.at.basis.get_euler().y + b.yaw(deg)


## Steel pan with one of the four things TDOG has got.
func _tray(x: float, z: float, y: float, kind: int) -> void:
	var tone: Color = [Color(0.3, 0.1, 0.04), Color(0.1, 0.26, 0.05), Color(0.72, 0.52, 0.22), Color(0.62, 0.06, 0.03)][kind]
	b.k.box(Vector3(0.74, 0.1, 0.54), b.p(x, z, y + 0.05), "metal", f.STEEL)
	b.k.box(Vector3(0.66, 0.012, 0.46), b.p(x, z, y + 0.105), "plaster", tone * 0.6)
	var big := kind >= 2
	for i in (12 if big else 40):
		var at: Vector3 = b.p(x + b.k.rng.randf_range(-0.29, 0.29), z + b.k.rng.randf_range(-0.19, 0.19), y + 0.115)
		var shade: Color = tone * b.k.rng.randf_range(0.75, 1.2)
		if kind == 1:         # leaves
			b.k.box(Vector3(0.09, 0.008, 0.06), at + Vector3.UP * 0.01, "plaster", shade, {"rot": Basis.from_euler(Vector3(b.k.rng.randf_range(-0.5, 0.5), b.k.rng.randf() * TAU, b.k.rng.randf_range(-0.5, 0.5)))})
			continue
		var r := 0.05 if big else 0.016
		_ball(at + Vector3.UP * r * 0.55, r, shade, 10 if big else 6, 5 if big else 3)
	b.k.box(Vector3(0.4, 0.13, 0.012), b.p(x, z + 0.4, y + 0.09), "plaster", Color(0.8, 0.76, 0.66))
	f.label(["BEANS", "GREENS", "POTATO", "TOMATO"][kind], x, y + 0.09, z + 0.408, 0.085, Color(0.2, 0.05, 0.03))


## A little flat, like a tomato.
func _ball(c: Vector3, r: float, tint: Color, sides: int, rings: int) -> void:
	for i in rings:
		var from := PI * (i / float(rings) - 0.5)
		var to := PI * ((i + 1) / float(rings) - 0.5)
		b.k.pipe(c + Vector3.UP * sin(from) * r * 0.86, c + Vector3.UP * sin(to) * r * 0.86, maxf(cos(from) * r, r * 0.01), "plaster", tint, sides, maxf(cos(to) * r, r * 0.01))


## One of everything.
func _plate(x: float, z: float, y: float) -> void:
	b.k.pipe(b.p(x, z, y), b.p(x, z, y + 0.018), 0.07, "plaster", Color(0.8, 0.78, 0.72), 14, 0.125)
	b.k.pipe(b.p(x, z, y + 0.017), b.p(x, z, y + 0.019), 0.12, "plaster", Color(0.8, 0.78, 0.72), 14, 0.001)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		b.k.pipe(b.p(x + cos(a) * 0.055, z + sin(a) * 0.055, y + 0.018), b.p(x + cos(a) * 0.055, z + sin(a) * 0.055, y + 0.05), 0.043, "plaster",
				[Color(0.3, 0.1, 0.04), Color(0.1, 0.26, 0.05), Color(0.72, 0.52, 0.22), Color(0.62, 0.06, 0.03)][i], 9, 0.018)


func _ribs(x: float, z: float, y: float) -> void:
	b.k.box(Vector3(0.46, 0.05, 0.24), b.p(x, z, y), "plaster", Color(0.26, 0.06, 0.025))
	for i in 6:
		b.k.pipe(b.p(x - 0.19 + i * 0.076, z - 0.15, y + 0.02), b.p(x - 0.19 + i * 0.076, z + 0.15, y + 0.02), 0.016, "plaster", Color(0.62, 0.5, 0.36) if i % 2 else Color(0.32, 0.08, 0.03), 6)


## The barrel kind, parked outside.
func _smoker(x: float, z: float, deg: float) -> void:
	var r := Basis(Vector3.UP, b.yaw(deg))
	var c: Vector3 = b.p(x, z)
	var iron := Color(0.1, 0.1, 0.105)
	b.k.pipe(c + r * Vector3(-0.8, 1.0, 0), c + r * Vector3(0.8, 1.0, 0), 0.36, "metal", iron, 16)
	for s: float in [-1.0, 1.0]:
		b.k.pipe(c + r * Vector3(0.8 * s, 1.0, 0), c + r * Vector3(0.84 * s, 1.0, 0), 0.36, "metal", iron, 16, 0.02)
		for d: float in [-0.26, 0.26]:
			b.k.pipe(c + r * Vector3(0.6 * s, 0, d), c + r * Vector3(0.6 * s, 0.8, d * 0.8), 0.022, "metal", iron, 6)
	b.k.pipe(c + r * Vector3(0.62, 1.3, 0), c + r * Vector3(0.62, 2.1, 0), 0.075, "metal", iron, 9)
	b.k.box(Vector3(1.5, 0.03, 0.3), c + r * Vector3(0, 0.98, 0.5), "planks", Color(0.5, 0.36, 0.24), {"rot": r})
	b.k.pipe(c + r * Vector3(-0.3, 1.2, 0.36), c + r * Vector3(0.3, 1.2, 0.36), 0.016, "metal", f.STEEL, 7)
	b.k.collide(Vector3(1.7, 1.4, 0.9), c + Vector3.UP * 0.7, &"metal", r)


## A tomato the size of a car, for the roof.
func _tomato(x: float, z: float, y: float, r: float) -> void:
	_ball(b.p(x, z, y + r * 0.86), r, Color(0.62, 0.06, 0.035), 20, 9)
	var top := y + r * 1.72
	b.k.pipe(b.p(x, z, top - 0.05), b.p(x + 0.08, z, top + 0.4), 0.09, "plaster", Color(0.14, 0.27, 0.06), 8, 0.06)
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		b.k.pipe(b.p(x, z, top + 0.03), b.p(x, z, top - 0.1) + out * r * 0.62, 0.14, "plaster", Color(0.14, 0.27, 0.06), 6, 0.01)


func _christmas_tree(x: float, z: float) -> void:
	b.k.pipe(b.p(x, z), b.p(x, z, 0.5), 0.07, "bark", Color.WHITE, 8)
	for i in 5:
		var y := 0.4 + i * 0.4
		b.k.pipe(b.p(x, z, y), b.p(x, z, y + 0.62), 0.78 - i * 0.14, "plaster", Color(0.045, 0.13, 0.055) * (1.0 + 0.12 * (i % 2)), 11, 0.06)
		for j in 6:
			var a := TAU * j / 6.0 + i * 0.7
			var c: Vector3 = b.p(x + cos(a) * (0.72 - i * 0.14), z + sin(a) * (0.72 - i * 0.14), y + 0.05)
			b.k.box(Vector3.ONE * 0.05, c, "neon", [f.RED, f.AMBER, f.GREEN, f.CYAN][(i + j) % 4] * 0.7, {"rot": Basis.from_euler(Vector3(0.7, a, 0.7))})
	b.k.box(Vector3.ONE * 0.13, b.p(x, z, 2.62), "neon", f.AMBER, {"rot": Basis.from_euler(Vector3(0.78, 0, 0.78))})
	b.k.collide(Vector3(0.9, 2.2, 0.9), b.p(x, z, 1.1), &"wood")
	for q: Array in [[-0.75, 0.2, 0.3, Color(0.5, 0.06, 0.05), Color(0.8, 0.7, 0.3)], [-0.35, -0.75, 0.24, Color(0.1, 0.3, 0.14), Color(0.75, 0.1, 0.08)], [0.25, -0.8, 0.34, Color(0.75, 0.72, 0.64), Color(0.5, 0.06, 0.05)]]:
		b.k.box(Vector3(q[2], q[2] * 0.8, q[2]), b.p(x + q[0], z + q[1], q[2] * 0.4 + 0.03), "plaster", q[3])
		for turn: Vector3 in [Vector3(1.02, 1.02, 0.16), Vector3(0.16, 1.02, 1.02)]:
			b.k.box(Vector3(q[2], q[2] * 0.8, q[2]) * turn, b.p(x + q[0], z + q[1], q[2] * 0.4 + 0.03), "plaster", q[4])


func _fairy_lights(from: Vector3, to: Vector3) -> void:
	var n := int(from.distance_to(to) / 0.42)
	for i in n:
		var u := (i + 0.5) / n
		var c := from.lerp(to, u) - Vector3.UP * absf(sin(u * PI * 5.0)) * 0.13
		b.k.box(Vector3(0.035, 0.05, 0.035), c, "neon", [f.RED, f.AMBER, f.GREEN, f.CYAN][i % 4] * 0.75)


func sports_store(pos: Vector3, yaw: float) -> void:
	b.shell({"id": "SportsStore", "loot": "sports", "goods": [Color(0.75, 0.3, 0.08), Color(0.12, 0.25, 0.5), Color(0.85, 0.85, 0.8), Color(0.2, 0.42, 0.2)], "pos": pos, "yaw": yaw, "size": Vector2(12, 10), "height": 3.8,
			"roof": "flat", "wall": "corrugated", "wall_tint": Color(0.5, 0.62, 0.85), "parapet": 0.7, "floor": "planks", "floor_tint": Color(1.1, 0.92, 0.7), "inner_mat": "corrugated", "inner_tint": Color(0.9, 0.95, 1.05), "trim": Color(0.75, 0.3, 0.1),
			"openings": {"front": [_shop(-3.6, 3.8, "clean"), _gap(0.0, 1.8), _shop(3.6, 3.8)], "back": [_d(-4.4, 70.0)]}})
	b.sign_board("TIMBERJACK SPORTS & OUTDOORS", 0, 4.0, 5.06, 10.6, 0.9, Color(0.12, 0.2, 0.36), Color(0.96, 0.92, 0.84))
	for q: Array in [[2.6, 0.012, 0.1, 4.6], [-2.6, 0.012, 0.1, 4.6]]:      # painted court lines
		b.k.box(Vector3(q[2], q[1], q[3]), b.p(q[0], 0.6, 0.036), "plaster", Color(0.9, 0.9, 0.88), {"skip": ["y-"]})
	b.k.box(Vector3(5.3, 0.012, 0.1), b.p(0, -1.7, 0.036), "plaster", Color(0.9, 0.9, 0.88), {"skip": ["y-"]})
	b.k.box(Vector3(1.8, 1.1, 0.05), b.p(0, -4.6, 2.85), "plaster", Color(0.92, 0.92, 0.9))
	b.k.box(Vector3(0.6, 0.45, 0.06), b.p(0, -4.58, 2.7), "plaster", Color(0.75, 0.2, 0.08))
	for i in 14:
		var a := TAU * i / 14.0
		var c := TAU * (i + 1) / 14.0
		b.k.pipe(b.p(cos(a) * 0.23, -4.25 + sin(a) * 0.23, 2.5), b.p(cos(c) * 0.23, -4.25 + sin(c) * 0.23, 2.5), 0.012, "metal", Color(0.85, 0.3, 0.08), 5)
	f.rack(-5.72, 0.0, 3.2, 90, ["bat", "bat", "bat", "bat", "bat", "bat"], Color(0.5, 0.62, 0.8))
	f.rack(3.6, -4.72, 3.4, 0, ["crossbow", "crossbow"], Color(0.5, 0.62, 0.8), 1.9, 1.2)
	f.canoe(-3.2, 3.1, -4.4, 3.6, Color(0.72, 0.2, 0.08))
	f.clothes(-3.0, 2.6, 0.55)
	f.clothes(-1.8, 0.4, 0.02)
	f.clothes(3.0, 0.2, 0.3)
	b.shelf(5.4, 0.4, 5.0, true, 2.0, 0.5, true, 0.6)
	b.counter(2.6, 3.0, 2.2, false, Color(0.75, 0.3, 0.1))
	f.till(2.4, 3.0, 0.95)
	var tent := Color(0.75, 0.42, 0.08)
	for s in [-1.0, 1.0]:
		b.k.box(Vector3(1.5, 0.03, 2.0), b.p(-3.4 + s * 0.48, -2.9, 0.62), "plaster", tent, {"rot": Basis(Vector3.BACK, -s * 0.92)})
	b.k.collide(Vector3(1.7, 1.1, 2.0), b.p(-3.4, -2.9, 0.55), &"wood")
	b.chest("crate", 1.8, -4.3)
	b.chest("locker", 5.2, -4.0, -90)
	b.chest("cabinet", -5.45, 3.4, 90)
	b.chest("cabinet", 4.4, 3.3, 180)
	f.lamp(-2.4, 0.6, 2.9, Color(0.85, 0.92, 1.0), 1.0, 8.0, true)
	f.lamp(3.0, -1.4, 2.9, Color(0.9, 0.94, 1.0), 0.8, 7.0)
	_page("note_sports", 3.2, 3.0, 0.97)
	for q: Array in [[0.4, 1.6], [-4.4, 1.8], [1.4, -2.8]]:
		b.loot(q[0], q[1])
	for q: Array in [[0.0, -0.6], [4.0, -2.4], [-4.4, -0.8]]:
		b.lurker(q[0], q[1])
