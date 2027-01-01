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
	_q.metadata_flags = NavigationPathQueryParameters3D.PATH_METADATA_INCLUDE_ALL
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
	links[l] = {"a": a, "b": b, "kind": kind}
	return l


func unlink(l: RID) -> void:
	if links.erase(l):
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
	var rids := _r.path_rids
	var types := _r.path_types
	for i in _r.path.size():
		var l := {}
		if types[i] == NavigationPathQueryResult3D.PATH_SEGMENT_TYPE_LINK and i + 1 < _r.path.size() and rids[i + 1] == rids[i]:
			var x: Dictionary = links.get(rids[i], {})
			if not x.is_empty():
				l = x
		out.append([_r.path[i], l])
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
