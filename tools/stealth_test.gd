## Automated test of what makes the dead dangerous: sneaking, cover, hiding, throwing things,
## quiet kills, being grabbed and bitten, the infection, and that no car roof is safe.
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
	await _test_outline()
	await _test_noise()
	await _test_losing_them()
	await _test_throwing()
	await _test_hiding()
	await _test_quiet_kill()
	await _test_drag()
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
	var standing := await _time_to_notice(9.0, false)
	var crouched := await _time_to_notice(9.0, true)
	var close := await _time_to_notice(3.5, false)
	var far := await _time_to_notice(20.0, false)
	_check(standing > 1.8 and standing < 6.0, "standing 9 m in front of one takes %.1f s to be noticed" % standing)
	_check(crouched > standing * 1.6, "crouching there takes %.1f s" % crouched)
	_check(close > 0.4 and close < standing * 0.6, "3.5 m away it only takes %.1f s" % close)
	_check(far >= 14.0, "20 m away nobody is seen at all")
	_put(OPEN)
	var z := _zombie(OPEN + Vector3(0, 0, -1.6), false)
	_player.crouching = true
	await _wait(3.0)
	_check(z.is_unaware() and z.alarm < 0.05, "crouched right behind its back nobody is noticed")
	_manager.despawn_all()
	# Cover: a wall that hides somebody crouched, but not somebody standing.
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var box := BoxShape3D.new()
	box.size = Vector3(4, 1.15, 0.3)
	var cs := CollisionShape3D.new()
	cs.shape = box
	wall.add_child(cs)
	get_parent().add_child(wall)
	wall.global_position = OPEN + Vector3(0, 0.55, -1.0)
	z = _zombie(OPEN + Vector3(0, 0, -6), true)
	await _wait(3.0)
	_check(z.is_unaware() and z.seen_share == 0.0, "a low wall hides somebody who crouches behind it")
	_player.crouching = false
	await _until(func() -> bool: return z.seen_share > 0.2 or not z.is_unaware(), 3.0)       # it may just look aside
	_check(z.seen_share > 0.2 or not z.is_unaware(), "but not somebody who stands")
	_manager.despawn_all()
	wall.queue_free()


## The gauge says the same as what they see: posture, speed, cover.
func _test_outline() -> void:
	_put(OPEN)
	await _wait(0.6)
	var still := _manager.conspicuous(_player)
	Input.action_press("move_forward")
	await _wait(0.8)
	var walking := _manager.conspicuous(_player)
	Input.action_press("sprint")
	await _wait(0.8)
	var running := _manager.conspicuous(_player)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_player.crouching = true
	_put(OPEN)
	await _wait(1.0)
	var low := _manager.conspicuous(_player)
	_check(low < still * 0.7 and still < walking and walking < running, "low %.2f, still %.2f, walking %.2f, running %.2f of their range" % [low, still, walking, running])
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(4, 3.0, 0.3)
	wall.add_child(cs)
	get_parent().add_child(wall)
	wall.global_position = OPEN + Vector3(0, 1.5, -0.8)
	await _wait(0.6)
	_check(_manager.conspicuous(_player) < low * 0.9, "less against a wall (%.2f)" % _manager.conspicuous(_player))
	_player.crouching = false
	# The same wall between a noise and one that would have heard it
	_put(OPEN + Vector3(20, 0, 0))
	var z := _zombie(OPEN + Vector3(0, 0, -5), false)
	Events.noise_emitted.emit(OPEN + Vector3(0, 0, 3), 11.0, null)
	_check(z.state_id == &"idle", "a wall swallows a small noise")
	wall.global_position.x += 30.0
	await _wait(0.1)
	Events.noise_emitted.emit(OPEN + Vector3(0, 0, 3), 11.0, null)
	_check(z.state_id == &"investigate", "without it, it is heard")
	_manager.despawn_all()
	wall.queue_free()
	# What the ground makes of a step
	_player.crouch_amount = 0.0
	var walk := _player.walk_speed
	_check(_player.step_noise(&"grass", walk) < _player.step_noise(&"concrete", walk) and _player.step_noise(&"concrete", walk) < _player.step_noise(&"metal", walk) \
			and _player.step_noise(&"metal", walk) < _player.step_noise(&"glass", walk), "grass, stone, metal, glass: louder and louder")
	_check(_player.step_noise(&"concrete", walk * 0.5) < _player.step_noise(&"concrete", walk) * 0.6 and _player.step_noise(&"concrete", _player.sprint_speed) > 15.0, "slow is quiet, a sprint isn't")
	_player.crouch_amount = 1.0
	_check(_player.step_noise(&"concrete", 1.9) == 0.0 and _player.step_noise(&"glass", 1.9) > 5.0, "creeping makes no sound, except on glass")
	_player.crouch_amount = 0.0


