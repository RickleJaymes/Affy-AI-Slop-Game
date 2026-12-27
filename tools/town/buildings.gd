## Makes enterable buildings out of kit parts: walls with openings, roofs, rooms and furniture.
## Local space: X = width, Z = depth, the front faces +Z, the floor is at y = 0.
extends RefCounted

const Kit := preload("res://tools/town/kit.gd")
const T := 0.24                       ## outer wall thickness
const WHITE := Color(1, 1, 1)
const TRIM := Color(0.92, 0.9, 0.85)

var k: Kit
var flip := 1.0                       ## -1 mirrors the floor plan
var probes: Node3D
var spots: Node3D                     ## parent of loot and zombie markers
var theme := ""                       ## loot table for everything searchable in this building
var lining := "plaster"               ## what the walls look like from inside
var labels := RandomNumberGenerator.new()     ## its own dice, so that the town stays as it is
var goods: Array[Color] = []          ## colours of what stands on its shelves
var footprints: Array[Dictionary] = []


## spec: id, pos, yaw (degrees), size (w, d), height, wall, wall_tint, inner_tint, floor, roof ("gable"/"flat"),
## roof_mat, roof_tint, rise, trim, flip, openings {front, back, left, right}
func shell(s: Dictionary) -> void:
	var size: Vector2 = s.size
	var h: float = s.get("height", 3.1)
	theme = s.get("loot", "")
	lining = s.get("inner_mat", "plaster")
	goods.assign(s.get("goods", []))
	flip = -1.0 if s.get("flip", false) else 1.0
	k.begin(s.id, Transform3D(Basis(Vector3.UP, deg_to_rad(s.get("yaw", 0.0))), s.pos))
	footprints.append({"id": s.id, "pos": s.pos, "yaw": deg_to_rad(s.get("yaw", 0.0)), "size": size, "height": h, "wood": s.get("floor", "planks") == "planks", "flat": s.get("roof", "gable") == "flat"})
	var wall: String = s.wall
	var tint: Color = s.get("wall_tint", WHITE)
	var inner: Color = s.get("inner_tint", Color(0.85, 0.8, 0.7))
	var trim: Color = s.get("trim", TRIM)
	var op: Dictionary = s.get("openings", {})
	var w := size.x
	var d := size.y
	_wall(Vector3(0, 0, d * 0.5 - T * 0.5), 0.0, w, h, op.get("front", []), wall, tint, inner, trim, flip)
	_wall(Vector3(0, 0, -d * 0.5 + T * 0.5), PI, w, h, op.get("back", []), wall, tint, inner, trim, -flip)
	var left: Array = op.get("left" if flip > 0 else "right", [])
	var right: Array = op.get("right" if flip > 0 else "left", [])
	_wall(Vector3(-w * 0.5 + T * 0.5, 0, 0), -PI * 0.5, d - T * 2, h, left, wall, tint, inner, trim, 1.0)
	_wall(Vector3(w * 0.5 - T * 0.5, 0, 0), PI * 0.5, d - T * 2, h, right, wall, tint, inner, trim, -1.0)
	# Corner boards hide the wall joints.
	if wall == "siding":
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				k.box(Vector3(0.16, h, 0.16), Vector3(x * (w * 0.5 - 0.06), h * 0.5, z * (d * 0.5 - 0.06)), "trim", trim, {"foot": 0.6, "uv": Vector2(0.4, 0.03)})
	k.box(Vector3(w - T, 0.05, d - T), Vector3(0, 0.005, 0), s.get("floor", "planks"), s.get("floor_tint", WHITE), {"skip": ["y-"]})
	k.box(Vector3(w + 0.1, 0.18, d + 0.1), Vector3(0, -0.02, 0), "concrete", Color(0.8, 0.8, 0.8), {"skip": ["y-", "y+"]})
	k.box(Vector3(w - 0.1, 0.14, d - 0.1), Vector3(0, h + 0.07, 0), "plaster", Color(0.8, 0.78, 0.72), {"solid": true, "overhead": true, "shade": 0.85})
	if s.get("roof", "gable") == "gable":
		_gable(w, d, h + 0.1, s.get("rise", 1.9), s.get("roof_mat", "shingles"), s.get("roof_tint", WHITE), wall, tint, trim)
	else:
		_flat_roof(w, d, h + 0.12, wall, tint, s.get("parapet", 0.55))
	_probe(w, d, h)


