## The small stuff that makes a street look lived in, and then left: clutter on roofs, drainpipes, traffic
## lights, mailboxes, manholes, billboards, oil and tyre marks. Hardly any of it can be bumped into.
extends RefCounted

const GREY := Color(0.56, 0.58, 0.57)
const DARK := Color(0.12, 0.12, 0.13)
const OIL := Color(0.012, 0.011, 0.01, 0.8)
const CREAM := Color(0.86, 0.82, 0.7)

var l: RefCounted        ## Layout
var k: RefCounted        ## Kit
var rng := RandomNumberGenerator.new()


func build(layout: RefCounted) -> void:
	l = layout
	k = l.k
	rng.seed = 4242
	for f: Dictionary in l.b.footprints:
		if f.id in ["Flight", "Tail"]:
			continue
		k.begin("Dressing", Transform3D(Basis(Vector3.UP, f.yaw), Vector3(f.pos.x, 0, f.pos.z)))
		if f.get("flat", false):
			_roof(f)
		elif f.size.x > 7.0:
			_homestead(f)
		_walls(f)
	k.begin("Dressing", Transform3D.IDENTITY)
	_crossing()
	_street()
	_billboards()
	_marks()


func _text(what: String, pos: Vector3, yaw: float, height: float, color: Color, far := 60.0, tilt := 0.0) -> void:
	var t := Label3D.new()
	t.name = "Text"
	t.text = what
	t.font_size = 96
	t.pixel_size = height * 0.0095
	t.line_spacing = -18
	t.modulate = color
	t.outline_size = 0
	t.shaded = true
	t.double_sided = false
	t.visibility_range_end = far
	t.transform = k.at * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt), pos)
	k.add(k.visuals, t)


# ---------------------------------------------------------------- buildings

func _roof(f: Dictionary) -> void:
	var y: float = f.height + 0.14
	var w: float = f.size.x * 0.5 - 1.3
	var back: float = -f.size.y * 0.5 + 1.4
	_cooler(Vector3(rng.randf_range(-w, -w * 0.3), y, back + rng.randf_range(0, 1.0)))
	if f.size.x > 12.0:
		_cooler(Vector3(rng.randf_range(w * 0.35, w), y, back + rng.randf_range(0, 1.6)))
		var duct := Vector3(0, y + 0.3, back + 1.0)
		k.box(Vector3(w * 0.8, 0.42, 0.42), duct, "metal", GREY * 1.1)
		k.box(Vector3(0.42, 0.42, 1.8), duct + Vector3(w * 0.4, 0, 0.9), "metal", GREY * 1.1)
	for i in 3:
		var p := Vector3(rng.randf_range(-w, w), y, rng.randf_range(back, 0.5))
		var h := rng.randf_range(0.5, 1.1)
		k.pipe(p, p + Vector3.UP * h, 0.09, "metal", GREY, 8)
		k.pipe(p + Vector3.UP * (h + 0.06), p + Vector3.UP * (h + 0.2), 0.19, "metal", GREY * 0.8, 8, 0.03)
	if rng.randf() < 0.6:
		_antenna(Vector3(rng.randf_range(-w, w), y, rng.randf_range(back, 0.0)), 2.6)
	if rng.randf() < 0.45:                 # somebody waited up here for a helicopter
		var p := Vector3(rng.randf_range(-w, w) * 0.6, y, 0.4)
		k.box(Vector3(1.9, 0.12, 0.75), p, "plaster", Color(0.3, 0.34, 0.26), {"rot": Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))})
		k.box(Vector3(0.45, 0.35, 0.4), p + Vector3(1.4, 0.1, 0.3), "metal", Color(0.5, 0.12, 0.09))


func _cooler(p: Vector3) -> void:
	var s := rng.randf_range(0.9, 1.2)
	k.box(Vector3(1.5, 0.9, 1.1) * s, p + Vector3.UP * 0.55 * s, "metal", GREY * 1.2)
	k.box(Vector3(1.54, 0.1, 1.14) * s, p + Vector3.UP * 0.06, "metal", DARK)
	var top := p + Vector3.UP * 1.0 * s
	k.pipe(top, top + Vector3.UP * 0.09, 0.42 * s, "metal", DARK, 14)
	for i in 5:
		k.box(Vector3(1.3 * s, 0.05, 0.02), p + Vector3(0, (0.25 + i * 0.13) * s, 0.56 * s), "metal", DARK * 1.6)


