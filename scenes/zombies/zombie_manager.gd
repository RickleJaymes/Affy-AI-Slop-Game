## Owns every zombie: pooling, distance-based update rates, crowd separation, noise dispatch.
## Zombies have no _process of their own; this node ticks them so the cost stays predictable.
class_name ZombieManager
extends Node3D

signal spawned(zombie: Zombie)

const ZOMBIE_SCENE := preload("res://scenes/zombies/zombie.tscn")

@export var pool_size := 120                ## alive cap plus room for corpses
@export var paths_per_tick := 7             ## navmesh queries allowed per physics tick
@export_group("Update tiers (meters)")
@export var near_distance := 22.0
@export var far_distance := 48.0
@export_group("Visual LOD (meters)")
@export var lod_reduced := 20.0
@export var lod_far := 55.0

## Seconds between think() calls for tiers near / mid / far.
const THINK_INTERVALS: Array[float] = [0.1, 0.25, 0.6]
## After dark they are quicker, hit harder and take more.
const NIGHT_HEALTH := 1.0
const NIGHT_BLOWS := 1.15
const NIGHT_HASTE := 1.08
const CELL := 1.5              # separation grid cell size
const SEPARATION_RADIUS := 0.95
const PATH_TIME := 1200         # microseconds per tick after which path searches wait
const CLOSE := 5.0              # metres; full collision checks every tick
## The closest ones move on every tick, those behind them on every second, then on every third, the rest of a big crowd on every fourth.
const FRONT_ROW := 30
const SECOND_ROW := 115
const THIRD_ROW := 185
const MUFFLED := 0.55        ## what a wall in between leaves of a small sound
const CARRIES := 0.9         ## and of a big one, which goes over the roofs
const RANK_EVERY := 12          # ticks between two looks at who stands where
const SHADOWS := 40             # so many of the closest have one
const DETAILED := 130           # so many bend their knees, as long as the rest is some way off
const BLOW_GAP := 0.75          # seconds between two of them striking at the same player
const BLOW_GAP_OPEN := 0.2      # and at one who has no guard up
const STEERING := 26            # so many of the closest look where the others are going, see Zombie.set_steering
const GROAN_GAP := 0.7         # at most one idle groan this often

static var haste := 1.0          ## what their speed is multiplied by
static var fury := 1.0           ## what everything they do to people and walls is multiplied by

var player: Player
var people: Array[Player] = []       ## everybody on their feet, looked up once per tick
var nav_map: RID
var _map_build := -1                  # the last one looked at
var _map_complete := false
var _doubtful: Array[RID] = []          # tiles that may be missing from it
var light := {}              ## player -> how much light falls on them, 0..1 (see Exposure)
var tucked := {}             ## player -> whether they press up against something
var marked := false          ## a Marked Day: they all know where everybody is (see OddTown)
var perches := {}                      ## player -> where they are out of reach, see ZombiePerch
var alive_count := 0
var _blows := {}                       # player -> tick in which the last one struck
var met := {}                  # special infected already introduced, by id

var _all: Array[Zombie] = []
var _free: Array[Zombie] = []
var _clock: DayNight
var _night := false
var _corpses: Array[Zombie] = []
var _think_timers := {}        # Zombie -> seconds since last think
var _path_budget := 0
var _path_time := 0            # microseconds spent on paths this tick
var _voice_timer := 0.0
var _frame := 0
var _grid := {}
var _alive: Array[Zombie] = []
var _alive_known := false      # false = _alive has to be collected again


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	nav_map = get_world_3d().navigation_map
	_clock = get_tree().get_first_node_in_group("day_night") as DayNight
	Events.noise_emitted.connect(_on_noise)
	for i in pool_size:
		var z := ZOMBIE_SCENE.instantiate() as Zombie
		z.manager = self
		z.index = i
		add_child(z)
		z.died.connect(_on_zombie_died)
		z.released.connect(_on_zombie_released)
		_all.append(z)
		_free.append(z)


## One of them has found somebody and screams.
func tell_others(z: Zombie) -> void:
	for o in alive_zombies():
		if o != z and o.is_unaware() and o.global_position.distance_to(z.global_position) < ZombieAwareness.TELLS:
			o.hear(z.global_position)              # to the noise, not to who is behind it


