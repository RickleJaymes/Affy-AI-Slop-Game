## A zone in the world: turns a MazePlan into walls, floor, plants and things, and moves the walls when the maze shifts.
## Everything repeated is drawn as instances per block of cells.
class_name Maze
extends Node3D

const BLOCK := 5                      ## cells per side of a block
const MOVE := 4.5                     ## seconds a wall takes

signal moved                          ## the shift is over

var plan: MazePlan
var look: Dictionary
var gate_thing: Thing
var vault_thing: Thing
var hour_thing: Thing
var puzzles: Array[Puzzle] = []
var lanterns: Array[Dictionary] = []  ## {at, thing, model, light}
var pickups := {}                     ## loot index -> Thing
var note_things: Array[Thing] = []
var _parts := {}                      ## edge -> [[MultiMesh, index, Transform3D], ...]
var _bodies := {}
var _shades := {}
var _moving: Array[Array] = []        ## [edge, up, t]
var site: Site                        ## what is put there by hand; null in zones that have nothing yet
var rows: Places                      ## the same, in The Rows
var _wheel: MeshInstance3D
var street_lamps: Array = []          ## [at, light, model] of those that work
var _vault_door: Node3D
var _vault_lights: Array[MeshInstance3D] = []


func build(p: MazePlan) -> void:
	plan = p
	look = Looks.ALL[p.zone]
	Looks.light(self, look)
	var wide := p.size * MazePlan.C
	if not look.has("roof"):
		Looks.horizon(self, look, Vector3(wide * 0.5, 0, wide * 0.5), wide * 0.7)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = Looks.ground(p.zone, wide, wide, p.rng.seed, (func(at: Vector3) -> int: return p.parts[p.cell_at(at)]) if not p.parts.is_empty() else Callable())
	add_child(floor_node)
	Build.solid(self, Vector3(wide + 40, 2, wide + 40), Transform3D(Basis.IDENTITY, Vector3(wide * 0.5, -1, wide * 0.5)))
	_outer_walls()
	_inner_walls()
	_posts()
	_rooms()
	if plan.zone in MazePlan.BY_HAND:
		site = [Places, Depot, Street][plan.zone].new()
		rows = site as Places
		add_child(site)
		site.build(self)
	_corners()
	_plants()
	_contents()
	if look.has("water"):
		_water()
	if look.has("roof"):
		_roof()
	for i in 2 if plan.parts.is_empty() else 0:                # zones made by hand mix their own (mood.gd)
		Sound.loop(look["loop" if i == 0 else "loop2"], self, -9.0 if i == 0 else -15.0)


func _outer_walls() -> void:
	var n := plan.size
	var at := []
	for i in n:
		for side in 4:
			var along := (i + 0.5) * MazePlan.C
			var far := n * MazePlan.C + 0.45
			var gate := side == 2 and i == n / 2
			var pos: Vector3 = [Vector3(along, 0, -0.45), Vector3(far, 0, along), Vector3(along, 0, far), Vector3(-0.45, 0, along)][side]
			if gate:
				_gate(pos)
				continue
			at.append(Transform3D(Basis(Vector3.UP, side * -PI / 2), pos))
	Build.many(self, Looks.outer(plan.zone), at)
	var wide := n * MazePlan.C
	for side in 4:
		var c: Vector3 = [Vector3(wide * 0.5, 15, -0.45), Vector3(wide + 0.45, 15, wide * 0.5), Vector3(wide * 0.5, 15, wide + 0.45), Vector3(-0.45, 15, wide * 0.5)][side]
		Build.solid(self, Vector3(wide + 4, 40, 1.8), Transform3D(Basis(Vector3.UP, side * PI / 2), c))


