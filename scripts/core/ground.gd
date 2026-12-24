## The walkable spot nearest to a place. NavigationServer3D.map_get_closest_point goes through every
## polygon of the town for that, about a millisecond each time; here only the tiles close by are asked.
class_name Ground

const REMEMBER := 2000

static var _map: RID
static var _version := -1
static var _looked := -1            # when it last made sure that these are still the tiles
static var _tiles: Array[RID] = []
static var _bounds: Array[AABB] = []
static var _known := {}             # place -> answer: markers are asked about over and over


static func nearest(map: RID, to: Vector3) -> Vector3:
	_keep_up(map)
	if _known.has(to):
		return _known[to]
	var best := Vector3.INF
	var reach := INF
	# The tile it stands in first: after that hardly any other can be closer.
	for around: bool in [false, true]:
		for i in _tiles.size():
			var box := _bounds[i]
			var gap := to.distance_to(to.clamp(box.position, box.end))
			if (gap > 0.0) != around or gap >= reach:
				continue
			var at := NavigationServer3D.region_get_closest_point(_tiles[i], to)
			var d := at.distance_to(to)
			if d < reach:
				reach = d
				best = at
	if not best.is_finite():        # the town is still being put together
		return NavigationServer3D.map_get_closest_point(map, to)
	if _known.size() >= REMEMBER:
		_known.clear()
	_known[to] = best
	return best


## A new run brings new tiles under the same map. They only ever change between two ticks.
static func _keep_up(map: RID) -> void:
	var now := Engine.get_physics_frames() * 2 + int(Engine.is_in_physics_frame())
	if now == _looked and map == _map:
		return
	_looked = now
	var tiles := NavigationServer3D.map_get_regions(map)
	var version := NavigationServer3D.map_get_iteration_id(map)
	if map == _map and version == _version and tiles == _tiles:
		return
	_map = map
	_version = version
	_tiles = tiles
	_known.clear()
	_bounds.clear()
	for tile in tiles:
		_bounds.append(NavigationServer3D.region_get_bounds(tile))
