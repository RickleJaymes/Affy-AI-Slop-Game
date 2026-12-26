## Big things that came down, broke down or were left behind around the town: the night train, Fort Maybe,
## Flight 9, the highway to nowhere, the fire station and the hunting lodge. All of them can be walked
## into, and all of them hold guns.
extends RefCounted

const Places := preload("res://tools/town/places.gd")
const Fittings := preload("res://tools/town/fittings.gd")
const OLIVE := Color(0.33, 0.36, 0.23)
const STEEL := Color(0.42, 0.44, 0.45)
const DARK := Color(0.1, 0.1, 0.11)
const RUST := Color(0.5, 0.3, 0.22)
const WHITE := Color.WHITE
const RAILS := -186.0          ## z of the railway
const DECK := 5.8              ## height of the highway

var l: RefCounted        ## Layout
var k: RefCounted        ## Kit
var b: RefCounted        ## Buildings
var f: RefCounted        ## Fittings
var parts: RefCounted    ## Places, for its lamps and bags
var rng := RandomNumberGenerator.new()


func build(layout: RefCounted) -> void:
	l = layout
	k = l.k
	b = l.b
	f = Fittings.new(b)
	parts = Places.new()
	parts.l = l
	parts.k = k
	rng.seed = 99
	_railway()
	_fort(Vector3(112, 0, -46))
	_flight(Vector3(112, 0, 30))
	_highway()
	_fire_station(Vector3(30, 0, 117.5))
	_lodge(Vector3(-116, 0, -88))
	_caches()


# ---------------------------------------------------------------- small parts

func _at(id: String, pos: Vector3, yaw := 0.0, tilt := Basis.IDENTITY) -> void:
	k.begin(id, Transform3D(Basis(Vector3.UP, yaw) * tilt, pos))


## Writing on something, in the space of the current place.
func _text(what: String, pos: Vector3, yaw: float, height: float, color: Color, far := 45.0, tilt := 0.0) -> void:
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


func _light(pos: Vector3, color: Color, energy: float, reach: float, flicker := false) -> void:
	k.marker("store_light", pos, l.markers).set_meta("light", [color, energy, reach, flicker])


func _area(pos: Vector3, size: Vector2, kind := "dirt", yaw := 0.0) -> void:
	l.areas.append({"pos": pos, "yaw": yaw, "size": size, "kind": kind})


func _loot(x: float, z: float, y := 0.1) -> void:
	k.marker("loot_spawn", Vector3(x, y, z), l.markers)


func _lurk(x: float, z: float, y := 0.1) -> void:
	k.marker("zombie_lurk", Vector3(x, y, z), l.markers)


func _body(x: float, z: float, deg: float, y := 0.03) -> void:
	k.prop("covered_body", Vector3(x, y, z), deg_to_rad(deg), WHITE, Vector3.ZERO, "prop", 45.0)


func _wheel(pos: Vector3, radius: float, width: float, along_x := true) -> void:
	var axis := Vector3.RIGHT if along_x else Vector3.BACK
	k.pipe(pos - axis * width * 0.5, pos + axis * width * 0.5, radius, "painted", DARK, 14)
	for s: float in [-1.0, 1.0]:
		var c := pos + axis * s * width * 0.5
		k.pipe(c, c + axis * s * 0.012, radius, "painted", DARK * 1.3, 14, radius * 0.62)
		k.pipe(c + axis * s * 0.012, c + axis * s * 0.02, radius * 0.6, "painted", STEEL * 0.7, 12, 0.01)


## Slope from the ground up to a floor. `at` = middle of the edge it leads to, which faces +Z.
func _ramp(at: Vector3, width: float, run: float, mat := "planks", tint := Color(0.6, 0.52, 0.44), yaw := 0.0) -> void:
	var r := Basis(Vector3.UP, yaw)
	var angle := atan2(at.y, run)
	var rot := r * Basis(Vector3.RIGHT, angle)
	var c := at + r * Vector3(0, -at.y * 0.5, run * 0.5) - rot.y * 0.05
	k.box(Vector3(width, 0.1, Vector2(run, at.y).length() + 0.1), c, mat, tint, {"rot": rot, "solid": true})


# ---------------------------------------------------------------- the night train

func _railway() -> void:
	_at("Railway", Vector3(0, 0, RAILS))
	_area(Vector3(0, 0, RAILS), Vector2(404, 9))
	_area(Vector3(0, 0, RAILS + 10), Vector2(9, 20), "clear")
	for i in 20:
		var x := -190.0 + i * 20.0
		k.ground(Vector2(20, 4.4), Vector3(x, 0.03, 0), "concrete", Color(0.44, 0.41, 0.38))
		for s: float in [-0.72, 0.72]:
			k.box(Vector3(20, 0.13, 0.07), Vector3(x, 0.15, s), "painted", Color(0.5, 0.4, 0.34), {"skip": ["y-", "x+", "x-"]})
	for i in 440:
		var x := -198.0 + i * 0.9
		if absf(x) > 4.4:
			k.box(Vector3(0.24, 0.1, 2.5), Vector3(x + rng.randf_range(-0.05, 0.05), 0.05, 0), "planks", Color(0.42, 0.36, 0.31) * rng.randf_range(0.75, 1.15), {"skip": ["y-"], "rot": Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))})
	k.box(Vector3(8.6, 0.1, 2.9), Vector3(0, 0.05, 0), "planks", Color(0.5, 0.44, 0.38), {"skip": ["y-"]})
	for s: float in [-1.0, 1.0]:
		_tunnel(s * 194.0, s)
		_crossing_post(Vector3(s * 5.4, 0, s * 3.6), PI if s < 0 else 0.0)
	var last := Vector3.INF
	for x in range(-168, 169, 28):
		if absf(x) > 1.0:
			last = _wire_post(Vector3(x, 0, -5.4), last)
	# West of the crossing: two coaches and a goods wagon that stopped in time
	_coach("Coach1", Vector3(-19, 0, RAILS), 0.0, "MIDNIGHT  LIMITED", Color(0.2, 0.32, 0.3), true)
	_coach("Coach2", Vector3(-41.5, 1.5, RAILS + 0.8), 0.06, "MIDNIGHT  LIMITED", Color(0.2, 0.32, 0.3), false)
	_boxcar("Boxcar1", Vector3(-64, 0, RAILS), 0.0, Color(0.62, 0.3, 0.2))
	# East of it: the engine and what it was pulling
	_engine(Vector3(20, 0, RAILS + 0.9), -0.1)
	_boxcar("Boxcar2", Vector3(38, 0, RAILS - 1.0), 0.34, Color(0.4, 0.46, 0.42))
	_flatcar(Vector3(56, 0, RAILS + 0.3), -0.12)
	_tanker(Vector3(74, 0, RAILS), 0.03)
	_at("Railway", Vector3(0, 0, RAILS))
	_body(-3.4, 5.6, 40)
	_body(9.6, 4.8, 110)
	for q: Array in [[-10, 5.2], [-29, 5.0], [29, 5.4], [47, -4.6], [66, 4.4], [-74, 3.4]]:
		_loot(q[0], q[1])
	for q: Array in [[-30.4, 3.0], [30, -4.0], [48, 4.2], [-53, -3.0]]:
		_lurk(q[0], q[1])
	var tints := [Color(0.35, 0.12, 0.1), Color(0.14, 0.2, 0.32), Color(0.4, 0.34, 0.22), Color(0.12, 0.26, 0.2)]
	for i in 16:
		parts._bag(Vector3(rng.randf_range(-50, -8), 0.02, rng.randf_range(4.6, 8.6)), rng.randf() * TAU, tints[i % 4], rng.randf_range(0.75, 1.1))
	k.marker("campfire", Vector3(-12, 0.55, 8.4), l.markers)
	k.begin("Railway", Transform3D.IDENTITY)
	_barrel(Vector3(-12, 0, RAILS + 8.4))


func _barrel(p: Vector3) -> void:
	k.pipe(p, p + Vector3.UP * 0.86, 0.29, "painted", Color(0.4, 0.2, 0.12), 12)
	k.collide(Vector3(0.55, 0.86, 0.55), p + Vector3.UP * 0.43, &"metal")


func _tunnel(x: float, s: float) -> void:
	var stone := Color(0.62, 0.6, 0.56)
	for z: float in [-3.6, 3.6]:
		k.box(Vector3(9.0, 6.2, 1.9), Vector3(x + s * 2.0, 3.1, z), "brick", stone, {"solid": true, "foot": 0.5})
	k.box(Vector3(9.0, 2.6, 9.4), Vector3(x + s * 2.0, 7.2, 0), "brick", stone, {"solid": true, "overhead": true})
	k.box(Vector3(9.4, 0.4, 10.0), Vector3(x + s * 2.0, 8.6, 0), "concrete", stone)
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		k.box(Vector3(0.5, 0.75, 0.95), Vector3(x - s * 2.6, 4.2 + sin(a) * 2.0, cos(a) * 2.65), "concrete", stone * 1.1, {"rot": Basis(Vector3.RIGHT, PI * 0.5 - a)})
	k.box(Vector3(0.2, 6.2, 5.4), Vector3(x + s * 3.4, 3.1, 0), "plaster", Color(0.005, 0.005, 0.007), {"solid": true})
	_text("DO NOT", Vector3(x - s * 2.52, 2.6, 3.6), -PI * 0.5 * s, 0.6, Places.SPRAY_RED, 60.0, 0.05)


func _crossing_post(p: Vector3, yaw: float) -> void:
	var r := Basis(Vector3.UP, yaw)
	k.pipe(p, p + Vector3.UP * 4.0, 0.08, "painted", Color(0.7, 0.7, 0.68), 8)
	k.collide(Vector3(0.25, 4, 0.25), p + Vector3.UP * 2.0, &"metal")
	for a: float in [-0.78, 0.78]:
		k.box(Vector3(2.0, 0.24, 0.03), p + r * Vector3(0, 3.6, 0.1), "painted", Color(0.85, 0.84, 0.8), {"rot": r * Basis(Vector3.BACK, a)})
	k.box(Vector3(1.1, 0.1, 0.08), p + r * Vector3(0, 2.6, 0.1), "painted", DARK, {"rot": r})
	for s: float in [-0.42, 0.42]:
		k.pipe(p + r * Vector3(s, 2.6, 0.08), p + r * Vector3(s, 2.6, 0.2), 0.2, "painted", DARK, 14)
	k.marker("crossing_lamps", p + r * Vector3(0, 2.6, 0.22), l.markers).basis = k.at.basis * r
	k.box(Vector3(0.12, 0.16, 5.2), p + r * Vector3(-0.3, 1.6, 0) + Vector3(-signf(p.x) * 2.2, 0.4, 0), "painted", Color(0.8, 0.2, 0.14), {"rot": Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.16)})


