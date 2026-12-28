## Automated test of the town: every place can be reached, the day turns into night and back, the
## horde arrives, and light, sound and maps follow.
## Run: godot --headless --fixed-fps 60 --path . -- --town-test[=map|cars|walk|routes|night|haunts|life|spawns|ways]   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const REACH := 1.3

var _manager: ZombieManager
var _spawner: WaveSpawner
var _clock: DayNight
var _hud: Node
var _start_pos: Vector3


func _run() -> void:
	seed(4242)
	_manager = get_parent().get_node("Zombies")
	_spawner = get_parent().get_node("WaveSpawner")
	_clock = get_parent().clock
	_hud = get_parent().get_node("HUD")
	_clock.running = false
	_player.health.invulnerable = true
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.5)
	_start_pos = _player.global_position
	Sectors.current(get_tree()).open_up_to(9, false)
	await _wait(0.5)
	_test_probes()
	await _test_ground()
	if argument in ["", "map"]:
		_test_places()
		_test_containers()
		_test_loot_spots()
		_test_supplies()
		await _test_hud()
		_test_automatic_quality()
		await _test_light()
		_test_wear()
	if argument in ["", "cars"]:
		_test_cars()
		_test_pumps()
	if argument in ["", "ways"]:
		_test_long_runs()
		_test_two_ways()
		await _test_holes()
		await _test_place_sounds()
	if argument in ["", "ladders"]:
		await _test_ladders()
	if argument in ["", "walk"]:
		_test_windows()
		await _test_walks()
		await _test_edges()
		await _test_surfaces()
	if argument in ["", "routes"]:
		await _test_zombie_routes()
	if argument in ["", "haunts"]:
		await _test_haunts()
	if argument in ["", "life"]:
		await _test_life()
	if argument in ["", "spawns"]:
		await _test_spawns()
	if argument in ["", "night"]:
		await _test_flashlight()
		await _test_day_and_night()


# ---------------------------------------------------------------- the map

## They are cover and something to search, nobody gets one going.
func _test_cars() -> void:
	var wrecks := []
	var driven := []
	for n: Node in get_parent().find_children("*", "", true, false):
		if n is VehicleBody3D:
			driven.append(n.name)
		elif n is StaticBody3D and n.has_meta(&"vehicle"):
			wrecks.append(n)
		elif n is Interactable:
			var says: String = n.prompt.to_lower()
			if says.begins_with("drive ") or says.begins_with("ride "):
				driven.append(n.prompt)
	_check(not wrecks.is_empty() and driven.is_empty() and get_tree().get_nodes_in_group("car_spot").is_empty(), "every car is a wreck %s" % [driven])


func _test_pumps() -> void:
	var gas := GasPumps.of(get_tree())
	_check(gas._pumps.size() == 2, "two pumps at the station")
	var had := _player.inventory.count(&"gas_can")
	gas._crank(_player, gas._pumps[0])
	_check(_player.inventory.count(&"gas_can") == had + 1 and gas.left == GasPumps.TANK - 20.0, "a pump fills a can")
	gas.set_left(5.0)
	gas._crank(_player, gas._pumps[1])
	_check(_player.inventory.count(&"gas_can") == had + 1 and gas.left == 5.0, "until it is dry")
	_player.inventory.take(&"gas_can", 1)
	_player.role.choose(CharacterData.find(&"rick"))
	var state := RunState.capture(get_parent())
	_check(state.gas == 5.0 and not state.has("cars"), "a saved run knows what is left")
	state.erase("gas")                                   # one from 4.1, with cars that still drove
	state.cars = {"left": 340.0, "tank": 900.0, "cars": [{"at": Transform3D.IDENTITY, "fuel": 9.0, "trunk": null}]}
	state.stats = GameState.save_state()
	RunState.apply(get_parent(), state)
	_check(gas.left == 340.0, "and an old one with cars in it still loads")


## The usual search gives up after some distance; here the whole map counts.
func _long_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var q := NavigationPathQueryParameters3D.new()
	q.map = _manager.nav_map
	q.start_position = from
	q.target_position = to
	q.path_search_max_polygons = 0
	var r := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, r)
	return r.path


## Horizontal gap between `to` and the closest point the navmesh path gets to.
func _path_gap(from: Vector3, to: Vector3) -> float:
	var path := _long_path(from, to)
	if path.is_empty():
		return INF
	var end := path[-1]
	return Vector2(end.x - to.x, end.z - to.z).length() + maxf(absf(end.y - to.y) - 0.6, 0.0) * 4.0


func _test_places() -> void:
	for group: String in ["zombie_spawn", "zombie_lurk", "loot_spawn"]:
		var lost: Array[String] = []
		var nodes := get_tree().get_nodes_in_group(group)
		for m: Node3D in nodes:
			var gap := _path_gap(_start_pos, m.global_position)
			if gap > REACH:
				lost.append("%s (%.1f m off)" % [m.global_position.snapped(Vector3.ONE * 0.1), gap])
		_check(nodes.size() > 10 and lost.is_empty(), "all %d %s markers can be reached on foot %s" % [nodes.size(), group, lost.slice(0, 8)])


func _test_containers() -> void:
	var lost: Array[String] = []
	var hidden: Array[String] = []
	var containers := get_tree().get_nodes_in_group("loot_container")
	var space := _player.get_world_3d().direct_space_state
	for c: LootContainer in containers:
		var front := c.global_position + c.global_basis.z * (c.data.size.z * 0.5 + 0.7)
		var name_at := "%s %s" % [c.data.display_name, c.global_position.snapped(Vector3.ONE * 0.1)]
		var stand := NavigationServer3D.map_get_closest_point(_manager.nav_map, front)
		if _path_gap(_start_pos, stand) > REACH or Vector2(stand.x - front.x, stand.z - front.z).length() > 1.1:
			lost.append(name_at)
			continue
		var target := c.global_position + Vector3.UP * c.data.size.y * 0.5
		var ray := PhysicsRayQueryParameters3D.create(stand + Vector3.UP * 1.4, target, Layers.WORLD, [_player.get_rid()])
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and hit.collider != c and hit.position.distance_to(target) > c.data.size.length() * 0.5 + 0.25:
			hidden.append(name_at)
	_check(containers.size() >= 50 and lost.is_empty(), "all %d containers can be walked up to %s" % [containers.size(), lost.slice(0, 8)])
	_check(hidden.is_empty(), "nothing stands in front of a container %s" % [hidden.slice(0, 8)])


