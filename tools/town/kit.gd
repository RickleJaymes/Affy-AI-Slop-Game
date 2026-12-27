## Geometry kit for the town builder. Collects boxes and quads into big merged meshes per map
## chunk and material (few draw calls), plus colliders, sculpted props and markers.
extends RefCounted

const Litter := preload("res://tools/town/litter.gd")
const CHUNK := 40.0
## Texture tile size in metres.
const TILE := {"stain": 1.0, "painted": 2.0, "brick": 2.0, "siding": 2.0, "trim": 1.6, "plaster": 3.0, "planks": 1.5, "corrugated": 2.4, "metal": 2.0, "shingles": 2.2,
		"tiles": 2.4, "concrete": 3.0, "cast": 2.6, "bigwall": 1.0, "asphalt": 5.0, "bark": 1.0, "paint": 1.0, "glass": 1.0, "neon": 1.0, "litter": 1.0, "marks": 1.0, "goods": 1.0}
const SOUND := {"planks": &"wood", "siding": &"wood", "trim": &"wood", "bark": &"wood", "corrugated": &"metal", "metal": &"metal", "painted": &"metal"}

var root: Node3D            ## scene being built, owner of everything
var by_hand := false         ## whoever builds sees to the colliders, see harden()
var geo: Node3D             ## parent of colliders; the navmesh is baked from it
var visuals: Node3D
var roofs: Node3D           ## colliders the navmesh must ignore
var at := Transform3D.IDENTITY   ## current building's transform
var rng := RandomNumberGenerator.new()
## Not "": what follows is kept apart from the rest, is seen from anywhere and carries this group and number.
var layer := ""
var layer_number := 0
var _layers := {}           # key -> [group, number, casts a shadow]
var _groups := {}           # Vector2i chunk, or key of a layer -> material -> arrays
var _bodies := {}           # "name|surface" -> StaticBody3D
var _body_name := "World"
var _shapes := {}
var _panes: StaticBody3D
var stand_ins: StaticBody3D          ## for what can be broken up; gone after baking
var _occluders: Array[Array] = []
var _loose: Array[Array] = []        ## what was drawn without a collider: [where, size, material, who asked for it], see harden()


func begin(id: String, xform: Transform3D) -> void:
	_body_name = id
	at = xform


# ---------------------------------------------------------------- geometry

## Box centred on `pos` in the current building's space. `tint` multiplies the texture.
## Options: rot (Basis), solid (collider), soft (never one, see harden()), foot (darken near the ground), shade (0..1), skip (faces "x+", "y-"...), uv (Vector2 offset)
func box(size: Vector3, pos: Vector3, mat: String, tint := Color.WHITE, o := {}) -> void:
	var basis: Basis = o.get("rot", Basis.IDENTITY)
	var h := size * 0.5
	var skip: Array = o.get("skip", [])
	var offset: Vector2 = o.get("uv", Vector2.ZERO)
	for f: Array in [["x+", Vector3.RIGHT, Vector3.FORWARD, h.z, h.y, h.x], ["x-", Vector3.LEFT, Vector3.BACK, h.z, h.y, h.x],
			["z+", Vector3.BACK, Vector3.RIGHT, h.x, h.y, h.z], ["z-", Vector3.FORWARD, Vector3.LEFT, h.x, h.y, h.z],
			["y+", Vector3.UP, Vector3.RIGHT, h.x, h.z, h.y], ["y-", Vector3.DOWN, Vector3.LEFT, h.x, h.z, h.y]]:
		if f[0] in skip:
			continue
		var n: Vector3 = f[1]
		var u: Vector3 = f[2]
		var made := mat
		if mat == "concrete" and (absf((basis * n).y) < 0.7 or minf(f[3], f[4]) < 1.2):
			made = "cast"                            # paving is only what lies there and is large
		var v := n.cross(u)
		var c: Vector3 = pos + basis * (n * f[5])
		# Texture coordinates follow the building, so neighbouring pieces line up.
		var uv0 := Vector2((basis.inverse() * pos).dot(u) - f[3], -(basis.inverse() * pos).dot(v) - f[4]) + offset
		_face(c, basis * u, basis * v, f[3], f[4], made, tint, uv0, o)
	if o.get("solid", false):
		collide(size, pos, SOUND.get(mat, &"concrete"), basis, o.get("overhead", false))
	elif not o.get("soft", false):
		_drawn(size, pos, basis, mat)