## A wall whose +Z side is outside. Openings: {t: door/window/gap/shop, at, w, bottom, top, s: state}
func _wall(pos: Vector3, yaw: float, length: float, h: float, openings: Array, mat: String, tint: Color, inner: Color, trim: Color, mirror: float) -> void:
	var saved := k.at
	k.at = saved * Transform3D(Basis(Vector3.UP, yaw), pos)
	var ops: Array = []
	for o: Dictionary in openings:
		var c := o.duplicate()
		c.at = o.at * mirror
		ops.append(c)
	ops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	var pieces: Array = []
	var cursor := -length * 0.5
	for o: Dictionary in ops:
		var a: float = o.at - o.w * 0.5
		var b: float = o.at + o.w * 0.5
		pieces.append([cursor, a, 0.0, h])
		if o.bottom > 0.0:
			pieces.append([a, b, 0.0, o.bottom])
		pieces.append([a, b, o.top, h])
		cursor = b
	pieces.append([cursor, length * 0.5, 0.0, h])
	for p: Array in pieces:
		var size := Vector3(p[1] - p[0], p[3] - p[2], T)
		if size.x < 0.02 or size.y < 0.02:
			continue
		var c := Vector3((p[0] + p[1]) * 0.5, (p[2] + p[3]) * 0.5, 0)
		k.box(Vector3(size.x, size.y, T * 0.5), c + Vector3(0, 0, T * 0.25), mat, tint, {"foot": 0.45, "skip": ["z-"]})
		k.box(Vector3(size.x, size.y, T * 0.5), c - Vector3(0, 0, T * 0.25), lining, inner, {"foot": 0.7, "skip": ["z+"]})
		k.collide(size, c, Kit.SOUND.get(mat, &"concrete"))
		k.occlude(size, c)
		if p[2] == 0.0 and size.y > 1.0:
			k.box(Vector3(size.x, 0.12, 0.03), Vector3(c.x, 0.08, -T * 0.5 - 0.012), "trim", trim * 0.85, {"skip": ["z+", "y-"], "uv": Vector2(0, 0.03)})
	for o: Dictionary in ops:
		_opening(o, trim)
		if o.bottom == 0.0 and o.w <= 3.2:      # something can be done about this way in, see Sealer
			var m: Marker3D = k.marker("doorway", Vector3(o.at, 0, 0), spots)
			m.basis = k.at.basis
			m.set_meta("building", String(footprints[-1].id) + str(footprints.size()))
			m.set_meta("size", Vector2(o.w, o.top))
	k.at = saved


func _opening(o: Dictionary, trim: Color) -> void:
	var hh: float = o.top - o.bottom
	var mid := Vector3(o.at, (o.top + o.bottom) * 0.5, 0)
	var f := 0.1
	var depth := T + 0.07
	var opts := {"uv": Vector2(0.2, 0.03)}
	for x in [-1.0, 1.0]:      # jambs sit outside the opening so nothing gets narrower
		k.box(Vector3(f, hh + f, depth), mid + Vector3(x * (o.w * 0.5 + f * 0.5 - 0.005), f * 0.5, 0), "trim", trim, opts)
	k.box(Vector3(o.w + f * 2.4, f, depth + 0.03), Vector3(o.at, o.top + f * 0.5, 0), "trim", trim, opts)
	match o.t:
		"window":
			k.box(Vector3(o.w + 0.26, 0.06, depth + 0.1), Vector3(o.at, o.bottom - 0.03, 0.02), "trim", trim, opts)
			_window(o, mid, hh, trim)
		"shop":
			for i in range(1, int(o.w / 1.6)):
				k.box(Vector3(0.07, hh, 0.09), Vector3(o.at - o.w * 0.5 + i * o.w / int(o.w / 1.6), mid.y, 0), "metal", Color(0.35, 0.36, 0.38))
			_glass(o.at, mid.y, o.w, hh, o.get("s", "clean"))
		"door":
			if o.has("leaf"):
				var hinge := -1.0 if o.leaf > 0 else 1.0
				# All the way open: a leaf is solid, and one that stands in the doorway lets nobody through.
				var b := Basis(Vector3.UP, hinge * deg_to_rad(94.0 + fposmod(absf(o.leaf) * 1.7 + o.at * 3.0, 9.0)))
				var c := Vector3(o.at + hinge * o.w * 0.5, hh * 0.5, -T * 0.5) + b * Vector3(-hinge * (o.w * 0.5 - 0.02), 0, -0.02)
				k.box(Vector3(o.w - 0.06, hh - 0.05, 0.05), c, "trim", o.get("tint", Color(0.5, 0.3, 0.22)), {"rot": b, "uv": Vector2(0.1, 0.1)})
				k.box(Vector3(o.w * 0.6, hh * 0.32, 0.07), c + b * Vector3(0, hh * 0.22, 0), "trim", o.get("tint", Color(0.5, 0.3, 0.22)) * 0.75, {"rot": b})