## How close they are to finding `who`: 0 = nobody has an idea, 1 = somebody is after them.
func danger_to(who: Player) -> float:
	var most := 0.0
	for z in alive_zombies():
		if z.alarm > most and z.global_position.distance_to(who.global_position) < 60.0 and (not Net.active or Party.nearest(get_tree(), z.global_position) == who):
			most = z.alarm if z.is_unaware() or z.is_hacked() else 1.0
	return most


## True once the navigation map can answer path queries (the map's
## regions arrive a few frames after loading).
## The walking map is put together on other threads, sometimes before every tile of it is there. Then it is built
## once more, and until that is done whole buildings would be out of their reach.
func is_ready_to_spawn() -> bool:
	if _map_complete:
		return true
	var build := NavigationServer3D.map_get_iteration_id(nav_map)
	if build != _map_build:
		_map_build = build
		# Whatever joins on to another tile is in. The rest gets a look, one a frame: it takes a moment each.
		_doubtful = NavigationServer3D.map_get_regions(nav_map).filter(func(r: RID) -> bool: return NavigationServer3D.region_get_connections_count(r) == 0)
	if build == 0:
		return false
	if not _doubtful.is_empty() and _is_on_the_map(_doubtful[-1]):
		_doubtful.pop_back()
	_map_complete = _doubtful.is_empty()
	return _map_complete


func _is_on_the_map(region: RID) -> bool:
	if not region in NavigationServer3D.map_get_regions(nav_map):
		return true                 # a tile of the last town, which has gone by now
	var tile := instance_from_id(NavigationServer3D.region_get_owner_id(region)) as NavigationRegion3D
	if tile == null or not tile.enabled or tile.navigation_mesh.get_polygon_count() == 0:
		return true
	var points := tile.navigation_mesh.get_vertices()
	var middle := Vector3.ZERO
	var poly := tile.navigation_mesh.get_polygon(0)
	for p in poly:
		middle += points[p] / poly.size()
	return NavigationServer3D.map_get_closest_point_owner(nav_map, tile.global_transform * middle) == region


## Spawns from the pool. Returns null only if every zombie is alive already.
func spawn(data: ZombieData, pos: Vector3, hunting := false, health_mult := 1.0) -> Zombie:
	if Net.guest:
		return null                 # the host's come in as echoes
	if _free.is_empty():
		if _corpses.is_empty():
			return null
		_corpses[0].release()   # recycle the oldest corpse early
	var z: Zombie = _free.pop_back()
	var ground := Ground.nearest(nav_map, pos)
	z.tier = _tier_for(ground)
	z.activate(data, ground, hunting, health_mult * _night_health(data))
	_think_timers[z] = randf() * THINK_INTERVALS[z.tier]
	alive_count += 1
	_alive_known = false
	spawned.emit(z)
	return z


## The story sizes its boss itself.
func _night_health(data: ZombieData) -> float:
	return NIGHT_HEALTH if _night and not data.boss else 1.0


## Whoever is around when the sun sets or rises changes along with it, wounds and all.
func _watch_night() -> void:
	var now := _clock != null and _clock.is_night
	fury = NIGHT_BLOWS if now else 1.0
	haste = NIGHT_HASTE if now else 1.0
	if now == _night:
		return
	_night = now
	for z in alive_zombies():
		if not z.data.boss:
			var change := NIGHT_HEALTH if now else 1.0 / NIGHT_HEALTH
			z.health.max_health *= change
			z.health.health *= change


## All of them, in use or not. The place in here is what players' computers call them by.
func pool() -> Array[Zombie]:
	return _all


## Guest: one of the host's, in the same place of the pool.
func spawn_echo(z: Zombie, data: ZombieData, pos: Vector3, generation: int) -> void:
	_free.erase(z)
	z.generation = generation - 1
	z.activate(data, pos, false, _night_health(data))
	z.last_known = pos
	alive_count += 1
	_alive_known = false
	spawned.emit(z)
	if data.boss:
		Events.boss_appeared.emit(z)


## How many of this type are up and about.
func count_of(data: ZombieData) -> int:
	return _all.reduce(func(n: int, z: Zombie) -> int: return n + int(z.is_alive() and z.data == data), 0)


## Warns about a special infected the first time one shows up.
func introduce(data: ZombieData) -> void:
	if met.has(data.id):
		return
	met[data.id] = true
	Events.special_met.emit(data)


## Shared by everybody who asks until somebody spawns or dies: read it, don't change it.
func alive_zombies() -> Array[Zombie]:
	if not _alive_known:
		_alive = _all.filter(func(z: Zombie) -> bool: return z.is_alive())      # a new list: somebody may still be going through the old one
		_alive_known = true
	return _alive