func _test_noise() -> void:
	_put(OPEN)
	var z := _zombie(OPEN + Vector3(0, 0, -14), false)
	Events.noise_emitted.emit(OPEN + Vector3(6, 0, -10), 12.0, null)
	_check(z.state_id == &"investigate" and z.is_unaware() and z.alarm > 0.1, "a noise makes it come and look, still unsure")
	_manager.despawn_all()
	z = _zombie(OPEN + Vector3(0, 0, -4), true)
	var other := _zombie(OPEN + Vector3(3, 0, -8), false)
	var far := _zombie(OPEN + Vector3(3, 0, -22), false)
	await _wait(3.0)
	_check(not z.is_unaware() and other.state_id != &"idle", "once it is sure the next one looks up (%s, %s)" % [z.state_id, other.state_id])
	_check(far.state_id == &"idle", "but not the whole street")
	_manager.despawn_all()


## Out of its sight it loses you, looks around and goes back to where it stood.
func _test_losing_them() -> void:
	_put(OPEN)
	var home := OPEN + Vector3(0, 0, -9)
	var z := _zombie(home, true)
	z.settle(z.rotation.y)
	z.alarm = 1.0
	await _wait(0.5)
	_check(z.state_id == &"chase", "one that has seen somebody comes")
	var speed := 0.0
	for i in 60:
		await get_tree().physics_frame
		speed = maxf(speed, z.flat_speed())
	_check(speed < _player.walk_speed * 0.75, "slower than somebody walks (%.1f against %.1f m/s)" % [speed, _player.walk_speed])
	_put(OPEN + Vector3(-50, 0, 10))
	z.last_known = home + Vector3(3, 0, 3)
	z.lost_time = ZombieChaseState.FEELS
	await _wait(0.1)
	await _wait(z.data.memory + 1.0)
	_check(z.is_unaware(), "and gives up when it can't see them any more (%s)" % z.state_id)
	var waited := 0.0
	while waited < 60.0 and not (z.state_id == &"idle" and z.global_position.distance_to(home) < 1.5):
		await _wait(0.5)
		waited += 0.5
	_check(waited < 60.0, "after a look around it is back where it stood, %.0f s later" % waited)
	_manager.despawn_all()


func _test_throwing() -> void:
	_put(OPEN)
	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = 0.0
	var z := _zombie(OPEN + Vector3(6, 0, -10), false)
	await _wait(0.2)
	_send("throw", true)
	await _wait(0.4)
	_check(_player.get_node("Thrower").visible, "holding the key shows where it will land")
	_send("throw", false)
	await _wait(2.0)
	_check(z.state_id == &"investigate" and z.last_known.distance_to(_player.global_position) > 5.0, "a stone makes it look where it fell, not at who threw it")
	_manager.despawn_all()