func _window(o: Dictionary, mid: Vector3, hh: float, trim: Color) -> void:
	var state: String = o.get("s", ["clean", "broken", "boarded", "broken", "clean"][k.rng.randi() % 5])
	if state != "boarded" or k.rng.randf() < 0.5:
		k.box(Vector3(o.w, 0.045, 0.05), mid, "trim", trim, {"uv": Vector2(0.2, 0.03), "soft": true})
		k.box(Vector3(0.04, hh, 0.045), mid, "trim", trim, {"uv": Vector2(0.2, 0.03), "soft": true})
	if state == "boarded":
		k.collide(Vector3(o.w, hh, 0.1), mid + Vector3(0, 0, T * 0.5), &"wood")
		for i in 4:
			var y: float = o.bottom + hh * (i + 0.45) / 4.0
			k.box(Vector3(o.w + 0.35, 0.2, 0.035), Vector3(o.at + k.rng.randf_range(-0.08, 0.08), y, T * 0.5 + 0.05), "planks",
					Color(0.85, 0.75, 0.62) * k.rng.randf_range(0.75, 1.1), {"rot": Basis(Vector3.BACK, k.rng.randf_range(-0.09, 0.09)), "uv": Vector2(k.rng.randf() * 3, i * 0.19), "soft": true})
	else:
		_glass(o.at, mid.y, o.w, hh, state)
	if k.rng.randf() < 0.45 and state != "boarded":     # curtains
		var tint := Color.from_hsv(k.rng.randf(), 0.25, 0.55)
		for x in [-1.0, 1.0]:
			k.box(Vector3(o.w * k.rng.randf_range(0.2, 0.42), hh + 0.25, 0.04), Vector3(o.at + x * o.w * 0.4, mid.y, -T * 0.5 - 0.06), "plaster", tint, {})


