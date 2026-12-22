## Automated test of navigation, zombie AI, waves and player death.
## Run: godot --headless --fixed-fps 60 --path . -- --zombie-test   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const RUNNER := preload("res://resources/zombies/runner.tres")
const TANK := preload("res://resources/zombies/tank.tres")

static var _restarted := false

var _manager: ZombieManager
var _spawner: WaveSpawner
var _kills: Array = []


func _run() -> void:
	seed(12345)
	_manager = get_parent().get_node("Zombies")
	_spawner = get_parent().get_node("WaveSpawner")
	Events.zombie_killed.connect(func(d: ZombieData, head: bool) -> void: _kills.append([d.id, head]))
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	if _restarted:
		await _test_after_restart()
		return
	await _wait(0.5)
	_test_navmesh()
	await _test_senses()
	await _test_attack_and_damage()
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
	var spots := {"house": Vector3(-18, 0, -21), "warehouse": Vector3(14, 0, -25), "shop": Vector3(-30, 0, 9),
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
	_place_player(Vector3(-16.6, 0.1, -15.6))
	z = _manager.spawn(WALKER, Vector3(-16.6, 0, -21))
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
	await _wait(0.5)
	for shot in 2:
		if z.is_alive():
			await _aim_at(z.model.hitboxes[0].global_position)
			await _tap("fire")
			await _wait(0.25)
	Input.action_release("aim")
	_check(not z.is_alive() and _kills.size() == 1 and _kills[0][1], "pistol headshot kills a walker %s" % [_kills])
	_check(z.state_id == &"dead" and z.collision_layer == 0, "corpse no longer blocks movement or bullets")
	await _wait(12.5)
	_check(not z.active, "corpse returns to the pool")


func _test_types() -> void:
	_place_player(Vector3(40, 0.1, 40))
	_player.health.invulnerable = true
	var walker := _manager.spawn(WALKER, Vector3(38, 0, 15), true)
	var runner := _manager.spawn(RUNNER, Vector3(42, 0, 15), true)
	var tank := _manager.spawn(TANK, Vector3(40, 0, 15), true)
	await _wait(3.0)
	_check(runner.distance_to_player() < walker.distance_to_player() - 4.0, "runner outpaces the walker")
	_check(tank.health.max_health > walker.health.max_health * 4.0, "tank is much tougher")
	_manager.despawn_all()


func _test_wave() -> void:
	var reserve := _player.weapons.ammo.count(&"rifle_ammo")
	_spawner.start_wave(3)
	var expected := _spawner.config.count_for(3)
	await _wait(expected * _spawner.config.interval_for(3) + 1.0)
	_check(_manager.alive_count == expected, "wave 3 spawns %d zombies (%d)" % [expected, _manager.alive_count])
	_check(_spawner.phase == WaveSpawner.Phase.CLEARING, "spawner waits for the wave to be killed")
	await _wait(25.0)
	var near := _manager.alive_zombies().filter(func(z: Zombie) -> bool: return z.distance_to_player() < 12.0).size()
	_check(near >= expected * 0.6, "the horde converges on the player (%d of %d close)" % [near, expected])
	for z in _manager.alive_zombies():
		z.health.take_damage(DamageInfo.create(9999, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, _player))
	await _wait(0.2)
	_check(_spawner.phase == WaveSpawner.Phase.RESTING, "clearing the wave starts the rest period")
	_check(_player.weapons.ammo.count(&"rifle_ammo") > reserve, "clearing a wave resupplies ammo")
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
	await _tap("weapon_2")
	await _wait(0.5)
	_check(_player.weapons.current.id == &"pistol", "weapons work after a restart")


func _body(z: Zombie) -> Vector3:
	return z.model.hitboxes[1].global_position


func _place_player(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
