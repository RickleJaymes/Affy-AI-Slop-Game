## What stands in The Rows because somebody put it there: the cornfield, the farmhouse, the barn, the mill, the chapel, the old camps,
## the silo and the room that is only there at night. Built from the plan alone, so it is the same on every computer.
## What happens there is in rows.gd.
class_name Places
extends Node3D

const TIN := Color(0.4, 0.42, 0.42)
const HANDS := ["COY", "HATCH", "LONNIE", "WADE"]

var maze: Maze
var plan: MazePlan
var corn_look: ShaderMaterial
var harvester: Node3D
var reel: Node3D
var beams: Array[SpotLight3D] = []
var door: Node3D                       ## of the house
var door_at: Vector3                   ## in front of it
var table: MeshInstance3D
var fifth: MeshInstance3D              ## who sits on the fifth chair, sooner or later
var rocker: Node3D
var guest: MeshInstance3D              ## the scarecrow that comes closer
var clock_at: Vector3
var home_light: OmniLight3D
var barn_lights: Array[OmniLight3D] = []
var barn_leaf: Node3D
var hogs: Array[MeshInstance3D] = []
var cranks: Array[Node3D] = []
var crank_things: Array[Thing] = []
var silo_door: Node3D
var night_glow: OmniLight3D
var sheets: Array[Node3D] = []
var page_things: Array[Thing] = []
var lie_things: Array[Thing] = []
var fall_thing: Thing
var knife_thing: Thing
var mill_lamp: OmniLight3D
var cellar: MeshInstance3D              ## the way on to the next zone
var _wheel: Node3D
var _stalks: Array = []                ## [seconds into the harvest, MultiMesh, index, Transform3D, square]
var _cut := 0
var _t := 0.0


func build(m: Maze) -> void:
	maze = m
	plan = m.plan
	_field()
	_house()
	_barn()
	_mill()
	_chapel()
	_camp()
	_silo()
	_night()
	_papers()
	_pen()

# --- Tools ------------------------------------------------------------------------------------------------------------------------------

func _mesh(s: Shape, into: Node = self, leaves := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = s.commit(leaves)
	into.add_child(m)
	return m


func _put(name: String, k: int, at: Vector3, yaw := 0.0, block := 0.0, scale_ := 1.0, solid := true) -> MeshInstance3D:
	var p := Build.prop(self, name, k, at, yaw, scale_, solid and block > 0.0)
	if block > 0.0:
		plan.block(at, block)
	if p.mesh.get_aabb().size.y * scale_ < 3.0:                               # walls hide it from further away anyway
		p.visibility_range_end = 48.0
	return p


## A wall of a house along squares from `a` to `b` (both included), with ways through at `gaps`. Boards outside, plaster inside.
func _wall(s: Shape, o: Vector3, a: Vector2i, b: Vector2i, tall: float, gaps: Array, outer: Color, inner: Color, windows: Array = []) -> void:
	var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var along_x := step.x != 0
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) + 1
	var from := -1
	for i in n + 1:
		var q := a + step * i
		var gap := i == n or q in gaps
		if gap:
			if from >= 0:                                        # one body for each unbroken piece
				var p := o + Vector3(a.x + step.x * (from + i - 1) * 0.5 + 0.5, tall * 0.5, a.y + step.y * (from + i - 1) * 0.5 + 0.5)
				var long := float(i - from)
				Build.solid(self, Vector3(long, tall, 0.34) if along_x else Vector3(0.34, tall, long), Transform3D(Basis.IDENTITY, p))
				from = -1
			if i < n:                                             # over the door
				var c := o + Vector3(q.x + 0.5, (tall + 2.35) * 0.5, q.y + 0.5)
				s.box(c, Vector3(1, tall - 2.35, 0.3) if along_x else Vector3(0.3, tall - 2.35, 1), outer.darkened(0.1))
			continue
		if from < 0:
			from = i
		plan.wall_off(plan.tile(o + Vector3(q.x + 0.5, 0, q.y + 0.5)))
		var mid := o + Vector3(q.x + 0.5, 0, q.y + 0.5)
		var window := q in windows
		for piece: Array in [[0.0, 0.95], [2.05, tall]] if window else [[0.0, tall]]:
			var y: float = (piece[0] + piece[1]) * 0.5
			var h: float = piece[1] - piece[0]
			for k in 2:                                            # two boards a metre, uneven
				var off := (k - 0.5) * 0.5
				var tone := outer.darkened(s.rand(0.0, 0.2))
				var at := mid + (Vector3(off, y, 0) if along_x else Vector3(0, y, off))
				s.box(at, Vector3(0.49, h, 0.24 + s.rand(0, 0.05)) if along_x else Vector3(0.24 + s.rand(0, 0.05), h, 0.49), tone)
			for side: float in [-1.0, 1.0]:                        # inside it's another colour
				var inside := plan.indoors.has(plan.tile(mid + (Vector3(0, 0, side) if along_x else Vector3(side, 0, 0))))
				if inside:
					var at := mid + Vector3(0, y, 0) + (Vector3(0, 0, 0.16 * side) if along_x else Vector3(0.16 * side, 0, 0))
					s.box(at, Vector3(1.0, h, 0.03) if along_x else Vector3(0.03, h, 1.0), inner.darkened(s.rand(0.0, 0.05)))
		if window:
			s.glow = 0.12
			s.box(mid + Vector3(0, 1.5, 0), Vector3(1, 1.1, 0.04) if along_x else Vector3(0.04, 1.1, 1), Color(0.75, 0.62, 0.36))
			s.glow = 0.0
			for t: float in [-0.35, 0.28]:                          # nailed up
				s.box(mid + Vector3(0, 1.5 + t, 0), Vector3(1.15, 0.2, 0.36) if along_x else Vector3(0.36, 0.2, 1.15), Props.WOOD.darkened(s.rand(0, 0.2)), Vector2.ONE, Vector3(0, 0, s.rand(-0.14, 0.14)) if along_x else Vector3(s.rand(-0.14, 0.14), 0, 0))


