## Follows a navmesh path with cheap, budgeted repathing (cheaper than one NavigationAgent3D each).
class_name ZombieNavigator
extends RefCounted

const WAYPOINT_RADIUS := 0.45

var destination := Vector3.ZERO
var arrived := true

var _path := PackedVector3Array()
var _index := 0
var _age := 0.0
var _path_goal := Vector3.INF


func clear() -> void:
	_path = PackedVector3Array()
	_index = 0
	_path_goal = Vector3.INF
	arrived = true


func set_destination(p: Vector3) -> void:
	destination = p
	arrived = false


## True when the path is missing, stale, or the goal moved noticeably (tolerance grows with distance).
func needs_path(from: Vector3) -> bool:
	if arrived:
		return false
	if _path.is_empty():
		return true
	var drift := _path_goal.distance_to(destination)
	return drift > maxf(0.8, from.distance_to(destination) * 0.15) or _age > 4.0


func compute(map: RID, from: Vector3) -> void:
	_path = NavigationServer3D.map_get_path(map, from, destination, true)
	_index = 1 if _path.size() > 1 else 0
	_path_goal = destination
	_age = 0.0


## Flat direction toward the next waypoint; zero when finished or waiting for a path.
func direction(from: Vector3, delta: float) -> Vector3:
	_age += delta
	while _index < _path.size():
		var to := _path[_index] - from
		to.y = 0.0
		if to.length() > WAYPOINT_RADIUS:
			return to.normalized()
		_index += 1
	if not _path.is_empty():
		arrived = true
	return Vector3.ZERO


## Ground height along the path, for distant zombies that skip physics.
func waypoint_height(fallback: float) -> float:
	return _path[_index].y if _index < _path.size() else fallback


func next_waypoint(fallback: Vector3) -> Vector3:
	return _path[_index] if _index < _path.size() else fallback
