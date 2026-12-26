## Automated test of navigation, zombie AI, waves and player death.
## Run: godot --headless --fixed-fps 60 --path . -- --zombie-test   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const FRESH := preload("res://resources/zombies/fresh.tres")
const TANK := preload("res://resources/zombies/tank.tres")

static var _restarted := false

var _manager: ZombieManager
var _spawner: WaveSpawner
var _kills: Array = []


func _run() -> void:
	seed(12345)
	_manager = get_parent().get_node("Zombies")
	_spawner = get_parent().get_node("WaveSpawner")
	Events.zombie_killed.connect(func(d: ZombieData, head: bool, _pos: Vector3) -> void: _kills.append([d.id, head]))
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	if _restarted:
		await _test_after_restart()
		return
	await _wait(0.5)
	if argument == "special":
		await _test_specials()
		await _test_falls()
		return
	_player.inventory.slots[0] = Items.stack(&"rifle")
	_player.inventory.slots[1] = Items.stack(&"pistol")
	_player.inventory.add(Items.stack(&"rifle_ammo", 120))
	_test_navmesh()
	await _test_senses()
	await _test_attack_and_damage()
	await _test_window()
	await _test_stagger_and_kill()
	await _test_types()
	await _test_wave()
	await _test_player_death()


func _test_navmesh() -> void:
	var origin := _player.global_position
	var unreachable: Array[String] = []
	for m: Node3D in get_tree().get_nodes_in_group("zombie_spawn"):
		if not _reaches(m.global_position, origin):
			unreachable.append(str(m.global_position))
	_check(unreachable.is_empty(), "every spawn point can reach the player %s" % [unreachable])
	var spots := {"house": Vector3(-18, 0, -21), "house front room": Vector3(-16.4, 0, -18.5), "warehouse": Vector3(14, 0, -25), "shop": Vector3(-30, 0, 9),
			"shed": Vector3(20, 0, 14), "container roof": Vector3(32, 2.6, 8), "loading dock": Vector3(25, 1.2, -21)}
	for spot: String in spots:
		_check(_reaches(origin, spots[spot]), "zombies can path into the %s" % spot)


