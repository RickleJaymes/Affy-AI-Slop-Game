## Takes doorways off the map the dead walk by, and finds out whether there is still another way in.
class_name NavCuts
extends RefCounted

const FAR := 1.5                      ## metres in front of and behind the door

var _tree: SceneTree
var _regions: Array[NavigationRegion3D] = []           # the town is laid out in tiles


func _init(tree: SceneTree) -> void:
	_tree = tree


## Closes the doorway for them. False, and nothing has changed, if it is the only way in. The map puts
## itself together again on another thread; that takes a few seconds.
func close_off(door: Transform3D, size: Vector2) -> bool:
	for r in _tiles_at(door):
		var cut := _without(r.navigation_mesh, door, size)
		if cut.get_polygon_count() == r.navigation_mesh.get_polygon_count():
			continue
		if not _way_round(cut, door * Vector3(0, 0, FAR), door * Vector3(0, 0, -FAR)):
			return false
		close_known(door, size)
		return true
	return false


## The same for one that was closed in a saved game.
func close_known(door: Transform3D, size: Vector2) -> void:
	for r in _tiles_at(door):
		r.navigation_mesh = _without(r.navigation_mesh, door, size)


func _tiles_at(door: Transform3D) -> Array[NavigationRegion3D]:
	if _regions.is_empty():
		_regions.assign(_tree.current_scene.find_children("*", "NavigationRegion3D", true, false))
	var near := AABB(door.origin - Vector3(2, 2, 2), Vector3(4, 4, 4))
	return _regions.filter(func(r: NavigationRegion3D) -> bool: return NavigationServer3D.region_get_bounds(r.get_rid()).intersects(near))


## Walks from polygon to polygon over the edges they share.
func _way_round(mesh: NavigationMesh, from: Vector3, to: Vector3) -> bool:
	var points := mesh.get_vertices()
	var start := _under(mesh, points, from)
	var goal := _under(mesh, points, to)
	if start < 0 or goal < 0:
		return false
	var beside := {}                  # edge -> the polygons that have it
	for i in mesh.get_polygon_count():
		var poly := mesh.get_polygon(i)
		for k in poly.size():
			(beside.get_or_add(_edge(poly, k), []) as Array).append(i)
	var seen := {start: true}
	var todo: Array[int] = [start]
	while not todo.is_empty():
		var at: int = todo.pop_back()
		if at == goal:
			return true
		var poly := mesh.get_polygon(at)
		for k in poly.size():
			for next: int in beside[_edge(poly, k)]:
				if not seen.has(next):
					seen[next] = true
					todo.append(next)
	return false


func _edge(poly: PackedInt32Array, k: int) -> Vector2i:
	var a := poly[k]
	var b := poly[(k + 1) % poly.size()]
	return Vector2i(mini(a, b), maxi(a, b))


func _under(mesh: NavigationMesh, points: PackedVector3Array, at: Vector3) -> int:
	for i in mesh.get_polygon_count():
		var poly := mesh.get_polygon(i)
		if absf(points[poly[0]].y - at.y) > 1.0:
			continue
		var flat := PackedVector2Array()
		for p in poly:
			flat.append(Vector2(points[p].x, points[p].z))
		if Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), flat):
			return i
	return -1


## A copy without the polygons that lead through the opening.
func _without(mesh: NavigationMesh, door: Transform3D, size: Vector2) -> NavigationMesh:
	var copy := mesh.duplicate() as NavigationMesh
	copy.clear_polygons()
	var points := mesh.get_vertices()
	var back := door.affine_inverse()
	var hole := Rect2(-size.x * 0.5 - 0.05, -0.2, size.x + 0.1, 0.4)
	for i in mesh.get_polygon_count():
		var poly := mesh.get_polygon(i)
		var first := points[poly[0]]
		if absf(first.x - door.origin.x) < 14.0 and absf(first.z - door.origin.z) < 14.0 and absf(first.y - door.origin.y) < 1.0 and _crosses(poly, points, back, hole):
			continue
		copy.add_polygon(poly)
	return copy


func _crosses(poly: PackedInt32Array, points: PackedVector3Array, back: Transform3D, hole: Rect2) -> bool:
	var flat := PackedVector2Array()
	for p in poly:
		var q := back * points[p]
		flat.append(Vector2(q.x, q.z))
	return not Geometry2D.intersect_polygons(flat, PackedVector2Array([hole.position, Vector2(hole.end.x, hole.position.y), hole.end, Vector2(hole.position.x, hole.end.y)])).is_empty()