func _inside(name: String, o: Vector3, r: Rect2i, is_safe := false) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var t := plan.tile(o + Vector3(x + 0.5, 0, y + 0.5))
			plan.indoors[t] = name
			if is_safe:
				plan.safe[t] = true


func _planks(s: Shape, o: Vector3, r: Rect2i, tone: Color, y := 0.07) -> void:
	for x in range(r.position.x, r.end.x):
		s.box(o + Vector3(x + 0.5, y - 0.1, r.position.y + r.size.y * 0.5), Vector3(0.97, 0.2, r.size.y), tone.darkened(s.rand(0.0, 0.18)))


## Two slopes over squares `r`, the ridge along x, and a flat ceiling that stops the camera.
func _roof(s: Shape, o: Vector3, r: Rect2, eaves: float, ridge: float, tone: Color, ceiling: float) -> void:
	var over := 0.7
	var x0 := r.position.x - over
	var x1 := r.end.x + over
	var z0 := r.position.y - over
	var z1 := r.end.y + over
	var zm := (z0 + z1) * 0.5
	var n := int((x1 - x0) / 0.9)
	for i in n:
		var a := lerpf(x0, x1, float(i) / n)
		var b := lerpf(x0, x1, float(i + 1) / n) - 0.03
		for side in 2:
			var z := z0 if side == 0 else z1
			var long := Vector2(zm - z, ridge - eaves).length()
			var c := o + Vector3((a + b) * 0.5, (eaves + ridge) * 0.5, (z + zm) * 0.5)
			s.box(c, Vector3(b - a, 0.09, long), tone.darkened(s.rand(0.0, 0.2)), Vector2.ONE, Vector3(-atan2(ridge - eaves, zm - z) if side == 0 else atan2(ridge - eaves, z - zm), 0, 0))
	for x: float in [r.position.x + 0.5, r.end.x - 0.5]:                # gables
		var g := [Vector3(x, eaves - 0.4, r.position.y), Vector3(x, eaves - 0.4, r.end.y), Vector3(x, ridge - 0.25, zm)]
		s.tri(o + g[0], o + g[1], o + g[2], tone.lerp(Color(0.7, 0.66, 0.58), 0.6))
		s.tri(o + g[1], o + g[0], o + g[2], tone.darkened(0.3))
	Build.solid(self, Vector3(r.size.x, 0.4, r.size.y), Transform3D(Basis.IDENTITY, o + Vector3(r.position.x + r.size.x * 0.5, ceiling + 0.2, r.position.y + r.size.y * 0.5)))


## Somebody who won't get up again. The ones asleep look just like this.
func _body(kind: StringName, look: int, at: Vector3, yaw: float) -> void:
	var b := Body.new()
	add_child(b)
	b.setup(People.dead(kind, look), true, 0.3 if look % 2 else 0.7)
	b.fall = 1.0
	b.position = at
	b.rotation.y = yaw
	if b.is_inside_tree():
		b.animate(0.0)
	else:
		b.ready.connect(func() -> void: b.animate(0.0))
	b.mesh.visibility_range_end = 40.0

# --- The field ----------------------------------------------------------------------------------------------------------------------------------------

const MOW_SPEED := 6.4
var mow_way := PackedVector3Array()

func _field() -> void:
	var o := plan.origin("field")
	# The way the harvester takes: round the clearing, and out through the north wall.
	var out := plan.edge_at(plan.extra.mow)
	var ex := out.x - 1.0
	for p: Vector2 in [Vector2(26, 5.5), Vector2(26, 24.6), Vector2(24.6, 26), Vector2(5.4, 26), Vector2(4, 24.6), Vector2(4, 8.4), Vector2(4.8, 6.4), Vector2(6.6, 5.2)]:
		mow_way.append(o + Vector3(p.x, 0, p.y))
	if ex - o.x > 9.0:
		mow_way.append(Vector3(ex - 1.6, 0, o.z + 4.8))
	mow_way.append(Vector3(ex, 0, o.z + 3.0))
	mow_way.append(Vector3(ex, 0, o.z + 1.2))
	corn_look = ShaderMaterial.new()
	corn_look.shader = load("res://src/art/corn.gdshader")
	var r := RandomNumberGenerator.new()
	r.seed = plan.rng.seed + 21
	var lists := {}
	for z in range(1, 29):
		for x in range(1, 29):
			var c := Vector2(x + 0.5, z + 0.5)
			var gone := x >= 7 and x <= 22 and z >= 7 and z <= 22               # the clearing with the four men in it
			gone = gone or x >= 13 and x <= 16 and z > 20                       # the way in
			gone = gone or absf(c.x - 26) < 3.2 and z < 9                       # where the harvester stands
			gone = gone or x <= 7 and x >= 4 and z >= 26 or x <= 3 and z >= 26   # a hollow somebody trod down: a box and a page
			gone = gone or x >= 17 and x <= 21 and z >= 23                       # the pen
			gone = gone or x < 2 or z < 2 or x > 27 or z > 27
			if gone or r.randf() < 0.1:
				continue
			var at := o + Vector3(c.x + r.randf_range(-0.25, 0.25), 0, c.y + r.randf_range(-0.25, 0.25))
			var t := plan.tile(at)
			plan.corn[t] = true
			var xf := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1, r.randf_range(0.88, 1.14), 1)), at)
			lists.get_or_add([Vector2i(x / 10, z / 10), r.randi() % 3], []).append([xf, t])
	for key: Array in lists:
		var node := Build.many(self, Flora.corn(key[1] + 1), lists[key].map(func(e: Array) -> Transform3D: return e[0]), 48.0, true)
		node.material_override = corn_look
		node.extra_cull_margin = 2.0
		for i in lists[key].size():
			var e: Array = lists[key][i]
			var when := _when_cut(e[0].origin)
			if when >= 0.0:
				_stalks.append([when, node.multimesh, i, e[0], e[1]])
	_stalks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	harvester = Node3D.new()
	add_child(harvester)
	var body := MeshInstance3D.new()
	body.mesh = Props.get_mesh("harvester")
	harvester.add_child(body)
	reel = Node3D.new()
	reel.position = Vector3(0, 1.0, -3.1)
	harvester.add_child(reel)
	var bar := MeshInstance3D.new()
	bar.mesh = Props.get_mesh("reel_bar")
	reel.add_child(bar)
	Build.solid(harvester, Vector3(2.8, 3.2, 4.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0.3)), Build.THINGS)
	for x: float in [-0.65, 0.65]:
		var l := SpotLight3D.new()
		l.position = Vector3(x, 3.1, -2.2)
		l.rotation.x = -0.22
		l.spot_range = 26.0
		l.spot_angle = 26.0
		l.light_energy = 7.0
		l.light_color = Color(1.0, 0.9, 0.65)
		l.visible = false
		harvester.add_child(l)
		beams.append(l)
	put_harvester(0.0)
	_harvester_squares(true)
	_body(&"dummy", 7, o + Vector3(6.4, 0, 21.4), 0.8)
	_body(&"dummy", 12, o + Vector3(23.6, 0, 16.8), 2.4)
	_put("post_cross", 0, o + Vector3(15, 0, 8.2), 0.0, 0.3)                    # the fifth post. It's empty.
	for x: float in [10.6, 19.4]:
		_put("picket", 0, o + Vector3(x, 0, 28.8), 0.0, 0.0, 1.0, false)