func _wire_post(p: Vector3, last: Vector3) -> Vector3:
	k.pipe(p, p + Vector3.UP * 6.0, 0.11, "bark", Color(0.6, 0.55, 0.48), 6, 0.08)
	k.box(Vector3(0.1, 0.1, 1.5), p + Vector3.UP * 5.6, "planks", Color(0.45, 0.4, 0.34))
	k.collide(Vector3(0.24, 4, 0.24), p + Vector3.UP * 2.0, &"wood")
	if last != Vector3.INF and rng.randf() < 0.7:
		for z: float in [-0.6, 0.6]:
			for i in 6:
				var t0 := i / 6.0
				var t1 := (i + 1) / 6.0
				k.pipe(last.lerp(p, t0) + Vector3(0, 5.7 - 5.0 * t0 * (1 - t0), z), last.lerp(p, t1) + Vector3(0, 5.7 - 5.0 * t1 * (1 - t1), z), 0.012, "painted", Color(0.07, 0.07, 0.07), 3)
	return p


func _bogies(xs: Array, y := 0.42) -> void:
	for x: float in xs:
		for o: float in [-0.95, 0.95]:
			for z: float in [-0.74, 0.74]:
				_wheel(Vector3(x + o, y, z), 0.42, 0.12, false)
			k.pipe(Vector3(x + o, y, -0.74), Vector3(x + o, y, 0.74), 0.07, "painted", DARK, 6)
		for z: float in [-0.95, 0.95]:
			k.box(Vector3(2.7, 0.24, 0.1), Vector3(x, y + 0.08, z), "painted", Color(0.24, 0.2, 0.18))


## Passenger coach, 19 m. One stands and can be walked through, one lies on its side.
func _coach(id: String, pos: Vector3, yaw: float, title: String, paint: Color, upright: bool) -> void:
	_at(id, pos, yaw, Basis.IDENTITY if upright else Basis(Vector3.RIGHT, PI * 0.47))
	if not upright:
		k.at = k.at * Transform3D(Basis.IDENTITY, Vector3(0, -2.2, 0))
	var half := 9.5
	var fl := 0.95
	var cream := Color(0.72, 0.68, 0.56)
	k.box(Vector3(18.6, 0.3, 2.3), Vector3(0, fl - 0.22, 0), "painted", DARK)
	k.box(Vector3(19, 0.08, 2.84), Vector3(0, fl - 0.04, 0), "planks", Color(0.5, 0.42, 0.36))
	k.collide(Vector3(19, fl, 2.84), Vector3(0, fl * 0.5, 0), &"wood")
	_bogies([-6.6, 6.6])
	for s: float in [-1.0, 1.0]:
		var spans := [[-half, half]] if s < 0 or not upright else [[-half, -8.9], [-7.6, 7.6], [8.9, half]]
		for e: Array in spans:
			var w: float = e[1] - e[0]
			var x: float = (e[0] + e[1]) * 0.5
			k.box(Vector3(w, 0.86, 0.09), Vector3(x, fl + 0.43, s * 1.4), "painted", paint, {"solid": true})
			k.box(Vector3(w, 0.1, 0.1), Vector3(x, fl + 0.8, s * 1.41), "painted", cream)
		k.box(Vector3(19, 0.5, 0.09), Vector3(0, fl + 2.15, s * 1.4), "painted", paint, {"solid": true})
		for i in 13:
			var x := -9.0 + i * 1.5
			if s > 0 and upright and absf(absf(x) - 8.25) < 0.8 and absf(x) < 8.9:
				continue
			k.box(Vector3(0.34, 1.05, 0.09), Vector3(x, fl + 1.38, s * 1.4), "painted", paint)
			if i < 12 and rng.randf() < 0.62 and not (s > 0 and absf(x + 0.75) > 7.4):
				k.box(Vector3(1.16, 1.04, 0.02), Vector3(x + 0.75, fl + 1.38, s * 1.4), "glass")
		_text(title, Vector3(0, fl + 2.15, s * 1.455), 0.0 if s > 0 else PI, 0.36, cream, 60.0)
		k.box(Vector3(19.2, 0.07, 0.62), Vector3(0, fl + 2.5, s * 1.16), "painted", Color(0.4, 0.42, 0.42), {"rot": Basis(Vector3.RIGHT, s * 0.42)})
	k.box(Vector3(19.2, 0.07, 1.8), Vector3(0, fl + 2.62, 0), "painted", Color(0.4, 0.42, 0.42))
	k.collide(Vector3(19, 0.16, 2.8), Vector3(0, fl + 2.55, 0), &"metal", Basis.IDENTITY, true)
	for x: float in [-half, half]:
		k.box(Vector3(0.09, 2.45, 2.84), Vector3(x, fl + 1.2, 0), "painted", paint * 0.8, {"solid": true})
		k.box(Vector3(0.7, 0.3, 0.5), Vector3(x + signf(x) * 0.35, fl - 0.15, 0), "painted", DARK)
	for i in 6:
		k.box(Vector3(1.0, 0.16, 0.7), Vector3(-7.5 + i * 3.0, fl + 2.7, 0), "painted", STEEL * 0.8)
	if not upright:
		k.collide(Vector3(19, 2.6, 2.84), Vector3(0, 2.2, 0), &"metal")
		return
	for i in 8:                   # seats, all facing the way they were going
		for s: float in [-1.0, 1.0]:
			if (i * 3 + int(s)) % 9 == 0:
				continue
			var x := -5.6 + i * 1.6
			var red := Color(0.34, 0.1, 0.09) * rng.randf_range(0.8, 1.2)
			k.box(Vector3(0.55, 0.42, 0.76), Vector3(x, fl + 0.21, s * 0.98), "plaster", red, {"solid": true})
			k.box(Vector3(0.14, 1.05, 0.76), Vector3(x - 0.3, fl + 0.55, s * 0.98), "plaster", red * 0.9, {"rot": Basis(Vector3.BACK, 0.12)})
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(15.0, 0.05, 0.4), Vector3(0, fl + 1.95, s * 1.15), "painted", STEEL)
	for x: float in [-8.25, 8.25]:
		_ramp(Vector3(x, fl, 1.42), 1.25, 2.4)
	_text("NEXT STOP: SOMEWHERE ELSE", Vector3(-9.44, fl + 2.1, 0), PI * 0.5, 0.14, Color(0.9, 0.62, 0.25), 20.0)
	k.container("weapon_crate", Vector3(-8.9, fl, -0.45), PI * 0.5)
	k.container("crate", Vector3(8.9, fl, -0.6), -PI * 0.5)
	_body(-1.0, 0.0, 88, fl + 0.02)
	_loot(2.4, 0.0, fl + 0.1)
	_loot(-4.8, 0.0, fl + 0.1)
	_lurk(4.4, 0.0, fl + 0.1)
	_light(Vector3(-5.0, fl + 2.2, 0), Color(1.0, 0.36, 0.22), 0.7, 6.0, true)
	_light(Vector3(4.6, fl + 2.2, 0), Color(1.0, 0.62, 0.34), 0.5, 5.0, true)


## Goods wagon with both doors open. The way in is on the south side.
func _boxcar(id: String, pos: Vector3, yaw: float, paint: Color) -> void:
	_at(id, pos, yaw)
	var fl := 1.05
	k.box(Vector3(12, 0.3, 2.3), Vector3(0, fl - 0.24, 0), "painted", DARK)
	k.box(Vector3(12.4, 0.1, 2.8), Vector3(0, fl - 0.05, 0), "planks", Color(0.5, 0.42, 0.35))
	k.collide(Vector3(12.4, fl, 2.8), Vector3(0, fl * 0.5, 0), &"wood")
	_bogies([-4.3, 4.3])
	for s: float in [-1.0, 1.0]:
		for x: float in [-3.85, 3.85]:
			k.box(Vector3(4.7, 2.7, 0.09), Vector3(x, fl + 1.35, s * 1.38), "corrugated", paint * 1.3, {"solid": true})
		if s < 0:
			k.box(Vector3(3.0, 2.7, 0.09), Vector3(0, fl + 1.35, s * 1.38), "corrugated", paint * 1.2, {"solid": true})
		else:
			k.box(Vector3(3.0, 2.6, 0.07), Vector3(3.2, fl + 1.35, s * 1.48), "corrugated", paint * 1.05)       # door slid open
			k.box(Vector3(8.0, 0.1, 0.12), Vector3(1.4, fl + 2.7, s * 1.47), "painted", STEEL)
		_text("BRANNOCK & NORTHERN", Vector3(-3.85, fl + 2.0, s * 1.45), 0.0 if s > 0 else PI, 0.26, Color(0.8, 0.76, 0.66), 50.0)
	for x: float in [-6.2, 6.2]:
		k.box(Vector3(0.09, 2.7, 2.8), Vector3(x, fl + 1.35, 0), "corrugated", paint * 1.1, {"solid": true})
	k.box(Vector3(12.6, 0.1, 3.0), Vector3(0, fl + 2.75, 0), "painted", paint * 0.7)
	k.collide(Vector3(12.4, 0.14, 2.8), Vector3(0, fl + 2.72, 0), &"metal", Basis.IDENTITY, true)
	_ramp(Vector3(-0.2, fl, 1.4), 2.0, 2.7)
	for q: Array in [[-5.3, -0.7, 1.0], [-5.4, 0.5, 0.8], [5.2, -0.6, 1.1]]:
		k.box(Vector3.ONE * q[2], Vector3(q[0], fl + q[2] * 0.5, q[1]), "planks", Color(0.8, 0.7, 0.56), {"solid": true, "rot": Basis(Vector3.UP, q[0])})
	k.container("weapon_crate" if id == "Boxcar1" else "crate", Vector3(3.8, fl, -0.9), 0.0)
	k.container("crate", Vector3(-3.4, fl, -0.85), 0.05)
	_loot(1.6, 0.1, fl + 0.1)
	_light(Vector3(2.0, fl + 2.3, 0), Color(1.0, 0.6, 0.3), 0.5, 4.5, true)


