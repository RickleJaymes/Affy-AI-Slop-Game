## Automated test of the armoury: every gun is reloaded and fired, melee weapons swing, bombs go off,
## aiming beats hip fire, and a car roof is no way out.
## Run: godot --headless --fixed-fps 60 --path . -- --weapon-test[=guns|gear|hands]   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")

var _manager: ZombieManager
var _spot: Vector3


func _run() -> void:
	seed(5)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.3)
	_spot = _player.global_position
	_player.health.invulnerable = true
	if argument in ["", "guns"]:
		await _test_guns()
	if argument == "" or argument.begins_with("hands"):
		await _test_hands()
	if argument in ["", "gear"]:
		await _test_aiming()
		await _test_pierce()
		await _test_shell_by_shell()
		await _test_melee()
		await _test_bombs()
		await _test_car_roof()
		_test_needs()


func _give(id: StringName, rounds: int, reserve: int) -> WeaponHolder:
	var w := _player.weapons
	var inv := _player.inventory
	w.unequip()
	for i in inv.slots.size():
		inv.slots[i] = null
	inv.slots[0] = Items.stack(id, 1)
	inv.slots[0].rounds = rounds
	w.equip(0)
	if w.current.ammo_type and reserve > 0:
		inv.add(Items.stack(w.current.ammo_type, reserve))
	await _until(func() -> bool: return w.state == WeaponHolder.State.READY, 3.0)
	return w