func mow_time() -> float:
	var long := 0.0
	for i in mow_way.size() - 1:
		long += mow_way[i].distance_to(mow_way[i + 1])
	return long / MOW_SPEED


## Where the harvester is so many seconds into the harvest: [place, way].
func mow_at(t: float) -> Array:
	var left := t * MOW_SPEED
	for i in mow_way.size() - 1:
		var d := mow_way[i + 1] - mow_way[i]
		if left <= d.length():
			return [mow_way[i] + d.normalized() * left, d.normalized()]
		left -= d.length()
	var n := mow_way.size()
	return [mow_way[n - 1], (mow_way[n - 1] - mow_way[n - 2]).normalized()]


func _when_cut(p: Vector3) -> float:
	var long := 0.0
	for i in mow_way.size() - 1:
		var a := mow_way[i]
		var d := mow_way[i + 1] - a
		var along := clampf((p - a).dot(d.normalized()), 0.0, d.length())
		if (a + d.normalized() * along).distance_to(p) < 2.35:
			return maxf(long + along - 3.0, 0.0) / MOW_SPEED              # the header is in front
		long += d.length()
	return -1.0


func put_harvester(t: float, turn := 1.0) -> void:
	var a := mow_at(t)
	harvester.position = a[0]
	var yaw := atan2(-(a[1] as Vector3).x, -(a[1] as Vector3).z)
	harvester.rotation.y = lerp_angle(harvester.rotation.y, yaw, turn)


func _harvester_squares(on: bool) -> void:
	var b := harvester.transform.basis
	for x in range(-1, 2):
		for z in range(-3, 4):
			var t := plan.tile(harvester.position + b * Vector3(x * 0.8, 0, z * 0.9))
			if on:
				plan.tiles.set_point_solid(t)
				plan.blocked[t] = true
			else:
				plan.set_free(t)


func cut_until(t: float) -> void:
	while _cut < _stalks.size() and _stalks[_cut][0] <= t:
		var e: Array = _stalks[_cut]
		var xf: Transform3D = e[3]
		(e[1] as MultiMesh).set_instance_transform(e[2], Transform3D(xf.basis.scaled(Vector3(1, 0.13, 1)), xf.origin))
		plan.corn.erase(e[4])
		_cut += 1


func start_harvest() -> void:
	_harvester_squares(false)
	for l in beams:
		l.visible = true


## It is through the wall, and that's where it stays.
func end_harvest() -> void:
	var at_end := mow_time()
	cut_until(at_end)
	if harvester.position.distance_to(mow_at(0.0)[0]) < 1.0:
		_harvester_squares(false)
	put_harvester(at_end)
	_harvester_squares(true)
	beams[0].visible = true
	beams[1].visible = false

# --- The house: nobody follows you in there --------------------------------------------------------------------------------------------------------------