func _test_loot_spots() -> void:
	var stuck: Array[String] = []
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.12
	q.shape = ball
	q.collision_mask = Layers.WORLD
	for m: Node3D in get_tree().get_nodes_in_group("loot_spawn"):
		q.transform = Transform3D(Basis.IDENTITY, m.global_position + Vector3.UP * 0.3)
		if not _player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			stuck.append(str(m.global_position.snapped(Vector3.ONE * 0.1)))
	_check(stuck.is_empty(), "no loose item is buried in a wall %s" % [stuck.slice(0, 8)])
	_check(get_tree().get_nodes_in_group("pickup").size() > 20, "loose loot lies around (%d)" % get_tree().get_nodes_in_group("pickup").size())


func _test_hud() -> void:
	_check(_hud.get_node("Minimap").visible, "the minimap shows in the town")
	await _tap("map")
	await _wait(0.1)
	_check(_hud.get_node("BigMap").visible and _hud.get_node("Vitals").modulate.a == 0.0, "M opens the map over the HUD")
	await _tap("map")
	await _wait(0.1)
	_check(not _hud.get_node("BigMap").visible and _hud.get_node("Vitals").modulate.a == 1.0, "and closes it again")
	for item: ItemData in Items.all():
		if ItemIcon._picture(item, false) == null:
			_check(false, "%s has a picture" % item.id)


func _test_automatic_quality() -> void:
	var before := Graphics.level()
	var full := get_viewport().scaling_3d_scale
	for i in 30:
		Graphics.watch(1.0, 60.0)
	_check(Graphics.level() == before, "smooth frame rates leave the quality alone")
	var limit: Variant = Settings.get_value("fps_limit")
	Settings.set_value("fps_limit", 30)
	for i in 30:
		Graphics.watch(1.0, 29.0)
	_check(get_viewport().scaling_3d_scale == full, "a frame limit is not mistaken for a slow machine")
	Settings.set_value("fps_limit", limit)
	for i in 5:
		Graphics.watch(7.0, 1.0)
	_check(get_viewport().scaling_3d_scale == full and Graphics.level() == before, "nor is loading the town")
	for i in 15:
		Graphics.watch(1.0, 25.0)
	_check(Graphics.level() == before and get_viewport().scaling_3d_scale < full * 0.9, "a slow game first renders a little smaller")
	for i in 30:
		Graphics.watch(1.0, 25.0)
	_check(Graphics.level() < before, "automatic quality steps down when the game gets slow (%d to %d)" % [before, Graphics.level()])


# ---------------------------------------------------------------- on foot

## Steers the player along the navmesh. Returns how far from the goal they ended up.
func _walk_to(goal: Vector3, seconds: float) -> float:
	var path := NavigationServer3D.map_get_path(_manager.nav_map, _player.global_position, goal, true)
	var next := 1
	var time := 0.0
	var stuck := 0.0
	while next < path.size() and time < seconds:
		var to := path[next] - _player.global_position
		to.y = 0.0
		if to.length() < 0.45:
			next += 1
			continue
		_player.camera_rig.yaw = atan2(-to.x, -to.z)
		Input.action_press("move_forward")
		await get_tree().physics_frame
		time += 1.0 / 60.0
		stuck = stuck + 1.0 / 60.0 if _player.get_horizontal_speed() < 0.5 else 0.0
		if stuck > 0.5:                      # a parked car: people walk around it
			for way: String in ["move_back", "move_left" if int(time) % 2 else "move_right"]:
				Input.action_release("move_forward")
				Input.action_press(way)
				await _wait(0.6)
				Input.action_release(way)
			time += 1.2
			stuck = 0.0
			path = NavigationServer3D.map_get_path(_manager.nav_map, _player.global_position, goal, true)
			next = 1
	Input.action_release("move_forward")
	var off := _player.global_position - goal
	return Vector2(off.x, off.z).length()


func _put(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(0.15)


## Whole panes hold bodies back, but neither eyes nor bullets.
func _test_windows() -> void:
	var panes := get_tree().root.find_children("Panes", "StaticBody3D", true, false)[0] as StaticBody3D
	var space := _player.get_world_3d().direct_space_state
	var through: Array[Vector3] = []
	var blind := 0
	for cs: CollisionShape3D in panes.get_children():
		var t := cs.global_transform.orthonormalized()
		var across := t.basis.z if (cs.shape as BoxShape3D).size.z < 0.2 else t.basis.x
		var from := Transform3D(Basis.IDENTITY, t.origin + across * 0.6 - Vector3.UP * 0.9)
		# From both sides: furniture right behind the glass can push the figure out again on one of them.
		var back := Transform3D(Basis.IDENTITY, from.origin - across * 1.2)
		if not _player.test_move(from, across * -1.2) and not _player.test_move(back, across * 1.2):
			through.append(t.origin.snapped(Vector3.ONE * 0.1))
		blind += int(not space.intersect_ray(PhysicsRayQueryParameters3D.create(t.origin + across * 0.07 + Vector3.ONE * 0.09, t.origin - across * 0.07 + Vector3.ONE * 0.09, Layers.WORLD)).is_empty())
	_check(panes.get_child_count() > 30 and through.is_empty() and blind < panes.get_child_count() / 10.0, "nobody walks through %d closed windows (open: %s, %d block the view)" % [panes.get_child_count(), through, blind])


## Really walks through the front doors of a sample of buildings.
func _test_walks() -> void:
	var goals: Array[Vector3] = []
	for m: Node3D in get_tree().get_nodes_in_group("zombie_lurk"):
		if goals.all(func(g: Vector3) -> bool: return g.distance_to(m.global_position) > 14.0):
			goals.append(m.global_position)
	var failed: Array[String] = []
	for g in goals:
		# Start some way back along the route, outside the building.
		var path := _long_path(_start_pos, g)
		var back := 0.0
		var i := path.size() - 1
		while i > 0 and back < 16.0:
			back += path[i].distance_to(path[i - 1])
			i -= 1
		await _put(path[i] + Vector3.UP * 0.1)
		var off := await _walk_to(g, 26.0)
		if off > 1.2:
			failed.append("%s stopped at %s" % [g.snapped(Vector3.ONE * 0.1), _player.global_position.snapped(Vector3.ONE * 0.1)])
	_check(goals.size() >= 12 and failed.is_empty(), "the player can walk into %d buildings %s" % [goals.size(), failed.slice(0, 6)])


func _test_edges() -> void:
	var escaped: Array[String] = []
	var stuck := 0
	for i in 12:
		var a := TAU * i / 12.0
		var out := Vector3(sin(a), 0, cos(a))
		var from := NavigationServer3D.map_get_closest_point(_manager.nav_map, out * (Town.HALF - 14.0))
		await _put(from + Vector3.UP * 0.1)
		_player.camera_rig.yaw = atan2(-out.x, -out.z)
		Input.action_press("move_forward")
		await _wait(3.5)
		Input.action_release("move_forward")
		var p := _player.global_position
		if from.distance_to(p) < 1.0:
			stuck += 1
		if absf(p.x) > Town.HALF or absf(p.z) > Town.HALF or p.y < -1.0:
			escaped.append(str(p.snapped(Vector3.ONE * 0.1)))
	_check(escaped.is_empty() and stuck < 6, "nobody walks off the edge of the map %s" % [escaped])


func _test_surfaces() -> void:
	var steps := _player.get_node("Footsteps") as Footsteps
	var wrong: Array[String] = []
	for spot: Array in [[Vector3(0, 0.1, 25), [&"concrete"]], [Vector3(-9, 0.1, 47), [&"grass", &"dirt"]], [Vector3(-41.0, 0.1, -61.6), [&"wood"]], [Vector3(-22.4, 0.1, -9.6), [&"concrete"]]]:
		await _put(spot[0])
		var before := steps.steps
		_player.camera_rig.yaw = 0.0
		Input.action_press("move_forward")
		await _wait(0.9)
		Input.action_release("move_forward")
		if steps.steps == before or not steps.surface in spot[1]:
			wrong.append("%s sounds like %s" % [spot[0], steps.surface])
	_check(wrong.is_empty(), "footsteps match the ground %s" % [wrong])
	var shards := get_tree().get_nodes_in_group("shards")
	var lost := []
	for m: Node3D in shards:
		await _put(m.global_position + Vector3.UP * 0.1) if lost.size() + shards.find(m) < 12 else null
		if not Town.on_shards(m.global_position + Vector3.UP * 0.02):
			lost.append(m.global_position)
	_check(shards.size() > 20 and lost.is_empty(), "broken glass in %d places" % shards.size())
	_check(Town.surface_below(_player) == &"glass", "crunches underfoot")


## Hunters from far corners find their way to someone hiding in a house.
func _test_zombie_routes() -> void:
	await _put(Vector3(-41.0, 0.1, -61.6))
	var home := Sectors.of(_player.global_position)           # walls and gates keep the others out
	var entries := get_tree().get_nodes_in_group("zombie_spawn").filter(func(e: Node3D) -> bool: return Sectors.of(e.global_position) == home)
	entries.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(_player.global_position) > b.global_position.distance_to(_player.global_position))
	var walker: ZombieData = load("res://resources/zombies/runner.tres")
	var pack: Array[Zombie] = []
	for i in 6:
		pack.append(_manager.spawn(walker, (entries[i % entries.size()] as Node3D).global_position, true))
	var waited := 0.0
	while waited < 110.0 and pack.any(func(z: Zombie) -> bool: return z.distance_to_player() > 4.0):
		await _wait(1.0)
		waited += 1.0
	var late: Array[String] = []
	for z in pack:
		if z.distance_to_player() > 4.0:
			late.append("%s %s" % [z.global_position.snapped(Vector3.ONE * 0.1), z.state_id])
	_check(late.is_empty(), "runners from the far end of the sector reach a house in %d s %s" % [waited, late])
	_manager.despawn_all()


