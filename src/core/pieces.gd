## Everything that lies about, is put down, burns or blows up: items, doors, gadgets, grease, barrels, cars with an alarm.
## What counts is kept in world.st, so whoever joins later gets the same picture; the host alone decides what it does.
class_name Pieces
extends Node3D

const DOOR_HP := 260.0
const BOARD_HP := 420.0

var world: World
var items := {}                     ## id -> Thing
var doors := {}                     ## id -> {"node", "body", "thing", "a", "b", "high"}
var gadgets := {}                   ## id -> {"kind", "node", "at", "way", "by", "left", ...}
var targets := {}                   ## id -> {"kind", "node", "hp", "at"}: what something happens to when it's shot
var pools: Array[Dictionary] = []   ## grease and fire on the ground
var _knock := {}
var _tick := 0.0


func setup(w: World) -> void:
	world = w


# --- Things to pick up ----------------------------------------------------------------------------------------------------------------

func kind_of(id: int) -> StringName:
	return world.st.items.get(id, [&""])[0]


func put(id: int, kind: StringName, at: Vector3, yaw: float, n := 1) -> void:
	world.st.items[id] = [kind, at, yaw, n]
	_show(id)


func _show(id: int) -> void:
	var i: Array = world.st.items[id]
	var kind: StringName = i[0]
	var name := Arsenal.title(kind)
	var t := Thing.make(self, i[1], "Take " + name, "take", [id], 0.0, 2.4)
	t.rotation.y = i[2]
	t.mark = 0.12
	t.sub = Arsenal.of(kind).get("text", "")
	if kind == &"rounds":
		t.prompt = "Take ammo"
		t.sub = "Fills a third of what you can carry."
		t.model(Props.get_mesh("ammo"))
	elif Arsenal.is_gun(kind):
		t.model(Guns.whole(kind), Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)), Vector3(0, 0.05, 0)))
		t.sub = "%s. %s" % [Arsenal.of(kind).kind, t.sub]
	elif Arsenal.MELEE.has(kind):
		t.model(Props.get_mesh(String(kind)), Transform3D(Basis.from_euler(Vector3(-PI / 2, 0, 0)), Vector3(0, 0.05, 0)))
	elif kind == &"boards":
		t.model(Props.get_mesh("boards"), Transform3D(Basis.from_euler(Vector3(-PI / 2, 0, 0)).scaled(Vector3.ONE * 0.45), Vector3(0, 0.05, 0.4)))
	elif kind in [&"turret", &"wire", &"ammobag"]:
		t.model(Props.get_mesh(String(kind), 0))
	else:
		t.model(Props.get_mesh(Arsenal.of(kind).model))
	items[id] = t
	for c in t.get_children():
		if c is GeometryInstance3D:
			c.visibility_range_end = 45.0


func take_away(id: int) -> void:
	world.st.items.erase(id)
	if items.has(id):
		(items[id] as Node).queue_free()
		items.erase(id)


## Host: lets somebody have it.
func taken(p: Survivor, id: int, old: StringName, old_n: int) -> void:
	if not world.st.items.has(id) or not p.able() or p.at.distance_to(world.st.items[id][1]) > 4.0:
		return
	var i: Array = world.st.items[id]
	if i[0] == &"rounds":
		if p.ammo > 0.98:
			world.to(p.pid, "note", ["full"])
			return
		world.to(p.pid, "ammo", [0.34])
		Net.tell("gone", [id, p.pid])
		return
	Net.tell("gone", [id, p.pid])
	world.to(p.pid, "give", [i[0], i[3]])
	if old != &"" and (Arsenal.is_gun(old) or not Arsenal.of(old).is_empty()) and old_n > 0:
		world.drop_item(old, i[1], i[2], old_n)

# --- Doors --------------------------------------------------------------------------------------------------------------------------------