func _engine(pos: Vector3, yaw: float) -> void:
	_at("Engine", pos, yaw, Basis(Vector3.RIGHT, 0.05))
	var paint := Color(0.2, 0.32, 0.3)
	var cream := Color(0.72, 0.68, 0.56)
	_bogies([-5.4, 5.0], 0.38)
	k.box(Vector3(15, 0.4, 2.7), Vector3(0, 1.0, 0), "painted", DARK)
	k.box(Vector3(8.8, 1.8, 1.9), Vector3(1.2, 2.1, 0), "painted", paint)
	k.box(Vector3(8.8, 0.25, 1.5), Vector3(1.2, 3.1, 0), "painted", paint * 0.8)
	k.box(Vector3(2.8, 2.7, 2.7), Vector3(-4.8, 2.5, 0), "painted", paint)
	k.box(Vector3(3.1, 0.14, 2.9), Vector3(-4.8, 3.9, 0), "painted", STEEL * 0.8)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(14.6, 0.16, 0.05), Vector3(0, 1.32, s * 1.36), "painted", cream)
		k.box(Vector3(1.7, 0.8, 0.03), Vector3(-4.8, 3.0, s * 1.36), "glass")
		for i in 7:
			k.box(Vector3(0.7, 0.9, 0.03), Vector3(-2.2 + i * 1.1, 2.1, s * 0.97), "painted", paint * 0.7)
			k.pipe(Vector3(-2.6 + i * 1.6, 1.2, s * 1.3), Vector3(-2.6 + i * 1.6, 2.1, s * 1.3), 0.02, "painted", cream, 5)
		k.box(Vector3(9.8, 0.04, 0.04), Vector3(2.2, 2.1, s * 1.3), "painted", cream)
		_text("13", Vector3(-4.8, 1.9, s * 1.37), 0.0 if s > 0 else PI, 0.7, cream, 60.0)
	k.box(Vector3(0.5, 1.1, 2.5), Vector3(7.4, 0.7, 0), "painted", Color(0.75, 0.5, 0.12), {"rot": Basis(Vector3.BACK, -0.35)})
	k.pipe(Vector3(5.6, 2.7, 0), Vector3(5.75, 2.7, 0), 0.26, "neon", Color(0.9, 0.82, 0.62), 14)
	k.collide(Vector3(15, 3.2, 2.7), Vector3(0, 1.6, 0), &"metal")
	_light(Vector3(8.4, 2.7, 0), Color(1.0, 0.86, 0.6), 1.1, 11.0, true)


## What the army was moving out that night.
func _flatcar(pos: Vector3, yaw: float) -> void:
	_at("Flatcar", pos, yaw)
	var fl := 1.0
	k.box(Vector3(13, 0.24, 2.8), Vector3(0, fl - 0.12, 0), "planks", Color(0.48, 0.42, 0.36))
	k.collide(Vector3(13, fl, 2.8), Vector3(0, fl * 0.5, 0), &"wood")
	_bogies([-4.6, 4.6])
	_ramp(Vector3(-6.5, fl, 0), 1.8, 2.8, "planks", Color(0.55, 0.48, 0.4), -PI * 0.5)
	k.container("weapon_crate", Vector3(-2.6, fl, -0.95), 0.0)
	k.container("weapon_crate", Vector3(1.2, fl, -0.95), 0.0)
	for q: Array in [[4.0, 0.0, 1.5], [5.6, -0.4, 1.1], [3.9, 0.0, 0.9, 1.5]]:
		k.box(Vector3.ONE * q[2], Vector3(q[0], fl + (q[3] if q.size() > 3 else 0.0) + q[2] * 0.5, q[1]), "planks", OLIVE * 1.7, {"solid": true})
	k.box(Vector3(2.6, 0.03, 2.9), Vector3(4.6, fl + 2.45, 0), "plaster", OLIVE, {"rot": Basis(Vector3.BACK, 0.1)})
	_text("PROPERTY OF\nSOMEBODY ELSE", Vector3(4.0, fl + 0.8, 0.77), 0.0, 0.2, Color(0.85, 0.78, 0.5), 30.0)
	_loot(-4.4, 0.3, fl + 0.1)
	_loot(0.0, 0.4, fl + 0.1)


func _tanker(pos: Vector3, yaw: float) -> void:
	_at("Tanker", pos, yaw)
	_bogies([-4.0, 4.0])
	k.box(Vector3(11.6, 0.3, 2.0), Vector3(0, 0.95, 0), "painted", DARK)
	k.pipe(Vector3(-5.2, 2.4, 0), Vector3(5.2, 2.4, 0), 1.3, "painted", Color(0.66, 0.64, 0.58), 18)
	for s: float in [-1.0, 1.0]:
		k.pipe(Vector3(s * 5.2, 2.4, 0), Vector3(s * 5.7, 2.4, 0), 1.3, "painted", Color(0.6, 0.58, 0.52), 18, 0.5)
		k.pipe(Vector3(s * 5.7, 2.4, 0), Vector3(s * 5.72, 2.4, 0), 0.5, "painted", Color(0.6, 0.58, 0.52), 12, 0.01)
		_text("FLAMMABLE", Vector3(0, 2.6, s * 1.31), 0.0 if s > 0 else PI, 0.6, Color(0.5, 0.1, 0.06), 60.0)
	k.pipe(Vector3(0, 3.7, 0), Vector3(0, 4.0, 0), 0.4, "painted", STEEL, 12)
	k.box(Vector3(9.0, 0.05, 0.5), Vector3(0, 3.75, 0), "painted", STEEL)
	k.collide(Vector3(11.4, 3.6, 2.5), Vector3(0, 1.8, 0), &"metal")


# ---------------------------------------------------------------- Fort Maybe

## The guard set up here, held for four days and left in one night. Most of the guns stayed.
func _fort(c: Vector3) -> void:
	_at("Fort", c)
	_area(c + Vector3(6, 0, 0), Vector2(42, 8.5))
	_area(c + Vector3(3, 0, 0), Vector2(6, 38), "dirt", 0.05)
	_area(c + Vector3(10, 0, -14), Vector2(12, 9), "dirt", 0.2)
	_area(c + Vector3(10, 0, 14), Vector2(12, 8), "dirt", -0.3)
	_area(c, Vector2(41, 43), "clear")
	for z: float in [-12.0, 12.0]:
		_area(c + Vector3(-9, 0, z), Vector2(13, 6.6))
	l.no_spawn.append(Rect2(c.x - 21, c.z - 22, 42, 44))
	var hw := 19.0
	var hd := 20.0
	for s: float in [-1.0, 1.0]:                       # earth-filled baskets all around
		_baskets(Vector3(-hw, 0, s * hd), Vector3(hw, 0, s * hd))
		_baskets(Vector3(hw, 0, s * hd), Vector3(hw, 0, s * 4.0))
		_baskets(Vector3(-hw, 0, s * hd), Vector3(-hw, 0, s * 2.4))
	# Gate towards the road
	for z: float in [-4.6, 4.6]:
		k.pipe(Vector3(hw, 0, z), Vector3(hw, 5.0, z), 0.13, "painted", STEEL, 8)
		k.collide(Vector3(0.3, 5, 0.3), Vector3(hw, 2.5, z), &"metal")
	k.box(Vector3(0.14, 1.3, 9.4), Vector3(hw, 4.7, 0), "painted", OLIVE * 0.8)
	_text("FORT  MAYBE", Vector3(hw + 0.09, 4.85, 0), PI * 0.5, 0.75, Color(0.85, 0.8, 0.6), 90.0)
	_text("STATE GUARD  ·  4TH AND LAST", Vector3(hw + 0.09, 4.33, 0), PI * 0.5, 0.26, Color(0.85, 0.8, 0.6), 50.0)
	_text("THEY LEFT AT FOUR IN THE MORNING", Vector3(hw - 0.09, 4.85, 0), -PI * 0.5, 0.36, Places.SPRAY_WHITE, 60.0, 0.02)
	_text("THEY LEFT THE GUNS", Vector3(hw - 0.09, 4.4, 0), -PI * 0.5, 0.42, Places.SPRAY_RED, 60.0, -0.02)
	k.prop("sandbags", Vector3(hw + 2.4, 0, -4.2), PI * 0.5, WHITE, Vector3(2.4, 0.9, 0.7), "prop", 80.0)
	k.prop("sandbags", Vector3(hw + 2.4, 0, 4.2), PI * 0.5, WHITE, Vector3(2.4, 0.9, 0.7), "prop", 80.0)
	# Two long tents
	_long_tent(Vector3(-9.0, 0, -12.0), "ARMOURY")
	k.container("weapon_crate", Vector3(-12.6, 0, -13.6), 0.0)
	k.container("weapon_crate", Vector3(-9.6, 0, -13.6), 0.0)
	k.container("locker", Vector3(-6.2, 0, -13.5), 0.0)
	_loot(-10.6, -11.6)
	_loot(-7.0, -11.6)
	_light(Vector3(-9.0, 2.5, -12.0), Color(1.0, 0.72, 0.42), 0.7, 7.5)
	_long_tent(Vector3(-9.0, 0, 12.0), "MORALE")
	for i in 4:
		var x := -13.0 + i * 2.5
		k.box(Vector3(0.8, 0.08, 1.9), Vector3(x, 0.42, 13.2), "plaster", OLIVE * 1.3)
		for q: Array in [[-0.36, -0.8], [0.36, -0.8], [-0.36, 0.8], [0.36, 0.8]]:
			k.box(Vector3(0.05, 0.4, 0.05), Vector3(x + q[0], 0.2, 13.2 + q[1]), "painted", STEEL)
		k.collide(Vector3(0.8, 0.45, 1.9), Vector3(x, 0.22, 13.2), &"wood")
	k.container("medbox", Vector3(-4.0, 0, 13.4), PI)
	k.container("locker", Vector3(-14.6, 0, 11.2), PI * 0.5)
	_loot(-8.0, 11.2)
	_lurk(-10.4, 11.4)
	_light(Vector3(-9.0, 2.5, 12.0), Color(1.0, 0.72, 0.42), 0.55, 7.0, true)
	# Yard
	_truck(Vector3(9.5, 0, -14.4), PI * 0.5)
	_truck(Vector3(10.5, 0, 13.6), PI * 0.42)
	k.begin("Fort", Transform3D(Basis.IDENTITY, c))
	k.container("weapon_crate", Vector3(4.2, 0, -14.4), -PI * 0.5)
	k.container("crate", Vector3(5.4, 0, 11.0), PI * 0.8)
	k.box(Vector3(6.1, 2.6, 2.44), Vector3(8.0, 1.31, -7.4), "corrugated", OLIVE * 1.8, {"solid": true, "foot": 0.7})
	_text("MAIL", Vector3(8.0, 1.5, -6.16), 0.0, 0.9, Color(0.85, 0.8, 0.6), 40.0)
	k.container("toolbox", Vector3(12.0, 0, -7.4), PI * 0.5)
	_tower(Vector3(15.4, 0, -16.4))
	for i in 7:
		_body(-2.6 + i * 1.15, 17.6, 90 + rng.randf_range(-6, 6))
	for q: Array in [[0.4, -16.6], [1.3, -16.9], [0.8, -15.8], [16.8, 8.2], [16.9, 9.2]]:
		k.pipe(Vector3(q[0], 0, q[1]), Vector3(q[0], 0.88, q[1]), 0.29, "painted", [Color(0.5, 0.16, 0.1), OLIVE][int(q[0]) % 2], 12)
		k.collide(Vector3(0.55, 0.88, 0.55), Vector3(q[0], 0.44, q[1]), &"metal")
	# Light mast on a generator, still running
	var g := Vector3(1.0, 0, -4.0)
	k.box(Vector3(1.7, 1.1, 0.9), g + Vector3.UP * 0.6, "painted", Color(0.6, 0.48, 0.12), {"solid": true, "foot": 0.6})
	k.pipe(g + Vector3(0.5, 1.1, 0), g + Vector3(0.5, 5.6, 0), 0.05, "painted", STEEL, 7)
	for x: float in [-0.35, 0.0, 0.35]:
		k.box(Vector3(0.28, 0.22, 0.12), g + Vector3(0.5 + x, 5.6, 0.1), "painted", DARK)
		k.box(Vector3(0.22, 0.16, 0.01), g + Vector3(0.5 + x, 5.6, 0.165), "neon", Color(0.85, 0.82, 0.7))
	_light(g + Vector3(0.5, 5.2, 1.4), Color(1.0, 0.9, 0.72), 3.6, 19.0, true)
	# Flag that nobody took down
	k.pipe(Vector3(-2.0, 0, 0), Vector3(-2.0, 8.0, 0), 0.05, "painted", Color(0.7, 0.7, 0.68), 7)
	k.collide(Vector3(0.2, 4, 0.2), Vector3(-2.0, 2.0, 0), &"metal")
	for i in 5:
		k.box(Vector3(0.36, 1.1 - i * 0.05, 0.02), Vector3(-1.82 + i * 0.34, 7.3 - i * i * 0.05, sin(i * 1.4) * 0.07), "plaster", [Color(0.5, 0.42, 0.2), Color(0.16, 0.24, 0.18)][int(i > 2)], {"rot": Basis(Vector3.UP, cos(i * 1.4) * 0.3)})
	# Shooting range along the back fence
	for i in 3:
		var t := Vector3(-16.8, 0, -4.6 + i * 3.6 + (0.9 if i == 1 else 0.0))
		k.pipe(t, t + Vector3.UP * 1.1, 0.03, "planks", Color(0.5, 0.42, 0.34), 5)
		k.box(Vector3(0.03, 0.85, 0.48), t + Vector3.UP * 1.3, "plaster", Color(0.7, 0.66, 0.56))
		k.box(Vector3(0.035, 0.28, 0.2), t + Vector3.UP * 1.9, "plaster", Color(0.7, 0.66, 0.56))
		k.box(Vector3(0.04, 0.3, 0.22), t + Vector3(0.005, 1.35, 0), "plaster", Color(0.12, 0.12, 0.12))
	for q: Array in [[4.0, 3.0], [12.0, 3.4], [-4.6, -6.0], [14.4, -11.0], [2.0, 14.0]]:
		_loot(q[0], q[1])
	for q: Array in [[6.0, 6.0], [-6.0, 4.0], [13.0, -3.6]]:
		_lurk(q[0], q[1])
	k.marker("job_nest", Vector3(4.0, 0.1, 5.0), l.markers)


