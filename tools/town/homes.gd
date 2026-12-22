## Floor plans of the houses, trailers and cabins. Each function builds and furnishes one.
extends RefCounted

const WALL_TINTS: Array[Color] = [Color(0.93, 0.9, 0.82), Color(0.62, 0.7, 0.72), Color(0.72, 0.74, 0.6), Color(0.86, 0.72, 0.5), Color(0.7, 0.45, 0.38), Color(0.52, 0.58, 0.62)]
const ROOF_TINTS: Array[Color] = [Color(0.75, 0.72, 0.7), Color(0.75, 0.55, 0.47), Color(0.55, 0.6, 0.65)]

var b: RefCounted      ## Buildings


func _init(buildings: RefCounted) -> void:
	b = buildings


func _w(at: float, w := 1.3, s := "") -> Dictionary:
	var o := {"t": "window", "at": at, "w": w, "bottom": 0.95, "top": 2.2}
	if s != "":
		o.s = s
	return o


func _d(at: float, leaf := 75.0, w := 1.15, tint := Color(0.5, 0.3, 0.22)) -> Dictionary:
	return {"t": "door", "at": at, "w": w, "bottom": 0.0, "top": 2.2, "leaf": leaf, "tint": tint}


## 12 x 9: living room across the front, kitchen and bedroom behind it.
func family(id: String, pos: Vector3, yaw: float, i: int, brick := false) -> void:
	b.shell({"id": id, "pos": pos, "yaw": yaw, "size": Vector2(12, 9), "height": 2.9, "flip": i % 2 == 1, "rise": 2.3,
			"wall": "brick" if brick else "siding", "wall_tint": Color(1, 0.95, 0.9) if brick else WALL_TINTS[i % 6], "roof_tint": ROOF_TINTS[i % 3],
			"inner_tint": [Color(0.85, 0.78, 0.62), Color(0.7, 0.76, 0.7), Color(0.8, 0.68, 0.6)][i % 3],
			"openings": {"front": [_w(-4.1, 1.7), _d(-1.0, 80.0, 1.15, WALL_TINTS[(i + 4) % 6] * 0.6), _w(3.2, 2.0)], "back": [_w(-5.0, 0.9), _d(-3.0, 60.0), _w(3.4)],
			"left": [_w(1.8), _w(-2.8, 0.9)], "right": [_w(1.9), _w(-2.6)]}})
	b.divider(true, -0.7, -5.76, 5.76, 2.9, [-2.2, 1.9])
	b.divider(false, 0.3, -4.26, -0.7, 2.9, [])
	b.porch(4.4, -1.0, 4.5)
	# Living room
	b.rug(2.7, 1.7, 3.2, 2.3, Color.from_hsv(b.k.rng.randf(), 0.35, 0.35))
	b.thing("sofa", 2.7, 3.55, 0, Color.from_hsv(b.k.rng.randf(), 0.3, 0.45), Vector3(2.0, 0.8, 0.9))
	b.television(3.6, -0.3, 0)
	b.table(-4.4, 1.2, 0.9, 1.5)
	b.thing("chair", -3.5, 1.3, -70)
	b.thing("chair", -4.5, 2.6, 25)
	b.shelf(5.5, 1.0, 1.4, true, 1.9, 0.34, false, 0.8)
	b.chest("cabinet", -5.35, -0.32 + 3.9, 90)
	# Kitchen
	b.counter(-5.4, -2.6, 2.6, true)
	b.chest("fridge", -4.0, -3.88, 0)
	b.chest("cabinet", -0.75, -3.95, 0)
	b.table(-1.0, -1.9, 0.9, 0.9)
	# Bedroom
	b.thing("bed", 4.6, -3.0, 0, Color.from_hsv(b.k.rng.randf(), 0.25, 0.5), Vector3(1.5, 0.6, 2.1))
	b.chest("cabinet", 1.3, -3.95, 0)
	b.loot(-2.0, 2.6)
	b.loot(2.6, -2.6)
	b.loot(-2.4, -2.6)
	b.lurker(3.0, -1.6)
	b.lurker(-2.6, 0.6)


