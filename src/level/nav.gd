## Where the dead can walk. Baked from what stands there when a level has been put together, plus the places where they climb,
## jump over or drop down, and what is in their way until they have broken it.
class_name Nav

enum {WALK, VAULT, CLIMB, DROP}

var map: RID
var region: RID
var mesh: NavigationMesh
var _baked := false
var ready: bool:                    ## the server takes a step until it knows the way
	get: return _baked and NavigationServer3D.map_get_iteration_id(map) > 0
var links := {}                     ## RID -> {"a", "b", "kind"}
var _ends := {}                     ## place -> the links that start or end there
var barriers := {}                  ## id -> {"id", "a", "b" (Vector3, the ends of it), "hp", "most", "node", "high"}
var _q := NavigationPathQueryParameters3D.new()
var _r := NavigationPathQueryResult3D.new()
var asked := 0


func _init() -> void:
	map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_up(map, Vector3.UP)
	NavigationServer3D.map_set_cell_size(map, 0.25)
	NavigationServer3D.map_set_cell_height(map, 0.2)
	NavigationServer3D.map_set_edge_connection_margin(map, 0.3)
	NavigationServer3D.map_set_link_connection_radius(map, 1.1)
	NavigationServer3D.map_set_active(map, true)
	region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(region, map)
	_q.map = map
	_q.path_postprocessing = NavigationPathQueryParameters3D.PATH_POSTPROCESSING_CORRIDORFUNNEL
	_q.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_NONE
	_q.simplify_path = false


func bake(root: Node, bounds: AABB) -> void:
	mesh = NavigationMesh.new()
	mesh.cell_size = 0.25
	mesh.cell_height = 0.2
	mesh.agent_radius = 0.5
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.4
	mesh.agent_max_slope = 42.0
	mesh.region_min_size = 6.0
	mesh.edge_max_error = 1.2
	mesh.edge_max_length = 14.0
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = Build.WALLS | Build.THINGS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	mesh.filter_baking_aabb = bounds
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, root)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)
	NavigationServer3D.map_force_update(map)
	_baked = mesh.get_polygon_count() > 0


## Takes out everything one can't walk, jump or climb to from `start`: the tops of walls, shelves and cars.
func prune(list: Array, start: Vector3) -> void:
	if not _baked:
		return
	var v := mesh.get_vertices()
	var n := mesh.get_polygon_count()
	var group := PackedInt32Array()
	group.resize(n)
	var edges := {}
	var mid := PackedVector3Array()
	var find := func(i: int) -> int:
		while group[i] != i:
			group[i] = group[group[i]]
			i = group[i]
		return i
	for i in n:
		group[i] = i
	for i in n:
		var p := mesh.get_polygon(i)
		var m := Vector3.ZERO
		for k in p.size():
			m += v[p[k]] / p.size()
			var a := Vector3i((v[p[k]] * 20.0).round())
			var b := Vector3i((v[p[(k + 1) % p.size()]] * 20.0).round())
			var e := [a, b] if a < b else [b, a]
			if edges.has(e):
				group[find.call(i)] = find.call(edges[e])
			else:
				edges[e] = i
		mid.append(m)
	var at := func(q: Vector3) -> int:                                        # the polygon one stands on there
		var best := -1
		var low := 2.25
		for i in n:
			if mid[i].distance_squared_to(q) > 400.0:
				continue
			var p := mesh.get_polygon(i)
			for k in range(1, p.size() - 1):
				var f := _closest(q, v[p[0]], v[p[k]], v[p[k + 1]])
				var d := f.distance_squared_to(q)
				if d < low:
					low = d
					best = i
		return best
	for l: Array in list:
		var a: int = at.call(l[0])
		var b: int = at.call(l[1])
		if a < 0 or b < 0:
			if OS.has_feature("editor"):
				print("a link that leads nowhere: %.1v  %.1v" % [l[0], l[1]])
			continue
		group[find.call(a)] = find.call(b)
	var s: int = at.call(start)
	if s < 0:
		return
	var home: int = find.call(s)
	var keep := []
	for i in n:
		if find.call(i) == home:
			keep.append(mesh.get_polygon(i))
	var fresh: NavigationMesh = mesh.duplicate()                            # the server doesn't look at the same one twice
	fresh.clear_polygons()
	fresh.set_vertices(v)
	mesh = fresh
	for p: PackedInt32Array in keep:
		mesh.add_polygon(p)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)