func _house() -> void:
	var o := plan.origin("house")
	var white := Color(0.8, 0.77, 0.69)
	var paper := Color(0.62, 0.56, 0.42)
	_inside("house", o, Rect2i(7, 3, 11, 9), true)
	var s := Shape.new(301)
	s.shade = 0.04
	_planks(s, o, Rect2i(7, 3, 11, 9), Color(0.4, 0.27, 0.17))
	_wall(s, o, Vector2i(7, 11), Vector2i(17, 11), 3.3, [Vector2i(11, 11), Vector2i(12, 11)], white, paper, [Vector2i(9, 11), Vector2i(15, 11)])
	_wall(s, o, Vector2i(7, 3), Vector2i(17, 3), 3.3, [], white, paper, [Vector2i(12, 3)])
	_wall(s, o, Vector2i(7, 4), Vector2i(7, 10), 3.3, [], white, paper, [Vector2i(7, 7)])
	_wall(s, o, Vector2i(17, 4), Vector2i(17, 10), 3.3, [], white, paper, [])
	_wall(s, o, Vector2i(13, 4), Vector2i(13, 6), 3.3, [], paper, paper)
	s.box(o + Vector3(12.5, 3.3, 7.5), Vector3(10.4, 0.08, 8.4), Color(0.5, 0.44, 0.35))
	_roof(s, o, Rect2(7, 3, 11, 9), 3.3, 6.4, Color(0.36, 0.28, 0.25), 3.3)
	# Porch.
	_planks(s, o, Rect2i(8, 12, 9, 2), Color(0.47, 0.4, 0.3), 0.06)
	for x: float in [8.3, 10.7, 14.3, 16.7]:
		s.box(o + Vector3(x, 1.4, 13.8), Vector3(0.14, 2.8, 0.14), white)
		plan.block(o + Vector3(x, 0, 13.8), 0.2)
		Build.solid(self, Vector3(0.2, 3, 0.2), Transform3D(Basis.IDENTITY, o + Vector3(x, 1.5, 13.8)), Build.THINGS)
	s.box(o + Vector3(12.5, 2.95, 13.0), Vector3(10.2, 0.1, 2.6), Color(0.36, 0.28, 0.25), Vector2.ONE, Vector3(0.16, 0, 0))
	s.box(o + Vector3(9.2, 5.6, 4.6), Vector3(0.7, 3.4, 0.7), Color(0.5, 0.29, 0.23))
	# Somebody measured something against the door frame, forty-eight times.
	s.glow = 0.3
	for i in 48:
		s.box(o + Vector3(13.35 + (i % 16) * 0.15 + (i % 16) / 5 * 0.1, 1.85 - i / 16 * 0.3, 11.31), Vector3(0.025, 0.2, 0.02), Color(0.93, 0.9, 0.8), Vector2.ONE, Vector3(0, 0, s.rand(-0.1, 0.1)))
	s.glow = 0.0
	# A rug, a picture, a dresser.
	s.box(o + Vector3(12.0, 0.085, 9.2), Vector3(2.0, 0.02, 1.5), Color(0.45, 0.17, 0.15))
	s.box(o + Vector3(12.0, 0.09, 9.2), Vector3(1.6, 0.02, 1.1), Color(0.55, 0.42, 0.24))
	_mesh(s)
	door = Node3D.new()
	door.position = o + Vector3(11.02, 0, 11.5)
	add_child(door)
	var d := Shape.new(5)
	d.box(Vector3(0.97, 1.16, 0), Vector3(1.9, 2.3, 0.08), Color(0.24, 0.36, 0.33))
	for x: float in [0.5, 1.4]:
		for y: float in [0.65, 1.65]:
			d.box(Vector3(x, y, 0), Vector3(0.6, 0.72, 0.11), Color(0.2, 0.31, 0.29))
	d.rock(Vector3(1.78, 1.1, 0), Vector3(0.09, 0.09, 0.22), Color(0.75, 0.6, 0.2))
	d.box(Vector3(0.95, 1.95, 0.08), Vector3(0.5, 0.09, 0.03), Props.WOOD, Vector2.ONE, Vector3(0, 0, 0.1))
	_mesh(d, door)
	door_at = o + Vector3(12.0, 0, 14.4)
	table = _put("supper", 0, o + Vector3(10.3, 0.07, 7.0), 0.0, 0.0)
	Build.solid(self, Vector3(2.4, 0.9, 1.0), Transform3D(Basis.IDENTITY, o + Vector3(10.3, 0.45, 7.0)), Build.THINGS)
	for x in 3:
		plan.block(o + Vector3(9.5 + x * 0.8, 0, 6.8), 0.4)
	for c: Array in [[9.5, 6.05, PI], [10.3, 6.05, PI], [11.1, 6.05, PI], [9.85, 7.95, 0.0], [10.75, 7.95, 0.0]]:
		_put("chair", 0, o + Vector3(c[0], 0.07, c[1]), c[2], 0.0, 1.0, false)
	fifth = _put("scarecrow", 2, o + Vector3(10.75, -0.42, 7.9), 0.0, 0.0, 0.92, false)
	fifth.visible = false
	guest = _put("scarecrow", 0, Vector3.ZERO, 0.0, 0.0, 1.0, false)
	guest.visible = false
	_put("stove", 0, o + Vector3(11.7, 0.07, 4.55), PI, 0.55)
	_put("bed", 1, o + Vector3(16.3, 0.07, 5.2), 0.0, 0.7, 1.15)
	_put("shelf", 0, o + Vector3(8.35, 0.07, 9.0), PI / 2, 0.5)
	clock_at = o + Vector3(10.3, 2.1, 4.02)
	_put("wall_clock", 0, clock_at, PI)
	rocker = Node3D.new()
	rocker.position = o + Vector3(15.3, 0.06, 13.0)
	add_child(rocker)
	Build.prop(rocker, "chair", 1, Vector3.ZERO, PI, 1.1, false)
	plan.block(rocker.position, 0.35)
	home_light = Build.lamp_light(self, o + Vector3(11.4, 2.6, 7.6), Color(1.0, 0.7, 0.38), 2.6, 8.5)
	Build.lamp_light(self, o + Vector3(12.0, 2.4, 13.2), Color(1.0, 0.72, 0.4), 1.6, 7.0)
	# The yard: a line with sheets on it, a well, a fence that keeps nothing out.
	for x in 3:
		var sheet := Node3D.new()
		sheet.position = o + Vector3(3.6, 2.05, 5.0 + x * 2.3)
		add_child(sheet)
		var c := Shape.new(80 + x)
		c.sway = 0.35
		for i in 5:
			c.at = Transform3D.IDENTITY
			var z0 := -0.85 + i * 0.34
			c.quad(Vector3(0, 0, z0), Vector3(0, 0, z0 + 0.34), Vector3(0.05 * (i % 2), -1.6, z0 + 0.34), Vector3(0.05 * ((i + 1) % 2), -1.6, z0), Color(0.86, 0.84, 0.78).darkened(0.05 * (i % 2)))
		_mesh(c, sheet, true)
		sheets.append(sheet)
	var line := Shape.new(83)
	for z: float in [3.4, 11.4]:
		line.box(o + Vector3(3.6, 1.1, z), Vector3(0.12, 2.2, 0.12), Props.WOOD)
		plan.block(o + Vector3(3.6, 0, z), 0.25)
	line.rod(o + Vector3(3.6, 2.08, 3.4), o + Vector3(3.6, 2.08, 11.4), 0.012, Color(0.8, 0.78, 0.7), 4)
	_mesh(line)
	_put("well", 0, o + Vector3(20.8, 0, 6.6), 0.3, 0.95)
	for x: float in [4.6, 7.6, 16.4, 19.4]:
		_put("picket", 0, o + Vector3(x, 0, 15.9), 0.0, 0.0)
		for i in 3:
			plan.block(o + Vector3(x - 1.0 + i, 0, 15.9), 0.2)
	_smoke(o + Vector3(9.2, 7.6, 4.6))