func _baskets(a: Vector3, z: Vector3) -> void:
	var length := a.distance_to(z)
	var r := Basis(Vector3.UP, atan2(-(z.z - a.z), z.x - a.x))
	var n := maxi(1, roundi(length / 1.5))
	for i in n:
		var tone := rng.randf_range(0.85, 1.1)
		var h := 1.55 + rng.randf_range(-0.08, 0.08)
		k.box(Vector3(length / n - 0.03, h, 1.05), a.lerp(z, (i + 0.5) / n) + Vector3.UP * h * 0.5, "plaster", Color(0.44, 0.39, 0.28) * tone, {"rot": r, "foot": 0.55})
		for y: float in [0.5, 1.02]:
			k.box(Vector3(length / n - 0.02, 0.025, 1.08), a.lerp(z, (i + 0.5) / n) + Vector3.UP * y, "painted", Color(0.3, 0.3, 0.27), {"rot": r, "skip": ["x+", "x-"]})
	k.collide(Vector3(length, 1.6, 1.05), (a + z) * 0.5 + Vector3.UP * 0.8, &"dirt", r)
	for i in n * 2:             # wire on top
		var p := a.lerp(z, (i + 0.5) / (n * 2)) + Vector3.UP * 1.78
		for j in 2:
			var turn := r * Basis(Vector3.RIGHT, 0.8 + j * 1.6 + i * 0.4)
			k.box(Vector3(0.9, 0.012, 0.012), p + turn * Vector3(0, 0.2, 0), "painted", Color(0.4, 0.4, 0.4), {"rot": turn * Basis(Vector3.BACK, 0.3)})


## 12 x 6 m, open at both ends.
func _long_tent(c: Vector3, title: String) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(12.0, 1.7, 0.05), c + Vector3(0, 0.85, s * 2.9), "plaster", OLIVE, {"foot": 0.5})
		k.collide(Vector3(12.0, 1.7, 0.12), c + Vector3(0, 0.85, s * 2.9), &"wood")
		k.box(Vector3(12.4, 0.05, 3.3), c + Vector3(0, 2.3, s * 1.52), "plaster", OLIVE * 0.92, {"rot": Basis(Vector3.RIGHT, s * 0.42)})
		for x: float in [-5.9, 0.0, 5.9]:
			k.pipe(c + Vector3(x, 1.7, s * 2.9), c + Vector3(x, 0.0, s * 4.1), 0.012, "painted", Color(0.5, 0.48, 0.4), 4)
	for x: float in [-5.7, 5.7]:
		k.pipe(c + Vector3(x, 0, 0), c + Vector3(x, 2.95, 0), 0.05, "painted", STEEL, 6)
		k.collide(Vector3(0.12, 2.6, 0.12), c + Vector3(x, 1.3, 0), &"metal")
	k.collide(Vector3(12.0, 0.1, 5.8), c + Vector3(0, 2.7, 0), &"wood", Basis.IDENTITY, true)
	k.box(Vector3(0.04, 0.5, 2.2), c + Vector3(6.05, 2.35, 0), "planks", Color(0.2, 0.22, 0.14))
	_text(title, c + Vector3(6.08, 2.35, 0), PI * 0.5, 0.34, Color(0.85, 0.8, 0.6), 45.0)


## Three axles, canvas top, its nose towards -Z.
func _truck(pos: Vector3, yaw: float) -> void:
	var saved: Transform3D = k.at
	k.at = saved * Transform3D(Basis(Vector3.UP, yaw), pos)
	for z: float in [-2.6, 1.5, 2.8]:
		for x: float in [-1.0, 1.0]:
			_wheel(Vector3(x, 0.52, z), 0.52, 0.34)
	k.box(Vector3(1.6, 0.3, 7.0), Vector3(0, 0.85, 0.2), "painted", DARK)
	k.box(Vector3(1.7, 0.85, 1.5), Vector3(0, 1.45, -3.0), "painted", OLIVE, {"foot": 0.7})
	k.box(Vector3(2.3, 0.25, 1.5), Vector3(0, 1.0, -2.9), "painted", OLIVE * 0.8)
	k.box(Vector3(1.4, 0.55, 0.04), Vector3(0, 1.4, -3.77), "painted", DARK)
	for x: float in [-0.8, 0.8]:
		k.pipe(Vector3(x, 1.45, -3.7), Vector3(x, 1.45, -3.8), 0.13, "painted", Color(0.6, 0.6, 0.55), 10)
	k.box(Vector3(2.3, 1.0, 1.6), Vector3(0, 1.5, -1.5), "painted", OLIVE)
	k.box(Vector3(2.2, 0.75, 1.5), Vector3(0, 2.35, -1.5), "glass")
	k.box(Vector3(2.35, 0.1, 1.7), Vector3(0, 2.75, -1.5), "plaster", OLIVE * 0.8)
	for x: float in [-1.1, 1.1]:
		k.box(Vector3(0.08, 0.8, 0.08), Vector3(x, 2.35, -2.2), "painted", OLIVE)
		k.box(Vector3(0.06, 0.7, 4.2), Vector3(x * 1.05, 1.5, 1.7), "painted", OLIVE)
	k.box(Vector3(2.3, 0.12, 4.2), Vector3(0, 1.15, 1.7), "planks", Color(0.45, 0.4, 0.33))
	for i in 7:                  # canvas over hoops
		var a := PI * (i + 0.5) / 7.0
		k.box(Vector3(0.58, 0.04, 4.3), Vector3(cos(a) * 1.12, 2.1 + sin(a) * 0.95, 1.7), "plaster", OLIVE * rng.randf_range(0.8, 0.95), {"rot": Basis(Vector3.BACK, a - PI * 0.5)})
	k.collide(Vector3(2.3, 2.9, 5.2), Vector3(0, 1.45, 1.2), &"metal", Basis.IDENTITY, false, true)
	k.collide(Vector3(2.2, 1.9, 2.3), Vector3(0, 0.95, -2.7), &"metal", Basis.IDENTITY, false, true)
	k.at = saved


func _tower(c: Vector3) -> void:
	for x: float in [-1.3, 1.3]:
		for z: float in [-1.3, 1.3]:
			k.pipe(c + Vector3(x * 1.25, 0, z * 1.25), c + Vector3(x, 7.6, z), 0.1, "planks", Color(0.5, 0.42, 0.34), 6)
			k.collide(Vector3(0.3, 4, 0.3), c + Vector3(x * 1.2, 2, z * 1.2), &"wood")
	for y: float in [0.6, 2.8]:
		for s: float in [-1.4, 1.4]:
			k.pipe(c + Vector3(-1.5, y, s), c + Vector3(1.5, y + 2.0, s), 0.05, "planks", Color(0.45, 0.38, 0.3), 5)
			k.pipe(c + Vector3(s, y, 1.5), c + Vector3(s, y + 2.0, -1.5), 0.05, "planks", Color(0.45, 0.38, 0.3), 5)
	k.box(Vector3(3.2, 0.14, 3.2), c + Vector3.UP * 5.0, "planks", Color(0.5, 0.43, 0.35))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(3.2, 0.9, 0.1), c + Vector3(0, 5.5, s * 1.55), "planks", Color(0.44, 0.38, 0.28))
		k.box(Vector3(0.1, 0.9, 3.2), c + Vector3(s * 1.55, 5.5, 0), "planks", Color(0.44, 0.38, 0.28))
	k.box(Vector3(3.8, 0.1, 3.8), c + Vector3.UP * 7.7, "corrugated", Color(0.6, 0.55, 0.45), {"rot": Basis(Vector3.RIGHT, 0.1)})
	k.pipe(c + Vector3(-0.6, 6.4, 1.6), c + Vector3(-0.75, 6.2, 2.1), 0.28, "painted", OLIVE, 12, 0.32)
	k.pipe(c + Vector3(-0.75, 6.2, 2.1), c + Vector3(-0.755, 6.19, 2.12), 0.3, "neon", Color(0.8, 0.8, 0.7), 12, 0.01)
	_light(c + Vector3(-1.6, 4.6, 4.6), Color(0.9, 0.92, 0.85), 1.2, 9.0, true)


# ---------------------------------------------------------------- Flight 9