func _gate(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = gate_mesh(plan.zone)
	m.transform = Transform3D(Basis.IDENTITY, at)
	add_child(m)
	gate_thing = Thing.make(self, at + Vector3(0, 0, -1.2), "Leave through the gate", "gate", [], 0.8, 3.4)
	Build.lamp_light(self, at + Vector3(0, 5.4, -1.6), Color(1.0, 0.8, 0.5), 2.5, 11.0)


static func gate_mesh(zone: int) -> ArrayMesh:            ## seen from -Z, 6 m wide
	var s := Shape.new(zone + 40)
	var tall := Looks.OUTER if zone != 3 else 9.0
	var c := Color(0.48, 0.46, 0.43)
	s.box(Vector3(0, (tall + 6.4) * 0.5, 0), Vector3(6, tall - 6.4, 1.6), c)
	for x: float in [-2.75, 2.75]:
		s.box(Vector3(x, 3.4, 0), Vector3(0.7, 6.8, 2.4), c.darkened(0.2))
	s.box(Vector3(0, 6.7, 0), Vector3(6.2, 0.8, 2.4), c.darkened(0.2))
	for x: float in [-1.22, 1.22]:
		s.box(Vector3(x, 3.1, -0.2), Vector3(2.38, 6.2, 0.35), Props.STEEL.darkened(0.25))
		for y: float in [0.8, 2.3, 3.8, 5.3]:
			s.box(Vector3(x, y, -0.42), Vector3(2.3, 0.22, 0.14), Props.STEEL)
		s.box(Vector3(x * 0.25, 2.6, -0.5), Vector3(0.12, 1.1, 0.16), Color(0.8, 0.6, 0.15))
		for i in 5:
			s.box(Vector3(x - 0.95 + i * 0.47, 0.25, -0.41), Vector3(0.2, 0.42, 0.06), Color(0.85, 0.65, 0.12), Vector2.ONE, Vector3(0, 0, 0.6))
	return s.commit()


func _edge_xf(e: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2 if e % 2 == 0 else 0.0), plan.edge_at(e))


func _inner_walls() -> void:
	var lists := {}                      # [block, variant] -> edges
	var tall: float = look.tall
	for e in plan.open.size():
		if not plan.is_inner(e) or (plan.fixed[e] and plan.open[e]) or e == plan.vault_edge or e in ["silo", "bay", "arcade", "store"].map(func(x: String) -> int: return plan.extra.get(x, -1)):
			continue
		var c := plan.xy(e / 2) / BLOCK
		lists.get_or_add([c, variant(e)], []).append(e)
	for key: Array in lists:
		var edges: Array = lists[key]
		var at := edges.map(func(e: int) -> Transform3D:
			var turn := Basis(Vector3.UP, PI * (hash(e * 7) % 2))
			return _edge_xf(e) * Transform3D(turn, Vector3.ZERO))
		var node := Build.many(self, Looks.wall(plan.zone, key[1]), at)
		for i in edges.size():
			_parts.get_or_add(edges[i], []).append([node.multimesh, i, at[i]])
	var ivy: Array = look.ivy
	if not ivy.is_empty():
		var hang := {}
		var share: float = look.get("ivy_share", 0.75)
		var r := RandomNumberGenerator.new()
		r.seed = plan.rng.seed
		for e: int in _parts:
			if not plan.parts.is_empty() and part_of(e) in [2, 4] and r.randf() < 0.8:      # little grows on the barn, less out the back
				continue
			for side: float in [-1.0, 1.0]:
				for i in 2:
					if r.randf() < share:
						var y := r.randf_range(0.45, 1.0) * tall + 0.1
						var xf := _edge_xf(e) * Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI).scaled(Vector3(r.randf_range(0.9, 1.5), r.randf_range(0.8, 1.6), 1.2)), Vector3(r.randf_range(-1.8, 1.8), y, 0.66 * side))
						hang.get_or_add([plan.xy(e / 2) / BLOCK, r.randi() % 2], []).append([e, xf])
		for key: Array in hang:
			var list: Array = hang[key]
			var node := Build.many(self, Flora.ivy(key[1] + 1, ivy), list.map(func(p: Array) -> Transform3D: return p[1]), 60.0, false)
			for i in list.size():
				_parts[list[i][0]].append([node.multimesh, i, list[i][1]])
	for e: int in _parts:
		_bodies[e] = Build.solid(self, Vector3(MazePlan.C, tall, Looks.THICK), _edge_xf(e).translated_local(Vector3(0, tall * 0.5, 0)))
		var o := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = Vector3(MazePlan.C - 0.2, tall - 0.4, Looks.THICK - 0.4)
		o.occluder = box
		o.transform = _edge_xf(e).translated_local(Vector3(0, tall * 0.5, 0))
		add_child(o)
		_shades[e] = o
		if plan.open[e]:
			_place(e, 0.0)
			_block(e, false)