func _test_hiding() -> void:
	_put(OPEN)
	var spot := HideSpot.make(get_parent(), Transform3D(Basis.IDENTITY, OPEN), "wardrobe")
	var z := _zombie(OPEN + Vector3(0, 0, -5), true)
	spot.enter(_player)
	await _wait(4.0)
	_check(_player.hidden_in == spot and z.is_unaware() and not _player.has_control(), "in a wardrobe nobody is seen, even from the front")
	await _tap("interact")
	await _wait(0.1)
	_check(_player.hidden_in == null and _player.has_control(), "and gets out again")
	z.change_state(&"chase")
	await _wait(1.0)
	spot.enter(_player)
	_check(spot.known, "climbing in while one of them is watching is no good")
	var waited := 0.0
	while waited < 12.0 and not _player.struggle.active():
		await _wait(0.2)
		waited += 0.2
	_check(_player.struggle.active() and _player.hidden_in == null, "it reaches in after %.0f s" % waited)
	_manager.despawn_all()
	await _wait(0.2)
	spot.queue_free()


func _test_quiet_kill() -> void:
	_player.inventory.clear()
	_player.health.reset()
	_put(OPEN)
	_player.crouching = true
	var z := _zombie(OPEN + Vector3(0, 0, -1.4), false)
	_player.camera_rig.yaw = 0.0
	_player.camera_rig.pitch = -0.1
	await _wait(0.2)
	_check(_player.takedown.target == z, "behind one that knows nothing a quiet kill is offered")
	var watcher := _zombie(OPEN + Vector3(0, 0, -13), false)
	await _tap("shove")
	_check(_player.takedown.active() and _player.takedown.beats.size() == 2 and z.state_id == &"held" and _player.model.holds(), "one press only takes hold; bare hands need two more")
	var done := await _on_the_beat()
	_check(done and not z.is_alive() and not _player.takedown.active() and not _player.model.holds(), "both at the right moment, and it is dead")
	_check(watcher.is_unaware(), "nobody else came")
	_manager.despawn_all()
	_player.inventory.add(Items.stack(&"shiv"))
	z = _zombie(OPEN + Vector3(0, 0, -1.4), false)
	await _wait(0.2)
	await _tap("shove")
	_check(_player.takedown.beats.size() == 1, "a shiv only needs one")
	done = await _on_the_beat()
	_check(done and not z.is_alive(), "and is quick")
	for off: float in [-0.3, 0.3]:
		_manager.despawn_all()
		_player.health.invulnerable = true
		await _wait(1.6)
		_put(OPEN)
		z = _zombie(OPEN + Vector3(0, 0, -1.4), false)
		await _wait(0.2)
		await _tap("shove")
		done = await _on_the_beat(off)
		_check(not done and z.is_alive() and not z.is_unaware() and _player.is_reeling(), "too %s, and it is out of the player's hands and knows" % ("early" if off < 0.0 else "late"))
	_manager.despawn_all()
	_player.health.invulnerable = false
	await _wait(1.6)
	# Where one stands decides how much time there is, and whether it works at all.
	_put(OPEN)
	z = _zombie(OPEN + Vector3(0, 0, -1.4), false)
	await _wait(0.2)
	var best := _player.takedown.footing(z)
	z.rotation.y += deg_to_rad(55.0)
	_check(_player.takedown.fits(z) and _player.takedown.footing(z) < best - 0.2, "from the side there is less time (%.2f, %.2f)" % [_player.takedown.footing(z), best])
	z.rotation.y += deg_to_rad(25.0)
	_check(not _player.takedown.fits(z), "and next to it none at all")
	z.rotation.y -= deg_to_rad(80.0)
	z.alarm = 0.7
	_check(not _player.takedown.fits(z), "one that suspects something isn't taken by surprise")
	_manager.despawn_all()
	var tank := _zombie(_player.global_position + Vector3(0, 0, -1.4), false, TANK)
	await _wait(0.2)
	await _tap("shove")
	await _on_the_beat()
	_check(tank.is_alive() and tank.health.health < tank.health.max_health * 0.5 and not tank.is_unaware(), "a big one only loses half, and turns around")
	_manager.despawn_all()
	z = _zombie(_player.global_position + Vector3(0, 0, -1.4), true)
	await _wait(0.1)
	_check(_player.takedown.target == null, "none from the front")
	_manager.despawn_all()
	_player.crouching = false