# ---------------------------------------------------------------- night

func _test_flashlight() -> void:
	await _tap("flashlight")
	_check(_player.flashlight.on and _player.flashlight.visible, "T switches the flashlight on")
	var lit := _manager.visibility()
	await _tap("flashlight")
	_check(not _player.flashlight.on and _manager.visibility() < lit, "a flashlight makes the player easier to see (%.2f, %.2f)" % [lit, _manager.visibility()])
	_put(Vector3(3.6, 0.1, 12.5))
	await _wait(1.0)
	var sunny := _manager.visibility()
	_put((get_tree().get_first_node_in_group("tally_wall") as Node3D).global_transform * Vector3(0, -1.3, 1.5))
	await _wait(1.0)
	_check(_manager.visibility() < sunny * 0.7, "they see less of somebody in the shade (%.2f, %.2f)" % [sunny, _manager.visibility()])
	var lamp := OmniLight3D.new()
	lamp.light_energy = 1.5
	lamp.omni_range = 6.0
	lamp.add_to_group(Exposure.LAMPS)
	get_parent().add_child(lamp)
	lamp.global_position = _player.global_position + Vector3.UP * 2.2
	var dim := _manager.visibility()
	await _wait(1.0)
	_check(_manager.visibility() > dim * 1.15 and _manager.visibility() < 0.97, "and more of them below a lamp (%.2f, %.2f)" % [dim, _manager.visibility()])
	lamp.queue_free()
	var houses := []
	for m: Node3D in get_tree().get_nodes_in_group("hide_spot").slice(0, 12):
		_put(m.global_position + Vector3.UP * 0.1)
		await _wait(0.7)
		houses.append(snappedf(float(_manager.light[_player]), 0.01))
	print("  info light at twelve hiding places: %s" % [houses])
	_put(Vector3(3.6, 0.1, 12.5))
	await _wait(1.0)
	_clock.set_time(1, 12.0)
	_check(_manager.visibility() >= 1.0, "zombies see normally by day")


## Whatever sends zombies, nobody ever appears close by or in plain sight. The player walks through
## town meanwhile, looking around.
func _test_spawns() -> void:
	var seen := {}              # what sent them -> [how many, closest, popped up in view]
	var now := [""]
	_manager.spawned.connect(func(z: Zombie) -> void:
		if not seen.has(now[0]):
			seen[now[0]] = [0, INF, 0]
		var s: Array = seen[now[0]]
		s[0] += 1
		s[1] = minf(s[1], z.distance_to_player())
		s[2] += int(z.distance_to_player() < 95.0 and _in_plain_sight(z.global_position)))
	_clock.set_time(2, 12.0)
	var stops := [Vector3(3, 0, 12), Vector3(-30, 0, 4), Vector3(30, 0, 34), Vector3(0, 0, -50), Vector3(-70, 0, 14), Vector3(60, 0, 6), Vector3(-18, 0, -21)]
	var works := {
		"night": func() -> void: _spawner.prowl(6),
		"pack": func() -> void: _spawner.send(9, 3),
		"wailer": func() -> void: _spawner.call_reinforcements(6),
		"loners": func() -> void: _spawner.spawn_ambient(8),
		"residents": func() -> void: _spawner.residents = Residents.new(_spawner); _spawner.residents.update(0.0),
		"siege": func() -> void: _spawner.start_siege(60),
		"foreman": func() -> void: _spawner.send_boss(),
	}
	for work: String in works:
		now[0] = work
		for stop: Vector3 in stops:
			_spawner.stop()
			_manager.despawn_all()
			await _put(NavigationServer3D.map_get_closest_point(_manager.nav_map, stop) + Vector3.UP * 0.05)
			_player.camera_rig.yaw = randf() * TAU
			await _wait(0.1)
			works[work].call()
			for i in 5:
				_player.camera_rig.yaw += 0.35
				_spawner.timer = 0.0
				await _wait(0.15)
		var s: Array = seen.get(work, [0, 0.0, 0])
		_check(s[0] > 0 and s[2] == 0 and s[1] >= (16.0 if work == "residents" else 39.0), "%s: %d appeared, the closest %.0f m off, %d in plain sight" % [work, s[0], s[1], s[2]])
	_spawner.stop()
	_manager.despawn_all()