## Which of its zone's walls stands there.
func variant(e: int) -> int:
	if plan.parts.is_empty():
		return hash([plan.rng.seed, e]) % Looks.VARIANTS
	var walls: Array = Looks.parts(plan.zone)[part_of(e)].walls
	return walls[hash([plan.rng.seed, e]) % walls.size()]


func part_of(e: int) -> int:
	return plan.parts[plan.ends(e)[hash(e) % 2]]


## 1 = standing, 0 = gone into the ground.
func _place(e: int, up: float) -> void:
	for part: Array in _parts.get(e, []):
		var xf: Transform3D = part[2]
		if up <= 0.0:
			xf = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), xf.origin + Vector3(0, -3, 0))
		else:
			xf.origin.y -= (1.0 - up) * (look.tall + 0.4)
		(part[0] as MultiMesh).set_instance_transform(part[1], xf)


func _block(e: int, on: bool) -> void:
	(_bodies[e] as StaticBody3D).collision_layer = Build.WALLS if on else 0
	if _shades.has(e):
		(_shades[e] as Node3D).visible = on


func _posts() -> void:
	var lists := {}
	var bodies := StaticBody3D.new()
	bodies.collision_layer = Build.WALLS
	bodies.collision_mask = 0
	add_child(bodies)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, look.tall, 1.5)
	for y in range(1, plan.size):
		for x in range(1, plan.size):
			if plan.has_post(x, y):
				var at := Vector3(x, 0, y) * MazePlan.C
				lists.get_or_add(Vector2i(x, y) / BLOCK, []).append(Transform3D(Basis(Vector3.UP, (hash(x * 31 + y) % 4) * PI / 2), at))
				var c := CollisionShape3D.new()
				c.shape = shape
				c.position = at + Vector3(0, look.tall * 0.5, 0)
				bodies.add_child(c)
	for key: Vector2i in lists:
		Build.many(self, Looks.pillar(plan.zone), lists[key])

# --- Rooms ------------------------------------------------------------------------------------------------------------------

func _rooms() -> void:
	var tall_ones: Array = look.landmarks.duplicate()
	for r in plan.rooms:
		var at := plan.room_middle(r)
		match r.kind:
			"puzzle":
				var p := Puzzle.new()
				p.position = at
				add_child(p)
				p.setup(r.puzzle, plan.riddles[r.puzzle], plan)
				puzzles.append(p)
				var free := _quiet_corner(r)
				if not tall_ones.is_empty() and free != Vector3.ZERO:
					var name := (tall_ones.pop_front() as String).split("/")
					var spot := at + free * 5.6
					var s := 1.0 if name[0] != "tower" else 1.6
					var m := Build.prop(self, name[0], int(name[1]) if name.size() > 1 else 0, spot, 0.0, s, false)
					var foot := {"silo": 2.8, "steeple": 2.2, "clock_tower": 2.3, "crane": 1.2, "water_tower": 3.6, "windmill": 2.8, "mast": 1.3, "taco_sign": 0.5, "tower": 2.2}[name[0]] as float
					if name[0] in ["windmill", "water_tower", "tower"]:       # one can walk between the legs
						for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
							var leg := spot + Vector3(q.x, 0, q.y) * (foot - 0.2) * (0.72 if name[0] == "water_tower" else 1.0)
							Build.solid(self, Vector3(0.4, 6, 0.4), Transform3D(Basis.IDENTITY, leg + Vector3(0, 3, 0)), Build.THINGS)
							plan.block(leg, 0.3)
					else:
						Build.solid(self, Vector3(foot * 2, 22, foot * 2) * Vector3(0.95, 1, 0.95), Transform3D(Basis.IDENTITY, spot + Vector3(0, 11, 0)))
						plan.block(spot, foot + 0.2)
					if name[0] == "windmill":
						_wheel = MeshInstance3D.new()
						_wheel.mesh = Props.get_mesh("mill_wheel")
						_wheel.position = Vector3(0, 24.2, -0.7)
						m.add_child(_wheel)
			"lantern":
				if r.get("place", "") in ["house", "office", "bar"]:        # by the bed, under a roof
					_lantern(plan.origin(r.place) + Vector3(15.5, 0, 9.5), lanterns.size(), false)
				else:
					_lantern(at, lanterns.size())
			"vault":
				_vault(at)