## Panes, or what is left of them. Nothing here stops bullets.
func _glass(x: float, y: float, w: float, h: float, state: String) -> void:
	var a := Vector3(x - w * 0.5, y - h * 0.5, 0.01)
	var pane := func(pts: Array) -> void:
		var front: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		for p: Vector2 in pts:
			front.append(a + Vector3(p.x * w, p.y * h, 0))
			uvs.append(Vector2(p.x * w, p.y * h))
		k.polygon(front, uvs, "glass", WHITE, [1.0, 1.0, 1.0, 1.0])
	if state == "clean":
		k.pane(Vector3(w, h, 0.1), Vector3(x, y, 0))
		pane.call([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		return
	if h > 0.8:                       # what fell out of it lies below, on both sides
		k.shards(Vector3(x, 0.0, T * 0.5 + 0.55), w * 0.4 + 0.25, true)
		k.shards(Vector3(x, 0.0, -T * 0.5 - 0.5), w * 0.35 + 0.2)
	pane.call([Vector2(0, 0), Vector2(0.42, 0), Vector2(0.17, 0.22), Vector2(0, 0.55)])
	pane.call([Vector2(0.55, 0), Vector2(1, 0), Vector2(1, 0.34), Vector2(0.8, 0.14)])
	pane.call([Vector2(1, 0.62), Vector2(1, 1), Vector2(0.6, 1), Vector2(0.86, 0.83)])
	if k.rng.randf() < 0.6:
		pane.call([Vector2(0, 0.7), Vector2(0.15, 0.86), Vector2(0.3, 1), Vector2(0, 1)])


func _gable(w: float, d: float, y: float, rise: float, mat: String, tint: Color, wall: String, wall_tint: Color, trim: Color) -> void:
	var over := 0.45
	var half := d * 0.5 + over
	var drop := rise * over / (d * 0.5)
	var slope := Vector2(half, rise + drop).length()
	var angle := atan2(rise + drop, half)
	for s in [-1.0, 1.0]:
		var c := Vector3(0, y + (rise - drop) * 0.5 + 0.04, s * half * 0.5)
		var b := Basis(Vector3.RIGHT, s * angle)
		k.box(Vector3(w + over * 2, 0.12, slope), c, mat, tint, {"rot": b, "skip": ["y-"]})
		k.box(Vector3(w + over * 2, 0.02, slope), c - b.y * 0.065, "planks", Color(0.8, 0.75, 0.7), {"rot": b, "shade": 0.7})
		k.collide(Vector3(w + over * 2, 0.14, slope), c, &"wood", b, true)
		k.box(Vector3(w + over * 2, 0.17, 0.05), Vector3(0, y - drop + 0.0, s * (half + 0.01)), "trim", trim, {"uv": Vector2(0.2, 0.03)})
		k.box(Vector3(w + over * 2, 0.1, 0.11), Vector3(0, y - drop + 0.05, s * (half + 0.08)), "metal", Color(0.7, 0.7, 0.68))   # gutter
		for x in [-1.0, 1.0]:
			k.box(Vector3(0.05, 0.19, slope + 0.05), Vector3(x * (w * 0.5 + over), c.y, c.z), "trim", trim, {"rot": b, "uv": Vector2(0.2, 0.03)})
	k.box(Vector3(w + over * 2, 0.09, 0.24), Vector3(0, y + rise + 0.1, 0), mat, tint * 0.8, {})
	for x in [-1.0, 1.0]:        # gable ends
		var px: float = x * (w * 0.5 - 0.02)
		var tri: Array[Vector3] = [Vector3(px, y, x * d * 0.5), Vector3(px, y, -x * d * 0.5), Vector3(px, y + rise, 0)]
		k.polygon(tri, [Vector2(0, 0), Vector2(d, 0), Vector2(d * 0.5, -rise)] as Array[Vector2], wall, wall_tint, [0.9, 0.9, 1.0])
		k.box(Vector3(0.06, 0.55, 0.5), Vector3(px + x * 0.02, y + rise * 0.42, 0), "metal", Color(0.3, 0.3, 0.3), {})


func _flat_roof(w: float, d: float, y: float, wall: String, tint: Color, parapet: float) -> void:
	k.box(Vector3(w, 0.06, d), Vector3(0, y + 0.03, 0), "asphalt", Color(1.3, 1.25, 1.2), {"skip": ["y-"]})
	for s in [-1.0, 1.0]:
		for e: Array in [[Vector3(w, parapet, T), Vector3(0, y + parapet * 0.5, s * (d * 0.5 - T * 0.5))], [Vector3(T, parapet, d - T * 2), Vector3(s * (w * 0.5 - T * 0.5), y + parapet * 0.5, 0)]]:
			k.box(e[0], e[1], wall, tint, {"skip": ["y-"]})
			k.box(Vector3(e[0].x + 0.08, 0.07, e[0].z + 0.08), e[1] + Vector3(0, parapet * 0.5 + 0.035, 0), "concrete", Color(0.9, 0.9, 0.88))
	k.box(Vector3(1.3, 0.8, 1.0), Vector3(w * 0.22, y + 0.45, -d * 0.15), "metal", Color(0.8, 0.82, 0.8), {"foot": 0.6})
	k.pipe(Vector3(-w * 0.25, y, d * 0.1), Vector3(-w * 0.25, y + 0.9, d * 0.1), 0.09, "metal", Color(0.7, 0.7, 0.7))


## Rooms get their own dim ambient light instead of the open sky's.
func _probe(w: float, d: float, h: float) -> void:
	var p := ReflectionProbe.new()
	p.name = "Interior"
	p.transform = k.at * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0))
	p.size = Vector3(w - 0.3, h, d - 0.3)
	p.interior = true
	p.box_projection = true
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = Color(0.55, 0.52, 0.48)
	p.ambient_color_energy = 0.35
	p.max_distance = 30.0
	p.cull_mask = 3            # the world, indoors and out
	k.add(probes, p)
	p.add_to_group("interior_probe", true)


