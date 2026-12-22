## Automated test of townspeople, turret shop, side jobs, skipping the wait and the way out.
## Run: godot --headless --fixed-fps 60 --path . -- --story-test[=people|jobs|escape]
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")

var _manager: ZombieManager
var _spawner: WaveSpawner
var _clock: DayNight
var _board: JobBoard
var _said: Array[String] = []


func _run() -> void:
	seed(77)
	_manager = get_parent().get_node("Zombies")
	_spawner = get_parent().get_node("WaveSpawner")
	_board = get_parent().get_node("Jobs")
	_board.automatic = false
	_clock = get_parent().clock
	_clock.running = false
	_player.health.invulnerable = true
	Events.spoken.connect(func(who: String, line: String, _s: float) -> void: _said.append(who + ": " + line))
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.5)
	if argument in ["", "people"]:
		await _test_people()
		await _test_shop()
		await _test_shoulder()
	if argument in ["", "jobs"]:
		await _test_jobs()
		await _test_long_jobs()
	if argument in ["", "escape"]:
		await _test_skip()
		await _test_escape()


func _go(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(0.2)


func _npc(id: StringName) -> Npc:
	for n: Npc in get_tree().get_nodes_in_group("npc"):
		if n.data.id == id:
			return n
	return null


## Walks up to somebody and presses the real key.
func _talk(n: Npc) -> void:
	await _go(NavigationServer3D.map_get_closest_point(_manager.nav_map, n.global_position + n.global_basis * Vector3(0, 0, -1.9)) + Vector3.UP * 0.05)
	await _aim_at(n.global_position + Vector3.UP * 1.3, 20)
	for i in 12:          # the camera needs a moment to catch up after the jump
		if _player.interactor.focused and _player.interactor.focused.prompt.begins_with("Talk"):
			break
		await _wait(0.25)
		await _aim_at(n.global_position + Vector3.UP * 1.3, 20)
	await _tap("interact")
	await _wait(0.3)


func _test_people() -> void:
	var affy := _npc(&"affy")
	var bd := _npc(&"bd")
	var man := _npc(&"old_man")
	_check(affy != null and bd != null and man != null, "Affy, BD and This Old Man are in town")
	for t in 2:
		_said.clear()
		await _talk(affy)
		_check(_said == ["Affy: I KNOW WHATS WRONG WITH IT, IT AINT GOT NO GAS IN IT"], "Affy says his one line %s" % [_said])
	_said.clear()
	await _talk(bd)
	_check(_said == ["BD: ..."] and bd.data.voice == null, "BD doesn't answer %s" % [_said])
	await _wait(1.0)
	var to := (_player.global_position - bd.global_position) * Vector3(1, 0, 1)
	_check((-bd._model.global_basis.z).angle_to(to.normalized()) < 0.35 and bd._model.watching, "BD stares at the player")
	_said.clear()
	await _talk(man)
	_check(_said.size() == 1 and _said[0].to_lower().begins_with("this old man: have you met my wife"), "This Old Man introduces his wife %s" % [_said])
	_check(man._model.pointing and man.point_target.distance_to(man.global_position) < 5.0, "and points at the turret")
	var z := _manager.spawn(WALKER, man.global_position + Vector3(0, 0, 1.0), false)
	await _wait(0.5)
	_check(z.is_alive() and is_instance_valid(man), "zombies leave townspeople alone")
	_manager.despawn_all()


func _test_shop() -> void:
	var store := get_tree().get_nodes_in_group("turret_counter")[0] as Node3D
	var shop := store.get_tree().current_scene.find_children("*", "TurretStore", true, false)[0] as TurretStore
	_player.inventory.take(&"scrap", 999)
	_check(not shop.buy(_player), "no turret without scrap")
	_player.inventory.add(Items.stack(&"scrap", 40))
	_player.inventory.add(Items.stack(&"rifle_ammo", 150))
	var ammo := _player.inventory.count(&"rifle_ammo")
	_check(shop.buy(_player) and _player.inventory.count(&"turret") == 1 and _player.inventory.count(&"scrap") == 22 and _player.inventory.count(&"rifle_ammo") == ammo - 30, "a turret costs 18 scrap and 30 rifle ammo")
	var root := get_tree().get_first_node_in_group("structure_root") as Node3D
	await _go(Vector3(0, 0.1, 30))
	var turret := Structure.spawn(root, Items.get_item(&"turret").structure, Transform3D(Basis.IDENTITY, Vector3(3, 0, 30))) as TurretStructure
	await _wait(0.3)
	var full := turret.gun.rounds
	var z := _manager.spawn(WALKER, Vector3(3, 0, 20), true)
	for i in 60:
		if not z.is_alive():
			break
		await _wait(0.1)
	_check(not z.is_alive() and turret.gun.rounds < full, "the placed turret shoots zombies (%d of %d rounds left)" % [turret.gun.rounds, full])
	turret.gun.rounds = 10
	turret.reload(_player)
	_check(turret.gun.rounds > 10, "and takes rifle ammo (%d)" % turret.gun.rounds)
	turret.queue_free()


func _test_shoulder() -> void:
	var rig := _player.camera_rig
	_check(rig.shoulder_side > 0.0, "the camera starts over the right shoulder")
	await _tap("aim_shoulder")
	_check(rig.shoulder_side > 0.0, "X does nothing without aiming")
	Input.action_press("aim")
	await _wait(0.3)
	await _tap("aim_shoulder")
	_check(rig.shoulder_side < 0.0, "X swaps shoulders while aiming")
	await _tap("aim_shoulder")
	_check(rig.shoulder_side > 0.0, "and back again")
	Input.action_release("aim")


func _kill(z: Zombie, head := false) -> void:
	var info := DamageInfo.create(99999.0, DamageInfo.Type.BULLET, z.global_position + Vector3.UP * 1.6, Vector3.FORWARD, _player)
	info.is_headshot = head
	z.health.take_damage(info)


func _test_jobs() -> void:
	_player.role.choose(ClassData.all()[0])
	await _go(Vector3(0, 0.1, 30))
	for kind: StringName in JobBoard.KINDS:
		var job := _board.start(kind)
		_check(job != null and job.title != "Job" and job.xp > 0, "job: %s can start" % kind)
		if job == null:
			continue
		var xp := _player.role.level * 100000 + _player.role.xp
		match kind:
			&"supply":
				await _wait(9.0)
				_check(is_zero_approx(job._crate.position.y), "the supply crate lands")
				Events.container_opened.emit(job._crate)
				await _wait(0.2)
				get_parent().get_node("InventoryScreen").close()       # the loot window has opened
			&"nest":
				for z: Zombie in job._left.keys():
					_kill(z)
			&"fuel":
				await _talk(_npc(&"affy"))
				_check(job.step == 1 and job._cans.size() == 3, "Affy sends the player for three cans")
				for it: Interactable in job._cans.keys():
					it.interacted.emit(_player)
				job._start_truck(get_tree().get_first_node_in_group("affy_truck"))
			&"radio":
				continue
			&"hunt":
				_kill(job._target)
			&"power":
				_player.inventory.add(Items.stack(&"scrap", 20))
				job._repair(_player)
			&"headshots":
				for i in 15:
					Events.zombie_killed.emit(WALKER, true, Vector3.ZERO)
		await _wait(0.2)
		_check((job.is_done if is_instance_valid(job) else true) and _board.find(kind) == null and _player.role.level * 100000 + _player.role.xp > xp, "job: %s can be finished" % kind)
		_manager.despawn_all()


func _test_long_jobs() -> void:
	var radio := _board.find(&"radio")
	var at := (get_tree().get_first_node_in_group("job_radio") as Node3D).global_position
	await _go(at + Vector3(0, 0.1, 1.0))
	radio.find_children("*", "Interactable", true, false)[0].interacted.emit(_player)
	await _wait(20.0)
	_check(_manager.alive_count >= 6 and radio.fraction() > 0.3, "the transmitter draws them in (%d, %d%%)" % [_manager.alive_count, radio.fraction() * 100])
	await _wait(32.0)
	_check(_board.find(&"radio") == null, "the message gets out")
	_manager.despawn_all()


func _test_skip() -> void:
	_player.global_position = Vector3(0, 0.1, 30)
	_clock.set_time(1, 9.0)
	_clock.running = true
	_spawner._begin()
	await _wait(0.5)
	_check(_spawner.can_skip() and _clock.seconds_until_dusk() > 200.0, "it is a long day (%d s)" % _clock.seconds_until_dusk())
	Input.action_press("skip_wait")
	await _wait(0.25)
	_check(not _clock.hurrying, "a short press doesn't skip")
	await _wait(0.6)
	Input.action_release("skip_wait")
	_check(_clock.hurrying, "holding N skips the wait")
	await _wait(6.0)
	_check(_clock.is_night and _spawner.wave == 1 and _spawner.phase == WaveSpawner.Phase.SPAWNING and not _spawner.can_skip(), "night one starts within seconds")
	await _wait(25.0)
	_check(_spawner.config.count_for(1) >= 40 and _manager.alive_count >= 15, "and it is a big one (%d in all, %d alive)" % [_spawner.config.count_for(1), _manager.alive_count])
	_spawner.stop()
	_manager.despawn_all()
	_clock.running = false


func _test_escape() -> void:
	var out := get_parent().get_node("Extraction") as Extraction
	Events.wave_cleared.emit(9)
	_check(_spawner.config.last_wave == 10 and out.state == Extraction.State.CLOSED, "nine nights are not enough")
	Events.wave_cleared.emit(10)
	_check(out.state == Extraction.State.OPEN, "after ten nights the landing zone opens")
	await _go(out._radio.global_position * Vector3(1, 0, 1) + Vector3(1.6, 0.1, 0))
	out.call_helicopter()
	await _wait(12.0)
	_check(_spawner.phase == WaveSpawner.Phase.SIEGE and _manager.alive_count > 15, "calling it brings the horde (%d)" % _manager.alive_count)
	out.time_left = 17.0
	await _wait(20.0)
	_check(out.state == Extraction.State.LANDED, "the helicopter lands")
	await _go(out._pad + Vector3(3.6, 0.1, 0))
	var won := [false]
	Events.extracted.connect(func() -> void: won[0] = true)
	out.board()
	await _wait(6.0)
	var screen := get_parent().get_node_or_null("GameOver") as CanvasLayer
	_check(won[0] and not GameState.running and screen != null and screen.visible, "boarding wins the run")
	out.stay()
	await _wait(0.3)
	_check(GameState.running and _player.visible, "or the player can keep surviving")