## A corner of a room with no way in or out next to it, the far ones first; ZERO when there is none.
func _quiet_corner(r: Dictionary) -> Vector3:
	for d: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		var c := plan.cell_at(plan.room_middle(r) + d * 5.6)
		var way_out := false
		for m in plan.neighbours(c):
			way_out = way_out or plan.room_of(m) != plan.room_of(c) and plan.open[plan.edge(c, m)] == 1
		if not way_out:
			return d
	return Vector3.ZERO


func _lantern(at: Vector3, i: int, bench := true) -> void:
	var t := Thing.make(self, at, "Light lantern", "lantern", [i], 0.7, 2.4)
	t.mark = 1.7
	var m := t.model(Props.get_mesh("lantern", 0), Transform3D(Basis(Vector3.UP, i * 1.3), Vector3.ZERO))
	Build.solid(self, Vector3(0.3, 2.2, 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0, 1.1, 0)), Build.THINGS)
	plan.block(at, 0.4)
	plan.block(at, 0.3)
	if bench:
		Build.prop(self, "bench_seat", 0, at + Vector3(0, 0, 3.2), 0.0)
		plan.block(at + Vector3(0, 0, 3.2), 0.8)
	var l := Build.lamp_light(self, at + Vector3(0, 2.3, 0), Color(1.0, 0.72, 0.36), 3.2, 11.0)
	l.visible = false
	lanterns.append({"at": at + (Vector3(0, 0, 1.4) if bench else Vector3(-2.2, 0, -0.6)), "thing": t, "model": m, "light": l})


func light_lantern(i: int) -> void:
	var l := lanterns[i]
	(l.thing as Thing).enabled = false
	(l.model as MeshInstance3D).mesh = Props.get_mesh("lantern", 1)
	(l.light as Light3D).visible = true


func _vault(at: Vector3) -> void:
	var e := plan.vault_edge
	_vault_door = Node3D.new()
	_vault_door.transform = _edge_xf(e)
	add_child(_vault_door)
	var inner := plan.ends(e)
	var out_cell := inner.x if not plan._is_vault(inner.x) else inner.y
	var out_way := (plan.middle(out_cell) - plan.edge_at(e)).normalized()
	var facing := (_vault_door.transform.basis.inverse() * out_way).z
	var s := Shape.new(77)
	var c := Props.STEEL.darkened(0.3)
	s.box(Vector3(0, look.tall * 0.5, 0), Vector3(6, look.tall, 1.1), c)
	for z: float in [-1.0, 1.0]:
		s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 2.6, 0.58 * z))
		s.disc(Vector3.ZERO, 2.1, 0.25, Props.STEEL, 16)
		s.disc(Vector3.ZERO, 1.7, 0.35, c, 16)
		s.at = Transform3D.IDENTITY
		for i in 8:
			var a := TAU * i / 8
			s.box(Vector3(cos(a) * 1.9, 2.6 + sin(a) * 1.9, 0.74 * z), Vector3(0.22, 0.22, 0.12), Color(0.75, 0.55, 0.2))
		for x: float in [-2.7, 2.7]:
			s.box(Vector3(x, look.tall * 0.5, 0.6 * z), Vector3(0.35, look.tall, 0.2), Color(0.75, 0.55, 0.15))
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	_vault_door.add_child(m)
	for i in 3:
		var p := MeshInstance3D.new()
		p.mesh = Props.get_mesh("piece", i)
		p.transform = Transform3D(Basis(Vector3.UP, 0.0 if facing > 0 else PI).scaled(Vector3.ONE * 3.0), Vector3(0, 2.6, 0.85 * facing))
		p.visible = false
		_vault_door.add_child(p)
		_vault_lights.append(p)
	_bodies[e] = Build.solid(self, Vector3(6, look.tall, 1.2), _edge_xf(e).translated_local(Vector3(0, look.tall * 0.5, 0)))
	vault_thing = Thing.make(self, plan.edge_at(e) + out_way * 0.9 + Vector3(0, 0, 0), "", "vault", [], 1.2, 2.8)
	Build.lamp_light(self, plan.edge_at(e) + out_way * 2.0 + Vector3(0, 5, 0), Color(1.0, 0.75, 0.35), 2.6, 10.0)
	# Inside: the hour.
	Build.prop(self, "pedestal", 1, at, 0.0)
	plan.block(at, 0.6)
	hour_thing = Thing.make(self, at, "Grab the clock", "hour", [], 1.0, 2.6)
	var h := hour_thing.model(Props.get_mesh("hour", mini(plan.zone, 3)), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.3), Vector3(0, 1.45, 0)))
	h.set_meta("spin", true)
	Build.lamp_light(hour_thing, Vector3(0, 2.2, 0), [Color(1.0, 0.7, 0.3), Color(1.0, 0.45, 0.35), Color(0.8, 0.88, 1.0), Color(0.4, 0.9, 0.95), Color(1.0, 0.3, 0.2)][plan.zone], 4.0, 9.0)
	hour_thing.enabled = false