func _in_plain_sight(at: Vector3) -> bool:
	var cam := _player.camera_rig.camera
	for height: float in [0.5, 1.0, 1.7]:
		var p := at + Vector3.UP * height
		if cam.is_position_in_frustum(p) and not _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p, Layers.WORLD | Layers.STRUCTURE)):
			return true
	return false


func _test_day_and_night() -> void:
	var sound := get_parent().get_node("Soundscape") as Soundscape
	var heard := {"night": 0, "day": 0, "cleared": 0}
	Events.night_started.connect(func(d: int) -> void: heard.night = d)
	Events.day_started.connect(func(d: int) -> void: heard.day = d)
	Events.wave_cleared.connect(func(w: int) -> void: heard.cleared = w)
	await _put(_start_pos)
	_clock.set_time(1, 13.0)
	_clock.set_time(1, 19.0)
	_spawner._begin()
	await _wait(0.2)
	_check(_manager.alive_count >= 2 and _manager.alive_count <= 10, "a handful of them are close by (%d)" % _manager.alive_count)
	var calm := _spawner.residents.most(1)
	var loner := _manager.spawn(load("res://resources/zombies/walker.tres"), _start_pos + Vector3(6, 0, 0))
	loner.pinned = true
	loner.health.health = loner.health.max_health * 0.5
	var by_day := loner.health.max_health
	_check(ZombieManager.fury == 1.0, "by day a walker is a walker (%d health)" % by_day)
	_clock.running = true
	await _wait(_clock.seconds_until_dusk() + 1.0)
	_check(ZombieManager.fury > 1.0, "after dark it is worse (%d health, %.1f times the harm)" % [loner.health.max_health, ZombieManager.fury])
	loner.release()
	_check(heard.night == 1 and _clock.is_night, "night falls")
	_check(_spawner.residents.most(1) > calm, "and there are more of them (%d, by day %d)" % [_spawner.residents.most(1), calm])
	await _wait(60.0)
	_check(_clock.darkness == 0.0 and _clock.clock_text() == "4:00 PM", "and it does not get dark")
	var tunes := func() -> int: return sound.find_children("*", "AudioStreamPlayer", true, false).filter(func(p: AudioStreamPlayer) -> bool: return p.bus == AudioManager.MUSIC).size()
	_check(tunes.call() == 0 and not Jukebox.is_on(get_tree()), "no music unless somebody puts it on")
	_player.health.invulnerable = true
	var pack := _spawner.send(5, 3)
	var waited := 0
	while waited < 60 and not pack.any(func(z: Zombie) -> bool: return z.distance_to_player() < 6.0):
		await _wait(1.0)
		waited += 1
	_check(pack.size() > 0 and waited < 60, "a pack that hunts arrives after %d s" % waited)
	await _wait(3.0)
	_check(tunes.call() == 0, "and none when they come, either")
	_test_coming_back()
	_manager.despawn_all()
	Events.noise_emitted.emit(_player.global_position, 90.0, _player)
	_check(_spawner.heat > 20.0, "something loud is remembered (%.0f)" % _spawner.heat)
	var packs := [0]
	var count := func() -> void: packs[0] += 1
	Events.pack_called.connect(count)
	for i in 60:
		Events.noise_emitted.emit(_player.global_position, 70.0, _player)
	Events.pack_called.disconnect(count)
	_check(packs[0] == 1 and _manager.alive_count <= _spawner.config.most_at_once, "two magazines bring one pack, not an army (%d, %d about)" % [packs[0], _manager.alive_count])
	_clock.set_time(2, 5.98)
	await _wait(3.0)
	_check(heard.day >= 2 and not _clock.is_night and heard.cleared == 1, "the sun comes up (day %d), and a night is behind them" % heard.day)
	_check(ZombieManager.fury == 1.0 and _spawner.phase == WaveSpawner.Phase.RESTING, "and the dead calm down")


## The quick way to the nearest walkable spot has to find what the thorough one finds.
## The gates that were just opened have the tiles around them worked out anew in the background, and for that long the
## two may differ. That takes real time, not ticks. A difference that stays is a mistake.
func _test_ground() -> void:
	var began := Time.get_ticks_msec()
	var off := 1
	while off > 0 and Time.get_ticks_msec() - began < 20000:
		off = 0
		for i in 120:
			var at := Vector3(randf_range(-260, 260), randf_range(-1, 6), randf_range(-260, 260))
			var there := NavigationServer3D.map_get_closest_point(_manager.nav_map, at)
			off += int(absf(there.distance_to(at) - Ground.nearest(_manager.nav_map, at).distance_to(at)) > 0.01)
		if off > 0:
			for i in 10:
				await get_tree().physics_frame
	_check(off == 0, "the ground is found the quick way as well (%d of 120 differ, after %.1f s)" % [off, (Time.get_ticks_msec() - began) / 1000.0])
	SpawnScout.entries(_player, 7)
	var start := Time.get_ticks_usec()
	for i in 10:
		SpawnScout.entries(_player, 7)
	print("  info ways in for a horde: %.1f ms" % ((Time.get_ticks_usec() - start) / 10000.0))


func _test_probes() -> void:
	var probes := get_tree().get_nodes_in_group("interior_probe").size()
	var room := int(ProjectSettings.get_setting("rendering/reflections/reflection_atlas/reflection_count"))
	_check(probes > 0 and probes <= room - 16, "room for every reflection probe (%d of %d)" % [probes, room])