## A door in the opening between a and b, hinge at a. `state`: 0 shut, 1 open, 2 in pieces.
func door(id: int, a: Vector3, b: Vector3, color: Color, state := 0, glass := false) -> void:
	var way := (b - a).normalized()
	var wide := a.distance_to(b)
	var n := Node3D.new()
	n.transform = Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), a)
	add_child(n)
	var m := MeshInstance3D.new()
	m.mesh = _door_mesh(wide, color, glass)
	n.add_child(m)
	var body := Build.solid(m, Vector3(wide, 2.15, 0.08), Transform3D(Basis.IDENTITY, Vector3(wide * 0.5, 1.08, 0)), Build.WALLS)
	var t := Thing.make(n, Vector3(wide * 0.5, 0.2, 0), "Open", "door", [id], 0.0, 1.9)
	t.mark = 0.9
	doors[id] = {"node": n, "leaf": m, "body": body, "thing": t, "a": a, "b": b}
	if not world.st.doors.has(id):
		world.st.doors[id] = state
	_hang(id, 0.0, true)


static var _leaves := {}

static func _door_mesh(wide: float, color: Color, glass: bool) -> ArrayMesh:
	var key := "%.1f/%s/%s" % [wide, color.to_html(), glass]
	if not _leaves.has(key):
		var s := Shape.new(hash(key))
		if glass:
			s.box(Vector3(wide * 0.5, 0.18, 0), Vector3(wide - 0.04, 0.34, 0.06), color)
			s.box(Vector3(wide * 0.5, 2.05, 0), Vector3(wide - 0.04, 0.16, 0.06), color)
			for x: float in [0.07, wide - 0.07]:
				s.box(Vector3(x, 1.1, 0), Vector3(0.1, 1.9, 0.06), color)
			s.box(Vector3(wide * 0.5, 1.15, 0), Vector3(wide - 0.2, 1.6, 0.02), Color(0.3, 0.38, 0.4))
			s.box(Vector3(wide * 0.5, 1.05, 0), Vector3(wide - 0.16, 0.07, 0.14), color.lightened(0.3))
		else:
			s.box(Vector3(wide * 0.5, 1.07, 0), Vector3(wide - 0.03, 2.13, 0.055), color)
			for y: float in [0.55, 1.5]:
				for z: float in [-0.034, 0.034]:
					s.box(Vector3(wide * 0.5, y, z), Vector3(wide * 0.66, 0.66 if y > 1 else 0.6, 0.012), color.darkened(0.16))
			for z: float in [-0.07, 0.07]:
				s.box(Vector3(wide - 0.12, 1.02, z), Vector3(0.05, 0.05, 0.08), Color(0.75, 0.62, 0.3))
		_leaves[key] = s.commit()
	return _leaves[key]


