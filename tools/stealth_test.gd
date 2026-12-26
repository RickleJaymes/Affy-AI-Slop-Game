## Automated test of what makes the dead dangerous: sneaking, quiet kills, being grabbed and bitten, the
## infection, and that no car roof is safe.
## Run: godot --headless --fixed-fps 60 --path . -- --stealth-test   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const TANK := preload("res://resources/zombies/tank.tres")
const OPEN := Vector3(40, 0.1, 20)

var _manager: ZombieManager


func _run() -> void:
	seed(4711)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	_player.role.choose(CharacterData.find(&"bd"))
	await _wait(0.4)
	await _test_sight()
	await _test_noise()
	await _test_quiet_kill()
	await _test_grab()
	await _test_infection()
	await _test_roof()


func _put(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()


func _zombie(at: Vector3, looks_at_player: bool, data := WALKER) -> Zombie:
	var z := _manager.spawn(data, at)
	z.still = true
	z.change_state(&"idle")
	var to := _player.global_position - z.global_position
	z.rotation.y = atan2(-to.x, -to.z) + (0.0 if looks_at_player else PI)
	return z


## Seconds until it is sure that somebody is there.
func _time_to_notice(distance: float, crouch: bool) -> float:
	_put(OPEN)
	_player.crouching = crouch
	await _wait(0.5)
	var z := _zombie(OPEN + Vector3(0, 0, -distance), true)
	z.still = false
	var t := 0.0
	while t < 14.0 and z.is_unaware():
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_manager.despawn_all()
	_player.crouching = false
	return t


func _test_sight() -> void:
	var standing := await _time_to_notice(12.0, false)
	var crouched := await _time_to_notice(12.0, true)
	var close := await _time_to_notice(4.0, false)
	_check(standing > 0.8 and standing < 6.0, "standing 12 m in front of one takes %.1f s to be noticed" % standing)
	_check(crouched > standing * 1.4, "crouching there takes %.1f s" % crouched)
	_check(close < standing * 0.6, "4 m away it only takes %.1f s" % close)
	_put(OPEN)
	var z := _zombie(OPEN + Vector3(0, 0, -3.2), false)
	_player.crouching = true
	await _wait(3.0)
	_check(z.is_unaware() and z.alarm < 0.05, "crouched behind its back nobody is noticed")
	_check(_manager.danger_to(_player) < 0.05, "and the eye stays shut")
	_manager.despawn_all()
	_player.crouching = false


func _test_noise() -> void:
	_put(OPEN)
	var z := _zombie(OPEN + Vector3(0, 0, -14), false)
	Events.noise_emitted.emit(OPEN + Vector3(6, 0, -10), 12.0, null)
	_check(z.state_id == &"investigate" and z.is_unaware() and z.alarm > 0.1, "a noise makes it come and look, still unsure")
	_manager.despawn_all()
	z = _zombie(OPEN + Vector3(0, 0, -5), true)
	var other := _zombie(OPEN + Vector3(3, 0, -10), false)
	await _wait(2.5)
	_check(z.state_id in [&"chase", &"brace", &"attack"] and other.state_id != &"idle", "once it is sure its scream wakes the next one (%s, %s)" % [z.state_id, other.state_id])
	_manager.despawn_all()


func _test_quiet_kill() -> void:
	_player.inventory.clear()
	_put(OPEN)
	_player.crouching = true
	var z := _zombie(OPEN + Vector3(0, 0, -1.2), false)
	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = -0.1
	await _wait(0.2)
	_check(_player.takedown.target == z, "behind one that knows nothing a quiet kill is offered")
	_check("bare hands" in _player.takedown.prompt(), _player.takedown.prompt())
	var watcher := _zombie(OPEN + Vector3(0, 0, -11), false)
	_send("shove", true)
	await _wait(2.0)
	_check(z.is_alive() and _player.takedown.active(), "with bare hands it is still kicking after two seconds")
	await _wait(1.8)
	_send("shove", false)
	_check(not z.is_alive(), "and dead after three and a half")
	_check(watcher.is_unaware(), "nobody else came")
	_manager.despawn_all()
	_player.inventory.add(Items.stack(&"shiv"))
	z = _zombie(OPEN + Vector3(0, 0, -1.2), false)
	await _wait(0.2)
	_send("shove", true)
	await _wait(1.6)
	_send("shove", false)
	_check(not z.is_alive(), "with a shiv it takes a moment")
	var tank := _zombie(OPEN + Vector3(0, 0, -1.3), false, TANK)
	await _wait(0.2)
	_send("shove", true)
	await _wait(1.6)
	_send("shove", false)
	_check(tank.is_alive() and tank.health.health < tank.health.max_health * 0.5 and not tank.is_unaware(), "a big one only loses half, and turns around")
	_manager.despawn_all()
	z = _zombie(OPEN + Vector3(0, 0, -1.2), false)
	await _wait(0.2)
	_send("shove", true)
	await _wait(0.3)
	_send("shove", false)
	await _wait(0.2)
	_check(z.is_alive() and not z.is_unaware() and not _player.takedown.active(), "letting go too early wakes it")
	_manager.despawn_all()
	_player.crouching = false


func _test_grab() -> void:
	_player.inventory.clear()
	_put(OPEN)
	_player.health.reset()
	await _wait(0.3)
	var z := _zombie(OPEN + Vector3(0, 0, -1.2), true)
	_player.struggle.grab(z)
	_check(not _player.has_control() and _player.struggle.active(), "held fast: no walking, no shooting")
	for i in 14:
		await _tap("shove")
		if not _player.struggle.active():
			break
	_check(not _player.struggle.active() and _player.health.health == _player.health.max_health and _player.wounds.infection == 0.0, "hammering the key throws it off unhurt")
	_manager.despawn_all()
	z = _zombie(OPEN + Vector3(0, 0, -1.2), true)
	_player.struggle.grab(z)
	await _wait(3.2)
	_check(_player.health.health < _player.health.max_health - 15.0 and _player.wounds.bleeding and _player.wounds.infection > 10.0,
			"doing nothing gets the player bitten: %.0f health, infection %.0f" % [_player.health.health, _player.wounds.infection])
	_manager.despawn_all()
	_player.inventory.add(Items.stack(&"shiv"))
	z = _zombie(OPEN + Vector3(0, 0, -1.2), true)
	_player.struggle.grab(z)
	await _wait(0.2)
	await _tap("fire")
	_check(not _player.struggle.active() and z.health.health < z.health.max_health - 100.0, "a shiv ends it at once")
	_manager.despawn_all()


func _test_infection() -> void:
	var w := _player.wounds
	_player.health.reset()
	w.bandage()
	w.infection = 0.0
	w.bleed()
	var before := _player.health.health
	await _wait(2.0)
	_check(_player.health.health < before - 1.0, "a wound bleeds")
	_player.inventory.clear()
	_player.inventory.add(Items.stack(&"bandage"))
	_player.item_use.patch_up()
	await _wait(4.0)
	_check(not w.bleeding, "until it is bandaged")
	w.infect(30.0)
	_check(w.stage() == Wounds.Stage.FEVER and _player.role.mult(&"stamina_regen") < 0.95, "the infection becomes a fever")
	var had := w.infection
	await _wait(2.0)
	_check(w.infection > had, "and only ever gets worse")
	_player.inventory.add(Items.stack(&"antibiotics"))
	_player.item_use.activate_slot(_player.inventory.slots.find(_player.inventory.slots.filter(func(s: ItemStack) -> bool: return s and s.item.id == &"antibiotics")[0]))
	await _wait(4.0)
	_check(w.infection < 5.0, "medicine pushes it back (%.0f)" % w.infection)
	var saved: Dictionary = str_to_var(var_to_str(_player.save_state()))
	w.infect(40.0)
	_player.load_state(saved)
	_check(w.infection < 5.0, "a saved run remembers it")
	w.infection = 0.0
	w.bandage()


func _test_roof() -> void:
	var pool := MotorPool.of(get_tree())
	var car: Node3D = null
	for n in get_tree().get_nodes_in_group("vehicle"):
		car = n
		break
	var top := StaticBody3D.new()               # any car: a box as high as one
	top.collision_layer = Layers.WORLD
	top.set_meta(&"vehicle", true)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.5, 4.4)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.75
	top.add_child(cs)
	get_parent().add_child(top)
	top.global_position = OPEN + Vector3(0, -0.1, 0)
	_player.health.max_health = 400.0
	_player.health.reset()
	_put(OPEN + Vector3(0, 1.6, 0))
	await _wait(0.5)
	_check(_player.on_vehicle, "standing on a car roof")
	_manager.spawn(WALKER, OPEN + Vector3(0, 0, -8), true)
	_manager.spawn(WALKER, OPEN + Vector3(7, 0, 3), true)
	await _wait(9.0)
	_check(_player.health.health < 390.0, "is no help against them (%.0f of 400 health)" % _player.health.health)
	_manager.despawn_all()
	top.queue_free()