## A thin column that stands over the walls: somebody is home.
func _smoke(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = 0.5
	q.height = 1.0
	q.radial_segments = 6
	q.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.82, 0.78, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = mat
	p.mesh = q
	p.amount = 34
	p.lifetime = 15.0
	p.preprocess = 15.0
	p.direction = Vector3(0.1, 1, 0)
	p.spread = 3.0
	p.gravity = Vector3(0.05, 0, 0)
	p.initial_velocity_min = 2.3
	p.initial_velocity_max = 2.7
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 3.6))
	p.scale_amount_curve = grow
	p.position = at
	p.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 44, 16))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

# --- The barn ---------------------------------------------------------------------------------------------------------------------------------------------------

func _barn() -> void:
	var o := plan.origin("barn")
	var red := Color(0.5, 0.17, 0.11)
	var dark := Color(0.33, 0.24, 0.17)
	_inside("barn", o, Rect2i(3, 4, 18, 15))
	var s := Shape.new(302)
	s.shade = 0.05
	_wall(s, o, Vector2i(3, 18), Vector2i(20, 18), 5.2, [Vector2i(10, 18), Vector2i(11, 18), Vector2i(12, 18), Vector2i(13, 18)], red, dark)
	_wall(s, o, Vector2i(3, 4), Vector2i(20, 4), 5.2, [Vector2i(11, 4), Vector2i(12, 4)], red, dark)
	_wall(s, o, Vector2i(3, 5), Vector2i(3, 17), 5.2, [Vector2i(3, 10), Vector2i(3, 11)], red, dark, [Vector2i(3, 14)])
	_wall(s, o, Vector2i(20, 5), Vector2i(20, 17), 5.2, [], red, dark, [Vector2i(20, 13)])
	_roof(s, o, Rect2(3, 4, 18, 15), 5.2, 9.6, Color(0.34, 0.3, 0.29), 5.4)
	for x: float in [6.0, 12.0, 18.0]:                                      # beams, and what hangs from them
		s.box(o + Vector3(x, 4.9, 11.5), Vector3(0.3, 0.35, 14.4), dark.darkened(0.2))
		for z: float in [8.2, 15.4]:
			if x != 12.0:
				s.box(o + Vector3(x, 2.5, z), Vector3(0.3, 5.0, 0.3), dark.darkened(0.15))
				plan.block(o + Vector3(x, 0, z), 0.25)
				Build.solid(self, Vector3(0.35, 5, 0.35), Transform3D(Basis.IDENTITY, o + Vector3(x, 2.5, z)), Build.THINGS)
	for q: Array in [[8.4, 6.6, 2.7], [14.2, 7.0, 2.2], [9.0, 16.0, 2.5]]:
		s.rod(o + Vector3(q[0], 4.8, q[1]), o + Vector3(q[0], q[2], q[1]), 0.015, Props.STEEL, 4)
		s.box(o + Vector3(q[0], q[2] - 0.1, q[1]), Vector3(0.05, 0.25, 0.05), Props.RUST, Vector2(0.4, 1), Vector3(0, 0, 0.4))
	# The pen.
	for i in 5:
		s.box(o + Vector3(15.1, 0.75, 5.6 + i * 1.0), Vector3(0.12, 1.5, 0.12), Props.WOOD)
		plan.block(o + Vector3(15.1, 0, 5.6 + i * 1.0), 0.45)
	for y: float in [0.4, 0.8, 1.2]:
		s.box(o + Vector3(15.1, y, 7.6), Vector3(0.05, 0.15, 4.4), Props.WOOD.lightened(0.05))
		s.box(o + Vector3(17.6, y, 9.8), Vector3(5.0, 0.15, 0.05), Props.WOOD.lightened(0.05))
	for i in 5:
		plan.block(o + Vector3(15.6 + i, 0, 9.8), 0.45)
	Build.solid(self, Vector3(0.2, 1.5, 4.6), Transform3D(Basis.IDENTITY, o + Vector3(15.1, 0.75, 7.5)), Build.THINGS)
	Build.solid(self, Vector3(5.0, 1.5, 0.2), Transform3D(Basis.IDENTITY, o + Vector3(17.6, 0.75, 9.8)), Build.THINGS)
	s.box(o + Vector3(17.6, 0.05, 7.4), Vector3(4.8, 0.1, 4.6), Color(0.25, 0.17, 0.1))
	for x in range(16, 20):
		for z in range(5, 9):
			var t := plan.tile(o + Vector3(x + 0.5, 0, z + 0.5))
			plan.tiles.set_point_solid(t)
			plan.blocked[t] = true
	s.box(o + Vector3(17.6, 0.25, 9.3), Vector3(3.0, 0.35, 0.5), Props.WOOD.darkened(0.2))
	# Straw on the floor, and drag marks to the pen.
	for i in 60:
		s.box(o + Vector3(s.rand(4.5, 19.5), 0.05, s.rand(5.5, 17.5)), Vector3(s.rand(0.2, 0.7), 0.02, s.rand(0.05, 0.12)), Color(0.72, 0.58, 0.27).darkened(s.rand(0, 0.3)), Vector2.ONE, Vector3(0, s.rand(0, 3), 0))
	for i in 9:
		s.box(o + Vector3(12.0 + i * 0.34, 0.055, 17.0 - i * 0.85), Vector3(0.45, 0.02, 0.8), Color(0.26, 0.06, 0.04), Vector2(0.7, 0.8), Vector3(0, -0.38 + s.rand(-0.1, 0.1), 0))
	_mesh(s)
	for i in 3:
		var h := _put("hog", i, o + Vector3([16.6, 18.4, 17.9][i], 0.08, [7.2, 6.3, 8.4][i]), [0.4, 2.2, -1.3][i], 0.0, [1.0, 1.15, 0.9][i], false)
		hogs.append(h)
	for h: Array in [[4.9, 7.8, 1], [4.8, 9.0, 0], [5.0, 13.4, 1], [18.9, 11.6, 0], [18.8, 16.4, 1], [17.4, 16.6, 1]]:
		_put("hay", h[2], o + Vector3(h[0], 0, h[1]), h[0], 0.7)
	barn_leaf = Node3D.new()
	barn_leaf.position = o + Vector3(14.1, 0, 18.75)
	add_child(barn_leaf)
	var leaf := Shape.new(8)
	for i in 4:
		leaf.box(Vector3(0.25 + i * 0.5, 1.6, 0), Vector3(0.47, 3.1, 0.07), red.darkened(leaf.rand(0, 0.25)))
	for y: float in [0.4, 1.6, 2.8]:
		leaf.box(Vector3(1.0, y, 0.06), Vector3(2.0, 0.18, 0.05), Color(0.72, 0.68, 0.6))
	leaf.box(Vector3(1.0, 1.6, 0.06), Vector3(2.9, 0.18, 0.05), Color(0.72, 0.68, 0.6), Vector2.ONE, Vector3(0, 0, 0.88))
	_mesh(leaf, barn_leaf)
	for q: Vector3 in [Vector3(12, 4.3, 12.6), Vector3(17, 3.9, 8.2)]:
		barn_lights.append(Build.lamp_light(self, o + q, Color(1.0, 0.66, 0.32), 3.0, 11.0))
		var b := Shape.new(9)
		b.rod(Vector3(0, 0.1, 0), Vector3(0, 0.9, 0), 0.012, Props.DARK, 4)
		b.glow = 1.6
		b.rock(Vector3.ZERO, Vector3(0.18, 0.24, 0.18), Color(1.0, 0.8, 0.45))
		_mesh(b).position = o + q + Vector3(0, 0.15, 0)