func _antenna(p: Vector3, h: float) -> void:
	k.pipe(p, p + Vector3.UP * h, 0.025, "metal", GREY * 0.8, 5)
	var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
	k.box(Vector3(1.3, 0.03, 0.03), p + Vector3.UP * h * 0.96, "metal", GREY * 0.8, {"rot": turn})
	for i in 6:
		k.box(Vector3(0.02, 0.02, 0.75 - i * 0.08), p + Vector3.UP * h * 0.96 + turn * Vector3(-0.55 + i * 0.22, 0, 0), "metal", GREY * 0.8, {"rot": turn})


## Gable-roofed places: an aerial on the ridge, a dish, a mailbox at the path.
func _homestead(f: Dictionary) -> void:
	if rng.randf() < 0.55:
		_antenna(Vector3(rng.randf_range(-0.3, 0.3) * f.size.x, f.height + 1.2, 0), 2.2)
	if not String(f.id).begins_with("House") and not String(f.id).begins_with("Oak"):
		return
	var p := Vector3(2.0, 0, f.size.y * 0.5 + 2.6)
	var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.BACK, rng.randf_range(-0.15, 0.15))
	k.box(Vector3(0.09, 1.0, 0.09), p + Vector3.UP * 0.5, "planks", Color(0.7, 0.66, 0.6), {"rot": lean})
	var tint: Color = [Color(0.32, 0.36, 0.42), Color(0.5, 0.14, 0.1), Color(0.75, 0.74, 0.68), Color(0.16, 0.26, 0.2)][rng.randi() % 4]
	k.box(Vector3(0.22, 0.2, 0.46), p + lean.y * 1.08, "metal", tint, {"rot": lean})
	k.pipe(p + lean * Vector3(0, 1.18, -0.23), p + lean * Vector3(0, 1.18, 0.23), 0.11, "metal", tint, 8)
	k.box(Vector3(0.02, 0.16, 0.05), p + lean * Vector3(0.13, 1.25, 0.1), "metal", Color(0.6, 0.1, 0.06), {"rot": lean})


## Drainpipes, a meter with its cable, and what ran down the wall.
func _walls(f: Dictionary) -> void:
	var hx: float = f.size.x * 0.5
	var hz: float = f.size.y * 0.5
	if f.height > 6.0 or hx < 3.0:
		return
	for q: Array in [[hx - 0.25, -1.0], [-hx + 0.25, 1.0]]:
		var x: float = q[0]
		var z: float = (hz + 0.09) * q[1]
		k.pipe(Vector3(x, 0.25, z), Vector3(x, f.height, z), 0.045, "metal", GREY, 6)
		k.pipe(Vector3(x, 0.25, z), Vector3(x, 0.1, z + 0.22 * q[1]), 0.045, "metal", GREY, 6)
		for y: float in [0.8, f.height - 0.5]:
			k.box(Vector3(0.13, 0.03, 0.12), Vector3(x, y, z), "metal", DARK)
	var m := Vector3(-hx - 0.09, 1.45, -hz + 0.9)
	k.box(Vector3(0.18, 0.55, 0.4), m, "metal", GREY * 0.95)
	k.pipe(m + Vector3(-0.08, 0.1, 0), m + Vector3(-0.14, 0.1, 0), 0.11, "metal", DARK, 10)
	k.pipe(m + Vector3(0, 0.27, 0), Vector3(m.x, f.height, m.z), 0.022, "metal", DARK, 5)


# ---------------------------------------------------------------- streets

func _crossing() -> void:
	for q: Array in [[5.3, 5.3, 0.0], [-5.3, -5.3, PI], [5.3, -5.3, PI * 0.5], [-5.3, 5.3, -PI * 0.5]]:
		_signal(Vector3(q[0], 0.1, q[1]), q[2])
	for q: Array in [[-7.4, 5.2, "MAIN ST", "MILL RD"], [-5.9, -4.9, "MAIN ST", "MILL RD"], [5.6, -45.6, "ELM ST", "MILL RD"], [-5.6, -54.6, "ELM ST", "MILL RD"]]:
		var p := Vector3(q[0], 0, q[1])
		k.pipe(p, p + Vector3.UP * 3.0, 0.035, "metal", GREY, 6)
		for s in 2:
			var yaw := PI * 0.5 * s
			var turn := Basis(Vector3.UP, yaw)
			k.box(Vector3(1.05, 0.22, 0.025), p + Vector3.UP * (2.9 - s * 0.26), "metal", Color(0.07, 0.24, 0.15), {"rot": turn})
			for side: float in [0.0, PI]:
				_text(q[2 + s], p + Vector3.UP * (2.9 - s * 0.26) + Basis(Vector3.UP, yaw + side) * Vector3(0, 0, 0.016), yaw + side, 0.15, CREAM, 35.0)
	for q: Array in [[4.9, -44.0, 0.0], [-4.9, -56.0, PI], [-134.0, 5.2, PI * 0.5], [134.0, -5.2, -PI * 0.5], [5.2, 126.0, PI], [-5.2, -126.0, 0.0]]:
		_stop(Vector3(q[0], 0, q[1]), q[2])