func _face(c: Vector3, u: Vector3, v: Vector3, hu: float, hv: float, mat: String, tint: Color, uv0: Vector2, o: Dictionary) -> void:
	var n := u.cross(v).normalized()
	var shade: float = o.get("shade", 1.0)
	var rows := [-1.0, 1.0]
	var bottom := (c - v * hv).y
	if o.has("foot") and v.y > 0.9 and bottom < 0.4 and hv > 0.4:
		rows = [-1.0, lerpf(-1.0, 1.0, clampf(0.55 / (hv * 2.0), 0.1, 0.9)), 1.0]
	for i in rows.size() - 1:
		var a: float = rows[i]
		var b: float = rows[i + 1]
		var quad: Array[Vector3] = [c - u * hu + v * a * hv, c + u * hu + v * a * hv, c + u * hu + v * b * hv, c - u * hu + v * b * hv]
		var uvs: Array[Vector2] = [uv0 + Vector2(0, (1 - a) * hv), uv0 + Vector2(hu * 2, (1 - a) * hv), uv0 + Vector2(hu * 2, (1 - b) * hv), uv0 + Vector2(0, (1 - b) * hv)]
		var low: float = shade * (o.foot if rows.size() == 3 and i == 0 else 1.0)
		polygon(quad, uvs, mat, tint, [low, low, shade, shade], n, u, [Vector2(-1, a), Vector2(1, a), Vector2(1, b), Vector2(-1, b)])


## Convex polygon, counter-clockwise seen from the front. UVs in metres. `edges`: -1 to 1 from one side of the piece to
## the other, so that the material wears where a hand, a foot or the rain gets at it; left out, it has no edges.
func polygon(points: Array[Vector3], uvs: Array[Vector2], mat: String, tint: Color, shades: Array, n := Vector3.ZERO, tangent := Vector3.ZERO, edges := []) -> void:
	if n == Vector3.ZERO:
		n = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	if tangent == Vector3.ZERO:
		tangent = (points[1] - points[0]).normalized()
	var center := Vector3.ZERO
	for p in points:
		center += p / points.size()
	var g := _group(at * center, mat)
	var base: int = g.verts.size()
	var tile: float = TILE.get(mat, 2.0)
	n = at.basis * n
	tangent = at.basis * tangent
	for i in points.size():
		g.verts.append(at * points[i])
		g.normals.append(n)
		g.tangents.append_array([tangent.x, tangent.y, tangent.z, 1.0])
		g.colors.append(Color(tint.r, tint.g, tint.b, shades[i]))
		g.uvs.append(uvs[i] / tile)
		g.edges.append(edges[i] if edges else Vector2.ZERO)
	for i in range(1, points.size() - 1):
		g.indices.append_array([base, base + i + 1, base + i])   # Godot: clockwise front


## Flat rectangle on the ground (roads, rugs, markings). World-aligned unless `yaw` is given.
func ground(size: Vector2, pos: Vector3, mat: String, tint := Color.WHITE, yaw := 0.0, turn_uv := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	# Split long strips so each part lands in its own chunk.
	var nx := maxi(1, ceili(size.x / CHUNK))
	var nz := maxi(1, ceili(size.y / CHUNK))
	var s := Vector2(size.x / nx, size.y / nz)
	for i in nx:
		for k in nz:
			var c := pos + b * Vector3((i + 0.5) * s.x - size.x * 0.5, 0, (k + 0.5) * s.y - size.y * 0.5)
			var u := b.x
			var v := -b.z
			var pts: Array[Vector3] = [c - u * s.x * 0.5 - v * s.y * 0.5, c + u * s.x * 0.5 - v * s.y * 0.5, c + u * s.x * 0.5 + v * s.y * 0.5, c - u * s.x * 0.5 + v * s.y * 0.5]
			var uvs: Array[Vector2] = []
			for p in pts:
				uvs.append(Vector2(p.z, p.x) if turn_uv else Vector2(p.x, p.z))
			polygon(pts, uvs, mat, tint, [1.0, 1.0, 1.0, 1.0], Vector3.UP, Vector3.BACK if turn_uv else Vector3.RIGHT)


## Something spilled: a splat lying flat, or against a wall with `basis`.
func stain(pos: Vector3, size: Vector2, yaw: float, cell: int, tint: Color, basis := Basis.IDENTITY) -> void:
	var r := basis * Basis(Vector3.UP, yaw)
	var pts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for c: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
		pts.append(pos + r * Vector3((c.x - 0.5) * size.x, 0, (c.y - 0.5) * size.y))
		uvs.append((Vector2(cell % 2, cell / 2) + c * 0.98 + Vector2(0.01, 0.01)) * 0.5)
	polygon(pts, uvs, "stain", Color(tint, 1.0), [tint.a, tint.a, tint.a, tint.a], r.y, r.x)


## One of the eight pictures in marks.png: 0 crazed road, 1 long crack, 2 skid marks, 3 blown leaves, 4 what rain runs
## down a wall, 5 moss and mud at a wall's foot, 6 oil, 7 a pothole. Lies flat, or stands up with `basis`.
func mark(pos: Vector3, size: Vector2, yaw: float, cell: int, tint := Color.WHITE, basis := Basis.IDENTITY) -> void:
	var r := basis * Basis(Vector3.UP, yaw)
	var pts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	for c: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]:
		pts.append(pos + r * Vector3((c.x - 0.5) * size.x, 0, (c.y - 0.5) * size.y))
		uvs.append((Vector2(cell % 4, cell / 4) + c * 0.98 + Vector2(0.01, 0.01)) * Vector2(0.25, 0.5))
	polygon(pts, uvs, "marks", Color(tint, 1.0), [tint.a, tint.a, tint.a, tint.a], r.y, r.x)


