## Finds places where a zombie may appear without anybody seeing it happen: far enough away, and
## behind the camera, behind something solid, or lost in the distance. From there they walk in.
class_name SpawnScout

const NEAREST := 45.0        ## never closer than this
const FARTHEST := 130.0      ## further off they'd take all night to arrive
const LOST := 100.0          ## beyond this a figure is too small to notice
const EDGE := 12.0           ## degrees of margin around the picture


## True if none of the players would notice a zombie appearing here right now. Zombies start on the walkable
## ground nearest to `at`, which can be metres away at the edge of the map, so that is the place that counts.
static func hidden(player: Player, at: Vector3, nearest := NEAREST) -> bool:
	if not Net.active:
		return _hidden_from(player, at, nearest)
	return Party.standing(player.get_tree()).all(func(p: Player) -> bool: return _hidden_from(p, at, nearest))


static func _hidden_from(player: Player, at: Vector3, nearest: float) -> bool:
	at = Ground.nearest(player.get_world_3d().navigation_map, at)
	var away := at.distance_to(player.global_position)
	if away < nearest:
		return false
	if away > LOST:
		return true
	var cam := player.camera_rig.camera
	var eye := cam.global_position
	var to := at + Vector3.UP - eye
	var ahead := -cam.global_basis.z
	var size := cam.get_viewport().get_visible_rect().size
	var half := rad_to_deg(atan(tan(deg_to_rad(maxf(cam.fov, 70.0)) * 0.5) * maxf(size.x / maxf(size.y, 1.0), 1.0)))
	if rad_to_deg(absf(Vector2(ahead.x, ahead.z).angle_to(Vector2(to.x, to.z)))) > half + EDGE:
		return true
	var space := player.get_world_3d().direct_space_state
	for height: float in [1.7, 1.0, 0.5]:      # through a fence or under a car, a pair of legs is enough
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + Vector3.UP * height, Layers.WORLD | Layers.STRUCTURE)):
			return false
	return true


## Up to `count` entry points for a crowd, in different directions if possible: the closest markers
## out of sight, then any spot out of sight, and if there is none, the far end of the map.
static func entries(player: Player, count: int) -> Array[Vector3]:
	if Net.active:                   # whoever it is, everybody gets their share of them
		player = Party.random(player.get_tree())
	var origin := player.global_position
	var marks: Array[Vector3] = []
	var sector := Sectors.of(origin)
	for m: Node3D in player.get_tree().get_nodes_in_group("zombie_spawn"):
		if _same_side(player.get_tree(), m.global_position, sector):
			marks.append(m.global_position)
	marks.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(origin) < b.distance_squared_to(origin))
	var out: Array[Vector3] = []
	var wanted := maxi(count * 2, 4)
	for at in marks:
		if out.size() >= wanted or at.distance_to(origin) > FARTHEST:
			break
		if hidden(player, at):
			out.append(at)
	var map := player.get_world_3d().navigation_map
	for i in 30:
		if out.size() >= count:
			break
		var spot := origin + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(NEAREST + 5.0, LOST)
		var at := Ground.nearest(map, spot)
		if at.y < 0.6 and at.distance_to(spot) < 6.0 and _same_side(player.get_tree(), at, sector) and hidden(player, at):
			out.append(at)
	if out.is_empty():
		out = marks.slice(-count)
	out.shuffle()
	return out.slice(0, count)


## Walls are in the way otherwise: they come from the sector the player is in.
static func _same_side(tree: SceneTree, at: Vector3, sector: int) -> bool:
	return Sectors.current(tree) == null or Sectors.of(at) == sector


## A spot around `base` that is out of sight as well, or Vector3.INF.
static func around(player: Player, base: Vector3, spread := 4.0) -> Vector3:
	for i in 4:
		var at := base + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread
		if hidden(player, at):
			return at
	return base if hidden(player, base) else Vector3.INF