## Came down in the cornfield in three pieces, almost in one piece.
func _flight(c: Vector3) -> void:
	_area(c + Vector3(2, 0, 0), Vector2(52, 13), "dirt", 0.05)
	_area(c + Vector3(20, 0, 1), Vector2(24, 6), "mud", 0.05)
	_area(c + Vector3(-3, 0, 14), Vector2(12, 12), "dirt", 0.4)
	for q: Array in [[4.2, 9.6, 5.0], [21.0, 10.0, 7.0], [2.0, 0.6, 6.0], [-7.0, 9.0, 5.0], [14.0, -4.0, 4.5]]:
		k.begin("Flight", Transform3D.IDENTITY)
		k.stain(c + Vector3(q[0], 0.03, q[1]), Vector2(q[2], q[2] * 0.8), q[0], int(q[2]) % 4, Color(0.012, 0.011, 0.01, 0.9))
	# Front half
	var front := Vector3(c.x - 9.0, 0, c.z - 1.0)
	_at("Flight", front, 0.12)
	b.footprints.append({"id": "Flight", "pos": front, "yaw": 0.12, "size": Vector2(15.0, 3.6), "height": 3.6, "wood": false})
	_tube(-7.5, 7.5, false, true)
	_nose(-7.5)
	_cabin_rows([-5.0, -3.8, -2.6, 0.2, 1.4, 2.6, 3.8])
	k.container("weapon_crate", Vector3(-6.7, 0.35, 0.9), PI * 0.5)
	k.container("medbox", Vector3(-7.0, 0.35, -1.0), PI * 0.5)
	_loot(-1.2, 0.0, 0.45)
	_loot(5.4, 0.4, 0.45)
	_lurk(1.0, 0.0, 0.45)
	_light(Vector3(-4.6, 2.9, 0), Color(1.0, 0.3, 0.2), 0.7, 6.0, true)
	_light(Vector3(4.0, 2.9, 0), Color(0.7, 0.85, 1.0), 0.45, 5.0, true)
	for s: float in [-1.0, 1.0]:
		_text("ALMOST  AIR", Vector3(1.0, 2.55, s * 1.93), 0.0 if s > 0 else PI, 0.62, Color(0.1, 0.34, 0.42), 80.0)
	# Tail
	var tail := Vector3(c.x + 13.0, 0, c.z + 1.6)
	_at("Tail", tail, -0.16)
	b.footprints.append({"id": "Tail", "pos": tail, "yaw": -0.16, "size": Vector2(11.0, 3.6), "height": 3.6, "wood": false})
	_tube(-5.5, 4.5, true, false)
	_cabin_rows([-3.6, -2.4, -1.2, 0.0])
	var teal := Color(0.1, 0.34, 0.42)
	for i in 7:                    # tapering end
		var t0 := i / 7.0
		var t1 := (i + 1) / 7.0
		k.pipe(Vector3(4.5 + 6.0 * t0, 1.45 + 0.9 * t0, 0), Vector3(4.5 + 6.0 * t1, 1.45 + 0.9 * t1, 0), lerpf(2.0, 0.5, t0), "painted", WHITE if i < 4 else teal, 18, lerpf(2.0, 0.5, t1))
	for q: Array in [[5.5, 2.0, 3.4], [7.5, 2.0, 2.5], [9.4, 1.8, 1.4]]:
		k.collide(Vector3(q[1], 2.6, q[2]), Vector3(q[0], 1.6, 0), &"metal")
	_fin([Vector2(6.0, 3.0), Vector2(9.6, 8.6), Vector2(11.3, 8.6), Vector2(10.9, 2.7)], 0.13, teal)
	_fin([Vector2(9.75, 8.0), Vector2(9.95, 8.75), Vector2(11.4, 8.75), Vector2(11.3, 8.0)], 0.15, WHITE)
	_text("9", Vector3(9.6, 5.4, 0.16), 0.0, 1.9, Color(0.85, 0.82, 0.72), 140.0)
	_text("9", Vector3(9.6, 5.4, -0.16), PI, 1.9, Color(0.85, 0.82, 0.72), 140.0)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(1.9, 0.14, 4.0), Vector3(9.4, 2.7, s * 2.2), "painted", WHITE, {"rot": Basis(Vector3.RIGHT, -s * 0.08) * Basis(Vector3.UP, -s * 0.3)})
	k.container("locker", Vector3(4.1, 0.35, -0.9), -PI * 0.5)
	k.container("fridge", Vector3(4.1, 0.35, 0.9), -PI * 0.5)
	_loot(1.8, 0.0, 0.45)
	_lurk(-2.0, 0.0, 0.45)
	_light(Vector3(1.0, 2.9, 0), Color(1.0, 0.62, 0.34), 0.6, 6.0, true)
	# Wings and engines
	_at("Wreck", c)
	var bare := Color(0.72, 0.72, 0.7)
	k.box(Vector3(4.6, 0.42, 13.0), Vector3(-4.0, 0.55, 13.6), "painted", bare, {"rot": Basis(Vector3.UP, 0.45) * Basis(Vector3.BACK, 0.05), "solid": true})
	k.box(Vector3(2.4, 0.2, 6.0), Vector3(-1.0, 0.75, 21.4), "painted", bare, {"rot": Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, -0.12)})
	k.box(Vector3(4.2, 0.4, 7.5), Vector3(1.6, 1.7, -8.4), "painted", bare * 0.9, {"rot": Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, 0.42), "solid": true})
	for q: Array in [[4.2, 9.6, 0.4], [21.0, 10.0, 1.9]]:
		var r := Basis(Vector3.UP, q[2])
		var p := Vector3(q[0], 0.95, q[1])
		k.pipe(p - r.z * 1.5, p + r.z * 1.3, 1.05, "painted", WHITE, 18, 0.8)
		k.pipe(p - r.z * 1.52, p - r.z * 1.2, 1.05, "painted", STEEL, 18, 0.9)
		k.pipe(p - r.z * 1.25, p - r.z * 1.24, 0.9, "painted", DARK, 18, 0.01)
		k.pipe(p - r.z * 1.5, p - r.z * 1.2, 0.05, "painted", STEEL, 10, 0.3)
		for i in 10:
			k.box(Vector3(0.09, 0.8, 0.03), p - r.z * 1.3 + r * Basis(Vector3.BACK, TAU * i / 10.0) * Vector3(0, 0.45, 0), "painted", STEEL, {"rot": r * Basis(Vector3.BACK, TAU * i / 10.0) * Basis(Vector3.UP, 0.6)})
		k.collide(Vector3(1.9, 1.9, 2.8), p, &"metal", r)
	k.marker("campfire", Vector3(21.0, 0.5, 8.0), l.markers)
	# Rows of seats that got out, and luggage
	for q: Array in [[3.0, -3.6, 0.8], [5.4, 4.4, 2.4], [-14.0, 6.0, 0.2], [24.6, -4.0, 1.2]]:
		_seats(Vector3(q[0], 0, q[1]), Basis(Vector3.UP, q[2]))
	var tints := [Color(0.35, 0.12, 0.1), Color(0.14, 0.2, 0.32), Color(0.4, 0.34, 0.22), Color(0.12, 0.26, 0.2)]
	for i in 26:
		parts._bag(Vector3(rng.randf_range(-20, 27), 0.02, rng.randf_range(3.6, 9.0) * (1.0 if i % 3 else -0.9)), rng.randf() * TAU, tints[i % 4], rng.randf_range(0.7, 1.1))
	for i in 7:
		_body(-13.0 + i * 1.3, -7.6, 90 + rng.randf_range(-7, 7))
	k.container("crate", Vector3(4.6, 0, -4.8), 0.5)
	k.container("crate", Vector3(-16.6, 0, 5.0), 1.2)
	for q: Array in [[2.6, 0.4], [-10.6, 5.6], [15.6, 7.6], [8.0, -5.4]]:
		_loot(q[0], q[1])
	for q: Array in [[0.4, 6.4], [-14.0, -4.8], [12.0, -5.0]]:
		_lurk(q[0], q[1])


## Aircraft hull along X, open at the ends given. Floor at 0.35 m, the rest is in the ground.
func _tube(x0: float, x1: float, open_low: bool, open_high: bool) -> void:
	const SIDES := 18
	var mid := 1.45
	var n := roundi((x1 - x0) / 1.0)
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var z := lerpf(x0, x1, float(i + 1) / n)
		for j in SIDES:
			var g0 := TAU * j / SIDES
			var g1 := TAU * (j + 1) / SIDES
			var gm := (g0 + g1) * 0.5
			if sin(gm) < -0.75:
				continue
			var ragged := (open_low and i == 0) or (open_high and i == n - 1)
			if ragged and rng.randf() < 0.45 and sin(gm) > -0.3:
				continue
			var window := j in [0, 8] and i % 2 == 1            # just above the middle
			var tone := WHITE if sin(gm) > -0.2 else Color(0.62, 0.63, 0.64)
			if j in [17, 9]:
				tone = Color(0.1, 0.34, 0.42)
			for side: Array in [[2.0, 1.0, tone], [1.92, -1.0, Color(0.6, 0.58, 0.52)]]:
				var p0 := Vector3(0, mid + sin(g0) * side[0], cos(g0) * side[0])
				var p1 := Vector3(0, mid + sin(g1) * side[0], cos(g1) * side[0])
				var quads := [[a, z, 0.0, 1.0]]
				if window:
					quads = [[a, a + 0.3, 0.0, 1.0], [z - 0.3, z, 0.0, 1.0], [a + 0.3, z - 0.3, 0.0, 0.22], [a + 0.3, z - 0.3, 0.82, 1.0]]
				for q: Array in quads:
					var u0 := p0.lerp(p1, q[2])
					var u1 := p0.lerp(p1, q[3])
					var pts: Array[Vector3] = [Vector3(q[0], u0.y, u0.z), Vector3(q[1], u0.y, u0.z), Vector3(q[1], u1.y, u1.z), Vector3(q[0], u1.y, u1.z)]
					var uvs: Array[Vector2] = [Vector2(q[0], g0 * 2), Vector2(q[1], g0 * 2), Vector2(q[1], g1 * 2), Vector2(q[0], g1 * 2)]
					var out: Vector3 = Vector3(0, sin(gm), cos(gm)) * side[1]
					if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(out) < 0.0:
						pts.reverse()
						uvs.reverse()
					k.polygon(pts, uvs, "painted" if side[1] > 0 else "plaster", side[2], [1.0, 1.0, 1.0, 1.0], out, Vector3.RIGHT)
		if i % 2 == 0:              # ribs show inside
			for j in range(0, 9):
				var g := PI * j / 9.0 + PI / 18.0
				k.box(Vector3(0.06, 0.7, 0.05), Vector3(a, mid + sin(g) * 1.9, cos(g) * 1.9), "painted", Color(0.5, 0.52, 0.45), {"rot": Basis(Vector3.RIGHT, -g + PI)})
	var length := x1 - x0
	var c := (x0 + x1) * 0.5
	k.box(Vector3(length, 0.35, 3.5), Vector3(c, 0.175, 0), "planks", Color(0.32, 0.33, 0.36), {"solid": true, "skip": ["y-"]})
	for s: float in [-1.0, 1.0]:
		k.collide(Vector3(length, 2.6, 0.16), Vector3(c, 1.5, s * 1.93), &"metal")
	k.collide(Vector3(length, 0.16, 3.4), Vector3(c, 3.35, 0), &"metal", Basis.IDENTITY, true)
	for e: float in ([x0] if open_low else []) + ([x1] if open_high else []):       # torn sheet at both sides of the way in
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(1.7, 0.75, 0.07), Vector3(e + signf(e - c) * 0.7, 0.3, s * 1.5), "painted", STEEL * 1.3, {"rot": Basis(Vector3.UP, -s * signf(e - c) * 0.16) * Basis(Vector3.RIGHT, s * 0.2), "solid": true})
	if open_low:
		_ramp(Vector3(x0, 0.35, 0), 2.6, 1.4, "painted", Color(0.6, 0.6, 0.6), -PI * 0.5)
	if open_high:
		_ramp(Vector3(x1, 0.35, 0), 2.6, 1.4, "painted", Color(0.6, 0.6, 0.6), PI * 0.5)