## Mast arm over the road. Three of four are dead, the last blinks amber all night.
func _signal(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.pipe(p, p + Vector3.UP * 5.4, 0.1, "metal", DARK * 1.5, 8, 0.075)
	k.collide(Vector3(0.24, 4.0, 0.24), p + Vector3.UP * 2.0, &"metal")
	k.pipe(p + Vector3.UP * 5.2, p + r * Vector3(-4.4, 5.5, 0), 0.055, "metal", DARK * 1.5, 6)
	for x: float in [-4.2, -2.2]:
		var c := p + r * Vector3(x, 4.85, 0)
		var hang := r * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
		k.box(Vector3(0.36, 1.0, 0.24), c, "metal", Color(0.62, 0.46, 0.08), {"rot": hang})
		for i in 3:
			var o := c + hang * Vector3(0, 0.31 - i * 0.31, 0.12)
			k.pipe(o, o + hang.z * 0.015, 0.11, "metal", [Color(0.2, 0.03, 0.02), Color(0.24, 0.13, 0.02), Color(0.02, 0.13, 0.07)][i], 12)
			k.box(Vector3(0.27, 0.03, 0.17), o + hang * Vector3(0, 0.13, 0.08), "metal", DARK, {"rot": hang})
		if yaw == 0.0:
			var m: Marker3D = k.marker("crossing_lamps", c + hang * Vector3(0, 0, 0.13), l.markers)
			m.basis = hang
			m.set_meta("lamps", [Vector3.ZERO])
			m.set_meta("color", Color(0.95, 0.5, 0.06))


func _stop(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rng.randf_range(-0.14, 0.14))
	k.pipe(p, p + r.y * 2.7, 0.035, "metal", GREY, 6)
	var c := p + r.y * 2.45 + r.z * 0.045
	k.pipe(c, c + r.z * 0.015, 0.4, "metal", Color(0.85, 0.83, 0.78), 8)
	k.pipe(c + r.z * 0.015, c + r.z * 0.02, 0.365, "metal", Color(0.5, 0.05, 0.03), 8)
	k.pipe(c + r.z * 0.02, c + r.z * 0.021, 0.365, "metal", Color(0.5, 0.05, 0.03), 8, 0.01)
	_text("STOP", c + r.z * 0.03, yaw, 0.27, CREAM, 50.0)
	if rng.randf() < 0.7:
		_text("RUNNING", c + r.z * 0.03 - r.y * 0.22, yaw, 0.12, Color(0.85, 0.84, 0.78), 25.0, 0.1)


func _street() -> void:
	for q: Array in [[-7.0, -5.9, 0], [28.0, -5.9, 0], [58.0, 5.9, 180], [-47.0, -5.9, 0], [-22.0, 5.9, 180]]:
		_news(Vector3(q[0], 0.06, q[1]), deg_to_rad(q[2]))
	for q: Array in [[-10.6, 5.8, 180], [38.4, -5.8, 0], [-58.0, 5.8, 180]]:
		_post_box(Vector3(q[0], 0.06, q[1]), deg_to_rad(q[2]))
	for q: Array in [[-3.0, 1.0], [18, -1.4], [41, 1.2], [63, -1.0], [-27, 1.3], [-49, -1.2], [-72, 1.0], [1.2, 24], [-1.0, 44], [1.0, -30], [-20, -50.8], [34, -49.2], [92, 1.0], [-104, -1.0], [0.8, 96], [-1.0, -98]]:
		var p := Vector3(q[0], 0.02, q[1])
		k.pipe(p, p + Vector3.UP * 0.012, 0.36, "metal", Color(0.24, 0.23, 0.22), 18)
		k.pipe(p + Vector3.UP * 0.012, p + Vector3.UP * 0.014, 0.34, "metal", Color(0.17, 0.17, 0.17), 18, 0.01)
	for x: float in [-64, -38, -14, 14, 40, 66]:
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.9, 0.02, 0.36), Vector3(x + s * 3.0, 0.02, s * 3.78), "metal", DARK, {"skip": ["y-"]})
			for i in 6:
				k.box(Vector3(0.05, 0.02, 0.36), Vector3(x + s * 3.0 - 0.36 + i * 0.145, 0.035, s * 3.78), "metal", GREY * 0.6, {"skip": ["y-"]})
	for i in 16:                       # parking meters, all of them expired
		var x := -70.0 + i * 9.4
		if absf(x) < 9.0:
			continue
		var p := Vector3(x, 0.06, 4.75 * (1 if i % 2 else -1))
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
		k.pipe(p, p + lean.y * 1.1, 0.03, "metal", GREY * 0.8, 6)
		k.box(Vector3(0.16, 0.26, 0.11), p + lean.y * 1.22, "metal", GREY * 0.9, {"rot": lean})
		k.pipe(p + lean * Vector3(0, 1.34, -0.055), p + lean * Vector3(0, 1.34, 0.055), 0.08, "metal", GREY * 0.9, 10)
		k.box(Vector3(0.09, 0.05, 0.12), p + lean.y * 1.36, "metal", Color(0.5, 0.05, 0.03), {"rot": lean})
	for q: Array in [[-36.0, -26.8, 0.2], [-34.7, -26.9, -0.1], [28.6, -26.6, 0.0], [47.0, -26.8, 0.3], [-11.0, 27.4, 1.4], [23.4, 6.6, 0.4], [62.6, 26.6, 0.1]]:
		var p := Vector3(q[0], 0, q[1])
		var r := Basis(Vector3.UP, q[2])
		var tint: Color = [Color(0.12, 0.24, 0.16), Color(0.14, 0.18, 0.28)][rng.randi() % 2]
		k.box(Vector3(0.58, 0.95, 0.66), p + Vector3.UP * 0.55, "metal", tint, {"rot": r, "solid": true, "foot": 0.7})
		k.box(Vector3(0.62, 0.06, 0.74), p + Vector3.UP * 1.06, "metal", tint * 0.8, {"rot": r * Basis(Vector3.RIGHT, 0.12)})