## Which pieces are in the vault door.
func show_pieces(solved: Array) -> void:
	for i in 3:
		_vault_lights[i].visible = solved[i]
	var n := solved.count(true)
	vault_thing.prompt = "Open the vault" if n == 3 else "Vault locked"
	vault_thing.hold = 1.2 if n == 3 else 0.0


func open_vault(at_once := false) -> void:
	plan.set_vault(true)
	vault_thing.enabled = false
	hour_thing.enabled = true
	(_bodies[plan.vault_edge] as StaticBody3D).collision_layer = 0
	if at_once:
		_vault_door.visible = false
		return
	Sound.at("gate_open", _vault_door.position + Vector3(0, 2, 0), 4.0, 12.0)
	var t := create_tween()
	t.tween_property(_vault_door, "position:y", -look.tall - 0.6, 5.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_vault_door.hide)

# --- What stands and grows ------------------------------------------------------------------------------------------------------

func _corners() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = plan.rng.seed + 5
	var lamp_every := 7
	var count := 0
	var corn := {}
	var lots := {}                            # [name, k, block] -> transforms
	for c in plan.size * plan.size:
		var room := plan.room_of(c)
		if room >= 0 and (plan.rooms[room].kind == "vault" or plan.rooms[room].get("place", "") != ""):
			continue
		if plan.extra.values().any(func(e: int) -> bool: return c in [plan.ends(e).x, plan.ends(e).y]):
			continue                                                # a wall will open here, or a harvester come through
		if c in plan.tunnels or plan.boxes.any(func(b: Dictionary) -> bool: return b.cell == c):
			continue
		count += 1
		var part: Dictionary = Looks.parts(plan.zone)[plan.parts[c]] if not plan.parts.is_empty() else look
		if look.has("lamps") and (count + plan.zone) % lamp_every == 0:
			var spot := plan.corner(c, 1.95)
			if not spot.is_empty():
				var works := r.randf() < 0.72
				if look.has("roof"):
					_cage_lamp(spot.at, works)
				else:
					var post := Build.prop(self, "lamp", 0 if works else 1, spot.at, spot.yaw, 1.0, false)
					Build.solid(self, Vector3(0.25, 5, 0.25), Transform3D(Basis.IDENTITY, spot.at + Vector3(0, 2.5, 0)), Build.THINGS)
					plan.block(spot.at, 0.3)
					if works:
						street_lamps.append([spot.at, null, post])
				if works:
					var light := Build.lamp_light(self, spot.at + Basis(Vector3.UP, spot.yaw) * Vector3(0, 4.3, -1.0), look.lamps, 2.6, 9.5)
					if not look.has("roof"):
						street_lamps.back()[1] = light
		if room >= 0 and plan.rooms[room].kind == "puzzle":        # a clear view of the puzzle
			var off: Vector3 = plan.middle(c) - plan.room_middle(plan.rooms[room])
			if absf(off.x) < 1.0 or absf(off.z) < 1.0:
				continue
		elif r.randf() < part.trees:
			var spot := plan.corner(c, 1.9)
			if not spot.is_empty():
				var tree := MeshInstance3D.new()
				tree.mesh = Flora.dead_tree(r.randi() % 3) if part.has("dead_trees") else _pine(r.randi() % 5)
				tree.transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.9, 1.25)), spot.at)
				add_child(tree)
				Build.solid(self, Vector3(0.5, 6, 0.5), Transform3D(Basis.IDENTITY, spot.at + Vector3(0, 3, 0)), Build.THINGS)
				plan.block(spot.at, 0.3)
		var tries := 1 if room < 0 else 1
		for i in tries:
			if r.randf() > 0.62:
				continue
			var kind: Array = part.corners[r.randi() % part.corners.size()]
			var spot := plan.corner(c, 1.8)
			if spot.is_empty():
				continue
			var at: Vector3 = spot.at
			var block := plan.xy(c) / BLOCK
			var yaw: float = spot.yaw + r.randf_range(-0.4, 0.4)
			if kind[0] in ["CORN", "BUSH"]:
				var n := 5 if kind[0] == "CORN" else 1
				for k in n:
					var p := at + Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(-0.6, 0.6)) * (1.0 if n > 1 else 0.3)
					corn.get_or_add([kind[0], r.randi() % 2, block], []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.15)), p))
				continue
			var k: int = r.randi() % int(kind[1])
			var mesh := Props.get_mesh(kind[0], k)
			var box := mesh.get_aabb()
			lots.get_or_add([kind[0], k, block], []).append(Transform3D(Basis(Vector3.UP, yaw), at))
			if box.size.y > 0.5:
				var rad := minf(maxf(box.size.x, box.size.z) * 0.5, 1.0)
				Build.solid(self, Vector3(box.size.x, box.size.y, box.size.z) * 0.86, Transform3D(Basis(Vector3.UP, yaw), at + Basis(Vector3.UP, yaw) * box.get_center()), Build.THINGS)
				plan.block(at, rad * 0.95)
	for key: Array in lots:
		Build.many(self, Props.get_mesh(key[0], key[1]), lots[key], 70.0)
	for key: Array in corn:
		var mesh := Flora.corn(key[1] + 1) if key[0] == "CORN" else Flora.bush(key[1] + 1, look.ivy, 0.8)
		Build.many(self, mesh, corn[key], 55.0, true)