func _hang(id: int, side := 0.0, quick := false) -> void:
	var d: Dictionary = doors[id]
	var s: int = world.st.doors[id]
	var t: Thing = d.thing
	var body: StaticBody3D = d.body
	t.enabled = s < 2
	t.prompt = "Close" if s == 1 else "Open"
	body.collision_layer = Build.WALLS if s == 0 else 0
	(d.leaf as Node3D).visible = s < 2
	if s == 0:
		world.nav.add_barrier(1000 + id, d.a, d.b, DOOR_HP, d.leaf, 2.2)
	else:
		world.nav.barriers.erase(1000 + id)
	var to := 0.0
	if s == 1:
		to = -1.75 if side >= 0.0 else 1.75
	if quick:
		(d.leaf as Node3D).rotation.y = to
	else:
		create_tween().tween_property(d.leaf, "rotation:y", to, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func set_door(id: int, s: int, from: Vector3) -> void:
	if not doors.has(id) or world.st.doors[id] == s:
		return
	world.st.doors[id] = s
	var n: Node3D = doors[id].node
	var mid: Vector3 = (doors[id].a + doors[id].b) * 0.5
	_hang(id, (from - mid).dot(n.basis.z))
	if s == 2:
		Sound.at("structure_break", mid + Vector3.UP, 0.0, 9.0)
		Fx.burst(self, mid + Vector3(0, 1.1, 0), Color(0.45, 0.33, 0.22), 22, 5.0, 0.13, 0.8, (mid - from).normalized())
	else:
		Sound.at("door", mid + Vector3.UP, -6.0, 5.0)

# --- What is put down ------------------------------------------------------------------------------------------------------------------------

func _has(by: int, what: StringName) -> bool:
	var p := world.person(by)
	return p != null and p.traits.has(what)


func longer(by: int) -> float:
	var p := world.person(by)
	return 1.5 if p and p.who == &"lapper" else 1.0


## Everywhere. `way`: where it faces, or how it was thrown.
func place(id: int, kind: StringName, at: Vector3, way: Vector3, by: int, extra: Variant) -> void:
	var g := {"kind": kind, "at": at, "way": way, "by": by, "left": 0.0}
	match kind:
		&"lure", &"decoy":
			_throw(id, g)
			return
		&"boards":
			var d: Array = world.level.openings[extra]
			var n := Node3D.new()
			var along: Vector3 = (d[1] - d[0]).normalized()
			n.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (d[0] + d[1]) * 0.5)
			add_child(n)
			var m := Build.prop(n, "boards", 0, Vector3.ZERO, 0.0, 1.0, false)
			var wide: float = (d[0] as Vector3).distance_to(d[1])
			m.scale = Vector3(wide / m.mesh.get_aabb().size.x, 1, 1)
			Build.solid(n, Vector3(wide, 2.3, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 1.15, 0)), Build.THINGS)
			var t := Thing.make(n, Vector3(0, 0.2, 0), "Pull down the barricade", "unboard", [id], 1.2, 1.7)
			t.mark = 1.0
			world.nav.add_barrier(5000 + id, d[0], d[1], float(g.get("hp", BOARD_HP * longer(by) * (1.8 if _has(by, &"thick") else 1.0))), n, 2.3)
			g.node = n
			Sound.at("structure_hit_wood", at + Vector3.UP, -2.0, 7.0)
		&"wire":
			var n := Node3D.new()
			n.transform = Transform3D(Basis.looking_at(way), at)
			add_child(n)
			for x: float in [-1.5, 1.5]:
				Build.prop(n, "wire", 1, Vector3(x, 0, 0), 0.0, 1.0, false)
			var s := Shape.new(7)
			s.rod(Vector3(-1.5, 0.32, 0), Vector3(1.5, 0.32, 0), 0.012, Color(0.7, 0.72, 0.74), 3)
			s.rod(Vector3(-1.5, 0.5, 0), Vector3(1.5, 0.5, 0), 0.012, Color(0.7, 0.72, 0.74), 3)
			var m := MeshInstance3D.new()
			m.mesh = s.commit()
			n.add_child(m)
			g.node = n
			g.uses = int(9 * longer(by))
			g.met = {}
			Sound.at("item_drop", at, -4.0, 5.0)
		&"turret":
			var n := Node3D.new()
			n.transform = Transform3D(Basis.looking_at(way), at)
			add_child(n)
			Build.prop(n, "turret", 1, Vector3.ZERO, 0.0, 1.0, false)
			var h := Build.prop(n, "turret", 2, Vector3.ZERO, 0.0, 1.0, false)
			h.name = "head"
			g.node = n
			g.rounds = int(240 * longer(by) * (1.8 if _has(by, &"belt") else 1.0))
			g.wait = 1.0
			Sound.at("bolt_home", at, -2.0, 6.0)
		&"ammobag":
			var t := Thing.make(self, at, "Fill up on ammo", "bag", [id], 0.6, 2.2)
			t.sub = "Once for everybody."
			t.model(Props.get_mesh("ammobag", 1))
			t.mark = 0.3
			g.node = t
			g.used = {}
			Sound.at("item_drop", at, -2.0, 5.0)
		&"plate":
			var t := Thing.make(self, at, "Eat", "eat", [id], 0.5, 2.0)
			t.sub = "Gives 30 health."
			t.model(Props.get_mesh("platter", 1 + id % 4))
			t.mark = 0.2
			g.node = t
	gadgets[id] = g
	world.st.gadgets[id] = [kind, at, way, by, extra]


func drop(id: int) -> void:
	world.st.gadgets.erase(id)
	world.nav.barriers.erase(5000 + id)
	if gadgets.has(id):
		if gadgets[id].get("node"):
			(gadgets[id].node as Node).queue_free()
		gadgets.erase(id)