func _news(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var tints := [Color(0.5, 0.1, 0.06), Color(0.1, 0.2, 0.36), Color(0.6, 0.46, 0.1)]
	for i in 3:
		if rng.randf() < 0.2:
			continue
		var c := p + r * Vector3((i - 1) * 0.55, 0, rng.randf_range(-0.05, 0.05))
		var turn := r * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12))
		k.box(Vector3(0.48, 0.75, 0.42), c + Vector3.UP * 0.72, "metal", tints[i], {"rot": turn})
		k.box(Vector3(0.36, 0.34, 0.01), c + Vector3.UP * 0.86 + turn.z * 0.212, "plaster", Color(0.62, 0.6, 0.52), {"rot": turn})
		k.box(Vector3(0.1, 0.36, 0.1), c + Vector3.UP * 0.18, "metal", DARK)
		_text(["IT'S FINE", "IT'S NOT", "SPORTS"][i], c + Vector3.UP * 0.93 + turn.z * 0.222, yaw, 0.075, DARK, 12.0)
	k.collide(Vector3(1.6, 1.1, 0.42), p + Vector3.UP * 0.55, &"metal", r)


func _post_box(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	var blue := Color(0.08, 0.16, 0.32)
	k.box(Vector3(0.62, 0.85, 0.58), p + Vector3.UP * 0.66, "metal", blue, {"rot": r, "solid": true})
	k.pipe(p + r * Vector3(-0.31, 1.08, 0), p + r * Vector3(0.31, 1.08, 0), 0.29, "metal", blue, 14)
	k.box(Vector3(0.42, 0.05, 0.04), p + r * Vector3(0, 1.12, 0.28), "metal", DARK, {"rot": r})
	for x: float in [-0.25, 0.25]:
		k.box(Vector3(0.06, 0.26, 0.5), p + r * Vector3(x, 0.13, 0), "metal", blue * 0.7, {"rot": r})
	_text("LAST PICKUP:\nYES", p + r * Vector3(0, 0.8, 0.3), yaw, 0.085, CREAM, 14.0)


func _billboards() -> void:
	for q: Array in [
			[148.0, -9.5, -90, "YOU ARE NOW LEAVING\nBRANNOCK", "(NO YOU'RE NOT)", Color(0.12, 0.26, 0.3)],
			[-120.0, 11.0, 90, "BIG MOIST'S TACOS", "STILL OPEN.  SOMEHOW.", Color(0.5, 0.16, 0.06)],
			[9.6, 108.0, 180, "TIRED?  ACHING?\nSTILL WALKING?", "ASK YOUR DOCTOR.  HE IS TOO.", Color(0.16, 0.3, 0.22)],
			[-9.8, -112.0, 0, "BRANNOCK  POP. 2 314", "2 313   1 107   40   12   US", Color(0.08, 0.22, 0.14)],
			[112.0, 146.0, 180, "SCRAP BOUGHT & SOLD", "MOSTLY BOUGHT.  THEN IT GOT QUIET.", Color(0.32, 0.22, 0.1)]]:
		var p := Vector3(q[0], 0, q[1])
		var r := Basis(Vector3.UP, deg_to_rad(q[2]))
		l.areas.append({"pos": p, "yaw": deg_to_rad(q[2]), "size": Vector2(8.6, 3.0), "kind": "dirt"})
		for x: float in [-2.8, 2.8]:
			k.pipe(p + r * Vector3(x, 0, -0.2), p + r * Vector3(x, 6.4, -0.2), 0.13, "planks", Color(0.5, 0.44, 0.38), 8)
			k.collide(Vector3(0.3, 4.0, 0.3), p + r * Vector3(x, 2.0, -0.2), &"wood")
		k.box(Vector3(8.0, 3.4, 0.14), p + r * Vector3(0, 4.9, 0), "plaster", (q[5] as Color) * 3.0, {"rot": r})
		k.box(Vector3(8.2, 0.12, 0.2), p + r * Vector3(0, 6.6, 0.02), "planks", Color(0.5, 0.44, 0.38), {"rot": r})
		k.box(Vector3(8.2, 0.12, 0.7), p + r * Vector3(0, 3.1, 0.2), "planks", Color(0.5, 0.44, 0.38), {"rot": r})
		_text(q[3], p + r * Vector3(0, 5.35, 0.08), deg_to_rad(q[2]), 0.72, Color.WHITE, 130.0)
		_text(q[4], p + r * Vector3(0, 3.95, 0.08), deg_to_rad(q[2]), 0.4, Color(1.0, 0.82, 0.4), 90.0, 0.025)
		k.marker("store_light", p + r * Vector3(0, 3.6, 2.4), l.markers).set_meta("light", [Color(1.0, 0.85, 0.6), 1.6, 7.0, true])
		for i in 3:                    # paper peeling off
			k.box(Vector3(rng.randf_range(0.5, 1.2), rng.randf_range(0.3, 0.9), 0.01), p + r * Vector3(rng.randf_range(-3.4, 3.4), rng.randf_range(3.5, 6.2), 0.09), "plaster", CREAM * 0.7, {"rot": r * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, 0.12)})