static var _pines := {}

static func _pine(k: int) -> ArrayMesh:
	if not _pines.has(k):
		_pines[k] = Flora.pine(k + 1, k % 3 == 2, 4.6)
	return _pines[k]


func _cage_lamp(at: Vector3, works: bool) -> void:
	var s := Shape.new(3)
	s.rod(Vector3(0, 9, 0), Vector3(0, 4.4, 0), 0.03, Props.DARK)
	s.loft([[Vector3(0, 3.95, 0), 0.24, 0.24, Props.DARK], [Vector3(0, 4.4, 0), 0.07, 0.07, Props.DARK]], 7)
	s.glow = 2.0 if works else 0.0
	s.rock(Vector3(0, 3.92, 0), Vector3(0.24, 0.24, 0.24), look.lamps)
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	m.position = at.lerp(plan.middle(plan.cell_at(at)), 0.5) * Vector3(1, 0, 1)
	add_child(m)


func _plants() -> void:
	var count := int(look.grass_count * Display.grass())
	if count <= 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = plan.rng.seed + 9
	var lists := {}
	for c in plan.size * plan.size:
		var in_room := plan.room_of(c) >= 0
		var mid := plan.middle(c)
		for i in int(count * (Looks.parts(plan.zone)[plan.parts[c]].grass if not plan.parts.is_empty() else 1.0)):
			var p := Vector2(r.randf_range(-2.4, 2.4), r.randf_range(-2.4, 2.4))
			if not in_room and i % 5 != 0:                  # mostly along the walls; the middle is trodden down
				var way := r.randi() % 4
				var d := 2.45 - absf(r.randfn(0.0, 0.55))
				p = [Vector2(d, p.y), Vector2(-d, p.y), Vector2(p.x, d), Vector2(p.x, -d)][way]
			if plan.indoors.has(plan.tile(mid + Vector3(p.x, 0, p.y))) or plan.corn.has(plan.tile(mid + Vector3(p.x, 0, p.y))):
				continue
			lists.get_or_add([plan.xy(c) / BLOCK, r.randi() % 3], []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.35)), mid + Vector3(p.x, -0.02, p.y)))
	for key: Array in lists:
		Build.many(self, Flora.grass(key[1] + 1, look.grass, [0.35, 0.5, 0.7][key[1]]), lists[key], 45.0, false)