## 10 x 10 with a hall, bathroom and two bedrooms.
func bungalow(id: String, pos: Vector3, yaw: float, i: int) -> void:
	b.shell({"id": id, "pos": pos, "yaw": yaw, "size": Vector2(10, 10), "height": 2.9, "flip": i % 2 == 1, "rise": 2.6, "wall": "siding",
			"wall_tint": WALL_TINTS[(i + 2) % 6], "roof_tint": ROOF_TINTS[(i + 1) % 3], "inner_tint": [Color(0.72, 0.76, 0.8), Color(0.85, 0.8, 0.68)][i % 2],
			"openings": {"front": [_w(-3.0, 1.8), _d(0.9, 70.0), _w(3.4, 1.4)], "back": [_w(-3.0), _d(0.9, 50.0), _w(3.4, 0.7, "clean")],
			"left": [_w(2.2), _w(-2.6)], "right": [_w(2.6)]}})
	b.divider(true, 0.2, -4.76, 4.76, 2.9, [0.9])
	b.divider(false, -0.4, -4.76, 0.2, 2.9, [-1.2])
	b.divider(false, 2.1, -4.76, 0.2, 2.9, [-1.2])
	b.porch(3.0, 0.9, 5.0, 1.6)
	b.rug(-2.4, 2.4, 2.6, 2.0, Color.from_hsv(b.k.rng.randf(), 0.4, 0.3))
	b.thing("sofa", -4.1, 2.3, 90, Color.from_hsv(b.k.rng.randf(), 0.3, 0.42), Vector3(2.0, 0.8, 0.9))
	b.television(-1.3, 0.75 - 0.1, 0)
	b.counter(4.35, 2.6, 2.6, true)
	b.chest("fridge", 4.3, 0.75, -90)
	b.chest("cabinet", 2.6, 0.6, 0)
	b.thing("chair", 2.4, 3.6, 120)
	b.thing("bed", -3.8, -3.4, 0, Color.from_hsv(b.k.rng.randf(), 0.25, 0.5), Vector3(1.5, 0.6, 2.1))
	b.chest("cabinet", -4.42, -0.7, 90)
	b.bathroom(3.0, -4.2)
	b.chest("medbox", 4.4, -2.4, -90)
	b.loot(-1.5, 3.8)
	b.loot(-1.6, -3.6)
	b.loot(1.0, -3.0)
	b.lurker(-2.0, -1.6)
	b.lurker(3.0, 2.4)


## 9 x 3.8 metal box home.
func trailer(id: String, pos: Vector3, yaw: float, i: int) -> void:
	b.shell({"id": id, "pos": pos, "yaw": yaw, "size": Vector2(9.5, 4.0), "height": 2.5, "flip": i % 2 == 1, "wall": "corrugated", "roof": "flat", "parapet": 0.12,
			"wall_tint": [Color(1.1, 1.08, 1.0), Color(0.75, 0.9, 0.92), Color(1.0, 0.88, 0.7)][i % 3], "inner_tint": Color(0.75, 0.68, 0.55),
			"openings": {"front": [_w(-3.2, 1.4), _d(-0.6, 100.0), _w(2.8, 1.2)], "back": [_w(-3.0, 1.0), _w(3.0, 1.0)], "left": [_w(0.0, 1.0)]}})
	b.divider(false, 1.3, -1.76, 1.76, 2.5, [0.7])
	b.counter(-2.6, -1.42, 2.0)
	b.chest("fridge", -0.95, -1.38)
	b.thing("sofa", -4.0, 0.7, 90, Color(0.45, 0.4, 0.3), Vector3(2.0, 0.8, 0.9) * 0.9)
	b.thing("bed", 3.9, -0.6, 0, Color(0.4, 0.45, 0.5), Vector3(1.5, 0.6, 2.1))
	b.chest("cabinet", 2.2, -1.4)
	b.loot(-2.0, 0.6)
	b.lurker(2.4, 0.4)


## One-room log cabin out in the woods.
func cabin(id: String, pos: Vector3, yaw: float) -> void:
	b.shell({"id": id, "pos": pos, "yaw": yaw, "size": Vector2(8, 6.5), "height": 2.7, "rise": 2.2, "wall": "planks", "wall_tint": Color(0.62, 0.5, 0.4),
			"roof_mat": "corrugated", "roof_tint": Color(0.7, 0.55, 0.45), "trim": Color(0.5, 0.42, 0.34), "inner_tint": Color(0.55, 0.45, 0.34),
			"openings": {"front": [_w(-2.4, 1.2, "boarded"), _d(0.4, 60.0), _w(2.7, 1.0)], "back": [_w(0.0, 1.0)], "left": [_w(0.0)]}})
	b.porch(6.0, 0.0, 3.25, 1.7, 2.5, Color(0.5, 0.42, 0.34))
	b.thing("bed", -3.0, -1.9, 0, Color(0.42, 0.35, 0.25), Vector3(1.5, 0.6, 2.1))
	b.table(2.2, 0.4, 1.3, 0.9, 0.76, Color(0.7, 0.6, 0.5))
	b.thing("chair", 1.4, 1.4, 160)
	b.chest("locker", 0.2, -2.7)
	b.chest("crate", 2.9, -2.5)
	b.chest("toolbox", -3.4, 1.6, 90)
	b.loot(-0.8, 0.0)
	b.loot(2.0, -1.4)
	b.lurker(0.4, 0.2)