# --- The mill -------------------------------------------------------------------------------------------------------------------------------------------------------

const MILL := 1.75

func _mill() -> void:
	var o := plan.origin("mill")
	var at := o + Vector3(12, 0, 12)
	var m := _put("windmill", 0, at, 0.0, 0.0, MILL)
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 24.2, -0.7)
	m.add_child(_wheel)
	var w := MeshInstance3D.new()
	w.mesh = Props.get_mesh("mill_wheel")
	_wheel.add_child(w)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := at + Vector3(2.55 * x, 0, 2.55 * z) * MILL
			Build.solid(self, Vector3(0.6, 6, 0.6), Transform3D(Basis.IDENTITY, leg + Vector3(0, 3, 0)), Build.THINGS)
			plan.block(leg, 0.4)
	# A lamp nobody has lit, higher than any wall.
	var s := Shape.new(12)
	s.glow = 2.6
	s.rock(Vector3.ZERO, Vector3(2.2, 2.2, 2.2), Color(1.0, 0.78, 0.4))
	_mesh(s).position = at + Vector3(0, 23.0 * MILL, 0)
	mill_lamp = Build.lamp_light(self, at + Vector3(0, 7.0, 0), Color(1.0, 0.8, 0.48), 1.8, 15.0)
	var t := Shape.new(13)
	t.box(Vector3(0, 0.35, 0), Vector3(2.6, 0.7, 1.0), Props.WOOD.darkened(0.15))
	t.box(Vector3(0, 0.66, 0), Vector3(2.4, 0.1, 0.8), Color(0.12, 0.17, 0.16))
	var trough := _mesh(t)
	trough.position = o + Vector3(18.5, 0, 18.6)
	Build.solid(trough, Vector3(2.6, 0.8, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Build.THINGS)
	for i in 3:
		plan.block(trough.position + Vector3(i - 1.0, 0, 0), 0.5)
	# Three belts on a rail, and room for two more.
	var r := Shape.new(14)
	for x: float in [-1.2, 1.2]:
		r.box(Vector3(x, 0.7, 0), Vector3(0.12, 1.4, 0.12), Props.WOOD)
	r.box(Vector3(0, 1.3, 0), Vector3(2.7, 0.1, 0.1), Props.WOOD)
	for i in 5:
		r.rod(Vector3(-0.9 + i * 0.45, 1.4, -0.08), Vector3(-0.9 + i * 0.45, 1.4, 0.0), 0.02, Props.RUST, 4)
		if i < 3:
			r.box(Vector3(-0.9 + i * 0.45, 0.95, -0.09), Vector3(0.06, 0.85, 0.02), Color(0.3, 0.18, 0.1).lightened(0.06 * i))
			r.box(Vector3(-0.9 + i * 0.45, 0.55, -0.11), Vector3(0.09, 0.09, 0.02), Color(0.75, 0.62, 0.3))
	var rail := _mesh(r)
	rail.position = o + Vector3(19.0, 0, 4.4)
	Build.solid(rail, Vector3(2.7, 1.5, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), Build.THINGS)
	for i in 3:
		plan.block(rail.position + Vector3(i - 1.0, 0, 0), 0.4)
	for b: Array in [[4.6, 5.4], [20.2, 13.2], [3.6, 14.4]]:
		_put("boulder", 1, o + Vector3(b[0] - 1.2, 0, b[1] - 1.8), b[0], 0.8)
	_body(&"dont_know", 4, o + Vector3(20.2, 0, 8.4), 1.2)

# --- The chapel -----------------------------------------------------------------------------------------------------------------------------------------------------------

func _chapel() -> void:
	var o := plan.origin("chapel")
	var at := o + Vector3(4.2, 0, 4.2)
	_put("steeple", 0, at, 0.0, 0.0, 1.35, false)
	Build.solid(self, Vector3(5.7, 24, 5.7), Transform3D(Basis.IDENTITY, at + Vector3(0, 12, 0)))
	plan.block(at, 3.1)
	for i in 5:
		var g := o + Vector3(11.6 + (i % 3) * 2.2, 0, 4.0 + i / 3 * 3.4)
		if i < 4:
			_put("grave", i % 3, g, PI, 0.45)
			Build.label(self, HANDS[i], Transform3D(Basis.IDENTITY, g + Vector3(0, 0.62, 0.17)), 0.17, Color(0.2, 0.19, 0.18))
	var s := Shape.new(15)                                                    # the fifth is dug, and it has been waiting
	var hole := o + Vector3(13.8, 0, 9.4)
	s.box(hole + Vector3(0, 0.03, 0), Vector3(1.1, 0.06, 2.1), Color(0.05, 0.04, 0.04))
	for i in 9:
		s.rock(hole + Vector3(1.0 + s.rand(-0.2, 0.3), 0.12, -0.9 + i * 0.22), Vector3(0.6, s.rand(0.3, 0.6), 0.5), Color(0.27, 0.2, 0.13).darkened(s.rand(0, 0.2)))
	s.rod(hole + Vector3(1.1, 0.2, 0.2), hole + Vector3(1.3, 1.5, 0.1), 0.025, Props.WOOD)
	_mesh(s)
	plan.block(hole, 0.6)
	plan.block(hole + Vector3(0, 0, 0.8), 0.5)
	_put("grave", 1, hole + Vector3(0, 0, -1.5), PI, 0.45)
	Build.label(self, "D. PICKARD", Transform3D(Basis.IDENTITY, hole + Vector3(0, 0.62, -1.33)), 0.13, Color(0.2, 0.19, 0.18))
	var tree := MeshInstance3D.new()
	tree.mesh = Flora.dead_tree(2)
	tree.position = o + Vector3(3.2, 0, 13.6)
	add_child(tree)
	plan.block(tree.position, 0.4)
	Build.solid(self, Vector3(0.6, 6, 0.6), Transform3D(Basis.IDENTITY, tree.position + Vector3(0, 3, 0)), Build.THINGS)
	var c := o + Vector3(6.2, 0, 15.1)
	cellar = _put("cellar", 0, c, 0.0, 0.9)
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-0.8, 0.0, 1.0]:
			plan.block(c + Vector3(x, 0, z), 0.65)
	Build.label(self, "FREIGHT  >", Transform3D(Basis(Vector3.UP, PI), c + Vector3(0, 0.55, 0.96)), 0.26, Color(0.25, 0.23, 0.2))
	Thing.make(self, c + Vector3(0, 0, -0.9), "Down the storm cellar", "cellar", [], 0.8, 2.4).mark = 0.7
	_body(&"dummy", 3, plan.meals[0] + Vector3(0.2, 0, -0.9), 1.4)
	_body(&"dummy", 9, plan.meals[1] + Vector3(-0.1, 0, -0.9), 0.4)