## A package with one of the sixteen labels of goods.png on all sides. Counts as a box of that size.
func package(size: Vector3, pos: Vector3, label: int, tint: Color, rot := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var at := Vector2(label % 4, label / 4)
	for f: Array in [[Vector3.RIGHT, Vector3.FORWARD, h.z, h.y, h.x], [Vector3.LEFT, Vector3.BACK, h.z, h.y, h.x], [Vector3.BACK, Vector3.RIGHT, h.x, h.y, h.z],
			[Vector3.FORWARD, Vector3.LEFT, h.x, h.y, h.z], [Vector3.UP, Vector3.RIGHT, h.x, h.z, h.y]]:
		var n: Vector3 = rot * f[0]
		var u: Vector3 = rot * f[1]
		var v: Vector3 = n.cross(u)
		var c: Vector3 = pos + n * f[4]
		var pts: Array[Vector3] = [c - u * f[2] - v * f[3], c + u * f[2] - v * f[3], c + u * f[2] + v * f[3], c - u * f[2] + v * f[3]]
		var uvs: Array[Vector2] = []
		for q: Vector2 in [Vector2(0.02, 0.98), Vector2(0.98, 0.98), Vector2(0.98, 0.02), Vector2(0.02, 0.02)]:
			if f[0] == Vector3.UP:                       # the lid is plain card
				q = Vector2(0.06, 0.88) + q * 0.05
			uvs.append((at + q) * 0.25)
		polygon(pts, uvs, "goods", tint, [0.62, 0.62, 1.0, 1.0], n, u)
	_drawn(size, pos, rot, "plaster")


## A tin with a label right round it, twice.
func tin(foot: Vector3, radius: float, height: float, label: int, tint: Color, turn := 0, sides := 10) -> void:
	pipe(foot, foot + Vector3.UP * height, radius, "metal", Color(0.62, 0.63, 0.63), sides)
	var lid: Array[Vector3] = []
	var flat: Array[Vector2] = []
	for i in sides:
		var a := -TAU * i / sides
		lid.append(foot + Vector3(cos(a) * radius, height * 0.985, sin(a) * radius))
		flat.append(Vector2(cos(a), sin(a)) * radius)
	polygon(lid, flat, "metal", Color(0.5, 0.51, 0.51), flat.map(func(_p: Vector2) -> float: return 0.8), Vector3.UP, Vector3.RIGHT)
	var at := Vector2(label % 4, label / 4)
	for i in sides:
		var pts: Array[Vector3] = []
		var uvs: Array[Vector2] = []
		var middle := TAU * (i + 0.5) / sides
		for q: Vector2 in [Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			var a := TAU * (i + q.x) / sides
			pts.append(foot + Vector3(cos(a) * radius * 1.03, height * (0.1 + 0.8 * q.y), sin(a) * radius * 1.03))
			uvs.append((at + Vector2(1.0 - fposmod((i + turn + q.x) * 2.0 / sides - 0.0001, 1.0) * 0.96 - 0.02, 0.98 - 0.96 * q.y)) * 0.25)
		if absf(uvs[0].x - uvs[1].x) > 0.125:             # the seam falls inside this side
			uvs[1].x = uvs[0].x + 0.24 * 2.0 / sides
			uvs[2].x = uvs[1].x
		polygon(pts, uvs, "goods", tint, [0.75, 0.75, 1.0, 1.0], Vector3(cos(middle), 0, sin(middle)), Vector3.UP)


## Round post or pipe from a to b.
func pipe(a: Vector3, b: Vector3, radius: float, mat: String, tint := Color.WHITE, sides := 8, radius_b := -1.0) -> void:
	if radius_b < 0.0:
		radius_b = radius
	var axis := (b - a).normalized()
	var x := axis.cross(Vector3.BACK if absf(axis.z) < 0.8 else Vector3.RIGHT).normalized()
	var z := x.cross(axis)
	var length := a.distance_to(b)
	_drawn(Vector3(maxf(radius, radius_b) * 1.8, length, maxf(radius, radius_b) * 1.8), (a + b) * 0.5, Basis(x, axis, x.cross(axis)), mat)
	if mat == "concrete":
		mat = "cast"
	for i in sides:
		var g0 := TAU * i / sides
		var g1 := TAU * (i + 1) / sides
		var d0 := x * cos(g0) + z * sin(g0)
		var d1 := x * cos(g1) + z * sin(g1)
		var pts: Array[Vector3] = [a + d1 * radius, a + d0 * radius, b + d0 * radius_b, b + d1 * radius_b]
		var w := TAU * radius / sides
		var uvs: Array[Vector2] = [Vector2(w * (i + 1), length), Vector2(w * i, length), Vector2(w * i, 0), Vector2(w * (i + 1), 0)]
		if length < absf(radius - radius_b):         # a lid: the picture lies flat on it
			for n in 4:
				uvs[n] = Vector2((pts[n] - a).dot(x), (pts[n] - a).dot(z))
		var base_n := ((d0 + d1).normalized() * length + axis * (radius - radius_b)).normalized()      # tilted on a cone
		polygon(pts, uvs, mat, tint, [1.0, 1.0, 1.0, 1.0], base_n, axis)


# ---------------------------------------------------------------- nodes

## `overhead` parts (roofs, ceilings) are left out of the navmesh so nothing plans a route up there.
func collide(size: Vector3, pos: Vector3, surface := &"concrete", basis := Basis.IDENTITY, overhead := false, vehicle := false) -> void:
	var key := "%s|%s%s%s" % [_body_name, surface, "|top" if overhead else "", "|car" if vehicle else ""]
	if not _bodies.has(key):
		var body := StaticBody3D.new()
		body.name = "%s_%s" % [_body_name, surface]
		body.set_meta(&"surface", surface)
		if vehicle:
			body.set_meta(&"vehicle", true)      # out of reach for zombies on the ground
		add(roofs if overhead else geo, body)
		if layer != "":
			body.add_to_group(layer, true)
			body.set_meta(&"number", layer_number)
		_bodies[key] = body
	var skey := size.snapped(Vector3.ONE * 0.001)
	if not _shapes.has(skey):
		var shape := BoxShape3D.new()
		shape.size = size
		_shapes[skey] = shape
	var cs := CollisionShape3D.new()
	cs.shape = _shapes[skey]
	cs.transform = at * Transform3D(basis, pos)
	add(_bodies[key], cs)


## Whole glass: stops bodies, but neither eyes nor bullets.
func pane(size: Vector3, pos: Vector3, basis := Basis.IDENTITY) -> void:
	if _panes == null:
		_panes = StaticBody3D.new()
		_panes.name = "Panes"
		_panes.collision_layer = Layers.PANE
		_panes.collision_mask = 0
		add(geo, _panes)
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = size
	cs.transform = at * Transform3D(basis, pos)
	add(_panes, cs)


## Solid wall pieces also hide what is behind them from the renderer.
func occlude(size: Vector3, pos: Vector3) -> void:
	_occluders.append([at * Transform3D(Basis.IDENTITY, pos), size])


## Sculpted model from assets/models/. `solid` = collider size (zero for none).
func prop(id: String, pos: Vector3, yaw := 0.0, tint := Color.WHITE, solid := Vector3.ZERO, mat := "prop", far := 60.0, scl := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = id.to_pascal_case()
	mi.mesh = load("res://assets/models/%s.res" % id)
	mi.material_override = load("res://assets/materials/%s.tres" % mat)
	mi.transform = at * Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl), pos)
	mi.set_instance_shader_parameter("tint", tint)
	mi.visibility_range_end = far
	mi.visibility_range_end_margin = 5.0
	add(visuals, mi)
	if solid != Vector3.ZERO:
		collide(solid, pos + Vector3.UP * solid.y * 0.5, &"metal" if mat == "vehicle" else &"wood", Basis(Vector3.UP, yaw))
	return mi


## `theme` = loot table of the shop it stands in, instead of the usual one for its kind.
func container(kind: String, pos: Vector3, yaw := 0.0, theme := "") -> void:
	var c: Node3D = load("res://scenes/inventory/loot_container.tscn").instantiate()
	c.name = kind.capitalize()
	c.set("data", load("res://resources/containers/%s.tres" % kind))
	c.transform = at * Transform3D(Basis(Vector3.UP, yaw), pos)
	if theme != "":
		c.set("loot", load("res://resources/loot/%s.tres" % theme))
	add(geo, c)


func marker(group: String, pos: Vector3, parent: Node3D) -> Marker3D:
	var m := Marker3D.new()
	m.name = group.to_pascal_case()
	m.position = at * pos
	add(parent, m)
	m.add_to_group(group, true)
	return m


## Broken glass, `reach` metres to either side along X. It crunches under every foot (see Town.on_shards).
## Has its own dice, so the rest of the town stays as it is.
func shards(pos: Vector3, reach: float, outside := false) -> void:
	var spot := at * pos
	var up := (Litter.ground(spot) if outside else 0.033) - pos.y
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(spot.snappedf(0.01))
	for i in 14 + int(reach * 34.0):
		var c := pos + Vector3(dice.randf_range(-reach, reach), up + dice.randf() * 0.006, clampf(dice.randfn(0.0, 0.24), -0.5, 0.55))
		var turn := dice.randf() * TAU
		var size := dice.randf_range(0.02, 0.05) if i % 5 else dice.randf_range(0.06, 0.13)
		var q: Array[Vector3] = []
		for j in 3:
			q.append(c + Vector3(cos(turn - j * 2.1), 0.0, sin(turn - j * 2.1)) * size * dice.randf_range(0.5, 1.0) + Vector3.UP * dice.randf() * 0.012)
		polygon(q, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO] as Array[Vector2], "litter", Color(0.42, 0.56, 0.55) * dice.randf_range(0.5, 1.5), [1.0, 1.0, 1.0], Vector3.UP, Vector3.RIGHT)
	var parts := maxi(1, ceili(reach / 0.6))
	for i in parts:
		marker("shards", pos + Vector3(reach * ((2.0 * i + 1.0) / parts - 1.0), up, 0), geo).set_meta(&"radius", 0.7)