# ---------------------------------------------------------------- inside

## Room divider from (x0, z) or (x, z0). `gaps` are doorway centres along it.
func divider(along_x: bool, fixed: float, from: float, to: float, h: float, gaps: Array, tint := Color(0.85, 0.8, 0.7)) -> void:
	if flip < 0 and along_x:
		var t := from
		from = -to
		to = -t
		gaps = gaps.map(func(g: float) -> float: return -g)
	elif flip < 0:
		fixed = -fixed
	gaps = gaps.duplicate()
	gaps.sort()
	var cursor := from
	var put := func(a: float, b: float, y0: float, y1: float) -> void:
		if b - a < 0.02:
			return
		var size := Vector3(b - a, y1 - y0, 0.14) if along_x else Vector3(0.14, y1 - y0, b - a)
		var c := Vector3((a + b) * 0.5, (y0 + y1) * 0.5, fixed) if along_x else Vector3(fixed, (y0 + y1) * 0.5, (a + b) * 0.5)
		k.box(size, c, lining, tint, {"solid": true, "foot": 0.7})
	for g: float in gaps:
		put.call(cursor, g - 0.65, 0.0, h)
		put.call(g - 0.65, g + 0.65, 2.3, h)
		for s in [-1.0, 1.0]:
			var jamb := Vector3(g + s * 0.7, 1.17, fixed) if along_x else Vector3(fixed, 1.17, g + s * 0.7)
			k.box(Vector3(0.1, 2.36, 0.19) if along_x else Vector3(0.19, 2.36, 0.1), jamb, "trim", TRIM * 0.9, {"uv": Vector2(0.2, 0.03)})
		k.box(Vector3(1.5, 0.1, 0.19) if along_x else Vector3(0.19, 0.1, 1.5), Vector3(g, 2.35, fixed) if along_x else Vector3(fixed, 2.35, g), "trim", TRIM * 0.9, {"uv": Vector2(0.2, 0.03)})
		cursor = g + 0.65
	put.call(cursor, to, 0.0, h)


func p(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x * flip, y, z)


func yaw(deg: float) -> float:
	return deg_to_rad(deg) * flip


func thing(id: String, x: float, z: float, deg := 0.0, tint := WHITE, solid := Vector3.ZERO) -> void:
	if id in ["chair", "sofa", "bed"]:
		k.breakable(id, p(x, z, 0.03), yaw(deg), spots, tint)
	else:
		k.prop(id, p(x, z, 0.03), yaw(deg), tint, solid, "prop", 45.0)


func chest(kind: String, x: float, z: float, deg := 0.0, y := 0.0) -> void:
	k.container(kind, p(x, z, y), yaw(deg), theme if kind != "medbox" or theme == "pharmacy" else "")


func loot(x: float, z: float) -> void:
	var m: Marker3D = k.marker("loot_spawn", p(x, z, 0.1), spots)
	if theme != "":
		m.set_meta("loot", theme)


func lurker(x: float, z: float) -> void:
	k.marker("zombie_lurk", p(x, z, 0.1), spots)