# --- Where they slept, the other times -------------------------------------------------------------------------------------------------------------------------------------

func _camp() -> void:
	var o := plan.origin("camp")
	_put("tarp", 0, o + Vector3(2.9, 0, 3.2), PI * 0.75, 0.0, 0.85, false)
	for i in 3:
		_put("bedroll", i, o + Vector3(3.0 + i * 1.15, 0.02, 2.6 - (i % 2) * 0.3 + i * 0.2), 0.3 * i - 0.2, 0.0, 1.0, false)
	_put("campfire", 0, o + Vector3(8.4, 0, 8.6), 0.0, 0.6)
	_put("bag", 0, o + Vector3(8.6, 0, 3.8), 1.0, 0.0, 1.0, false)


func _night() -> void:
	var o := plan.origin("night")
	_put("shelf", 1, o + Vector3(2.4, 0, 1.4), PI, 0.5)
	_put("shelf", 2, o + Vector3(9.4, 0, 1.4), PI, 0.5)
	_put("bedroll", 1, o + Vector3(1.8, 0.02, 5.2), 0.1, 0.0, 1.0, false)
	_put("bedroll", 0, o + Vector3(3.1, 0.02, 5.6), -0.2, 0.0, 1.0, false)
	_put("post_cross", 1, o + Vector3(9.6, 0, 6.0), PI / 2, 0.35)               # white suit, pink shirt
	Build.label(self, "TRY 40", Transform3D(Basis(Vector3.UP, -PI / 2), o + Vector3(9.4, 1.9, 6.0)), 0.2)
	var s := Shape.new(17)
	s.glow = 0.3
	for i in 40:                                                               # on the floor, in rows of ten
		s.box(o + Vector3(4.6 + (i % 10) * 0.28, 0.1, 6.2 + i / 10 * 0.55), Vector3(0.05, 0.02, 0.4), Color(0.95, 0.92, 0.82), Vector2.ONE, Vector3(0, s.rand(-0.12, 0.12), 0))
	_mesh(s)
	# On the ground outside: somebody knew. It's his handwriting.
	var e: int = plan.extra.night
	var a := plan.ends(e)
	var out := plan.middle(a.x if plan.room_of(a.x) < 0 else a.y) - plan.edge_at(e)
	Build.label(self, "COME BACK WHEN IT'S DARK.  R.", Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, -PI / 2), plan.edge_at(e) + out.normalized() * 1.15 + Vector3(0, 0.07, 0)), 0.26, Color(0.95, 0.92, 0.82))
	night_glow = Build.lamp_light(self, o + Vector3(6, 2.4, 5), Color(0.55, 0.75, 1.0), 2.6, 9.0)