## A steel ladder up a wall to a flat roof, see Ladders. `foot`: on the ground 0.62 m in front of the wall, `yaw`: looking
## at it, `edge`: how high the top of the parapet is.
func roof_ladder(foot: Vector3, yaw: float, edge: float, parent: Node3D) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var steel := Color(0.42, 0.36, 0.3)
	var over := edge + 0.95
	for x: float in [-0.24, 0.24]:
		pipe(foot + turn * Vector3(x, 0.0, -0.5), foot + turn * Vector3(x, over, -0.5), 0.022, "metal", steel, 6)
		for y: float in [0.6, edge * 0.5, edge - 0.3]:
			pipe(foot + turn * Vector3(x, y, -0.5), foot + turn * Vector3(x, y, -0.64), 0.016, "metal", steel, 5)
		pipe(foot + turn * Vector3(x, over, -0.5), foot + turn * Vector3(x, over - 0.25, -0.95), 0.022, "metal", steel, 6)
	var y := 0.3
	while y < edge + 0.1:
		pipe(foot + turn * Vector3(-0.24, y, -0.5), foot + turn * Vector3(0.24, y, -0.5), 0.014, "metal", steel * 1.2, 5)
		y += 0.3
	var m := marker("roof_ladder", foot, parent)
	m.basis = turn
	m.set_meta(&"height", edge)