## A flat shape standing up, `thick` to either side.
func _fin(shape: Array, thick: float, tint: Color) -> void:
	var n := shape.size()
	for s: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for i in n:
			var p: Vector2 = shape[i] if s < 0 else shape[n - 1 - i]
			pts.append(Vector3(p.x, p.y, thick * s))
			uvs.append(p)
		if (pts[1] - pts[0]).cross(pts[2] - pts[0]).z * s < 0.0:
			pts.reverse()
			uvs.reverse()
		k.polygon(pts, uvs, "painted", tint, [1.0, 1.0, 1.0, 1.0], Vector3(0, 0, s), Vector3.RIGHT)
	for i in n:
		var a: Vector2 = shape[i]
		var z: Vector2 = shape[(i + 1) % n]
		k.pipe(Vector3(a.x, a.y, 0), Vector3(z.x, z.y, 0), thick, "painted", tint, 6)


func _nose(x: float) -> void:
	for i in 5:
		var r0 := sqrt(1.0 - pow(i / 5.2, 2.0)) * 2.0
		var r1 := sqrt(1.0 - pow((i + 1) / 5.2, 2.0)) * 2.0
		k.pipe(Vector3(x - i * 0.8, 1.45 - i * 0.05, 0), Vector3(x - (i + 1) * 0.8, 1.45 - (i + 1) * 0.05, 0), r0, "painted", WHITE if i < 4 else Color(0.2, 0.2, 0.22), 18, r1)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			k.box(Vector3(0.7, 0.5, 0.05), Vector3(x - 1.5 - i * 0.7, 2.45 - i * 0.18, s * (1.42 - i * 0.28)), "glass", WHITE, {"rot": Basis(Vector3.UP, s * (0.25 + i * 0.35)) * Basis(Vector3.RIGHT, -s * 0.5)})
	k.box(Vector3(0.1, 2.9, 3.4), Vector3(x, 1.8, 0), "plaster", Color(0.5, 0.48, 0.44), {"solid": true})
	k.collide(Vector3(1.8, 2.6, 3.7), Vector3(x - 0.9, 1.4, 0), &"metal")
	k.collide(Vector3(2.0, 2.4, 2.8), Vector3(x - 2.8, 1.3, 0), &"metal")


func _cabin_rows(xs: Array) -> void:
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.14:
				continue
			var blue := Color(0.12, 0.2, 0.3) * rng.randf_range(0.8, 1.2)
			k.box(Vector3(0.48, 0.42, 0.98), Vector3(x, 0.56, s * 1.22), "plaster", blue, {"solid": true})
			k.box(Vector3(0.13, 0.95, 0.98), Vector3(x + 0.26, 1.1, s * 1.22), "plaster", blue * 0.9, {"rot": Basis(Vector3.BACK, -0.14)})
			k.box(Vector3(0.14, 0.2, 0.7), Vector3(x + 0.31, 1.52, s * 1.22), "plaster", Color(0.6, 0.57, 0.5), {"rot": Basis(Vector3.BACK, -0.14)})
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(absf(xs[0] - xs[-1]) + 1.4, 0.36, 0.5), Vector3((xs[0] + xs[-1]) * 0.5, 2.62, s * 1.2), "plaster", Color(0.62, 0.6, 0.54), {"rot": Basis(Vector3.RIGHT, s * 0.3)})


func _seats(p: Vector3, r: Basis) -> void:
	for i in 3:
		var x := (i - 1) * 0.54
		k.box(Vector3(0.48, 0.14, 0.5), p + r * Vector3(x, 0.42, 0), "plaster", Color(0.12, 0.2, 0.3), {"rot": r})
		k.box(Vector3(0.48, 0.75, 0.12), p + r * Vector3(x, 0.8, 0.27), "plaster", Color(0.11, 0.18, 0.27), {"rot": r * Basis(Vector3.RIGHT, 0.16)})
	k.box(Vector3(1.6, 0.3, 0.1), p + r * Vector3(0, 0.2, 0), "painted", STEEL, {"rot": r})
	k.collide(Vector3(1.6, 1.0, 0.6), p + r * Vector3(0, 0.5, 0.1), &"wood", r)


# ---------------------------------------------------------------- the highway to nowhere

## A raised road over the southern one. Both ends came down, and both can be climbed.
func _highway() -> void:
	const WEST := -30.0
	const EAST := 24.0
	const RUN := 19.0
	const WIDE := 9.4
	l.no_spawn.append(Rect2(-54, 168, 106, 20))
	var z0 := 178.0
	_at("Highway", Vector3(0, 0, z0))
	_area(Vector3(-3, 0, z0), Vector2(EAST - WEST + RUN * 2.0 + 4.0, WIDE + 4.0))
	var mid := (WEST + EAST) * 0.5
	var length := EAST - WEST
	var stone := Color(0.86, 0.85, 0.82)
	k.box(Vector3(length, 0.7, WIDE), Vector3(mid, DECK - 0.35, 0), "concrete", stone, {"solid": true})
	k.box(Vector3(length, 0.02, WIDE - 0.9), Vector3(mid, DECK + 0.01, 0), "asphalt", Color(0.9, 0.9, 0.9), {"skip": ["y-"]})
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(length, 0.6, 0.5), Vector3(mid, DECK - 0.95, s * 2.8), "concrete", stone * 0.9)        # girders
		for e: Array in ([[WEST, -9.0], [-3.0, EAST]] if s > 0 else [[WEST, 9.0], [13.0, EAST]]):       # a gap where the bus went through
			k.box(Vector3(e[1] - e[0], 0.95, 0.32), Vector3((e[0] + e[1]) * 0.5, DECK + 0.47, s * (WIDE * 0.5 - 0.16)), "concrete", stone, {"solid": true, "foot": 0.8})
		k.box(Vector3(length, 0.02, 0.14), Vector3(mid, DECK + 0.03, s * 3.7), "paint", l.PAINT, {"skip": ["y-", "x+", "x-", "z+", "z-"]})
	for i in 13:
		k.box(Vector3(2.0, 0.02, 0.14), Vector3(WEST + 2.0 + i * 4.2, DECK + 0.03, 0), "paint", l.YELLOW, {"skip": ["y-", "x+", "x-", "z+", "z-"]})
	for x: float in [-28.0, -10.0, 8.0, 22.0]:
		for s: float in [-1.0, 1.0]:
			k.pipe(Vector3(x, 0, s * 2.8), Vector3(x, DECK - 1.6, s * 2.8), 0.55, "concrete", stone * 0.95, 14)
			k.collide(Vector3(1.0, DECK - 1.2, 1.0), Vector3(x, (DECK - 1.2) * 0.5, s * 2.8), &"concrete")
		k.box(Vector3(1.4, 0.8, WIDE - 0.6), Vector3(x, DECK - 1.5, 0), "concrete", stone * 0.9)
	# The two ends that fell
	for s: float in [-1.0, 1.0]:
		var edge := EAST if s > 0 else WEST
		var angle := atan2(DECK, RUN)
		var rot := Basis(Vector3.BACK, -s * angle)
		var slab := Vector2(RUN, DECK).length()
		var c := Vector3(edge + s * RUN * 0.5, DECK * 0.5, 0) - rot.y * 0.3
		k.box(Vector3(slab, 0.6, WIDE), c, "concrete", stone, {"rot": rot, "solid": true})
		k.box(Vector3(slab - 1.0, 0.02, WIDE - 0.9), c + rot.y * 0.31, "asphalt", Color(0.9, 0.9, 0.9), {"rot": rot, "skip": ["y-"]})
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(slab - 3.0, 0.9, 0.32), c + rot * Vector3(-s * 1.4, 0.75, z * (WIDE * 0.5 - 0.16)), "concrete", stone, {"rot": rot, "solid": true})
		for i in 12:            # bent steel and rubble at the foot
			var p := Vector3(edge + s * (RUN + rng.randf_range(-0.6, 1.4)), 0.05, rng.randf_range(-4.8, 4.8))
			k.pipe(p, p + Vector3(s * rng.randf_range(0.3, 1.0), rng.randf_range(0.2, 0.8), rng.randf_range(-0.3, 0.3)), 0.014, "painted", RUST, 4)
			var q := Vector3(edge + s * (RUN + rng.randf_range(-7.0, 2.0)), 0.12, (WIDE * 0.5 + rng.randf_range(0.5, 1.8)) * (1.0 if i % 2 else -1.0))
			k.box(Vector3.ONE * rng.randf_range(0.25, 0.7), q, "concrete", stone * rng.randf_range(0.7, 1.0), {"rot": Basis(Vector3(1, 0.4, 0.2).normalized(), rng.randf() * TAU)})
		k.box(Vector3(0.35, 0.02, WIDE - 0.6), Vector3(edge, DECK + 0.02, 0), "painted", Color(0.3, 0.3, 0.3))
	_bus(Vector3(-6.0, 4.3, WIDE * 0.5 + 2.0), Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, 0.86))
	k.begin("Highway", Transform3D(Basis.IDENTITY, Vector3(0, 0, z0)))
	# Signs over the road
	for z: float in [-4.9, 4.9]:
		k.pipe(Vector3(-20, DECK - 0.6, z), Vector3(-20, DECK + 6.4, z), 0.14, "painted", STEEL, 8)
	k.box(Vector3(0.2, 0.3, 9.8), Vector3(-20, DECK + 6.2, 0), "painted", STEEL)
	k.box(Vector3(0.12, 1.9, 4.2), Vector3(-19.8, DECK + 5.2, -2.2), "painted", Color(0.1, 0.3, 0.2))
	k.box(Vector3(0.12, 1.9, 4.2), Vector3(-19.8, DECK + 5.2, 2.3), "painted", Color(0.1, 0.3, 0.2))
	_text("BRANNOCK\nEXIT 9", Vector3(-19.72, DECK + 5.2, 2.3), PI * 0.5, 0.56, Color(0.85, 0.84, 0.78), 90.0)
	_text("ANYWHERE\nELSE  40", Vector3(-19.72, DECK + 5.2, -2.2), PI * 0.5, 0.56, Color(0.85, 0.84, 0.78), 90.0)
	_text("LIARS", Vector3(-19.7, DECK + 4.9, -2.2), PI * 0.5, 1.0, Places.SPRAY_RED, 60.0, 0.12)
	_text("MIND THE GAP", Vector3(-6, DECK - 0.3, WIDE * 0.5 + 0.02), 0.0, 0.5, Places.SPRAY_WHITE, 70.0)
	_text("LOOK UP", Vector3(3, DECK - 0.3, -WIDE * 0.5 - 0.02), PI, 0.55, Places.SPRAY_WHITE, 70.0)
	# Whoever held out up here had the right idea
	for q: Array in [[14.0, -2.4, 90], [14.0, 2.4, 90], [16.2, -4.0, 0], [16.2, 4.0, 0], [-15.0, 1.6, 80]]:
		k.prop("sandbags", Vector3(q[0], DECK, q[1]), deg_to_rad(q[2]), WHITE, Vector3(2.4, 0.9, 0.7), "prop", 80.0)
	k.container("weapon_crate", Vector3(19.0, DECK, -3.6), 0.0)
	k.container("weapon_crate", Vector3(-17.2, DECK, 3.7), PI)
	k.container("crate", Vector3(20.6, DECK, 3.6), PI)
	k.container("medbox", Vector3(17.6, DECK, 3.7), PI)
	k.breakable(&"chair", Vector3(17.8, DECK, -0.6), -1.3, l.markers, WHITE)
	_body(19.6, 0.6, 20, DECK + 0.02)
	_body(-12.0, -2.0, 70, DECK + 0.02)
	k.pipe(Vector3(21.4, DECK, -1.4), Vector3(21.4, DECK + 0.86, -1.4), 0.29, "painted", Color(0.4, 0.2, 0.12), 12)
	k.collide(Vector3(0.55, 0.86, 0.55), Vector3(21.4, DECK + 0.43, -1.4), &"metal")
	k.marker("campfire", Vector3(21.4, DECK + 0.55, -1.4), l.markers)
	for q: Array in [[16.6, 1.6], [-13.0, 1.0], [4.0, 0.4]]:
		_loot(q[0], q[1], DECK + 0.1)
	for q: Array in [[0.0, -1.0], [-22.0, 1.0]]:
		_lurk(q[0], q[1], DECK + 0.1)
	_loot(-18.0, 2.0)
	_loot(12.0, -0.4)
	k.begin("Highway", Transform3D.IDENTITY)
	for q: Array in [["sedan", 6.0, 2.2, 84, true], ["pickup", -1.6, -2.4, -86, false], ["van", 10.6, -2.2, -98, true], ["sedan", -25.0, -2.2, 92, true], ["police", -10.6, 2.0, 60, false]]:
		l._car(q[0], Vector3(q[1], DECK + 0.02, z0 + q[2]), deg_to_rad(q[3]), q[4])