## Flies, lies there, beeps; a lure blows up at the end.
func _throw(id: int, g: Dictionary) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("noisemaker")
	m.position = g.at
	add_child(m)
	g.node = m
	gadgets[id] = g
	var v: Vector3 = g.way
	var t := 0.0
	while t < 4.0:
		var dt := get_physics_process_delta_time()
		t += dt
		v.y -= 14.0 * dt
		var next := m.position + v * dt
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(m.position, next, Build.WALLS | Build.THINGS))
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			m.position = hit.position + n * 0.1
			if n.y > 0.5:
				break
			v = v.bounce(n) * 0.3
		else:
			m.position = next
		m.rotation += Vector3(9, 4, 2) * dt
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	m.rotation = Vector3.ZERO
	var secs: float = ((12.0 if _has(g.by, &"longtape") else 8.0) if g.kind == &"decoy" else 6.0) * longer(g.by)
	if not Net.guest:
		world.horde.lures.append({"at": world.nav.near(m.position), "left": secs})
		world.horde.noise(m.position, 24.0, g.by)
	var left := secs
	while left > 0.0:
		Sound.at("decoy_beep", m.position, -4.0, 9.0, 1.0 + 0.12 * (int(left * 2.0) % 2))
		m.scale = Vector3.ONE * 1.25
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.2)
		await get_tree().create_timer(0.5 if left > 1.5 else 0.2).timeout
		if not is_inside_tree():
			return
		left -= 0.5 if left > 1.5 else 0.2
	var at := m.position
	gadgets.erase(id)
	m.queue_free()
	if g.kind == &"lure" or _has(g.by, &"boom"):
		if not Net.guest:
			world.blast(at, 5.2, 260.0, g.by)
	else:
		Sound.at("structure_break", at, -8.0, 5.0, 1.6)

# --- Grease and fire -----------------------------------------------------------------------------------------------------------------------------

func pool(at: Vector3, wide: float, secs: float, fire: bool, by: int) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var s := Shape.new(hash(at))
	s.shade = 0.02
	var ring := PackedVector3Array()
	for i in 12:
		var a := TAU * i / 12.0
		ring.append(Vector3(cos(a), 0, sin(a)) * wide * s.rand(0.72, 1.05) + Vector3(0, 0.03, 0))
	for i in 12:
		s.tri(Vector3(0, 0.035, 0), ring[i], ring[(i + 1) % 12], Color(0.1, 0.07, 0.05) if fire else Color(0.62, 0.42, 0.1))
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.15
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.scale = Vector3(0.2, 1, 0.2)
	n.add_child(m)
	create_tween().tween_property(m, "scale", Vector3.ONE, 0.3)
	if DisplayServer.get_name() != "headless":
		var k := CPUParticles3D.new()
		if fire:
			for i in 5:
				var f := Gear.flames(1.15, 12)
				var a := TAU * i / 5.0
				f.position = Vector3(cos(a), 0, sin(a)) * wide * (0.55 if i else 0.0) + Vector3(0, 0.2, 0)
				n.add_child(f)
			Build.lamp_light(n, Vector3(0, 1.0, 0), Color(1.0, 0.5, 0.18), 2.2, 8.0)
		else:
			k.mesh = Gear._flame()
			k.amount = 14
			k.lifetime = 0.9
			k.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			k.emission_sphere_radius = wide * 0.7
			k.gravity = Vector3(0, 1.2, 0)
			k.scale_amount_min = 0.03
			k.scale_amount_max = 0.1
			k.color = Color(0.85, 0.8, 0.62)
			n.add_child(k)
	Sound.at("sizzle", at, -3.0 if not fire else -8.0, 7.0, 1.0 if not fire else 0.7)
	pools.append({"node": n, "at": at, "wide": wide, "left": secs, "fire": fire, "by": by})


## How much it holds one up where one stands.
func drag(at: Vector3) -> float:
	for p in pools:
		if not p.fire and Vector2(at.x - p.at.x, at.z - p.at.z).length() < p.wide and absf(at.y - p.at.y) < 1.0:
			return 0.62
	return 1.0

# --- What blows up -----------------------------------------------------------------------------------------------------------------------------------

## Something in the level that reacts when it is shot. Returns its id.
func target(kind: StringName, node: Node3D, hp: float) -> int:
	var id := targets.size() + 1
	targets[id] = {"kind": kind, "node": node, "hp": hp, "at": Vector3.ZERO}
	for c in node.find_children("*", "StaticBody3D", true, false):
		c.set_meta("shot", id)
	if world.st.spent.has(id):
		_spend(id)
	return id


func _where(id: int) -> Vector3:
	var n: Node3D = targets[id].node
	return n.global_position if is_instance_valid(n) else targets[id].at