## Furniture and the like that can be broken up: only a marker is saved (see Breakables). While the
## navigation is baked something solid stands in its place.
func breakable(kind: StringName, pos: Vector3, yaw: float, parent: Node3D, tint := Color.WHITE, size := Vector3.ZERO) -> Marker3D:
	var m := marker("breakable", pos, parent)
	m.basis = at.basis * Basis(Vector3.UP, yaw)
	m.set_meta("kind", kind)
	if size != Vector3.ZERO:
		m.set_meta("size", size)
	if tint != Color.WHITE:
		m.set_meta("tint", tint)
	var solid: Vector3 = {&"chair": Vector3(0.45, 0.9, 0.45), &"sofa": Vector3(1.9, 0.75, 0.85), &"bed": Vector3(1.5, 0.6, 2.1), &"pallet": Vector3(1.2, 0.5, 1.0), &"log": Vector3(1.9, 0.4, 0.6)}.get(kind, Vector3.ZERO) if size == Vector3.ZERO else size
	if solid != Vector3.ZERO:
		if stand_ins == null:
			stand_ins = StaticBody3D.new()
			geo.add_child(stand_ins)
		var shape := BoxShape3D.new()
		shape.size = solid
		var cs := CollisionShape3D.new()
		cs.shape = shape
		stand_ins.add_child(cs)
		cs.transform = Transform3D(m.basis, m.position + Vector3.UP * solid.y * 0.5)
	return m


