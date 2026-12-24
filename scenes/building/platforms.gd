## Building upwards: where stairs and floors fit, what holds them up, and how somebody gets to the top.
class_name Platforms

const RISE := 2.4                     ## height of a wall: a floor lies on top of it
const THICK := 0.15                   ## of a floor
const NEAR := 0.3                     ## metres heights may differ and still count as the same
const MOST_HOPS := 2                  ## floors that may hang on to a floor that is held up


static func is_floor(s: Structure) -> bool:
	return s.data.kind == StructureData.Kind.FLOOR


static func is_stairs(s: Structure) -> bool:
	return s.data.kind == StructureData.Kind.STAIRS


static func is_wall(s: Structure) -> bool:
	return s.data.kind in [StructureData.Kind.WALL, StructureData.Kind.DOOR] and s.data.size.y > 2.0


static func all(tree: SceneTree) -> Array[Structure]:
	var list: Array[Structure] = []
	for s: Structure in tree.get_nodes_in_group("structure"):
		if not s.is_queued_for_deletion():
			list.append(s)
	return list


## Middle of the upper edge of stairs, on the surface one walks on.
static func top_of(stairs: Structure) -> Vector3:
	return stairs.global_transform * Vector3(0, stairs.data.size.y, -stairs.data.size.z * 0.5)


## A step in front of the lowest tread.
static func foot_of(stairs: Structure) -> Vector3:
	return stairs.global_transform * Vector3(0, 0, stairs.data.size.z * 0.5 + 0.35)


## The solid part of stairs: a ramp, which everybody can simply walk up.
static func ramp(size: Vector3) -> ConvexPolygonShape3D:
	var shape := ConvexPolygonShape3D.new()
	var x := size.x * 0.5
	var z := size.z * 0.5
	shape.points = PackedVector3Array([Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(-x, size.y, -z), Vector3(x, size.y, -z)])
	return shape


# ---------------------------------------------------------------- where it fits

## Every place next to what stands near `around` where this piece would join on.
static func spots(tree: SceneTree, data: StructureData, around: Vector3) -> Array[Transform3D]:
	var list: Array[Transform3D] = []
	for s in all(tree):
		if s.global_position.distance_to(around) > 7.5:
			continue
		var b := s.global_basis.orthonormalized()
		var at := s.global_position
		match data.kind:
			StructureData.Kind.FLOOR:
				if is_wall(s):
					for side: float in [1.0, -1.0]:
						list.append(Transform3D(b, at + Vector3.UP * s.data.size.y + b.z * side * data.size.z * 0.5))
				elif is_stairs(s):
					list.append(Transform3D(b, top_of(s) - b.z * data.size.z * 0.5 + Vector3.DOWN * THICK))
				elif is_floor(s):
					for way: Vector3 in [b.x, -b.x, b.z, -b.z]:
						list.append(Transform3D(b, at + way * data.size.x))
			StructureData.Kind.STAIRS:
				var half := data.size.z * 0.5
				if is_wall(s):
					for side: float in [1.0, -1.0]:
						list.append(Transform3D(_facing(b.z * side), at + b.z * side * (half + s.data.size.z * 0.5)))
				elif is_floor(s):
					for way: Vector3 in [b.x, -b.x, b.z, -b.z]:
						list.append(Transform3D(_facing(way), at + way * (half + s.data.size.z * 0.5) + Vector3.DOWN * (data.size.y - THICK)))
	return list


## Turned so that local +Z points along `way`.
static func _facing(way: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(way.x, way.z))


## Walls stand on the edges of a floor, right above those below.
static func edge_spot(on: Structure, pos: Vector3) -> Transform3D:
	var b := on.global_basis.orthonormalized()
	var best := Transform3D(b, on.global_position)
	var closest := INF
	for way: Vector3 in [b.x, -b.x, b.z, -b.z]:
		var at := on.global_position + way * (on.data.size.x * 0.5 - 0.02) + Vector3.UP * THICK
		if at.distance_squared_to(pos) < closest:
			closest = at.distance_squared_to(pos)
			best = Transform3D(_facing(way), at)
	return best


# ---------------------------------------------------------------- what holds it