## Host.
func shot(id: int, damage: float, by: int, _at: Vector3) -> void:
	if not targets.has(id) or world.st.spent.has(id):
		return
	var t: Dictionary = targets[id]
	if by < 0 and t.kind == &"alarm":                                # a computer never calls a horde by accident
		return
	t.hp -= damage
	if t.hp > 0.0:
		return
	var at := _where(id)
	Net.tell("spent", [id, by])
	match t.kind:
		&"barrel":
			world.blast(at + Vector3(0, 0.5, 0), 6.0, 340.0, by)
		&"gas":
			Net.tell("pool", [at, 3.4, 11.0, true, by])
			world.blast(at + Vector3(0, 0.4, 0), 2.6, 90.0, by)
		&"alarm":
			if world.fight() and world.director.event.is_empty():
				world.director.alarm(at)
				world.banter("alarm", by)
			world.horde.noise(at, 40.0, by)


## Everywhere.
func spent(id: int) -> void:
	world.st.spent[id] = true
	_spend(id, true)


func _spend(id: int, now := false) -> void:
	var t: Dictionary = targets[id]
	var n: Node3D = t.node
	t.at = n.global_position
	match t.kind:
		&"barrel", &"gas":
			n.visible = false
			for c in n.find_children("*", "StaticBody3D", true, false):
				(c as StaticBody3D).collision_layer = 0
		&"glass":
			n.visible = false
			for c in n.find_children("*", "StaticBody3D", true, false):
				(c as StaticBody3D).collision_layer = 0
			if now:
				Sound.at("glass_break", t.at, -2.0, 8.0)
				Fx.burst(self, t.at, Color(0.6, 0.72, 0.74), 20, 3.5, 0.07, 0.7)
		&"alarm":
			if now:
				_alarm(n)


func _alarm(n: Node3D) -> void:
	var lights: Array = []
	for x: float in [-0.7, 0.7]:
		lights.append(Build.lamp_light(n, Vector3(2.5, 0.8, x), Color(1.0, 0.6, 0.2), 1.6, 6.0))
	for i in 30:
		if not is_inside_tree():
			return
		for l: OmniLight3D in lights:
			l.visible = i % 2 == 0
		if i % 2 == 0:
			Sound.at("car_alarm", n.global_position + Vector3(0, 1, 0), -5.0, 10.0, 1.0, 0.0)
		await get_tree().create_timer(0.45).timeout
	for l: OmniLight3D in lights:
		l.queue_free()

## A shove opens a door, and hard.
func shoved(at: Vector3, way: Vector3, far: float, _by: int) -> void:
	for id: int in doors:
		var mid: Vector3 = (doors[id].a + doors[id].b) * 0.5
		if world.st.doors[id] == 0 and mid.distance_to(at) < far and (mid - at).normalized().dot(way) > 0.5:
			Net.tell("door", [id, 1, at])

# --- Every step (host decides, everybody shows) --------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_tick += delta
	for i in range(pools.size() - 1, -1, -1):
		var p := pools[i]
		p.left -= delta
		if p.left <= 0.0:
			var n: Node3D = p.node
			var t := n.create_tween()
			t.tween_property(n, "scale", Vector3(0.05, 0.2, 0.05), 0.5)
			t.tween_callback(n.queue_free)
			pools.remove_at(i)
	if Net.guest:
		return
	var half := _tick >= 0.5
	if half:
		_tick = 0.0
		for p in pools:
			for s: Survivor in world.people.values():
				if s.in_play() and s.state != Survivor.HANG and Vector2(s.at.x - p.at.x, s.at.z - p.at.z).length() < p.wide + 0.1 and absf(s.at.y - p.at.y) < 1.0:
					var k: float = Data.SPECIAL_BITE[world.level_no]
					if p.by < 0:                                # a computer's fire only burns the dead
						continue
					if p.by > 0:                                # one's own fire
						k = maxf(Data.FRIENDLY[world.level_no], 0.35)
					world.hurt(s.pid, (5.0 if p.fire else 4.0) * k, p.at, -1)
			if p.fire:
				for z: Zed in world.horde.around(p.at, p.wide + 0.4):
					world.horde.ignite(z, 5.0, p.by)
	for id: int in gadgets.keys():
		var g: Dictionary = gadgets.get(id, {})
		if g.is_empty():
			continue
		match g.kind:
			&"wire":
				_wire(id, g)
			&"turret":
				_turret(id, g, delta)