func _test_grab() -> void:
	_player.inventory.clear()
	_put(OPEN)
	_player.health.reset()
	_player.wounds.infection = 0.0
	_player.wounds.bandage()
	await _wait(3.0)
	var z := _zombie(OPEN + Vector3(0, 0, -5), true)
	z.alarm = 1.0
	var waited := 0.0
	while waited < 12.0 and not _player.struggle.active():
		await _wait(0.05)
		waited += 0.05
	_check(_player.struggle.active() and z.state_id == &"grapple" and waited > 2.0, "whoever just stands there is caught, after %.1f s" % waited)
	_check(not _player.has_control(), "held fast: no walking, no shooting")
	var held_at := _player.health.health
	for i in 30:
		await _tap("shove")
		if not _player.struggle.active():
			break
	_check(not _player.struggle.active() and _player.health.health > held_at - 20.0, "hammering the key throws it off (%.0f health, then %.0f)" % [held_at, _player.health.health])
	_manager.despawn_all()
	_player.health.reset()
	_player.wounds.infection = 0.0
	await _wait(0.3)
	_put(OPEN)
	z = _zombie(OPEN + Vector3(0, 0, -1.2), true)
	_player.struggle.grab(z)
	var last := _player.health.refuse_death
	var died := [false]
	_player.health.refuse_death = func() -> float:
		died[0] = true
		return 60.0
	await _wait(2.4)
	_check(not died[0], "there is time to do something")
	await _until(func() -> bool: return died[0], 1.5)
	_check(died[0] and _player.wounds.bleeding and _player.wounds.infection > 25.0, "doing nothing: one bite, and that was it")
	_player.health.refuse_death = last
	_manager.despawn_all()
	await _wait(0.2)
	_player.inventory.add(Items.stack(&"shiv"))
	_player.health.reset()
	z = _zombie(OPEN + Vector3(0, 0, -1.2), true)
	_player.struggle.grab(z)
	await _wait(0.2)
	await _tap("fire")
	_check(_player.struggle.active(), "it takes a moment to get a hand free")
	await _wait(0.8)
	await _tap("fire")
	_check(not _player.struggle.active() and z.health.health < z.health.max_health - 100.0, "then a shiv ends it")
	_manager.despawn_all()
	# Somebody who keeps walking isn't caught.
	_player.health.reset()
	_player.wounds.bandage()
	_put(OPEN)
	z = _zombie(OPEN + Vector3(0, 0, -4), true)
	z.alarm = 1.0
	_player.camera_rig.yaw = 0.0
	_send("move_back", true)
	await _wait(4.0)
	_send("move_back", false)
	_check(not _player.struggle.active() and _player.health.health == _player.health.max_health, "whoever walks away gets away")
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
	_player.health.reset()
	var noises := [0]
	var listen := func(_at: Vector3, radius: float, _who: Node) -> void:
		noises[0] += int(radius > 5.0)
	Events.noise_emitted.connect(listen)
	_put(OPEN + Vector3(0, 1.6, 0))
	await _wait(0.5)
	_check(_player.on_vehicle, "standing on a car roof")
	await _wait(6.5)
	_check(noises[0] >= 2, "it creaks, even under somebody who stands still (%d times)" % noises[0])
	Events.noise_emitted.disconnect(listen)
	_manager.spawn(WALKER, OPEN + Vector3(0, 0, -6), true)              # from the front, where the hood is too long for its arms
	var highest := 0.0
	var waited := 0.0
	var dizzy := false
	while waited < 12.0 and _player.on_vehicle:
		await _wait(0.1)
		dizzy = dizzy or _player.is_reeling()       # it may land on the hood first
		waited += 0.1
		highest = maxf(highest, _manager.alive_zombies()[0].global_position.y)
	_check(waited < 12.0 and highest < 0.4 and _player.health.health < _player.health.max_health, "one gets hold of a leg and pulls the player off after %.0f s, without climbing" % waited)
	for i in 8:
		await _wait(0.1)
		dizzy = dizzy or _player.is_reeling()
	_check(_player.global_position.y < 0.3 and dizzy, "down on the street, and dizzy (%.2f m up, %s, %s)" % [_player.global_position.y, dizzy, _manager.alive_zombies()[0].state_id])
	_manager.despawn_all()
	# Too many for that car: it goes over before anybody has a leg.
	_player.health.invulnerable = true
	_put(OPEN + Vector3(0, 1.6, 0))
	await _wait(1.5)
	for i in 7:
		var z := _manager.spawn(WALKER, OPEN + Vector3(2.1 if i % 2 else -2.1, 0, i * 0.7 - 2.1), true)
		z.freeze(30.0)
	var roof := _player.get_node("CarRoof") as CarRoof
	await _wait(1.0)
	_check(roof.rocking > 0.1 and _player.on_vehicle, "a crowd makes it rock (%.2f)" % roof.rocking)
	await _until(func() -> bool: return not _player.on_vehicle, 6.0)
	_check(not _player.on_vehicle, "until the player falls off")
	_player.health.invulnerable = false
	_manager.despawn_all()
	top.queue_free()