func _reaches(from: Vector3, to: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(_manager.nav_map, from, to, true)
	return not path.is_empty() and path[-1].distance_to(to) < 1.0


func _test_senses() -> void:
	# Facing away 14 m from a still player: unaware until a noise draws it in.
	_place_player(Vector3(40, 0.1, 20))
	var z := _manager.spawn(WALKER, Vector3(40, 0, 6))
	z.rotation.y = 0.0   # looks along -Z, away from the player
	await _wait(1.0)
	_check(z.state_id in [&"idle", &"wander"], "unaware zombie stays calm (%s)" % z.state_id)
	z.change_state(&"idle")
	z.rotation.y = 0.0
	Events.noise_emitted.emit(_player.global_position, 5.0, _player)
	_check(z.state_id == &"idle", "noise out of range is ignored")
	Events.noise_emitted.emit(_player.global_position, 45.0, _player)
	_check(z.state_id == &"investigate", "a gunshot draws it to investigate")
	await _wait(3.0)
	_check(z.state_id == &"chase", "it turns, sees the player and gives chase (%s)" % z.state_id)
	_manager.despawn_all()

	# A wall blocks sight.
	_place_player(Vector3(-13.7, 0.1, -15.6))
	z = _manager.spawn(WALKER, Vector3(-13.7, 0, -21))
	z.rotation.y = PI
	await get_tree().physics_frame
	_check(not z.has_clear_line(), "walls block line of sight")
	_manager.despawn_all()


func _test_attack_and_damage() -> void:
	_place_player(Vector3(40, 0.1, 20))
	_player.health.reset()
	var z := _manager.spawn(WALKER, Vector3(40, 0, 12), true)
	await _wait(5.5)
	_check(z.distance_to_player() < 2.0, "chasing zombie reaches the player (%.1f m)" % z.distance_to_player())
	_check(_player.health.health < 100.0, "zombie attack hurts the player (%.0f hp)" % _player.health.health)
	_manager.despawn_all()
	_check(_manager.alive_count == 0, "despawn returns zombies to the pool")


## Nobody is hit the moment one arrives, and a shove buys more time.
func _test_window() -> void:
	var times: Array[float] = []
	var z: Zombie
	for n in 4:
		_manager.despawn_all()
		_place_player(Vector3(40, 0.1, 20))
		_player.health.reset()
		z = _manager.spawn(FRESH, Vector3(40, 0, 13), true)
		var there := -1.0
		for i in 360:
			await get_tree().physics_frame
			if there < 0.0 and z.state_id == &"brace":
				there = i / 60.0
			if _player.health.health < _player.health.max_health:
				times.append(i / 60.0 - there if there > 0.0 else 0.0)
				break
	var mean: float = times.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxi(times.size(), 1)
	_check(times.size() == 4 and mean > 0.65 and mean < 2.0 and times.min() > 0.5, "a fresh one gives %.2f s to react before it strikes, %.2f at the least" % [mean, times.min() if times else 0.0])
	_manager.despawn_all()
	_player.health.reset()
	z = _manager.spawn(FRESH, Vector3(40, 0, 11), true)
	while z.state_id != &"brace":
		await get_tree().physics_frame
	z.global_position = _player.global_position + Vector3(0, 0, -1.8)       # as if somebody had gone up to it
	_player.camera_rig.yaw = 0.0
	await _wait(0.05)
	var before := _player.stats.stamina
	var gap := z.distance_to_player()
	await _tap("shove")
	await _wait(0.35)
	_check(z.state_id == &"stagger" and z.distance_to_player() > gap + 0.7, "a shove throws it back (%.1f m, then %.1f)" % [gap, z.distance_to_player()])
	_check(_player.stats.stamina < before, "and takes some breath")
	await _wait(0.9)
	_check(_player.health.health == _player.health.max_health, "time enough to shoot")
	_manager.despawn_all()
	_player.health.max_health = 1000.0
	_player.health.reset()
	for i in 14:
		_manager.spawn(FRESH, Vector3(40, 0, 20) + Vector3(0, 0, -7).rotated(Vector3.UP, i * TAU / 14.0), true)
	var last := _player.health.refuse_death
	var died := [-1]
	var first := [-1]
	_player.health.refuse_death = func() -> float:
		died[0] = Engine.get_physics_frames() if died[0] < 0 else died[0]
		return 1.0
	for i in 900:
		await get_tree().physics_frame
		if first[0] < 0 and _player.health.health < _player.health.max_health:
			first[0] = Engine.get_physics_frames()
		if died[0] >= 0:
			break
	var lasted: float = (died[0] - first[0]) / 60.0
	_check(died[0] >= 0 and lasted > 0.8 and lasted < 8.0, "whoever is surrounded by fourteen lasts %.1f s" % lasted)
	_player.health.refuse_death = last
	_manager.despawn_all()
	_player.health.max_health = 100.0


func _test_stagger_and_kill() -> void:
	_player.health.reset()
	var w := _player.weapons
	w.equip(0)
	await _wait(0.6)
	var z := _manager.spawn(WALKER, Vector3(40, 0, 6), true)
	Input.action_press("aim")
	await _wait(0.4)
	await _aim_at(_body(z))
	var staggered := false
	Input.action_press("fire")
	for i in 50:   # two rifle hits (68 damage) must interrupt a walker without killing it
		await _aim_at(_body(z), 1)
		staggered = z.state_id == &"stagger"
		if staggered or not z.is_alive():
			break
	Input.action_release("fire")
	_check(staggered, "heavy damage staggers a walker (%.0f hp left, %d rounds fired, %.1f m away)" % [
			z.health.health, 30 - w.get_mag(), z.distance_to_player()])
	_manager.despawn_all()

	_kills.clear()
	z = _manager.spawn(WALKER, Vector3(40, 0, 6))
	z.change_state(&"idle")
	await _wait(0.3)
	w.equip(1)
	await _wait(0.8)
	for shot in 4:
		if z.is_alive():
			await _aim_at(z.model.hitboxes[0].global_position)
			await _tap("fire")
			await _wait(1.0)
	Input.action_release("aim")
	_check(not z.is_alive() and _kills.size() == 1 and _kills[0][1], "a walker takes %d pistol rounds to the head" % (12 - w.get_mag()))
	_check(z.state_id == &"dead" and z.collision_layer == 0, "corpse no longer blocks movement or bullets")
	await _wait(12.5)
	_check(not z.active, "corpse returns to the pool")


func _test_types() -> void:
	_place_player(Vector3(40, 0.1, 40))
	_player.health.invulnerable = true
	var walker := _manager.spawn(WALKER, Vector3(38, 0, 15), true)
	var runner := _manager.spawn(FRESH, Vector3(42, 0, 15), true)
	var tank := _manager.spawn(TANK, Vector3(40, 0, 15), true)
	for z: Zombie in [walker, runner]:
		z.speed_factor = 1.0                 # no luck involved
	await _wait(6.0)
	_check(runner.distance_to_player() < walker.distance_to_player() - 2.0, "a fresh one is quicker than a walker (%.1f m and %.1f m left)" % [runner.distance_to_player(), walker.distance_to_player()])
	_check(tank.health.max_health > walker.health.max_health * 4.0, "tank is much tougher")
	_manager.despawn_all()


func _test_wave() -> void:
	_spawner.start_wave(3)
	var expected := _spawner.config.count_for(3)
	await _wait(expected * _spawner.config.interval_for(3) + 1.0)
	_check(_manager.alive_count == expected, "wave 3 spawns %d zombies (%d)" % [expected, _manager.alive_count])
	_check(_spawner.phase == WaveSpawner.Phase.CLEARING, "spawner waits for the wave to be killed")
	var near := 0
	for i in 70:                 # some entry points are further away than others
		await _wait(1.0)
		near = _manager.alive_zombies().filter(func(z: Zombie) -> bool: return z.distance_to_player() < 12.0).size()
		if near >= expected * 0.6:
			break
	_check(near >= expected * 0.6, "the horde converges on the player (%d of %d close)" % [near, expected])
	for z in _manager.alive_zombies():
		z.health.take_damage(DamageInfo.create(9999, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, _player))
	await _wait(0.2)
	_check(_spawner.phase == WaveSpawner.Phase.RESTING, "clearing the wave starts the rest period")
	_check(_spawner.config.count_for(8) > _spawner.config.count_for(3) \
			and _spawner.config.interval_for(8) < _spawner.config.interval_for(3), "later waves are bigger and faster")
	_spawner.stop()


func _test_player_death() -> void:
	_player.health.invulnerable = false
	_player.health.reset()
	_player.health.take_damage(DamageInfo.create(999, DamageInfo.Type.ZOMBIE, _player.global_position, Vector3.FORWARD, null))
	_check(not _player.has_control(), "dead player loses control")
	await _wait(2.5)
	_check(get_parent().get_node("GameOver/Root").visible, "game over screen appears")
	_restarted = true
	GameState.kills = 99
	get_parent().get_node("GameOver").get_node("%RestartButton").pressed.emit.call_deferred()
	await _wait(10.0)   # the reload frees this node; a new one continues in _test_after_restart
	_check(false, "Try Again reloads the game")


func _test_after_restart() -> void:
	_check(_player.has_control() and _player.health.health == 100.0, "Try Again gives a fresh, living player")
	_check(GameState.kills == 0 and GameState.running, "run statistics reset")
	_spawner.start_wave(1)
	await _wait(3.0)
	_check(_manager.alive_count >= 3, "waves run again after a restart")
	_player.inventory.slots[1] = Items.stack(&"pistol")
	await _tap("hotbar_2")
	await _wait(0.8)
	_check(_player.weapons.current and _player.weapons.current.id == &"pistol", "weapons work after a restart")


func _body(z: Zombie) -> Vector3:
	return z.model.hitboxes[1].global_position


func _place_player(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()


# ---------------------------------------------------------------- special infected

func _special(id: String, offset: Vector3) -> Zombie:
	_manager.despawn_all()
	_place_player(Vector3(40, 0.1, 20))
	_player.velocity = Vector3.ZERO
	_player.health.reset()
	await _wait(0.2)
	var z := _manager.spawn(load("res://resources/zombies/%s.tres" % id), _player.global_position + offset, true)
	z.special_wait = 0.0
	z.face(_player.global_position, 10.0)
	return z


func _test_specials() -> void:
	_player.health.max_health = 1000.0
	var z := await _special("retcher", Vector3(0, 0, -10))
	await _wait(3.2)
	_check(_player.health.health < 1000.0, "retcher's acid hits a player who stands still (%.0f damage)" % (1000.0 - _player.health.health))
	_check(z.distance_to_player() > 3.0, "from a distance (%.1f m)" % z.distance_to_player())
	z = await _special("pouncer", Vector3(0, 0, -8))
	await _wait(1.9)
	_check(_player.health.health < 1000.0, "pouncer leaps onto the player")
	_player.on_vehicle = true
	z.special_wait = 0.0
	_check(not SpecialMoves.can_start(z), "but not up onto a car")
	_player.on_vehicle = false
	z = await _special("wailer", Vector3(0, 0, -14))
	var before := _manager.alive_count
	await _wait(2.6)
	_check(_manager.alive_count >= before + 4, "wailer calls more of them (%d)" % (_manager.alive_count - before))
	z = await _special("wailer", Vector3(0, 0, -14))
	await _wait(0.8)
	z.health.take_damage(DamageInfo.create(60.0, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, _player))
	await _wait(1.6)
	_check(_manager.alive_count == 1, "a hit in time silences her")
	z = await _special("gasbag", Vector3(0, 0, -9))
	var crowd: Array[Zombie] = []
	for i in 4:
		crowd.append(_manager.spawn(WALKER, z.global_position + Vector3(i - 1.5, 0, -1.2)))
	z.health.take_damage(DamageInfo.create(999.0, DamageInfo.Type.BULLET, z.global_position + Vector3.UP, Vector3.FORWARD, _player))
	await _wait(0.3)
	_check(crowd.all(func(c: Zombie) -> bool: return c.health.health < c.health.max_health * 0.6) and _player.health.health == 1000.0, "a gasbag shot in the crowd takes most of them apart %s" % [crowd.map(func(c: Zombie) -> int: return int(c.health.health))])
	z = await _special("gasbag", Vector3(0, 0, -1.8))
	await _wait(1.6)
	_check(not z.is_alive() and _player.health.health < 1000.0, "next to the player it blows itself up")
	z = await _special("hardcase", Vector3(0, 0, -8))
	z.rotation.y = PI
	var front := z.health.take_damage(DamageInfo.create(100.0, DamageInfo.Type.BULLET, z.global_position + Vector3.UP, Vector3.FORWARD, _player))
	var rear := z.health.take_damage(DamageInfo.create(100.0, DamageInfo.Type.BULLET, z.global_position + Vector3.UP, Vector3.BACK, _player))
	_check(front < 30.0 and rear == 100.0, "hardcase: armoured in front, soft behind (%.0f / %.0f)" % [front, rear])
	z = await _special("tank", Vector3(0, 0, -11))
	await _wait(2.6)
	_check(_player.health.health < 1000.0, "brute charges")
	z = await _special("foreman", Vector3(0, 0, -4.5))
	Events.boss_appeared.emit(z)
	await _wait(1.8)
	_check(_player.health.health < 1000.0 and $"../HUD/BossBar".visible, "the Foreman pounds the ground, with a health bar on screen")
	_check(_manager.met.has(&"retcher") and _manager.met.has(&"wailer"), "each kind is introduced once")
	var config: WaveConfig = load("res://resources/waves/night_waves.tres")
	var seen := {}
	for i in 3000:
		seen[config.pick(6).id] = true
	_check(seen.size() == 3 and not seen.has(&"foreman"), "night six sends %d kinds, but no boss: he belongs to the story" % seen.size())
	var early := {}
	for i in 1500:
		var id := config.pick(1).id
		early[id] = early.get(id, 0) + 1
	_check(early.size() == 1 and early.has(&"walker"), "the first night only walkers %s" % early)
	_player.health.max_health = 100.0


## Falls end on the ground, in one piece, and cost little.
func _test_falls() -> void:
	_manager.despawn_all()
	_place_player(Vector3(40, 0.1, 20))
	var bodies: Array[Zombie] = []
	for i in 8:
		bodies.append(_manager.spawn(WALKER, Vector3(36 + i, 0, 10)))
	await _wait(0.4)
	var kinds := [DamageInfo.Type.BULLET, DamageInfo.Type.MELEE, DamageInfo.Type.EXPLOSION, DamageInfo.Type.FIRE]
	for i in 8:
		var info := DamageInfo.create(999.0, kinds[i % 4], bodies[i].global_position + Vector3.UP * 1.2, Vector3.FORWARD, _player)
		info.impulse = 5.0
		bodies[i].health.take_damage(info)
	_check(ZombieRagdoll.falling == 8, "eight fall at once")
	var start := Time.get_ticks_usec()
	for z in bodies:
		for k in 10:
			z.model.fall(1.0 / 60.0)
	print("  info one falling body costs %.0f us a tick" % ((Time.get_ticks_usec() - start) / 80.0))
	await _wait(3.6)
	var lying := 0
	for z in bodies:
		var r := z.model._ragdoll
		var top := 0.0
		for p in r._at:
			top = maxf(top, p.y)
		var span := r._at[ZombieRagdoll.HIP_L].distance_to(r._at[ZombieRagdoll.KNEE_L])
		lying += int(top < 0.62 and span > 0.25 and span < 0.6)
	_check(lying == 8 and ZombieRagdoll.falling == 0, "all of them end up lying down (%d)" % lying)
	_manager.despawn_all()