## Late afternoon without the orange cast, one thin haze, and rooms that are darker than the street but not black.
func _test_light() -> void:
	var sun := _clock._sun
	var env := _clock.environment
	var up := rad_to_deg(asin(sun.global_basis.z.y))
	_check(up > 15.0 and up < 40.0 and sun.light_color.r > sun.light_color.b and sun.light_color.r - sun.light_color.b < 0.35, "a low sun, warm but not orange (%d degrees up, %s)" % [up, sun.light_color])
	_check(not env.volumetric_fog_enabled and env.fog_enabled and env.fog_light_color.b >= env.fog_light_color.r, "one haze, and it is cool")
	var near := smoothstep(env.fog_depth_begin, env.fog_depth_end, 40.0) * env.fog_density
	var far := smoothstep(env.fog_depth_begin, env.fog_depth_end, 200.0) * env.fog_density
	_check(near < 0.03 and far > 0.1 and far < 0.4, "it hides nobody at 40 m (%d%%), and the wall stands in it (%d%%)" % [near * 100.0, far * 100.0])
	var rooms := get_tree().get_nodes_in_group("interior_probe")
	_check(rooms.all(func(p: ReflectionProbe) -> bool: return p.ambient_color_energy > 1.0 and p.ambient_color_energy < env.ambient_light_energy), "rooms are darker than outside, not black (%.1f of %.1f)" % [rooms[0].ambient_color_energy, env.ambient_light_energy])
	_check(not (env.glow_bloom > 0.0 or env.adjustment_saturation > 1.05 or env.adjustment_contrast > 1.1) and _player.camera_rig.camera.attributes == null, "nothing on top of it: no bloom, no blur, no heavy grading")
	var had: Variant = Settings.get_value("quality")
	var on := []
	var fills := []
	var soft := []
	for q in 4:
		Settings.set_value("quality", float(q), false)
		soft.append(sun.shadow_enabled and sun.light_angular_distance > 0.5)
		on.append([env.ssao_enabled, env.ssil_enabled, env.sdfgi_enabled])
		await get_tree().process_frame
		fills.append(get_tree().get_nodes_in_group("room_fill").size())
	_check(soft == [false, true, true, true], "its shadows are soft wherever the grain of it is smoothed out %s" % [soft])
	_check(on == [[false, false, false], [true, false, false], [true, false, false], [true, true, false]], "each preset brings its effects, and none the one that costs most: contact shade, bounced light, global illumination %s" % [on])
	Settings.set_value("gfx_gi", 1.0, false)
	Settings.set_value("gfx_ssil", 0.0, false)
	await get_tree().process_frame
	fills.append(get_tree().get_nodes_in_group("room_fill").size())
	_check(env.sdfgi_enabled and not env.ssil_enabled and env.ssao_enabled and Graphics.level() == 3 and Graphics.is_mixed(), "each can be switched on its own, and the rest stays as it was")
	_check(fills == [0, 0, 0, 0, rooms.size()], "with global illumination every room gets a fill light, else none %s" % [fills])
	Settings.set_value("quality", 2.0, false)
	_check(not env.sdfgi_enabled and not Graphics.is_mixed(), "until the next preset sets them all")
	Settings.set_value("quality", had, false)
	Settings.set_value("gfx_aa", 6.0, false)
	Settings.save_settings()
	var file := ConfigFile.new()
	file.load(Settings.PATH)
	_check(file.get_value(Settings.SECTION, "gfx_aa") != 6.0 and Settings.get_value("gfx_aa") == 6.0, "what is only tried out is never written down")
	Settings.set_value("gfx_aa", -1.0, false)
	_check(is_zero_approx(Benchmark.summary([Vector3(10, 4, 3), Vector3(10, 6, 3)] as Array[Vector3])[0] - 100.0) and Benchmark.summary([Vector3(10, 4, 3), Vector3(10, 6, 3)] as Array[Vector3])[2] == 5.0, "the benchmark counts right")


## Weeds, marks and materials: they are there, they cost little, and they are in nobody's way.
func _test_wear() -> void:
	var patches := get_tree().get_nodes_in_group("weeds")
	var plants := 0
	for p: PlantPatch in patches:
		plants += p.multimesh.instance_count
	_check(plants > 9000 and plants < 20000, "weeds and ivy all over town (%d in %d groups)" % [plants, patches.size()])
	_check(patches.all(func(p: PlantPatch) -> bool: return p.visibility_range_end > 0.0 and p.visibility_range_end < 100.0 and p.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and p.find_children("*", "CollisionObject3D", true, false).is_empty()), "drawn only near by, without shadows, and nothing to bump into")
	var dull := []
	for id in ["brick", "siding", "trim", "plaster", "planks", "corrugated", "metal", "concrete", "cast", "asphalt", "painted"]:
		var m: ShaderMaterial = load("res://assets/materials/town_%s.tres" % id)
		for map in ["albedo_map", "normal_map", "orm_map"]:
			var t: Texture2D = m.get_shader_parameter(map)
			if t == null or not t.get_image().has_mipmaps():
				dull.append("%s %s" % [id, map])
	_check(dull.is_empty(), "every material has colour, relief and roughness, all with mipmaps %s" % [dull])
	# Remade in Blender, but exactly as large as before: what one bumps into has not moved.
	var sizes := {"gas_pump": Vector3(0.84, 1.86, 0.64), "hydrant": Vector3(0.38, 0.79, 0.36), "dumpster": Vector3(2.1, 1.344, 1.393), "sofa": Vector3(2.162, 0.876, 0.93)}
	for id: String in sizes:
		var mesh: ArrayMesh = load("res://assets/models/%s.res" % id)
		var off: Vector3 = (mesh.get_aabb().size - sizes[id]).abs()
		_check(maxf(off.x, maxf(off.y, off.z)) < 0.05 and mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR, "the %s is as large as it was (%s)" % [id, mesh.get_aabb().size])


# ---------------------------------------------------------------- what moves by itself

func _haunt(type: Variant) -> Array:
	return get_tree().get_first_node_in_group("haunts").get_children().filter(func(n: Node) -> bool: return is_instance_of(n, type))


## Turns the camera to a point.
func _look_at(at: Vector3) -> void:
	var to := at - _player.global_position - Vector3.UP * 1.6
	_player.camera_rig.yaw = atan2(-to.x, -to.z)
	_player.camera_rig.pitch = 0.0