func add(parent: Node, child: Node) -> void:
	parent.add_child(child, true)
	child.owner = root


# ---------------------------------------------------------------- solid

const SEE_THROUGH := ["glass", "paint", "stain", "water", "neon", "litter", "marks", "goods"]
const STEP := 0.35                 ## what ends below that is stepped over
const HEAD := 1.75                 ## and what starts above that is walked under


func _drawn(size: Vector3, pos: Vector3, basis: Basis, mat: String) -> void:
	var by_length := [size.x, size.y, size.z]
	by_length.sort()
	if by_hand or layer != "" or mat in SEE_THROUGH or by_length[2] < 0.6 or by_length[1] < 0.05 or by_length[0] < 0.012:
		return
	var who := ""
	for call: Dictionary in get_stack():
		if not String(call.source).ends_with("kit.gd"):
			who = "%s:%d %s" % [String(call.source).get_file(), call.line, call.function]
			break
	_loose.append([at * Transform3D(basis, pos), size, mat, who, _body_name])


## Whatever stands in the way and was drawn without a collider gets one, so that nobody walks through a post, a rail or
## a table. Needs the colliders made so far to be in the physics space already.
func harden(space: PhysicsDirectSpaceState3D) -> Dictionary:
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	(ball.shape as SphereShape3D).radius = 0.12
	ball.collision_mask = 1
	var made := {}
	var home := at
	var body := _body_name
	at = Transform3D.IDENTITY
	for l: Array in _loose:
		var xf: Transform3D = l[0]
		var size: Vector3 = l[1]
		var box_ := xf * AABB(-size * 0.5, size)
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xf.origin.x, box_.position.y + 0.05, xf.origin.z), Vector3(xf.origin.x, box_.position.y - 3.0, xf.origin.z), 1))
		var floor_: float = down.position.y if down else minf(box_.position.y, 0.0)
		if box_.end.y < floor_ + STEP or box_.position.y > floor_ + HEAD or (size[size.min_axis_index()] < 0.035 and box_.position.y > floor_ + 0.8):
			continue
		# Along its longest side: is there something solid already?
		var long := size.max_axis_index()
		var steps := maxi(ceili(size[long] / 0.4), 3)
		var open := 0
		var asked := 0
		for i in steps:
			var p := Vector3.ZERO
			p[long] = ((i + 0.5) / steps - 0.5) * size[long]
			ball.transform.origin = xf * p
			if ball.transform.origin.y > floor_ + HEAD or ball.transform.origin.y < floor_ + 0.15:
				continue
			asked += 1
			if space.intersect_shape(ball, 1).is_empty():
				open += 1
		if asked == 0 or open * 3 <= asked:
			continue
		_body_name = l[4]
		collide(size, xf.origin, SOUND.get(l[2], &"concrete"), xf.basis, box_.position.y > 2.4)
		if not made.has(l[3]):
			made[l[3]] = [0, xf.origin, size]
		made[l[3]][0] += 1
	at = home
	_body_name = body
	return made


# ---------------------------------------------------------------- output