## Oil where cars stood, rubber where they braked too late, soot where something burned.
func _marks() -> void:
	for i in 70:
		var on_main := i % 2 == 0
		var p := Vector3(rng.randf_range(-130, 130), 0.022, rng.randf_range(-3.2, 3.2)) if on_main else Vector3(rng.randf_range(-3.2, 3.2), 0.022, rng.randf_range(-130, 130))
		k.stain(p, Vector2(rng.randf_range(0.8, 2.6), rng.randf_range(0.6, 1.8)), rng.randf() * TAU, rng.randi() % 4, OIL if i % 9 else Color(0.02, 0.018, 0.016, 0.95))
	for q: Array in [[16, 1.5, 0.12, 9], [-30, -1.6, -0.1, 12], [52, 2.0, 0.2, 8], [-60, 1.4, 0.05, 11], [85, -1.5, -0.16, 10], [110, 1.6, 0.1, 12], [-100, 1.2, -0.08, 10]]:
		_skid(Vector3(q[0], 0.024, q[1]), q[2], q[3])
	for q: Array in [[1.6, 34, 1.7, 9], [-1.4, -24, 1.45, 10], [1.5, 104, 1.62, 11], [-1.6, -88, 1.52, 12]]:
		_skid(Vector3(q[0], 0.024, q[1]), q[2], q[3])


func _skid(p: Vector3, yaw: float, length: float) -> void:
	for s: float in [-0.75, 0.75]:
		for i in 6:
			var bend := yaw + i * i * 0.012
			var r := Basis(Vector3.UP, bend)
			var c := p + r * Vector3((i - 2.5) * length / 6.0, 0, s)
			k.stain(c, Vector2(length / 4.0, 0.42), bend, (i + int(s > 0)) % 4, Color(0.015, 0.015, 0.016, 0.55 + 0.05 * i))