func _test_haunts() -> void:
	for m: Array in [[FerrisWheel, 1], [MovieScreen, 1], [CrowFlock, 10], [Swing, 2], [WaitingPeople, 1], [PhoneBooth, PhoneBooth.CALLS.size()], [Stranger, 1]]:
		_check(_haunt(m[0]).size() >= m[1], "%s: %d in town" % [m[0].get_global_name(), _haunt(m[0]).size()])
	var wheel: FerrisWheel = _haunt(FerrisWheel)[0]
	var turned := wheel._turn
	await _wait(1.0)
	_check(wheel._turn > turned + 0.03, "the wheel turns")

	# All of it together, had it to run every frame
	var things := get_tree().get_first_node_in_group("haunts").get_children()
	var from := Time.get_ticks_usec()
	for i in 200:
		for t: Node in things:
			if t.has_method("_process"):
				t._process(0.0)
			if t.has_method("_physics_process"):
				t._physics_process(0.0)
	var cost := (Time.get_ticks_usec() - from) / 200000.0
	_check(cost < 0.6, "they cost %.3f ms a frame" % cost)

	# Crows
	var flock: CrowFlock = _haunt(CrowFlock)[0]
	_put(flock.global_position + Vector3(12, 0, 0))
	await _wait(0.4)
	_check(not flock.flying, "crows stay as long as there is room")
	_put(flock.global_position + Vector3(5, 0, 0))
	await _wait(0.8)
	_check(flock.flying, "and leave when somebody comes near (%.1f m, %s, %.2f)" % [_player.global_position.distance_to(flock.global_position), flock.global_position, _clock.darkness])
	await _wait(CrowFlock.FLIGHT + 0.5)
	_check(not flock.flying and not flock._birds.visible, "until they are gone")

	# Phone
	var phone: PhoneBooth = _haunt(PhoneBooth)[0]
	_put(phone.global_position + phone.global_basis.z * 1.2)
	var heard: Array[String] = []
	Events.spoken.connect(func(who: String, line: String, _t: float) -> void: heard.append(who + line))
	phone._spot.interacted.emit(_player)
	await _wait(12.0)
	_check(phone.answered and heard.size() == 1 and heard[0].begins_with("Phone"), "somebody is on the line")
	_check(get_tree().get_nodes_in_group("pickup").any(func(p: Node3D) -> bool: return p.global_position.distance_to(phone.global_position) < 3.0) or _player.inventory.count(PhoneBooth.CALLS[0][2]) > 0, "and leaves something")

	# Swing
	var swing: Swing = _haunt(Swing).filter(func(x: Swing) -> bool: return x.in_use)[0]
	_put(Vector3(-12, 0.1, 76))
	await _wait(3.0)
	_check(swing.swing > 0.2, "a swing is in use")
	_put(Vector3(-12, 0.1, 61))
	await _wait(1.5)
	_check(swing.swing == 0.0, "but nobody is on it")

	# Bus stop
	var stop: WaitingPeople = _haunt(WaitingPeople)[0]
	_put(stop.global_position + Vector3(6, 0, -8))
	_look_at(stop.global_position)
	await _wait(1.0)
	var facing := stop.people.map(func(p: Node3D) -> float: return p.rotation.y)
	_put(stop.global_position + Vector3(-6, 0, -8))
	_look_at(stop.global_position)
	await _wait(1.0)
	_check(facing == stop.people.map(func(p: Node3D) -> float: return p.rotation.y) or stop.people.all(func(p: Node3D) -> bool: return p.rotation.y != 0.0), "nobody at the bus stop moves while watched")
	_player.camera_rig.yaw += PI
	await _wait(1.0)
	var to_me := _player.global_position - stop.people[0].global_position
	_check(absf(angle_difference(stop.people[0].rotation.y, atan2(-to_me.x, -to_me.z))) < 0.1, "they all look at the player as soon as they aren't")
	stop._on_night(1)
	await _wait(1.5)
	_check(stop.people[0].global_position.distance_to(WaitingPeople.ERRANDS[0]) < 0.1, "at night one of them goes to the birthday")

	# Somebody under the lamp
	_clock.set_time(1, 23.0)
	await _wait(0.5)
	var lights: StreetLights = get_tree().get_first_node_in_group("street_lights")
	var lamps := lights.lit_lamps()
	_check(lamps.size() > 5, "%d lamps are lit" % lamps.size())
	var stranger: Stranger = _haunt(Stranger)[0]
	var under: SpotLight3D = lamps[0]
	_put(Vector3(under.global_position.x + 30.0, 0.1, 0.0))
	_look_at(under.global_position)
	stranger.appear(under)
	await _wait(1.2)
	_check(stranger._body.visible and stranger.lamp == under, "somebody stands below a lamp")
	await _wait(Stranger.PATIENCE)
	_check(not stranger._body.visible and stranger.lamp == null, "the lamp fails and they are gone")
	await _wait(1.6)
	_check(under.visible, "the lamp comes back")


## The dog, the deer, the rats and the car that still has a battery.
func _test_life() -> void:
	var life := get_tree().get_first_node_in_group("life") as Life
	_spawner.stop()
	_manager.despawn_all()
	_check(life != null and life.dog != null and life.herds.size() == DeerHerd.HERDS, "a dog and deer live here")
	for g: String in ["cloth", "leaves", "flies", "fireflies", "chimes", "rocking_chair", "rats", "car_alarm", "circling_birds", "steam"]:
		_check(get_tree().get_nodes_in_group(g).size() > 0, "there are places for %s (%d)" % [g, get_tree().get_nodes_in_group(g).size()])
	var dog := life.dog
	_put(NavigationServer3D.map_get_closest_point(_manager.nav_map, dog.global_position + Vector3(0, 0, -1.6)))
	await _wait(0.5)
	_check(dog.mood == Dog.Mood.HOME, "the dog waits at the kennel")
	dog.pet()
	_put(NavigationServer3D.map_get_closest_point(_manager.nav_map, _start_pos))
	dog.global_position = NavigationServer3D.map_get_closest_point(_manager.nav_map, _start_pos + Vector3(12, 0, 0))
	await _wait(4.0)
	_check(dog.global_position.distance_to(_player.global_position) < 4.5, "once petted he follows (%.1f m)" % dog.global_position.distance_to(_player.global_position))
	var on := NavigationServer3D.map_get_closest_point(_manager.nav_map, dog.global_position)
	_check(on.distance_to(dog.global_position) < 0.5, "with his feet on the ground")
	var barks := [0]
	dog.warned.connect(func() -> void: barks[0] += 1)
	var walker := load("res://resources/zombies/walker.tres") as ZombieData
	_manager.spawn(walker, NavigationServer3D.map_get_closest_point(_manager.nav_map, dog.global_position + Vector3(14, 0, 0)), false)
	await _wait(2.0)
	_check(barks[0] > 0, "he barks at zombies")
	_manager.despawn_all()
	dog._dig = 0.1
	var finds := func() -> int: return get_tree().get_nodes_in_group("pickup").size()
	var before: int = finds.call()
	await _wait(0.5)
	_check(finds.call() > before, "and digs things up")
	for i in 7:
		_manager.spawn(walker, NavigationServer3D.map_get_closest_point(_manager.nav_map, dog.global_position + Vector3(cos(i), 0, sin(i)) * 2.5), false).freeze(20.0)
	await _wait(1.0)
	_check(dog.mood == Dog.Mood.RUN_HOME, "too many of them and he runs")
	_manager.despawn_all()
	await _wait(1.0)

	_clock.set_time(1, 14.0)
	var herd := life.herds[0]
	_put(NavigationServer3D.map_get_closest_point(_manager.nav_map, herd.global_position + Vector3(0, 0, 32)))
	await _wait(1.0)
	_check(not herd.fleeing and herd.visible, "deer graze from a distance")
	_put(NavigationServer3D.map_get_closest_point(_manager.nav_map, herd.global_position + Vector3(0, 0, 12)))
	await _wait(0.5)
	_check(herd.fleeing, "and run when somebody comes close")
	await _wait(6.0)
	_check(not herd.visible, "until they are gone")
	_put(_start_pos)
	herd._gone = 0.1
	await _wait(0.5)
	_check(herd.visible or herd._gone > 0.0, "and turn up somewhere else")

	var car := life.get_children().filter(func(n: Node) -> bool: return n is CarAlarm)[0] as CarAlarm
	_put(NavigationServer3D.map_get_closest_point(_manager.nav_map, car.global_position + Vector3(0, 0, 30)))
	var from := NavigationServer3D.map_get_closest_point(_manager.nav_map, car.global_position + Vector3(14, 0, 4))
	var z := _manager.spawn(walker, from, false)
	car.start()
	await _wait(8.0)
	_check(z.global_position.distance_to(car.global_position) < from.distance_to(car.global_position) - 3.0, "the car alarm draws them in (%.1f m, was %.1f m)" % [z.global_position.distance_to(car.global_position), from.distance_to(car.global_position)])
	await _wait(8.0)
	_check(car.ringing <= 0.0 and car._rest > 0.0, "until the battery needs a rest")
	_manager.despawn_all()

	var rats := life.get_children().filter(func(n: Node) -> bool: return n is RatPack)[0] as RatPack
	_put(rats.global_position + Vector3(12, 0.1, 0))
	await _wait(0.5)
	_check(rats.out, "rats sit at the bins")
	_put(rats.global_position + Vector3(2, 0.1, 0))
	await _wait(0.5)
	_check(not rats.out, "and hide when you come")