## School bus. Its nose points towards +Z.
func _bus(pos: Vector3, r: Basis) -> void:
	k.begin("Bus", Transform3D(r, Vector3(pos.x, pos.y, 178.0 + pos.z)))
	var yellow := Color(0.85, 0.52, 0.08)
	k.box(Vector3(2.4, 1.0, 9.6), Vector3(0, -0.5, 0), "painted", yellow, {})
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(0.02, 0.07, 9.6), Vector3(x * 1.21, -0.3, 0), "painted", DARK)
		for i in 8:
			k.box(Vector3(0.07, 0.85, 0.16), Vector3(x * 1.17, 0.42, -4.7 + i * 1.34), "painted", yellow)
			if i < 7 and rng.randf() < 0.7:
				k.box(Vector3(0.03, 0.8, 1.16), Vector3(x * 1.17, 0.42, -4.03 + i * 1.34), "glass")
		for z: float in [-2.9, 3.0]:
			_wheel(Vector3(x * 1.05, -1.0, z), 0.5, 0.3)
	k.box(Vector3(2.4, 0.3, 9.6), Vector3(0, 0.98, 0), "painted", yellow)
	k.box(Vector3(2.0, 0.14, 9.3), Vector3(0, 1.18, 0), "painted", yellow * 0.9)
	k.box(Vector3(2.0, 0.95, 1.4), Vector3(0, -0.5, 5.4), "painted", yellow)
	k.box(Vector3(1.6, 0.6, 0.05), Vector3(0, -0.5, 6.12), "painted", DARK)
	k.box(Vector3(2.2, 0.8, 0.04), Vector3(0, 0.42, 4.78), "glass")
	k.box(Vector3(2.3, 0.85, 0.06), Vector3(0, 0.42, -4.78), "painted", yellow)
	k.box(Vector3(2.5, 0.3, 0.12), Vector3(0, -0.95, 6.2), "painted", DARK)
	for x: float in [-1.23, 1.23]:
		_text("BRANNOCK  SCHOOLS", Vector3(x, 0.98, 0), PI * 0.5 * signf(x), 0.26, DARK, 60.0)
	k.collide(Vector3(2.4, 2.2, 9.6), Vector3(0, 0.1, 0), &"metal")
	k.collide(Vector3(2.0, 1.0, 1.5), Vector3(0, -0.5, 5.4), &"metal")


# ---------------------------------------------------------------- fire station

func _fire_station(pos: Vector3) -> void:
	var red := Color(0.5, 0.1, 0.07)
	b.shell({"id": "FireStation", "loot": "hardware", "pos": pos, "yaw": 0.0, "size": Vector2(18, 13), "height": 4.6, "roof": "flat", "wall": "brick", "wall_tint": Color(1.0, 0.72, 0.62), "parapet": 0.8,
			"floor": "concrete", "inner_mat": "brick", "inner_tint": Color(0.9, 0.86, 0.78), "trim": Color(0.75, 0.72, 0.64),
			"openings": {"front": [{"t": "gap", "at": -5.2, "w": 4.2, "bottom": 0.0, "top": 3.7}, {"t": "gap", "at": 0.4, "w": 4.2, "bottom": 0.0, "top": 3.7}, {"t": "door", "at": 6.4, "w": 1.3, "bottom": 0.0, "top": 2.3, "leaf": 70.0, "tint": red}],
			"back": [{"t": "door", "at": -6.0, "w": 1.3, "bottom": 0.0, "top": 2.3, "leaf": 60.0, "tint": red}], "right": [{"t": "window", "at": 2.0, "w": 1.6, "bottom": 1.0, "top": 2.4}]}})
	b.sign_board("BRANNOCK FIRE  No. 1", -2.4, 4.95, 6.5, 9.0, 0.85, red, Color(0.92, 0.86, 0.7))
	b.divider(false, 4.0, -6.26, 6.26, 4.6, [3.6, -3.4], Color(0.9, 0.86, 0.78))
	b.divider(true, 0.0, 4.0, 8.76, 4.6, [6.6], Color(0.9, 0.86, 0.78))
	_fire_engine(b.p(-5.2, -0.6))
	# Drying hose, coats, tools
	for i in 4:
		k.box(Vector3(0.12, 3.4, 0.05), b.p(-8.5 + 0.0, -4.6 + i * 0.5, 2.4), "plaster", Color(0.6, 0.55, 0.42))
	for i in 5:
		var at: Vector3 = b.p(3.8, -1.6 + i * 0.62, 1.35)
		k.box(Vector3(0.2, 0.95, 0.44), at, "plaster", Color(0.42, 0.36, 0.2) * rng.randf_range(0.8, 1.1), {})
		k.box(Vector3(0.21, 0.07, 0.45), at + Vector3(0, -0.2, 0), "plaster", Color(0.75, 0.72, 0.3))
		k.pipe(at + Vector3(0, 0.62, 0), at + Vector3(0, 0.82, 0), 0.17, "painted", Color(0.6, 0.12, 0.08), 10, 0.08)
	f.rack(1.2, -6.2, 3.2, 0, ["axe", "crowbar", "axe", "sledge", "axe"], Color(0.4, 0.12, 0.1))
	k.pipe(b.p(2.6, -4.4), b.p(2.6, -4.4, 4.6), 0.05, "painted", Color(0.8, 0.66, 0.3), 10)
	k.collide(Vector3(0.14, 4.4, 0.14), b.p(2.6, -4.4, 2.2), &"metal")
	b.table(6.6, 3.0, 2.2, 1.0)
	b.thing("chair", 5.4, 3.2, 80)
	b.thing("chair", 6.8, 4.4, 185)
	b.counter(8.2, 3.6, 2.6, true)
	for z: float in [-2.0, -4.6]:
		b.thing("bed", 7.8, z, 90, Color(0.35, 0.36, 0.4), Vector3(2.1, 0.6, 1.4))
	b.chest("weapon_crate", 5.0, -5.6, 0)
	b.chest("locker", -1.6, -6.0)
	b.chest("toolbox", -2.7, -6.05)
	b.chest("fridge", 8.3, 1.0, -90)
	b.chest("medbox", 4.6, 1.0, 90)
	f.lamp(0.0, 1.0, 3.3, Color(1.0, 0.74, 0.46), 1.3, 11.0, true)
	f.lamp(6.6, 3.0, 3.6, Color(1.0, 0.8, 0.55), 0.55, 6.0)
	for q: Array in [[0.6, 3.6], [1.0, -3.0], [5.2, -2.6], [-2.4, 1.6]]:
		b.loot(q[0], q[1])
	for q: Array in [[0.4, 0.6], [5.4, -4.2], [-8.0, 1.0]]:
		b.lurker(q[0], q[1])
	k.begin("Outskirts", Transform3D.IDENTITY)
	k.ground(Vector2(11, 6.6), pos + Vector3(-2.4, 0.016, 9.8), "concrete", Color(0.72, 0.71, 0.69))
	_area(pos + Vector3(-2.4, 0, 9.8), Vector2(11, 6.6), "clear")