static func _closest(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var d3 := ab.dot(p - b)
	var d4 := ac.dot(p - b)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var d5 := ab.dot(p - c)
	var d6 := ac.dot(p - c)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and d4 - d3 >= 0.0 and d5 - d6 >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var k := 1.0 / (va + vb + vc)
	return a + ab * vb * k + ac * vc * k


## `both`: can be used either way. `extra`: how much further than it is it counts as, so walking round is tried first.
## `dead_only`: people can't go this way (climbing up a wall).
func link(a: Vector3, b: Vector3, kind: int, both := false, extra := 3.0, dead_only := false) -> RID:
	var l := NavigationServer3D.link_create()
	NavigationServer3D.link_set_map(l, map)
	NavigationServer3D.link_set_start_position(l, a)
	NavigationServer3D.link_set_end_position(l, b)
	NavigationServer3D.link_set_bidirectional(l, both)
	NavigationServer3D.link_set_enter_cost(l, extra)
	NavigationServer3D.link_set_navigation_layers(l, 2 if dead_only else 1)
	NavigationServer3D.link_set_enabled(l, true)
	links[l] = {"a": a, "b": b, "kind": kind, "both": both}
	for p: Vector3 in [a, b]:
		if not _ends.has(_key(p)):
			_ends[_key(p)] = []
		_ends[_key(p)].append(links[l])
	return l


static func _key(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))


## The link between two places of a path, if they are its two ends. (The server's own word for it is not reliable.)
func _link_of(a: Vector3, b: Vector3) -> Dictionary:
	for l: Dictionary in _ends.get(_key(a), []):
		for f: bool in ([true, false] if l.both else [true]):
			var x: Vector3 = l.a if f else l.b
			var y: Vector3 = l.b if f else l.a
			if absf(x.y - a.y) < 1.0 and absf(y.y - b.y) < 1.0 and Vector2(y.x - b.x, y.z - b.z).length() < 0.12:
				return l
	return {}


func unlink(l: RID) -> void:
	if links.has(l):
		for p: Vector3 in [links[l].a, links[l].b]:
			if _ends.has(_key(p)):
				(_ends[_key(p)] as Array).erase(links[l])
		links.erase(l)
		NavigationServer3D.free_rid(l)


## [[place, link or {}], ...]: a link means that one gets from there to the next place by it.
func way(from: Vector3, to: Vector3, living := false) -> Array:
	asked += 1
	if not ready:
		return [[to, {}]]
	_q.navigation_layers = 1 if living else 3
	_q.start_position = from
	_q.target_position = to
	NavigationServer3D.query_path(_q, _r)
	var out := []
	var path := _r.path
	for i in path.size():
		out.append([path[i], _link_of(path[i], path[i + 1]) if i + 1 < path.size() else {}])
	return out


func length(w: Array) -> float:
	var n := 0.0
	for i in w.size() - 1:
		n += (w[i][0] as Vector3).distance_to(w[i + 1][0])
	return n


func near(p: Vector3) -> Vector3:
	if not ready:
		return p
	return NavigationServer3D.map_get_closest_point(map, p)


func on(p: Vector3, off := 0.6) -> bool:
	var q := near(p)
	return Vector2(q.x - p.x, q.z - p.z).length() < off and absf(q.y - p.y) < 1.2


func add_barrier(id: int, a: Vector3, b: Vector3, hp: float, node: Node3D = null, high := 2.4) -> Dictionary:
	barriers[id] = {"id": id, "a": a, "b": b, "hp": hp, "most": hp, "node": node, "high": high}
	return barriers[id]


## The barrier one would run into between two places.
func blocked(from: Vector3, to: Vector3) -> Dictionary:
	for id: int in barriers:
		var w: Dictionary = barriers[id]
		var a: Vector3 = w.a
		var b: Vector3 = w.b
		if from.y > a.y + w.high or from.y < a.y - 1.5 or absf(from.x - a.x) + absf(from.z - a.z) > 14.0:
			continue
		if Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) != null:
			return w
	return {}


func close() -> void:
	for l: RID in links:
		NavigationServer3D.free_rid(l)
	links.clear()
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