## The dead come back, bit by bit.
func _test_coming_back() -> void:
	var r := _spawner.residents
	var here := Sectors.of(_player.global_position)
	(r.plans[here] as Array).clear()
	for i in 4:
		r._walk_in()
	_check(r.left(here) >= 3, "where all are dead others walk in (%d)" % r.left(here))
	var full := r.most(here)
	for i in 40:
		r._walk_in()
	_check(r.left(here) <= full + 1, "until there are as many as before (%d of %d)" % [r.left(here), full])
	r.plans[4] = []
	r.morning()
	var after := r.left(4)
	_check(after >= r.most(4) / 3 and after < r.most(4), "and after a night half of them are back in other parts of town (%d of %d)" % [after, r.most(4)])
	var early := r.most(4)
	var day := _clock.day
	_clock.day = 9
	_check(r.most(4) == early + Residents.MORE - clampi((day - 1) / 2, 0, Residents.MORE), "later on there are more of them")
	_clock.day = day


## The two roofs with a ladder: up, nobody can follow, down again, and hands from below on the first rungs.
func _test_ladders() -> void:
	var ladders := get_tree().get_first_node_in_group("ladders") as Ladders
	var offers := ladders.get_children()
	_check(offers.size() == 4, "two ladders (%d ends)" % offers.size())
	_player.health.invulnerable = false
	for i in 2:
		_manager.despawn_all()
		_player.health.reset()
		var up := offers[i * 2] as Interactable
		var down := offers[i * 2 + 1] as Interactable
		_player.global_position = Ground.nearest(_manager.nav_map, up.global_position * Vector3(1, 0, 1))
		_player.reset_physics_interpolation()
		await _wait(0.3)
		up.interacted.emit(_player)
		_check(_player.is_climbing() and not _player.has_control(), "on the ladder")
		await _wait(5.0)
		_check(not _player.is_climbing() and _player.is_on_floor() and _player.global_position.y > 3.4, "up on the roof (%.1f m)" % _player.global_position.y)
		var foot := Ground.nearest(_manager.nav_map, up.global_position * Vector3(1, 0, 1))
		for n in 5:
			_manager.spawn(preload("res://resources/zombies/walker.tres"), foot + Vector3(n - 2.0, 0, -5.0), true)
		await _wait(9.0)
		var highest := _manager.alive_zombies().reduce(func(m: float, z: Zombie) -> float: return maxf(m, z.global_position.y), 0.0) as float
		_check(_player.health.health == _player.health.max_health and highest < 1.0, "nobody comes after (%.1f m)" % highest)
		# Some go into the house below, and then the way down is free. These here know better.
		var out := foot - Vector3(0, 0, foot.z).direction_to(Vector3(0, 0, down.global_position.z))
		for n in 5:
			var z := _manager.alive_zombies()[n]
			z.global_position = out + Vector3(n * 0.8 - 1.6, 0, 0)
			z.reset_physics_interpolation()
		down.interacted.emit(_player)
		await _until(func() -> bool: return _player.is_reeling() or _player.struggle.active() or not _player.is_climbing(), 6.0)
		await _until(func() -> bool: return _player.health.health < _player.health.max_health or _player.struggle.active(), 1.5)
		_check(_player.health.health < _player.health.max_health or _player.struggle.active(), "and coming down among them is a mistake (%.1f m)" % _player.global_position.y)
	_manager.despawn_all()
	_player.health.reset()


# ---------------------------------------------------------------- choosing a way (Milestone 4)

## Nowhere can one just run on and on. The same measure as tools/run_audit.gd, from fewer places.
func _test_long_runs() -> void:
	var space := _player.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.38
	body.shape = ball
	body.collision_mask = Layers.WORLD
	var grid := _grid()
	var places := 0
	var open := 0
	var longest := 0.0
	for i in 34:
		for j in 34:
			var at := Vector3(-192.0 + i * 11.6, 0.75, -192.0 + j * 11.6)
			if grid.is_point_solid(Vector2i(roundi(at.x), roundi(at.z))):
				continue
			places += 1
			var best := 0.0
			for a in 12:
				var way := Vector3.RIGHT.rotated(Vector3.UP, a * PI / 12.0) * 300.0
				var run := 0.0
				for s: float in [-1.0, 1.0]:
					body.transform = Transform3D(Basis.IDENTITY, at)
					body.motion = way * s
					run += space.cast_motion(body)[0] * 300.0
				best = maxf(best, run)
			open += int(best > 45.0)
			longest = maxf(longest, best)
	_check(places > 400 and float(open) / places < 0.15 and longest < 85.0, "from %d of %d places one can run straight on for more than 45 m, %.0f m at most" % [open, places, longest])


## Every whole metre somebody can stand on, on the ground.
func _grid() -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-198, -198, 397, 397)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region)
	for region: NavigationRegion3D in get_tree().root.find_children("Tile*", "NavigationRegion3D", true, false):
		var v := region.navigation_mesh.get_vertices()
		for i in region.navigation_mesh.get_polygon_count():
			var outline := PackedVector2Array()
			var low := Vector2.INF
			var high := -Vector2.INF
			for c in region.navigation_mesh.get_polygon(i):
				if v[c].y > 0.6:
					break
				outline.append(Vector2(v[c].x, v[c].z))
				low = low.min(outline[-1])
				high = high.max(outline[-1])
			if outline.size() < region.navigation_mesh.get_polygon(i).size():
				continue
			for x in range(ceili(low.x), floori(high.x) + 1):
				for z in range(ceili(low.y), floori(high.y) + 1):
					if grid.is_in_bounds(x, z) and Geometry2D.is_point_in_polygon(Vector2(x, z), outline):
						grid.set_point_solid(Vector2i(x, z), false)
	return grid