## What a floor lies on: walls, doors and stairs right below its edges.
static func props(slab: Structure, among: Array[Structure]) -> Array[Structure]:
	var list: Array[Structure] = []
	var into := slab.global_transform.affine_inverse()
	var reach := slab.data.size.x * 0.5 + 0.2
	for s in among:
		if s == slab or absf(s.global_position.y - slab.global_position.y) > RISE + 1.0:
			continue
		var points := PackedVector3Array()
		if is_stairs(s):
			points.append(into * (top_of(s) + Vector3.DOWN * THICK))
		elif is_wall(s):
			for end: float in [0.0, -0.45, 0.45]:
				points.append(into * (s.global_transform * Vector3(s.data.size.x * end, s.data.size.y, 0)))
		for p in points:
			if absf(p.x) < reach and absf(p.z) < reach and absf(p.y) < NEAR:
				list.append(s)
				break
	return list


static func neighbours(slab: Structure, among: Array[Structure]) -> Array[Structure]:
	var list: Array[Structure] = []
	for s in among:
		if s != slab and is_floor(s) and absf(s.global_position.y - slab.global_position.y) < NEAR \
				and Vector2(s.global_position.x - slab.global_position.x, s.global_position.z - slab.global_position.z).length() < slab.data.size.x * 1.15:
			list.append(s)
	return list


static func is_held(s: Structure, among: Array[Structure]) -> bool:
	if not is_floor(s):
		return not under(s).is_empty()
	var ring: Array[Structure] = [s]
	var seen := {s: true}
	for hop in MOST_HOPS + 1:
		var next: Array[Structure] = []
		for f in ring:
			if not props(f, among).is_empty() or under(f).get("collider") is StaticBody3D and not under(f).collider is Structure:
				return true
			for n in neighbours(f, among):
				if not seen.has(n):
					seen[n] = true
					next.append(n)
		ring = next
	return false


## What is right below it: ground, a floor. Empty = air.
static func under(s: Structure) -> Dictionary:
	var space := s.get_world_3d().direct_space_state
	var spots_below: Array[Vector3] = [Vector3.ZERO, Vector3(0, 0, 0.07), Vector3(0, 0, -0.07), Vector3(s.data.size.x * 0.4, 0, 0), Vector3(-s.data.size.x * 0.4, 0, 0)]
	if s.data.size.z > 1.0:
		spots_below.append_array([Vector3(0, 0, s.data.size.z * 0.4), Vector3(0, 0, -s.data.size.z * 0.4)])
	for p in spots_below:
		var from := s.global_transform * p
		var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.12, from + Vector3.DOWN * 0.4, Layers.WORLD | Layers.STRUCTURE)
		q.exclude = [s.get_rid()]
		var hit := space.intersect_ray(q)
		if hit:
			return hit
	return {}


## Something is gone: whatever stood on it comes down, one after the other. The host decides.
static func settle(tree: SceneTree, where: Vector3) -> void:
	if Net.guest:
		return
	await tree.create_timer(0.18, false, true).timeout
	var among := all(tree)
	for s in among:
		if s.global_position.y > where.y + 0.05 and s.global_position.distance_to(where) < 6.5 and not is_held(s, among):
			s.health.take_damage(DamageInfo.create(s.health.max_health * 10.0, DamageInfo.Type.ENVIRONMENT, s.global_position, Vector3.DOWN, null))


# ---------------------------------------------------------------- the way up

## What somebody at `at` stands on, or null for the ground.
static func below(who: Node3D, at: Vector3, deep := 2.2) -> Structure:
	var hit := who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			at + Vector3.UP * 0.4, at + Vector3.DOWN * deep, Layers.WORLD | Layers.STRUCTURE))
	return hit.get("collider") as Structure


## How to get to what `perch` is part of. "next": from each piece to the one that leads there, "doors": stairs that
## start on the ground, "props": what brings it down when it breaks.
static func ways(perch: Structure) -> Dictionary:
	var among := all(perch.get_tree())
	var next := {perch: perch}
	var doors: Array[Structure] = []
	var holds: Array[Structure] = []
	var open: Array[Structure] = [perch]
	while not open.is_empty():
		var s: Structure = open.pop_front()
		if is_floor(s):
			for p in props(s, among):
				if not is_stairs(p):
					holds.append(p)
				elif not next.has(p):
					next[p] = s
					open.append(p)
			for n in neighbours(s, among):
				if not next.has(n):
					next[n] = s
					open.append(n)
		else:
			var ground := under(s).get("collider") as Structure
			if ground == null:
				(doors if is_stairs(s) else holds).append(s)
			elif not next.has(ground):
				next[ground] = s
				open.append(ground)
	return {"next": next, "doors": doors, "props": holds}