func despawn_all() -> void:
	for z in _all:
		if z.active:
			z.release()


## How far zombies see `who`, 1 = full range. Darkness hides people, a flashlight gives them away.
func visibility(who: Player = null) -> float:
	who = who if who else player
	var seen := who.role.mult(&"visibility")
	if marked:
		return maxf(seen, 1.0) * 1.5
	if who.flashlight.on:
		return seen * 1.15
	return seen * Exposure.seen_in(light.get(who, 1.0))


## All of it together, posture and speed as well: the share of its range at which one that suspects nothing sees `who`.
func conspicuous(who: Player) -> float:
	return 0.0 if who.is_hidden() else visibility(who) * Exposure.outline(who, tucked.get(who, false) and not marked)


## Looks up a zombie's way unless enough of that was done this tick. A long path takes over a
## millisecond, so a few at once would be felt as a hitch.
func find_path(z: Zombie) -> void:
	if _path_budget <= 0 or _path_time > PATH_TIME:
		return
	_path_budget -= 1
	var start := Time.get_ticks_usec()
	z.nav.compute(nav_map, z.global_position, z.tier == 0)
	_path_time += Time.get_ticks_usec() - start


## A crowd takes turns, so that nobody goes down before they can do something about it. The big ones don't wait.
func may_strike(z: Zombie) -> bool:
	if z.data.boss or z.data.elite:
		return true
	var who := z.player()
	var since := _frame - int(_blows.get(who, -1000))
	if since < roundi((BLOW_GAP_OPEN if who.weapons.is_open() or who.is_reeling() else BLOW_GAP) * Engine.physics_ticks_per_second):
		return false
	_blows[who] = _frame
	return true


func take_voice() -> bool:
	if _voice_timer > 0.0:
		return false
	_voice_timer = GROAN_GAP
	return true


func _physics_process(delta: float) -> void:
	_frame += 1
	_watch_night()
	_path_budget = paths_per_tick
	_path_time = 0
	_voice_timer -= delta
	people = Party.standing(get_tree())
	if _frame % RANK_EVERY == 0:
		_rank_all()
		for p in people:
			light[p] = move_toward(light.get(p, 1.0), Exposure.light_at(p, _clock), 0.4)
			tucked[p] = Exposure.tucked(p)
		if not Net.guest:
			for p in people:
				perches[p] = ZombiePerch.look_up_to(p, nav_map)
	if Net.guest:
		_echo(delta)
		return
	if _frame % 3 == 0:
		_rebuild_grid()
	for i in _all.size():
		var z := _all[i]
		if not z.active:
			continue
		if z.state_id != &"dead":
			_think_timers[z] += delta
			if _think_timers[z] >= THINK_INTERVALS[z.tier] * (1.0 if z.pace == 1 else 1.8):
				var elapsed: float = _think_timers[z]
				_think_timers[z] = 0.0
				z.tier = _tier_for(z.global_position)
				if z.tier == 2:
					z.nav.leave_agent()
				z.set_steering(z.tier == 0 and z.rank < STEERING)
				z.max_slides = 4 if z.tier == 0 else 2
				z.slide_every = _slide_rate(z)
				z.model.set_lod(_lod_for(z))
				z.model.pose_every = _pose_rate(z)
				z.think(elapsed)
			if z.tier < 2 and (_frame + i) % (3 * z.pace) == 0:
				z.separation = _separation_for(z)
		if z.pace == 1 or z.leap != Vector3.ZERO:
			z.tick(delta)
		elif (_frame + i) % z.pace == 0:
			z.tick(delta * z.pace)


## How far forward in the crowd everybody is, seen from the closest player.
func _rank_all() -> void:
	var order := []
	var spots: Array[Vector3] = []
	for p in people:
		spots.append(p.global_position)
	if spots.is_empty():
		spots.append(player.global_position)
	for z in alive_zombies():
		var at := z.global_position
		var d := INF
		for s in spots:
			d = minf(d, at.distance_squared_to(s))
		order.append([d, z.index])
	order.sort()
	var front := FRONT_ROW * mini(spots.size(), 2)
	for i in order.size():
		var z := _all[order[i][1]]
		z.rank = i
		z.pace = 1 if i < front else (2 if i < SECOND_ROW else (3 if i < THIRD_ROW else 4))