## Whatever is closed or watched on the way: there is another one, everywhere in the same part of town.
func _test_two_ways() -> void:
	var grid := _grid()
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var asked := 0
	var one_way: Array[String] = []
	for part in range(1, 10):
		var tries := 0
		var here := 0
		while here < 8 and tries < 6000:
			tries += 1
			var a := Vector2i(dice.randi_range(-196, 195), dice.randi_range(-196, 195))
			var b := a + Vector2i(dice.randi_range(-60, 60), dice.randi_range(-60, 60))
			if not grid.is_in_boundsv(b) or grid.is_point_solid(a) or grid.is_point_solid(b) or a.distance_to(b) < 30.0 or Sectors.of(Vector3(a.x, 0, a.y)) != part or Sectors.of(Vector3(b.x, 0, b.y)) != part:
				continue
			var way := grid.get_id_path(a, b)
			if way.size() < 20 or way.any(func(c: Vector2i) -> bool: return Sectors.of(Vector3(c.x, 0, c.y)) != part):
				continue
			here += 1
			asked += 1
			for q: float in [0.35, 0.5, 0.65]:         # close it there, 5 metres wide
				var mid: Vector2i = way[int(way.size() * q)]
				var closed: Array[Vector2i] = []
				for x in range(-2, 3):
					for z in range(-2, 3):
						var c := mid + Vector2i(x, z)
						if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
							closed.append(c)
							grid.set_point_solid(c)
				if a not in closed and b not in closed and grid.get_id_path(a, b).is_empty():
					one_way.append("%s to %s at %s" % [a, b, mid])
				for c in closed:
					grid.set_point_solid(c, false)
	_check(asked >= 60 and one_way.is_empty(), "%d ways closed in three places each: there is always another one %s" % [asked, one_way.slice(0, 5)])


## Holes in the fences: only somebody who crouches gets through.
func _test_holes() -> void:
	var holes := get_tree().get_nodes_in_group("crouch_hole")
	var upright := 0
	var shut: Array[Vector3] = []
	for m: Node3D in holes:
		var from := m.global_position + m.global_basis * Vector3(0, 0.02, 0.9)
		var through := m.global_basis * Vector3(0, 0, -1.8)
		if _player.test_move(Transform3D(Basis.IDENTITY, from), Vector3.ZERO) or _player.test_move(Transform3D(Basis.IDENTITY, from + through), Vector3.ZERO):
			continue                                 # something else stands there
		upright += int(not _player.test_move(Transform3D(Basis.IDENTITY, from), through))
	var used := 0
	for m: Node3D in holes:
		if used == 5:
			break
		var from := m.global_position + m.global_basis * Vector3(0, 0.05, 1.1)
		var to := m.global_position + m.global_basis * Vector3(0, 0.05, -1.1)
		if _player.test_move(Transform3D(Basis.IDENTITY, from), Vector3.ZERO) or _player.test_move(Transform3D(Basis.IDENTITY, to), Vector3.ZERO):
			continue
		used += 1
		await _put(from)
		_player.crouching = true
		await _wait(0.6)
		_player.camera_rig.yaw = atan2(from.x - to.x, from.z - to.z)
		Input.action_press("move_forward")
		await _wait(2.2)
		Input.action_release("move_forward")
		if (m.global_basis.inverse() * (_player.global_position - m.global_position)).z > -0.4:
			shut.append(m.global_position.snapped(Vector3.ONE * 0.1))
		_player.crouching = false
	_check(holes.size() > 20 and upright == 0 and used == 5 and shut.is_empty(), "%d holes in fences let people through who crouch, and nobody else (upright %d, shut %s)" % [holes.size(), upright, shut])


func _test_place_sounds() -> void:
	var sounds: PlaceSounds = get_tree().root.find_children("*", "PlaceSounds", true, false)[0]
	var kinds := {}
	for m: Node3D in get_tree().get_nodes_in_group("place_sound"):
		kinds[m.get_meta("sound")] = kinds.get(m.get_meta("sound"), 0) + 1
	_check(kinds.size() == PlaceSounds.KINDS.size() and get_tree().get_nodes_in_group("place_sound").size() > 60, "the town makes its own noises %s" % kinds)
	sounds.set_process(false)
	var most := 0
	var good := true
	for m: Node3D in get_tree().get_nodes_in_group("place_sound"):
		sounds.listen(m.global_position + Vector3(1, 0, 0))
		most = maxi(most, sounds.playing.size())
		good = good and sounds.playing.has(m) and sounds.playing[m].global_position.is_equal_approx(m.global_position)
	sounds.listen(Vector3(0, 900, 0))
	_check(good and most <= PlaceSounds.MOST and sounds.playing.is_empty(), "each is heard where it is made, %d at once at most, and none from far away" % most)
	sounds.set_process(true)


## What there is to eat and drink in the whole town on the first day, on average, in minutes one player lives on it.
func _test_supplies() -> void:
	var there := {"food": 0.0, "clean": 0.0, "dirty": 0.0, "heals": 0.0}
	var add := func(table: LootTable, share: float) -> void:
		var total := table.nothing_weight
		for e in table.entries:
			total += e.weight
		for e in table.entries:
			var n := share * (table.min_rolls + table.max_rolls) * 0.5 * e.weight / total * (e.min_count + e.max_count) * 0.5
			there.food += n * e.item.food
			there.heals += n * e.item.heal if e.item.category == ItemData.Category.MEDICAL else 0.0
			if e.item.infects > 0.0:
				there.dirty += n * e.item.water
			else:
				there.clean += n * e.item.water
	var boxes := get_tree().get_nodes_in_group("loot_container")
	for c: LootContainer in boxes:
		add.call(c._table(), 1.0)
	var director := get_parent().get_node("Loot") as LootDirector
	var spots := get_tree().get_nodes_in_group("loot_spawn")
	for m in spots:
		add.call(director.ground_table, director.ground_chance)
	var needs := _player.needs
	print("  info %d containers, %d spots: food for %.0f min, clean water for %.0f min, dirty for %.0f min, medicine for %.0f health" % [boxes.size(), spots.size(),
			there.food * needs.food_minutes / 100.0, there.clean * needs.water_minutes / 100.0, there.dirty * needs.water_minutes / 100.0, there.heals])
	# Rare, but nobody starves for want of anything to find: a run over the wall takes two hours or more.
	var clean: float = there.clean * needs.water_minutes / 100.0
	_check(there.food * needs.food_minutes / 100.0 > 180.0 and clean > 60.0 and clean < 0.6 * there.food * needs.food_minutes / 100.0,
			"there is food and water for a run, and clean water is the rarest")