## Two cranks, twelve steps apart, and a door that wants them both.
func _silo() -> void:
	var o := plan.origin("silo")
	var e: int = plan.extra.silo
	var xf := maze._edge_xf(e)
	var a := plan.ends(e)
	var out_cell := a.x if plan.room_of(a.x) < 0 else a.y
	var out_way := (plan.middle(out_cell) - plan.edge_at(e)).normalized()
	var face := signf((xf.basis.inverse() * out_way).z)
	silo_door = Node3D.new()
	silo_door.transform = xf
	add_child(silo_door)
	var s := Shape.new(18)
	for i in 6:
		s.box(Vector3(0, 1.0 + i * 2.0, 0), Vector3(6, 1.96, 0.9), TIN.darkened(s.rand(0, 0.15)))
	for z: float in [-1.0, 1.0]:
		for i in 11:
			s.box(Vector3(-2.5 + i * 0.5, 2.2, 0.48 * z), Vector3(0.12, 4.4, 0.08), TIN.lightened(0.1))
		s.box(Vector3(0, 4.5, 0.5 * z), Vector3(5.6, 0.4, 0.2), Color(0.75, 0.55, 0.15))
	_mesh(s, silo_door)
	Build.label(silo_door, "PICKARD GRAIN", Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI), Vector3(0, 5.3, 0.52 * face)), 0.55)
	Build.label(silo_door, "TAKES TWO TO OPEN.  D.P.", Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI), Vector3(0, 1.6, 0.56 * face)), 0.24, Color(0.95, 0.8, 0.4))
	maze._bodies[e] = Build.solid(self, Vector3(6, 12, 1.2), xf.translated_local(Vector3(0, 6, 0)))
	# One crank on each side of the door, as far apart as the corridor cell lets them be.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var at := plan.edge_at(e) + out_way * 0.95 + xf.basis.x * 1.75 * side
		var n := Node3D.new()
		n.position = at + Vector3(0, 1.15, 0)
		n.rotation.y = atan2(-out_way.x, -out_way.z)
		add_child(n)
		Build.prop(n, "crank", 0, Vector3.ZERO, 0.0, 1.0, false)
		var turn := n.get_child(0) as Node3D
		cranks.append(turn)
		crank_things.append(Thing.make(self, at + out_way * 0.2, "Turn the crank", "crank", [i], 1.0, 1.7))
		crank_things[i].mark = 1.15
	Build.lamp_light(self, plan.edge_at(e) + out_way * 1.6 + Vector3(0, 4.2, 0), Color(1.0, 0.75, 0.35), 1.8, 8.0)
	var at := o + Vector3(6, 0, 5.4)
	_put("silo", 0, at, PI, 0.0, 1.5 * 0.62, false).scale = Vector3(0.62, 1.5, 0.62)
	Build.solid(self, Vector3(3.2, 24, 3.2), Transform3D(Basis.IDENTITY, at + Vector3(0, 12, 0)))
	plan.block(at, 1.7)
	Build.lamp_light(self, o + Vector3(6, 3.5, 9.4), Color(1.0, 0.75, 0.4), 2.2, 9.0)
	knife_at = o + Vector3(2.4, 0, 4.0)

var knife_at := Vector3.ZERO


## Behind a fence right by the way into the corn: the first one asleep that anybody meets, and it can't get at them.
func _pen() -> void:
	var o := plan.origin("field")
	var s := Shape.new(19)
	for side: Array in [[17.4, 23.4, 17.4, 28.4], [21.4, 23.4, 21.4, 28.4], [17.4, 23.4, 21.4, 23.4], [17.4, 28.4, 21.4, 28.4]]:
		var a := o + Vector3(side[0], 0, side[1])
		var b := o + Vector3(side[2], 0, side[3])
		var n := int(a.distance_to(b))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			s.box(p + Vector3(0, 0.75, 0), Vector3(0.13, 1.5, 0.13), Props.WOOD.darkened(s.rand(0, 0.2)), Vector2.ONE, Vector3(s.rand(-0.05, 0.05), 0, s.rand(-0.05, 0.05)))
			plan.block(p, 0.4)
		var size := (b - a).abs()
		for y: float in [0.45, 0.85, 1.25]:
			s.box((a + b) * 0.5 + Vector3(0, y, 0), Vector3(maxf(size.x, 0.06), 0.13, maxf(size.z, 0.06)), Props.WOOD.lightened(0.08))
		Build.solid(self, Vector3(maxf(size.x, 0.25), 1.5, maxf(size.z, 0.25)), Transform3D(Basis.IDENTITY, (a + b) * 0.5 + Vector3(0, 0.75, 0)), Build.THINGS)
	_mesh(s)

# --- Paper and chalk ---------------------------------------------------------------------------------------------------------------------------------------------------------------

func _papers() -> void:
	for i in plan.pages.size():
		var p := plan.pages[i]
		var t := Thing.make(self, p.at + Vector3(0, 0.05, 0), "Pick up the page", "page", [i], 0.0, 1.9)
		t.mark = 0.25
		t.model(Props.get_mesh("page", i % 3), Transform3D(Basis(Vector3.UP, p.yaw).scaled(Vector3.ONE * 1.25), Vector3.ZERO))
		page_things.append(t)
	for i in plan.lies.size():
		var l := plan.lies[i]
		var t := Thing.make(self, l.at, "Read Scrappy's mark", "lie", [i, false], 0.0, 2.2)
		t.mark = 1.5
		t.model(Props.get_mesh("chalk_lie"), Transform3D(Basis(Vector3.UP, l.yaw), Vector3.ZERO))
		lie_things.append(t)
	fall_thing = Thing.make(self, plan.fall.at, "Look at what's left here", "fall", [], 0.4, 2.2)
	fall_thing.mark = 0.4
	fall_thing.model(Props.get_mesh("bag"), Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.3, 0, 0.2)))
	fall_thing.model(Props.get_mesh("bedroll", 1), Transform3D(Basis(Vector3.UP, plan.fall.yaw), Vector3(-0.3, 0.02, 0)))
	fall_thing.visible = false
	fall_thing.enabled = false
	knife_thing = Thing.make(self, knife_at, "Take the corn knife", "knife", [], 0.5, 2.0)
	knife_thing.mark = 1.1
	Build.prop(knife_thing, "post", 1, Vector3.ZERO, 0.0, 1.0, false)
	knife_thing.model(Props.get_mesh("corn_knife"), Transform3D(Basis.from_euler(Vector3(0, 1.2, PI / 2)), Vector3(0, 1.12, 0)))
	plan.block(knife_at, 0.3)

# --- What moves by itself, for the eyes only --------------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_wheel.rotation.z += delta * 0.42
	for i in sheets.size():
		sheets[i].rotation.z = sin(_t * 0.9 + i * 0.8) * 0.16 + sin(_t * 2.3 + i) * 0.05
	barn_leaf.rotation.y = 1.9 + sin(_t * 0.55) * 0.22 + sin(_t * 1.3) * 0.08
	rocker.rotation.x = sin(_t * 1.7) * 0.11
	for i in hogs.size():
		hogs[i].position.y = 0.08 + absf(sin(_t * (0.9 + i * 0.13) + i)) * 0.012