func _until(done: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0 and not done.call():
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	return done.call()


## Everybody with every gun: hands where they belong, neither guns nor hands inside the body.
func _test_hands() -> void:
	var guns: Array[WeaponData] = []
	for file in DirAccess.get_files_at("res://resources/weapons"):
		var data: WeaponData = load("res://resources/weapons/" + file.trim_suffix(".remap"))
		if not data.is_melee():
			guns.append(data)
	for c in CharacterData.all():
		if argument.begins_with("hands:") and not str(c.id) in argument:
			continue
		_player.role.choose(c)
		await _wait(0.1)
		var worst := {"right": [0.0, ""], "left": [0.0, ""], "gun in body": [-1.0, ""], "hand in body": [-1.0, ""], "wrist": [0.0, ""]}
		for data in guns:
			await _give(data.id, 1, 60)
			_player.set_physics_process(false)
			_player.set_process(false)
			for pose: Array in [["carried", 0.0, 0.0, false], ["ready", 0.0, 9.0, false], ["aimed", 0.0, 9.0, true], ["aimed up", 0.7, 9.0, true], ["aimed down", -0.6, 9.0, true]]:
				_player.camera_rig.pitch = pose[1]
				_player.weapons.combat_timer = pose[2]
				_player.is_aiming = pose[3]
				_settle(40)
				_note(worst, "%s %s" % [data.id, pose[0]])
			_player.is_aiming = false
			_player.camera_rig.pitch = 0.0
			_player.weapons.set_physics_process(false)
			var clips: Array = WeaponData.RELOADS[data.reload].duplicate()
			if clips[0] in WeaponClips.RUN_DRY:
				clips.append(WeaponClips.RUN_DRY[clips[0]])
			_player.weapons.state = WeaponHolder.State.RELOADING
			for clip: StringName in clips:
				_player.weapons._play_clip(clip, 1.0)
				for i in 41:
					_player.weapons._clip_time = i / 40.0
					_settle(20 if i == 0 else 4)
					_note(worst, "%s %s %.2f" % [data.id, clip, i / 40.0])
			_player.weapons.set_physics_process(true)
			_player.weapons.interrupt()
			_player.set_physics_process(true)
			_player.set_process(true)
		for what: String in worst:
			var most: float = {"right": 0.01, "left": 0.03, "gun in body": 0.02, "hand in body": 0.0, "wrist": 0.015}[what]
			_check(worst[what][0] <= most, "%s, %s: %.1f cm at worst (%s)" % [c.display_name, what, worst[what][0] * 100.0, worst[what][1]])


func _settle(steps: int) -> void:
	for i in steps:
		_player.model.animate(1.0 / 60.0, _player)


func _note(worst: Dictionary, when: String) -> void:
	var rig := _player.model.weapon
	var now := {"right": rig.missed[1], "left": rig.missed[0], "gun in body": rig._depth(rig.mounts[0].transform) - WeaponRig.BUTT,
			"hand in body": rig._arms.torso.depth(rig._in_hand[0].origin),
			"wrist": (maxf(rig._arms.bent[0], rig._arms.bent[1] / ArmRig.FIRM) - 1.0) * 0.1}
	if rig.data.hold == WeaponData.Hold.DUAL:
		now.erase("hand in body")
	for what: String in now:
		if now[what] > worst[what][0]:
			worst[what] = [now[what], when]


func _test_guns() -> void:
	var guns := 0
	for file in DirAccess.get_files_at("res://resources/weapons"):
		var data: WeaponData = load("res://resources/weapons/" + file.trim_suffix(".remap"))
		if data.is_melee():
			continue
		guns += 1
		var w := await _give(data.id, 0, data.mag_size + 7)
		var parts := ["Mag", "Bolt", "Muzzle"].filter(func(n: String) -> bool: return w._model.get_node_or_null(n) != null)
		w.start_reload()
		var expected := w.reload_time()
		var clock := 0.0
		while w.state == WeaponHolder.State.RELOADING and clock < 12.0:
			await get_tree().physics_frame
			clock += 1.0 / 60.0
		var full := w.get_mag() == data.mag_size and w.get_reserve() == 7
		_check(full and absf(clock - expected) < 0.25, "%s: %d rounds in %.1f s (planned %.1f)" % [data.display_name, w.get_mag(), clock, expected])
		_player.camera_rig.pitch = 0.3
		Input.action_press("aim")
		await _wait(0.2)
		await _tap("fire")
		await _wait(0.1)
		Input.action_release("aim")
		var used := data.mag_size - w.get_mag()
		_check(used >= 1 and used <= 4 and parts.has("Muzzle") and parts.has("Bolt"), "%s fires" % data.display_name)
		await _wait(0.2)
	_check(guns == 17, "seventeen guns (%d)" % guns)


func _test_aiming() -> void:
	for id: StringName in [&"rifle", &"pistol", &"shotgun", &"sniper"]:
		var w := await _give(id, 5, 0)
		await _wait(0.4)
		var hip := w.get_spread_degrees()
		Input.action_press("aim")
		await _wait(0.8)
		var aimed := w.get_spread_degrees()
		_check(aimed < hip * 0.7, "%s: aiming tightens the spread from %.2f to %.2f degrees" % [id, hip, aimed])
		if id == &"rifle":
			_check(_player.model.weapon.aim_weight() > 0.9 and _player.model.visible, "the body takes the aiming stance")
			_check(_player.camera_rig.scope == 0.0, "no scope on the rifle")
		if id == &"sniper":
			_check(_player.camera_rig.scope == 1.0 and not _player.model.visible and _player.camera_rig.camera.fov < 25.0, "the sniper looks through its scope")
		Input.action_release("aim")
		await _wait(0.6)
	_check(_player.model.visible and _player.camera_rig.camera.fov > 50.0, "lowering the rifle ends the scope view")
	var side := _player.global_transform.affine_inverse() * _player.camera_rig.camera.global_position
	_check(absf(side.x) > 0.4, "the camera sits over the shoulder (%.2f m)" % absf(side.x))


func _line_up(count: int, first: float, gap: float) -> Array[Zombie]:
	_manager.despawn_all()
	var row: Array[Zombie] = []
	for i in count:
		var z := _manager.spawn(WALKER, _spot + Vector3(0, 0, -first - gap * i))
		z.set_physics_process(false)
		row.append(z)
	return row


func _test_pierce() -> void:
	var w := await _give(&"sniper", 5, 0)
	_player.global_position = _spot
	var row := _line_up(4, 6.0, 1.2)
	Input.action_press("aim")
	await _wait(0.5)
	for i in 4:
		row[i].global_position = _spot + Vector3(0, 0, -6.0 - 1.2 * i)
		row[i].reset_physics_interpolation()
	await _aim_at(row[0].global_position + Vector3.UP * 1.1, 6)
	await _tap("fire")
	await _wait(0.15)
	Input.action_release("aim")
	var down := row.filter(func(z: Zombie) -> bool: return z.health.health < z.health.max_health).size()
	_check(down >= 3, "one sniper round goes through several zombies (%d)" % down)
	_check(w.clip == &"bolt_action", "the bolt is worked after the shot")
	await _wait(1.3)


func _test_shell_by_shell() -> void:
	var w := await _give(&"shotgun", 2, 20)
	w.start_reload()
	await _until(func() -> bool: return w.get_mag() == 4, 3.0)
	_check(w.state == WeaponHolder.State.RELOADING and w.get_mag() == 4, "shells go in one at a time")
	await _tap("fire")
	await _wait(0.1)
	_check(w.state == WeaponHolder.State.READY and w.get_mag() == 3, "firing cuts the reload short")
	_check(w.clip == &"pump", "the pump is worked after the shot")
	var spas := await _give(&"spas", 0, 5)
	spas.start_reload()
	await _until(func() -> bool: return spas.state == WeaponHolder.State.READY, 6.0)
	_check(spas.get_mag() == 5 and spas.get_reserve() == 0, "the last shells of the backpack go in, no more")


func _test_melee() -> void:
	for id: StringName in [&"machete", &"crowbar", &"bat", &"axe", &"sledge"]:
		var w := await _give(id, 0, 0)
		_player.global_position = _spot
		_player.camera_rig.pitch = 0.0
		_player.camera_rig.yaw = 0.0
		_player.stats.restore(200.0)
		await _wait(0.3)
		var z := _line_up(1, 1.3, 1.0)[0]
		# Looking straight ahead: this close the camera can't put the crosshair on it from the side.
		await _tap("fire")
		await _wait(w.swing_time() + 0.05)
		_check(z.health.health < z.health.max_health, "%s hits (%.0f damage)" % [id, z.health.max_health - z.health.health])


func _test_bombs() -> void:
	_manager.despawn_all()
	_player.global_position = _spot
	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = -0.25
	await _wait(0.4)
	for id: StringName in [&"molotov", &"pipe_bomb"]:
		_player.inventory.slots[1] = Items.stack(id, 3)
		_player.item_use.activate_slot(1)
		_check(_player.inventory.slots[1].count == 2, "%s leaves the hand" % id)
		if id == &"molotov":
			await _wait(1.0)
			var pools := get_tree().root.find_children("*", "FirePool", true, false)
			_check(pools.size() == 1, "the bottle bursts into flames")
			if pools:
				var z := _manager.spawn(WALKER, (pools[0] as Node3D).global_position)
				z.data = z.data
				await _wait(1.2)
				_check(z.health.health < z.health.max_health, "fire burns zombies (%.0f left)" % z.health.health)
				_manager.despawn_all()
			await _wait(8.5)
		else:
			await _wait(1.6)
			var bomb := get_tree().root.find_children("*", "Throwable", true, false)
			_check(bomb.size() == 1, "the pipe bomb lies there beeping")
			if bomb:
				var z := _manager.spawn(WALKER, (bomb[0] as Node3D).global_position + Vector3(1.5, 0, 0))
				await _wait(2.4)
				_check(z.health.is_dead(), "and takes the crowd with it")
	_manager.despawn_all()


func _test_car_roof() -> void:
	_player.health.invulnerable = false
	_player.health.reset()
	var car := StaticBody3D.new()
	car.collision_layer = Layers.WORLD
	car.set_meta(&"vehicle", true)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(1.9, 1.4, 4.4)
	car.add_child(shape)
	car.position = _spot + Vector3(0, 0.7, 0)
	get_parent().add_child(car)
	_player.global_position = _spot + Vector3(0, 1.5, 0)
	_player.reset_physics_interpolation()
	await _wait(0.4)
	_check(_player.on_vehicle, "standing on the roof is noticed")
	for i in 4:
		_manager.spawn(WALKER, _spot + Vector3(-2.2 if i % 2 else 2.2, 0, i * 0.8 - 1.2), true)
	await _until(func() -> bool: return _player.health.health < _player.health.max_health, 6.0)      # four of them can kill in that time
	_check(_player.health.health < _player.health.max_health, "a car roof is no safe place: they pull you down (%.0f health left)" % _player.health.health)
	_player.health.reset()
	_player.global_position = _spot + Vector3(4.0, 0.1, 0)
	await _until(func() -> bool: return _player.health.health < _player.health.max_health, 12.0)
	_check(not _player.on_vehicle and _player.health.health < _player.health.max_health, "and the street isn't either")
	_manager.despawn_all()
	car.queue_free()


func _test_needs() -> void:
	_check(_player.needs.food_minutes <= 40.0 and _player.needs.water_minutes < _player.needs.food_minutes and _player.needs.water_minutes > 15.0, "hunger (%.0f min) and thirst (%.0f min) are a problem, not a race" % [_player.needs.food_minutes, _player.needs.water_minutes])