## Guest: moves the host's zombies along and keeps an eye on what they cost to draw.
func _echo(delta: float) -> void:
	for i in _all.size():
		var z := _all[i]
		if not z.active:
			continue
		if (_frame + i) % 15 == 0 and z.state_id != &"dead":
			z.model.set_lod(_lod_for(z))
			z.model.pose_every = _pose_rate(z)
			z.groan(15.0 * delta)
			if z.data.tip and z.global_position.distance_to(player.global_position) < 26.0:
				introduce(z.data)
		if z.pace == 1 or z.state_id == &"special":
			ZombieEcho.tick(z, delta)
		elif (_frame + i) % z.pace == 0:
			ZombieEcho.tick(z, delta * z.pace)


func _tier_for(pos: Vector3) -> int:
	var d := INF
	for p in people:
		d = minf(d, pos.distance_to(p.global_position))
	return 0 if d < near_distance else (1 if d < far_distance else 2)


## In the open, bodies further off check what they bump into only now and then (see Zombie._move).
func _slide_rate(z: Zombie) -> int:
	if z.on_stairs:
		return 1
	if z.pace > 1:
		return 2
	var d := z.distance_to_player()
	return 1 if d < CLOSE else (2 if d < near_distance else 3)


## Behind the camera only shadows show how a zombie walks.
func _pose_rate(z: Zombie) -> int:
	var camera := player.camera_rig.camera
	var to := z.global_position - camera.global_position
	var distance := z.global_position.distance_to(player.global_position)
	if distance > 5.0 and to.dot(-camera.global_basis.z) < 0.0:
		return 5 if z.pace == 1 else 3
	return 1 if distance < 12.0 or z.pace >= 3 else (2 if distance < 32.0 or z.pace == 2 else 3)


func _lod_for(z: Zombie) -> ZombieModel.Lod:
	var d := z.global_position.distance_to(player.global_position)
	if d < lod_reduced and z.rank < SHADOWS:
		return ZombieModel.Lod.FULL
	return ZombieModel.Lod.REDUCED if d < (lod_far if z.rank < DETAILED else lod_reduced) else ZombieModel.Lod.FAR


# ---------------------------------------------------------------- crowd separation

func _rebuild_grid() -> void:
	_grid.clear()
	for z in _all:
		if z.active and z.tier < 2 and z.state_id != &"dead":
			var key := _cell(z.global_position)
			if _grid.has(key):
				_grid[key].append(z)
			else:
				_grid[key] = [z]


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


## Velocity that pushes a zombie away from its neighbours so hordes spread instead of stacking.
func _separation_for(z: Zombie) -> Vector3:
	var push := Vector3.ZERO
	var c := _cell(z.global_position)
	for x in range(c.x - 1, c.x + 2):
		for y in range(c.y - 1, c.y + 2):
			for other: Zombie in _grid.get(Vector2i(x, y), []):
				if other == z:
					continue
				var away := z.global_position - other.global_position
				away.y = 0.0
				var dist := away.length()
				var radius := SEPARATION_RADIUS * 0.5 * (z.data.width_scale + other.data.width_scale)
				if dist < 0.01:
					push += Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
				elif dist < radius:
					push += away / dist * (1.0 - dist / radius)
	return (push * 2.6).limit_length(2.2)


# ---------------------------------------------------------------- events

## Something that didn't come from the players, but that all of them turn around for.
func call_everybody(pos: Vector3, radius: float) -> void:
	for z in alive_zombies():
		if not z.pinned and z.global_position.distance_to(pos) <= radius:
			z.hear(pos)


func _on_noise(pos: Vector3, radius: float, source: Node) -> void:
	if Net.ghost:
		return
	if Net.guest:
		Net.horde.noise(pos, radius)
		return
	var through := radius * lerpf(MUFFLED, CARRIES, clampf((radius - 14.0) / 50.0, 0.0, 1.0))
	for z in _all:
		if z == source or not z.is_alive():
			continue
		var far := z.global_position.distance_to(pos)
		if far <= radius * z.data.hearing and (far <= through * z.data.hearing or not _wall_between(z, pos)):
			z.hear(pos)


func _wall_between(z: Zombie, at: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, z.eye_position(), Layers.WORLD | Layers.STRUCTURE)).is_empty()


func _on_zombie_died(z: Zombie) -> void:
	alive_count -= 1
	_alive_known = false
	_corpses.append(z)


func _on_zombie_released(z: Zombie) -> void:
	_alive_known = false
	if _corpses.has(z):
		_corpses.erase(z)
	else:
		alive_count -= 1   # despawned while alive
	_free.append(z)