func _fire_engine(pos: Vector3) -> void:
	var saved: Transform3D = k.at
	k.at = saved * Transform3D(Basis.IDENTITY, pos)
	var red := Color(0.56, 0.06, 0.04)
	var chrome := Color(0.7, 0.71, 0.72)
	for z: float in [-2.5, 2.4]:
		for x: float in [-1.0, 1.0]:
			_wheel(Vector3(x, 0.5, z), 0.5, 0.32)
	k.box(Vector3(2.1, 0.4, 7.6), Vector3(0, 0.65, 0), "painted", DARK)
	k.box(Vector3(2.3, 1.5, 4.6), Vector3(0, 1.6, -1.4), "painted", red)
	k.box(Vector3(2.3, 1.0, 2.6), Vector3(0, 1.35, 2.5), "painted", red)
	k.box(Vector3(2.2, 0.85, 2.3), Vector3(0, 2.25, 2.4), "glass")
	k.box(Vector3(2.3, 0.14, 2.5), Vector3(0, 2.75, 2.4), "painted", red)
	k.box(Vector3(2.34, 0.14, 7.5), Vector3(0, 1.2, 0), "painted", Color(0.85, 0.82, 0.74))
	k.box(Vector3(2.35, 0.3, 0.3), Vector3(0, 0.75, 3.9), "painted", chrome)
	k.box(Vector3(1.2, 0.5, 0.05), Vector3(0, 1.25, 3.82), "painted", chrome)
	for x: float in [-1.0, 1.0]:
		k.pipe(Vector3(x * 0.85, 1.25, 3.8), Vector3(x * 0.85, 1.25, 3.86), 0.15, "painted", chrome, 12)
		k.box(Vector3(0.09, 0.8, 0.09), Vector3(x * 1.08, 2.3, 1.3), "painted", red)
		for i in 3:
			k.box(Vector3(0.03, 0.95, 1.2), Vector3(x * 1.16, 1.7, -3.0 + i * 1.4), "painted", chrome * 0.75)
		k.pipe(Vector3(x * 0.3, 2.75, -3.8), Vector3(x * 0.3, 2.95, 2.8), 0.045, "painted", chrome, 6)
	for i in 14:
		k.pipe(Vector3(-0.3, 2.76 + i * 0.013, -3.6 + i * 0.47), Vector3(0.3, 2.76 + i * 0.013, -3.6 + i * 0.47), 0.03, "painted", chrome, 5)
	k.box(Vector3(1.5, 0.16, 0.3), Vector3(0, 2.92, 3.1), "neon", Color(0.5, 0.06, 0.04))
	_text("BRANNOCK FIRE", Vector3(1.19, 2.15, -1.4), PI * 0.5, 0.2, Color(0.9, 0.75, 0.4), 30.0)
	_text("BRANNOCK FIRE", Vector3(-1.19, 2.15, -1.4), -PI * 0.5, 0.2, Color(0.9, 0.75, 0.4), 30.0)
	k.collide(Vector3(2.35, 2.8, 7.8), Vector3(0, 1.4, 0), &"metal")
	k.at = saved


# ---------------------------------------------------------------- the lodge

func _lodge(pos: Vector3) -> void:
	var log_tint := Color(0.6, 0.46, 0.35)
	b.shell({"id": "Lodge", "loot": "sports", "goods": [Color(0.4, 0.3, 0.2), Color(0.3, 0.34, 0.2), Color(0.55, 0.42, 0.22)], "pos": pos, "yaw": 0.0, "size": Vector2(15, 10), "height": 3.4, "rise": 3.0, "wall": "planks", "wall_tint": log_tint,
			"roof_mat": "shingles", "roof_tint": Color(0.6, 0.5, 0.44), "trim": Color(0.42, 0.33, 0.26), "inner_mat": "planks", "inner_tint": Color(0.75, 0.58, 0.42),
			"openings": {"front": [_win(-4.8, 2.2), {"t": "door", "at": 0.0, "w": 1.6, "bottom": 0.0, "top": 2.4, "leaf": 80.0, "tint": Color(0.34, 0.22, 0.15)}, _win(4.8, 2.2)], "back": [{"t": "door", "at": 4.6, "w": 1.2, "bottom": 0.0, "top": 2.25, "leaf": 60.0, "tint": Color(0.34, 0.22, 0.15)}],
			"left": [_win(2.4, 1.4)], "right": [_win(-2.4, 1.4)]}})
	b.porch(9.0, 0.0, 5.0, 2.2, 2.9, Color(0.46, 0.36, 0.28))
	b.sign_board("THE  LAST  RESORT", 0, 3.15, 7.35, 5.0, 0.55, Color(0.2, 0.13, 0.09), Color(0.9, 0.76, 0.5))
	# Chimney and fireplace
	k.box(Vector3(2.2, 3.4, 0.9), b.p(-2.6, -4.3, 1.7), "brick", Color(0.75, 0.7, 0.66), {"solid": true})
	k.box(Vector3(1.4, 4.2, 0.9), b.p(-2.6, -4.3, 5.2), "brick", Color(0.75, 0.7, 0.66))
	k.box(Vector3(1.1, 0.95, 0.1), b.p(-2.6, -3.82, 0.62), "plaster", Color(0.01, 0.01, 0.01))
	k.box(Vector3(2.4, 0.12, 0.35), b.p(-2.6, -3.75, 1.5), "planks", Color(0.4, 0.28, 0.2))
	for i in 3:
		k.pipe(b.p(-3.0 + i * 0.2, -3.72, 0.2 + (i % 2) * 0.1), b.p(-2.4 + i * 0.2, -3.7, 0.2 + (i % 2) * 0.12), 0.07, "bark", Color(0.3, 0.22, 0.18), 7)
	k.box(Vector3(0.7, 0.05, 0.02), b.p(-2.6, -3.76, 0.18), "neon", Color(0.7, 0.2, 0.04))
	_light(b.p(-2.6, -3.0, 0.7), Color(1.0, 0.45, 0.16), 1.0, 6.5, true)
	_head(b.p(-2.6, -3.84, 2.5), 1.0)
	_head(b.p(-6.0, -4.84, 2.4), 0.8)
	_head(b.p(1.0, -4.84, 2.5), 0.9)
	f.label("BIGGEST ONE GOT AWAY", -2.6, 1.72, -3.72, 0.1, Color(0.9, 0.76, 0.5))
	f.rack(3.0, -4.84, 2.6, 0, ["rifle", "sniper", "shotgun", "rifle"], Color(0.34, 0.22, 0.15))
	f.rack(-7.24, -1.4, 2.6, 90, ["crossbow", "shotgun", "revolver", "sniper"], Color(0.34, 0.22, 0.15))
	b.rug(-2.6, -0.6, 3.0, 2.0, Color(0.2, 0.13, 0.09))
	b.thing("sofa", -2.6, 1.6, 180, Color(0.32, 0.2, 0.14), Vector3(2.0, 0.8, 0.9))
	b.thing("chair", -4.8, -1.2, 70)
	b.table(3.4, 0.8, 2.2, 1.0, 0.76, Color(0.6, 0.48, 0.38))
	b.thing("chair", 2.0, 0.8, -90)
	b.thing("chair", 4.8, 1.0, 95)
	b.counter(6.6, -2.4, 3.0, true, Color(0.42, 0.3, 0.22))
	b.chest("weapon_crate", 0.8, -4.4)
	b.chest("locker", -6.9, 1.8, 90)
	b.chest("locker", -6.9, 0.8, 90)
	b.chest("crate", 6.6, 3.6, -90)
	b.chest("fridge", 7.0, 1.2, -90)
	f.lamp(3.4, 0.8, 2.7, Color(1.0, 0.66, 0.36), 0.7, 7.0)
	for q: Array in [[0.4, 2.6], [-5.2, 3.4], [2.8, -3.2], [5.4, -0.6]]:
		b.loot(q[0], q[1])
	for q: Array in [[-1.0, -2.0], [4.8, 3.2]]:
		b.lurker(q[0], q[1])
	k.begin("Outskirts", Transform3D.IDENTITY)
	_area(pos + Vector3(0, 0, 9), Vector2(18, 10))
	_area(pos + Vector3(10, 0, 2), Vector2(18, 3.4), "dirt", 0.2)
	l._car("pickup", pos + Vector3(8.6, 0, 9.4), 2.3, true)
	for i in 5:              # firewood
		for row in 3:
			var p := pos + Vector3(9.0, 0.14 + row * 0.25, -3.0 + i * 0.27 + row * 0.13)
			k.pipe(p, p + Vector3(1.1, 0, 0), 0.13, "bark", Color(0.8, 0.7, 0.6), 7)
	k.collide(Vector3(1.2, 0.9, 1.5), pos + Vector3(9.55, 0.45, -2.4), &"wood")
	_barrel(pos + Vector3(-7.4, 0, 9.0))
	k.marker("campfire", pos + Vector3(-7.4, 0.55, 9.0), l.markers)


func _win(at: float, w: float) -> Dictionary:
	return {"t": "window", "at": at, "w": w, "bottom": 0.95, "top": 2.3}


## Mounted head with antlers.
func _head(p: Vector3, s: float) -> void:
	var fur := Color(0.36, 0.24, 0.16)
	k.box(Vector3(0.42, 0.6, 0.04) * s, p, "planks", Color(0.3, 0.2, 0.13))
	k.pipe(p, p + Vector3(0, 0.16, 0.34) * s, 0.17 * s, "plaster", fur, 9, 0.12 * s)
	k.pipe(p + Vector3(0, 0.2, 0.28) * s, p + Vector3(0, 0.1, 0.68) * s, 0.13 * s, "plaster", fur, 9, 0.06 * s)
	for x: float in [-1.0, 1.0]:
		k.pipe(p + Vector3(x * 0.1, 0.28, 0.26) * s, p + Vector3(x * 0.24, 0.36, 0.22) * s, 0.05 * s, "plaster", fur, 5, 0.01)
		var base := p + Vector3(x * 0.06, 0.3, 0.26) * s
		var mid := base + Vector3(x * 0.3, 0.28, -0.02) * s
		var tip := mid + Vector3(x * 0.04, 0.4, 0.1) * s
		k.pipe(base, mid, 0.022 * s, "plaster", Color(0.66, 0.58, 0.44), 5)
		k.pipe(mid, tip, 0.02 * s, "plaster", Color(0.66, 0.58, 0.44), 5, 0.006)
		for t: float in [0.35, 0.75]:
			var o := base.lerp(mid, t)
			k.pipe(o, o + Vector3(x * 0.02, 0.24, 0.08) * s, 0.014 * s, "plaster", Color(0.66, 0.58, 0.44), 5, 0.004)


# ---------------------------------------------------------------- guns all over town

## Crates the guard dropped off when they still thought handing out guns would help.
func _caches() -> void:
	k.begin("Caches", Transform3D.IDENTITY)
	for q: Array in [
			[7.6, 0.06, -8.0, 0], [-31.0, 0, 6.6, 180], [44.0, 0, -27.8, 180], [62.0, 0.0, 10.4, 0],            # main street, back alley
			[-53.0, 0, -44.6, 90], [31.6, 0, -57.6, 90], [-6.6, 0.06, -30.0, 90], [-8.6, 0, 58.0, 0],          # elm street, jam
			[98.4, 0, 9.0, -90], [28.0, 0, 51.0, 180], [-77.6, 0, 62.0, 90], [45.0, 0, 70.0, 30],            # checkpoint, freight, barn, trailers
			[-103.0, 0, -5.6, 180], [-26.0, 0, 142.6, 90], [52.0, 0, 141.0, -90], [-99.0, 0, 118.0, 60],      # motel, school, clinic, drive-in
			[165.4, 0, 72.8, -90], [84.6, 0, -141.4, 0], [150.0, 0, 163.0, 90], [-160.6, 0, -160.8, -60],     # airstrip, mill, scrapyard, radio mast
			[-90.6, 0, -43.4, -60], [163.0, 0, -101.4, 180], [-152.4, 0, 65.6, 90], [-50.0, 0, -140.4, 0], [22.0, 0, -124.8, 180], [-143.8, 0, -36.0, 90]]:     # camp, substation, farm, oak avenue, swamp
		k.container("weapon_crate", Vector3(q[0], q[1], q[2]), deg_to_rad(q[3]))