## Hands on it, off with it round a corner, and then kill it there, or not.
func _test_drag() -> void:
	_player.inventory.clear()
	_player.health.reset()
	_put(OPEN)
	_player.crouching = true
	var z := _zombie(OPEN + Vector3(0, 0, -1.4), false)
	_player.camera_rig.yaw = 0.0
	await _wait(0.2)
	await _tap("interact")
	await _wait(0.4)
	_check(_player.takedown.dragging and z.state_id == &"held" and z.is_alive() and _player.model.drags(z), "it can be grabbed instead of killed")
	Input.action_press("move_back")
	await _wait(3.0)
	Input.action_release("move_back")
	var far := OPEN.distance_to(_player.global_position)
	_check(far > 2.5 and far < 5.0 and z.global_position.distance_to(_player.global_position) < 1.3, "and dragged along backwards (%.1f m in three seconds, %.2f m from the hands)" % [far, z.global_position.distance_to(_player.global_position)])
	_check((_player.model.global_basis.z).dot(Vector3.BACK) > 0.8, "facing the way they came from")
	await _tap("shove")
	await _on_the_beat()
	_check(not z.is_alive() and not _player.takedown.active(), "then killed where nobody sees it")
	_manager.despawn_all()
	z = _zombie(_player.global_position + Vector3(0, 0, -1.4), false)
	await _wait(0.2)
	await _tap("interact")
	await _wait(0.6)
	await _tap("interact")
	await _wait(0.3)
	_check(not _player.takedown.active() and z.is_alive() and not z.is_unaware(), "or let go, and it turns around")
	_manager.despawn_all()
	z = _zombie(_player.global_position + Vector3(0, 0, -1.4), false)
	await _wait(0.2)
	await _tap("interact")
	await _wait(0.4)
	_player.takedown.time = _player.takedown.length - 0.1
	await _wait(0.4)
	_check(not _player.takedown.active() and not z.is_unaware(), "it doesn't put up with it for ever")
	_manager.despawn_all()
	_put(OPEN)
	z = _zombie(OPEN + Vector3(0, 0, -1.4), false)
	var watcher := _zombie(OPEN + Vector3(0, 0, -9), true)
	watcher.alarm = 0.0
	await _wait(0.1)
	_player.takedown.start(z)
	await _on_the_beat()
	_check(not z.is_alive() and watcher.state_id != &"idle", "one that looks on comes over (%s)" % watcher.state_id)
	_manager.despawn_all()
	_player.crouching = false