func rug(x: float, z: float, w: float, d: float, tint: Color) -> void:
	k.box(Vector3(w, 0.012, d), p(x, z, 0.037), "plaster", tint, {"skip": ["y-"]})
	k.box(Vector3(w - 0.3, 0.012, d - 0.3), p(x, z, 0.04), "plaster", tint * 1.35, {"skip": ["y-"]})


func table(x: float, z: float, w := 1.4, d := 0.85, h := 0.76, tint := WHITE) -> void:
	k.breakable(&"table", p(x, z, 0.03), 0.0, spots, tint, Vector3(w, h, d))
	if k.rng.randf() < 0.7:             # keeps the rest of the town as it always was
		pass


## Cupboards with a worktop, `w` along X (or along Z when turned).
func counter(x: float, z: float, w: float, turned := false, tint := Color(0.75, 0.72, 0.62), h := 0.92, depth := 0.62) -> void:
	var s := Vector3(depth, h, w) if turned else Vector3(w, h, depth)
	k.box(s - Vector3(0, 0.05, 0), p(x, z, h * 0.5 - 0.02), "trim", tint, {"solid": true, "foot": 0.6})
	k.box(s * Vector3(1, 0, 1) + Vector3(0.05, 0.05, 0.05), p(x, z, h), "tiles", Color(0.55, 0.54, 0.52))
	var n := maxi(1, int(w / 0.6))
	for i in n:
		var o := (i + 0.5) / n * w - w * 0.5
		for side in [-1.0, 1.0]:
			var c := p(x + side * (depth * 0.5 + 0.005), z + o, h * 0.46) if turned else p(x + o, z + side * (depth * 0.5 + 0.005), h * 0.46)
			k.box(Vector3(0.02, h * 0.72, w / n - 0.06) if turned else Vector3(w / n - 0.06, h * 0.72, 0.02), c, "trim", tint * 0.86, {"uv": Vector2(0, 0.04)})


## Shelving with leftovers on it.
func shelf(x: float, z: float, w: float, turned := false, h := 1.8, depth := 0.5, metal := true, fill := 0.55) -> void:
	var mat := "metal" if metal else "planks"
	var tint := Color(0.6, 0.62, 0.62) if metal else WHITE
	var b := Basis(Vector3.UP, PI * 0.5) if turned else Basis.IDENTITY
	for sx in [-1.0, 1.0]:
		k.box(Vector3(0.05, h, depth), p(x, z, h * 0.5) + b * Vector3(sx * (w * 0.5 - 0.025), 0, 0), mat, tint * 0.85, {"rot": b, "foot": 0.7})
	var rows := maxi(3, int(h / 0.45))
	for i in rows:
		var y := 0.12 + i * (h - 0.16) / (rows - 1)
		k.box(Vector3(w - 0.06, 0.03, depth), p(x, z, y) + b * Vector3.ZERO, mat, tint, {"rot": b})
		if metal:                                     # the lip the price tags sat in
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(w - 0.07, 0.055, 0.012), p(x, z, y) + b * Vector3(0, 0, s * depth * 0.5), "metal", tint * Color(0.75, 0.72, 0.62), {"rot": b, "soft": true})
		if i == rows - 1:
			continue
		var cursor := -w * 0.5 + 0.12
		while cursor < w * 0.5 - 0.25:
			var bw := k.rng.randf_range(0.09, 0.28)
			if k.rng.randf() < fill:
				var bh := k.rng.randf_range(0.1, 0.3)
				var c := p(x, z, y + 0.015 + bh * 0.5) + b * Vector3(cursor + bw * 0.5, 0, k.rng.randf_range(-0.08, 0.08))
				var tone := Color.from_hsv(k.rng.randf(), k.rng.randf_range(0.15, 0.6), k.rng.randf_range(0.35, 0.8))
				if not goods.is_empty():
					tone = goods[k.rng.randi() % goods.size()] * k.rng.randf_range(0.7, 1.1)
				_goods(Vector3(bw - 0.03, bh, depth * 0.55), c, tone, b * Basis(Vector3.UP, k.rng.randf_range(-0.2, 0.2)))
			cursor += bw
	k.collide(Vector3(w, h, depth), p(x, z, h * 0.5), &"metal" if metal else &"wood", b)