func _water() -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	var wide := plan.size * MazePlan.C
	plane.size = Vector2(wide, wide)
	plane.subdivide_width = 60
	plane.subdivide_depth = 60
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/art/water.gdshader")
	plane.material = mat
	m.mesh = plane
	m.position = Vector3(wide * 0.5, look.water, wide * 0.5)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Slabs overhead; some are missing, and that is where the moon comes in.
func _roof() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = plan.rng.seed + 3
	var at := []
	var shafts := []
	for c in plan.size * plan.size:
		var room := plan.room_of(c)
		var hole := r.randf() < (0.13 if room < 0 else 0.22)
		if hole:
			shafts.append(Transform3D(Basis(Vector3.UP, 0.4), plan.middle(c)))
		else:
			at.append(Transform3D(Basis(Vector3.UP, (r.randi() % 4) * PI / 2), plan.middle(c) + Vector3(0, look.tall, 0)))
	var s := Shape.new(61)
	s.shade = 0.05
	var c := Color(0.28, 0.33, 0.31)
	s.box(Vector3(0, 0.3, 0), Vector3(6, 0.6, 6), c)
	for x: float in [-1.8, 1.8]:
		s.box(Vector3(x, -0.12, 0), Vector3(0.4, 0.34, 6), c.darkened(0.2))
	Build.many(self, s.commit(), at)
	Build.solid(self, Vector3(plan.size * 6.0, 1, plan.size * 6.0), Transform3D(Basis.IDENTITY, Vector3(plan.size * 3.0, look.tall + 0.5, plan.size * 3.0)))
	# A pale shaft of light under each hole.
	var cone := CylinderMesh.new()
	cone.top_radius = 1.9
	cone.bottom_radius = 2.4
	cone.height = look.tall
	cone.radial_segments = 8
	cone.cap_top = false
	cone.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.6, 0.85, 0.95, 0.045)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	mat.disable_fog = true
	cone.material = mat
	Build.many(self, cone, shafts.map(func(x: Transform3D) -> Transform3D: return x.translated(Vector3(0, look.tall * 0.5, 0))), 40.0, false)
	for x: Transform3D in shafts:
		Build.lamp_light(self, x.origin + Vector3(0, 3.5, 0), Color(0.6, 0.85, 1.0), 1.5, 7.5)

# --- Things to find ----------------------------------------------------------------------------------------------------------------

const LOOT := {"scrap": ["scrap", 1.25, true], "bandage": ["bandage", 1.2, true], "bottle": ["bottle", 1.4, true], "ammo": ["ammo", 1.2, true], "chest": ["chest", 1.0, false], "mark": ["", 1.0, false]}

func _contents() -> void:
	for i in plan.notes.size():
		var n := plan.notes[i]
		var t := Thing.make(self, n.at, "Read clue", "read", [i], 0.0, 2.3)
		t.mark = 1.6
		t.model(Props.get_mesh("note", i % 3), Transform3D(Basis(Vector3.UP, n.yaw), Vector3.ZERO))
		note_things.append(t)
	for i in plan.loot.size():
		var l := plan.loot[i]
		var info: Array = LOOT[l.kind]
		var t := Thing.make(self, l.at, "", "take", [i], 0.0, 1.5 if info[2] else 2.2)
		t.walk_over = info[2]
		pickups[i] = t
		match l.kind:
			"chest":
				t.prompt = "Open loot box"
				t.hold = 0.9
				t.model(Props.get_mesh("chest", 0), Transform3D(Basis(Vector3.UP, l.yaw), Vector3.ZERO))
			"mark":
				t.prompt = "Read Scrappy's chalk"
				t.mark = 1.5
				_mark(t, l.yaw, i)
			_:
				var m := t.model(Props.get_mesh(info[0], i % 3), Transform3D(Basis(Vector3.UP, l.yaw).scaled(Vector3.ONE * info[1]), Vector3(0, 0.03, 0)))
				m.visibility_range_end = 40.0