func _wire(id: int, g: Dictionary) -> void:
	var n: Node3D = g.node
	for z: Zed in world.horde.around(g.at, 2.2):
		var l := n.transform.affine_inverse() * z.at
		if absf(l.z) < 0.35 and absf(l.x) < 1.7 and absf(l.y) < 1.0 and not g.met.has(z.id) and z.state != Zed.LINK:
			g.met[z.id] = true
			world.horde.wound(z, 95.0 if z.kind == Zed.COMMON else 90.0, Zed.LEG, z.vel.normalized(), 2.0, g.by, &"wire")
			if z.alive() and z.kind == Zed.COMMON:
				world.horde.floor_(z, z.vel.normalized(), 0.6)
			Net.tell("twang", [id])
			g.uses -= 1
			if g.uses <= 0:
				Net.tell("dropped", [id])
				return


func _turret(id: int, g: Dictionary, delta: float) -> void:
	g.wait -= delta
	if g.wait > 0.0:
		return
	g.wait = 0.13
	var from: Vector3 = g.at + Vector3(0, 0.95, 0)
	var best: Zed = world.horde.all.get(g.get("prey", 0))
	if best == null or best.at.distance_to(g.at) > 17.0 or best.asleep or not world.clear(from, best.middle()):
		best = null
		var low := 17.0
		for z: Zed in world.horde.around(g.at, 17.0):
			if z.asleep or z.kind in [Zed.WATCHMAN] and z.phase < 2:
				continue
			var d := z.at.distance_to(g.at)
			if d < low and world.clear(from, z.middle()):
				low = d
				best = z
		if best == null:
			g.wait = 0.4
			return
		g.prey = best.id
		g.wait = 0.25
		return
	g.rounds -= 1
	var to := best.middle() + Vector3(randf_range(-0.15, 0.15), randf_range(-0.2, 0.3), 0)
	var way := (to - from).normalized()
	world.shot_fx(-1000 - id, &"stitcher", from + way * 0.5, PackedVector3Array([to]), true)
	Net.shot(-1000 - id, &"stitcher", from + way * 0.5, PackedVector3Array([to]))
	world.horde.wound(best, 24.0, Zed.TORSO, way, 0.5, g.by, &"turret")
	if g.rounds <= 0:
		Net.tell("dropped", [id])


## Everywhere: the head of a turret turns to where it shoots.
func turret_looks(id: int, way: Vector3) -> void:
	if gadgets.has(id) and gadgets[id].kind == &"turret":
		var h: Node3D = (gadgets[id].node as Node3D).get_node("head")
		h.global_basis = Basis.looking_at(Vector3(way.x, 0, way.z).normalized())


## A bang: barrels, cars and glass in reach go too.
func shaken(at: Vector3, far: float, by: int) -> void:
	for id: int in targets:
		if not world.st.spent.has(id) and _where(id).distance_to(at) < far:
			get_tree().create_timer(randf_range(0.12, 0.3)).timeout.connect(func() -> void: shot(id, 999.0, by, at))
	for id: int in doors:
		if world.st.doors[id] == 0 and ((doors[id].a + doors[id].b) * 0.5 as Vector3).distance_to(at) < far * 0.8:
			Net.tell("door", [id, 2, at])


func knock(id: int, at: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now < _knock.get(id, 0):
		return
	_knock[id] = now + 260
	Sound.at("structure_hit_wood" if id != 9 else "structure_hit_metal", at + Vector3.UP, -8.0, 7.0)
	var w: Dictionary = world.nav.barriers.get(id, {})
	if w.get("node"):
		var n: Node3D = w.node
		var t := n.create_tween()
		t.tween_property(n, "rotation:x", randf_range(-0.03, 0.03), 0.05)
		t.tween_property(n, "rotation:x", 0.0, 0.1)


## Somebody new sees all that is there.
func catch_up() -> void:
	for id: int in items.keys():
		(items[id] as Node).queue_free()
	items.clear()
	for id: int in world.st.items:
		_show(id)
	for id: int in world.st.gadgets:
		if not gadgets.has(id):
			var g: Array = world.st.gadgets[id]
			place(id, g[0], g[1], g[2], g[3], g[4])
	for id: int in doors:
		_hang(id, 1.0, true)
	for id: int in world.st.spent:
		if targets.has(id):
			_spend(id)