func _group(world: Vector3, mat: String) -> Dictionary:
	var c: Variant = Vector2i(floori(world.x / CHUNK), floori(world.z / CHUNK))
	if layer != "":
		c = "%s_%d" % [layer, layer_number]
		_layers[c] = [layer, layer_number]
	if not _groups.has(c):
		_groups[c] = {}
	if not _groups[c].has(mat):
		_groups[c][mat] = {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "tangents": PackedFloat32Array(),
				"colors": PackedColorArray(), "uvs": PackedVector2Array(), "edges": PackedVector2Array(), "indices": PackedInt32Array()}
	return _groups[c][mat]


## All solid materials of a chunk as one bare surface, so that its shadow takes one draw call instead of
## one per material. Corners are shared, and what lies flat on the ground is left out.
func _shadow_mesh(by_material: Dictionary) -> ArrayMesh:
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	var known := {}
	for mat: String in by_material:
		if mat in ["glass", "paint", "stain", "water", "neon", "litter", "marks", "goods"]:
			continue
		var g: Dictionary = by_material[mat]
		for i in range(0, g.indices.size(), 3):
			var corners := [g.verts[g.indices[i]], g.verts[g.indices[i + 1]], g.verts[g.indices[i + 2]]]
			if corners.all(func(p: Vector3) -> bool: return p.y < 0.06):
				continue
			for p: Vector3 in corners:
				var key := Vector3i((p * 500.0).round())
				if not known.has(key):
					known[key] = verts.size()
					verts.append(p)
				indices.append(known[key])
	if indices.is_empty():
		return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, StandardMaterial3D.new())
	return mesh


func commit() -> void:
	var tris := 0
	for c: Variant in _groups:
		var alone: bool = _layers.has(c)
		var id: String = c if alone else "%d_%d" % [c.x, c.y]
		var mesh := ArrayMesh.new()
		var glass := ArrayMesh.new()
		var litter := ArrayMesh.new()
		for mat: String in _groups[c]:
			var g: Dictionary = _groups[c][mat]
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = g.verts
			a[Mesh.ARRAY_NORMAL] = g.normals
			a[Mesh.ARRAY_TANGENT] = g.tangents
			a[Mesh.ARRAY_COLOR] = g.colors
			a[Mesh.ARRAY_TEX_UV] = g.uvs
			a[Mesh.ARRAY_TEX_UV2] = g.edges
			a[Mesh.ARRAY_INDEX] = g.indices
			tris += g.indices.size() / 3
			var target := litter if mat in ["litter", "goods"] else glass if mat in ["glass", "paint", "stain", "water", "neon", "marks"] else mesh
			target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			target.surface_set_material(target.get_surface_count() - 1, load("res://assets/materials/town_%s.tres" % mat))
		for m: ArrayMesh in [mesh, glass, litter]:
			if m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.name = ("Chunk" if m == mesh else "Overlay" if m == glass else "Litter") + "_" + id
			mi.mesh = m
			if m == mesh:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # see _shadow_mesh
				mi.visibility_range_end = 280.0        # fog has swallowed it by then
			elif m == glass:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 110.0
			elif m == litter:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 62.0
			if alone:
				mi.visibility_range_end = 0.0
				mi.ignore_occlusion_culling = true
				mi.add_to_group(_layers[c][0], true)
				mi.set_meta(&"number", _layers[c][1])
			add(visuals, mi)
		if alone and _layers[c][0] == "big_wall":
			continue                              # one plain slab a side does it, see Quarantine
		var bare := _shadow_mesh(_groups[c])
		if bare == null:
			continue
		var shade := MeshInstance3D.new()
		shade.name = "Shade_" + id
		shade.mesh = bare
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		if alone:
			shade.add_to_group(_layers[c][0], true)
			shade.set_meta(&"number", _layers[c][1])
		add(visuals, shade)
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for o in _occluders:
		var xf: Transform3D = o[0]
		var h: Vector3 = o[1] * 0.5
		if h.x < 0.4 or h.y < 0.6:
			continue
		var base := verts.size()
		for p in [Vector3(-h.x, -h.y, 0), Vector3(h.x, -h.y, 0), Vector3(h.x, h.y, 0), Vector3(-h.x, h.y, 0)]:
			verts.append(xf * p)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var occ := ArrayOccluder3D.new()
	occ.set_arrays(verts, idx)
	var inst := OccluderInstance3D.new()
	inst.name = "Occluders"
	inst.occluder = occ
	add(root, inst)
	print("town geometry: %d triangles in %d chunks, %d occluder quads" % [tris, _groups.size(), idx.size() / 6])