## Scrappy's chalk: five lines on a slab that leans in the corner.
func _mark(t: Thing, yaw: float, k: int) -> void:
	var s := Shape.new(k)
	s.box(Vector3(0, 0.75, 0), Vector3(0.9, 1.5, 0.16), Color(0.3, 0.31, 0.32), Vector2(0.92, 1), Vector3(-0.12, 0, 0))
	s.glow = 0.25
	for i in 5:
		s.box(Vector3(-0.22 + i * 0.11 if i < 4 else 0.0, 1.0, -0.13 if i < 4 else -0.14), Vector3(0.035, 0.42 if i < 4 else 0.62, 0.02), Color(0.98, 0.95, 0.85), Vector2.ONE, Vector3(-0.12, 0, 0.0 if i < 4 else 1.05))
	s.box(Vector3(0, 0.55, -0.1), Vector3(0.22, 0.035, 0.02), Color(0.98, 0.95, 0.85), Vector2.ONE, Vector3(-0.12, 0, 0.3))
	t.model(s.commit(), Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO))


func taken(i: int) -> void:
	var t: Thing = pickups.get(i)
	if t == null:
		return
	if plan.loot[i].kind == "chest":
		t.enabled = false
		(t.get_child(0) as MeshInstance3D).mesh = Props.get_mesh("chest", 1)
	elif plan.loot[i].kind == "mark":
		t.enabled = false
	else:
		t.queue_free()
		pickups.erase(i)

# --- The shift ------------------------------------------------------------------------------------------------------------------------

## `at_once`: for whoever arrives later. Returns the cells the change is next to.
func shift_to(phase: int, at_once := false) -> void:
	for m in _moving:                          # an unfinished one ends now
		_end(m)
	_moving.clear()
	var changes := plan.shift_to(phase)
	for k in 2:
		for e: int in changes[k]:
			if at_once:
				_place(e, float(k))
				_block(e, k == 1)
			else:
				_moving.append([e, k == 1, 0.0])
				if k == 1:
					(_bodies[e] as StaticBody3D).collision_layer = 0
				Sound.at("gate_open", plan.edge_at(e) + Vector3(0, 1.5, 0), 0.0, 7.0, 0.7)
				Fx.dust(self, _edge_xf(e))
	if not at_once:
		Sound.ui("incoming", -8.0, 0.6)


## A wall only the story moves: it sinks, or it's gone at once.
func open_extra(name: String, on := true, at_once := false) -> void:
	var e: int = plan.extra[name]
	if plan.open[e] == int(on):
		return
	plan.set_extra(name, on)
	for i in range(_moving.size() - 1, -1, -1):
		if _moving[i][0] == e:
			_moving.remove_at(i)
	if at_once or not _parts.has(e):
		if _parts.has(e):
			_place(e, 0.0 if on else 1.0)
		_block(e, not on)
	else:
		_moving.append([e, not on, 0.0])
		if not on:
			(_bodies[e] as StaticBody3D).collision_layer = 0


func shifting() -> bool:
	return not _moving.is_empty()


func _end(m: Array) -> void:
	_place(m[0], 1.0 if m[1] else 0.0)
	_block(m[0], m[1])


func _process(delta: float) -> void:
	if _wheel:
		_wheel.rotation.z += delta * 0.5
	if hour_thing and hour_thing.visible:
		hour_thing.rotation.y += delta * 0.8
	if _moving.is_empty():
		return
	for i in range(_moving.size() - 1, -1, -1):
		var m: Array = _moving[i]
		m[2] += delta / MOVE
		if m[2] >= 1.0:
			_end(m)
			_moving.remove_at(i)
			continue
		var t: float = smoothstep(0.0, 1.0, m[2])
		_place(m[0], t if m[1] else 1.0 - t)
		if m[1] and m[2] > 0.3 or not m[1] and m[2] < 0.7:
			(_bodies[m[0]] as StaticBody3D).collision_layer = Build.WALLS
		elif not m[1]:
			(_bodies[m[0]] as StaticBody3D).collision_layer = 0
	if _moving.is_empty():
		moved.emit()


## Where to push somebody who stands where a wall is coming up; zero when all is well.
func push_out(p: Vector3) -> Vector3:
	for m in _moving:
		if m[1]:
			var d := _edge_xf(m[0]).affine_inverse() * p
			if absf(d.x) < MazePlan.C * 0.5 and absf(d.z) < 1.15:
				return _edge_xf(m[0]).basis * Vector3(0, 0, 1.0 if d.z >= 0 else -1.0)
	return Vector3.ZERO