## What is left on a shelf: tins, or a package. Fills the same room as `size` either way.
func _goods(size: Vector3, c: Vector3, tone: Color, r: Basis) -> void:
	var from: int = {"pharmacy": 8, "hardware": 12, "garage": 12}.get(theme, 0)
	var label := from + labels.randi() % 4 + (4 if from == 0 and labels.randf() < 0.5 else 0)
	tone = tone.lerp(Color(tone.get_luminance(), tone.get_luminance(), tone.get_luminance()) * 1.15, 0.35).lightened(0.18)
	if size.x < 0.15 and size.y < 0.2:
		var radius := minf(size.x, 0.1) * 0.5
		for i in labels.randi_range(1, 3):
			k.tin(c + r * Vector3(labels.randf_range(-0.01, 0.01), -size.y * 0.5, (i - 1) * radius * 2.2), radius, minf(size.y, radius * 2.9), label, tone, labels.randi() % 8, 8)
	else:
		k.package(size, c, label, tone, r)


## Ceramics: a toilet and a basin from simple blocks.
func bathroom(x: float, z: float) -> void:
	var c := Color(1.15, 1.15, 1.12)
	k.box(Vector3(0.38, 0.4, 0.5), p(x, z, 0.22), "plaster", c, {"solid": true})
	k.box(Vector3(0.44, 0.38, 0.18), p(x, z - 0.28, 0.6), "plaster", c)
	k.box(Vector3(0.55, 0.14, 0.42), p(x + 0.95, z - 0.18, 0.84), "plaster", c)
	k.pipe(p(x + 0.95, z - 0.25), p(x + 0.95, z - 0.25, 0.8), 0.06, "plaster", c)
	k.box(Vector3(0.5, 0.65, 0.03), p(x + 0.95, z - 0.36, 1.55), "metal", Color(1.2, 1.25, 1.3))


## Overturned, dead television on a low cabinet.
func television(x: float, z: float, deg := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw(deg))
	k.box(Vector3(1.2, 0.45, 0.42), p(x, z, 0.24), "planks", Color(0.8, 0.7, 0.6), {"rot": b, "solid": true})
	k.box(Vector3(0.85, 0.55, 0.08), p(x, z, 0.76), "metal", Color(0.08, 0.08, 0.09), {"rot": b})
	k.box(Vector3(0.78, 0.47, 0.01), p(x, z, 0.76) + b * Vector3(0, 0, 0.045), "metal", Color(0.03, 0.035, 0.045), {"rot": b})


func porch(w: float, x: float, z: float, depth := 1.8, h := 2.7, tint := TRIM) -> void:
	k.box(Vector3(w, 0.05, depth), p(x, z + depth * 0.5, 0.005), "planks", Color(0.9, 0.88, 0.85), {"skip": ["y-"]})
	k.box(Vector3(w + 0.3, 0.1, depth + 0.35), p(x, z + depth * 0.5 + 0.05, h + 0.05), "corrugated", Color(0.8, 0.75, 0.7), {"rot": Basis(Vector3.RIGHT, 0.09)})
	for sx in [-1.0, 1.0]:
		k.box(Vector3(0.13, h, 0.13), p(x + sx * (w * 0.5 - 0.1), z + depth - 0.12, h * 0.5), "trim", tint, {"solid": true, "foot": 0.6, "uv": Vector2(0.3, 0.02)})


func sign_board(text: String, x: float, y: float, z: float, w: float, h: float, bg: Color, fg: Color, lit := false) -> void:
	k.box(Vector3(w, h, 0.12), p(x, z, y), "metal", bg, {})
	var l := Label3D.new()
	l.name = "Sign"
	l.text = text
	l.font_size = 128
	l.pixel_size = h * 0.0052
	l.modulate = fg
	l.outline_size = 0
	l.shaded = not lit
	l.double_sided = false
	l.visibility_range_end = 90.0
	l.transform = k.at * Transform3D(Basis.IDENTITY, p(x, z + 0.07, y))
	k.add(k.visuals, l)
