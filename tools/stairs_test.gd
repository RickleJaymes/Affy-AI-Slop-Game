## Automated test of building upwards: stairs, floors, what holds them, and zombies on the way up.
## Run: godot --headless --fixed-fps 60 --path . -- --stairs-test   (exit code 0 = pass)
extends "res://tools/build_test.gd"


func _run() -> void:
	seed(778)
	_inv = _player.inventory
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.4)
	if argument != "zombies":
		await _test_by_hand()
		await _test_taking_down()
		await _test_second_storey()
		await _test_collapse()
	if argument != "build":
		await _test_climbers()
		await _test_wreckers()
		await _test_roof()


## Puts one up where the player looks, like somebody playing.
func _lay(id: StringName, target: Vector3) -> Structure:
	_give(id, 2)
	var before := _structures()
	_player.builder.cancel()
	_player.item_use.activate_slot(_slot_of(id))
	await _aim_at(target, 14)
	await _wait(0.1)
	var why := _player.builder.problem
	await _tap("fire")
	await _wait(0.1)
	_player.builder.cancel()
	for s: Structure in _structures():
		if s not in before:
			return s
	print("  info %s: %s" % [id, why])
	return null


func _test_by_hand() -> void:
	_reset_area()
	var wall := await _lay(&"wood_wall", SPOT + Vector3(0, 0, -3.4))
	_check(wall != null, "a wall to begin with")
	if wall == null:
		return
	_place(wall.global_position + Vector3(0, 0.1, 4.6))
	var stairs := await _lay(&"wood_stairs", wall.global_position + Vector3(0, 1.0, 1.6))
	_check(stairs != null and Platforms.top_of(stairs).distance_to(wall.global_position + Vector3(0, 2.55, 0.1)) < 0.12, "stairs lean against the wall")
	if stairs == null:
		return
	_player.builder.cancel()
	var slab := await _lay(&"wood_floor", wall.global_position + Vector3(0, 2.45, -1.0))
	_check(slab != null and absf(slab.global_position.y - 2.4) < 0.05 and slab.global_position.z < wall.global_position.z, "a floor lies on top of the wall")
	_give(&"wood_floor", 1)
	_place(Vector3(SPOT.x + 12, 0.1, SPOT.z))
	_player.item_use.activate_slot(_slot_of(&"wood_floor"))
	_look(0.0, 0.0)
	await _wait(0.2)
	_check(_player.builder.problem != "" and _player.builder.place() == null, "none in mid-air: %s" % _player.builder.problem)
	_player.builder.cancel()
	_place(Platforms.foot_of(stairs) + stairs.global_basis.z * 0.6 + Vector3(0, 0.1, 0))
	_look(stairs.global_rotation.y, 0.0)
	await _wait(0.1)
	Input.action_press("move_forward")
	for i in 60:
		await _wait(0.05)
		if _player.global_position.y > 2.5:
			break
	Input.action_release("move_forward")
	await _wait(0.3)
	_check(_player.global_position.y > 2.4 and _player.is_on_floor(), "the player walks up and stands upstairs (%.2f m)" % _player.global_position.y)


## Taken down with the key: stairs from the foot and from the side, a floor from below.
func _test_taking_down() -> void:
	for from: Vector3 in [Vector3(0, 0.1, 2.8), Vector3(2.0, 0.1, 0.0), Vector3(0, 0.1, -2.6)]:
		_reset_area()
		_inv.clear()
		var stairs := _build(&"wood_stairs", Vector3(40, 0, 14))
		_place(Vector3(40, 0, 14) + from)
		await _aim_at(Vector3(40, 1.0, 14), 14)
		await _wait(0.2)
		var sees := _player.interactor.focused
		Input.action_press("dismantle")
		await _wait(1.3)
		Input.action_release("dismantle")
		await _wait(0.1)
		_check(not is_instance_valid(stairs) and _inv.count(&"wood_stairs") == 1, "stairs can be picked up from %s (%s)" % [from, sees])
	_reset_area()
	_inv.clear()
	_tower(Vector3(40, 0, 14))
	_place(Vector3(40.2, 2.65, 14.9))
	_look(0.0, 0.0)
	await _wait(0.2)
	_check(_player.interactor.focused == null or not Platforms.is_floor(_player.interactor.focused.body as Structure), "no word about the floor while walking on it")


## On from there: a wall upstairs, stairs on the floor, a floor above, all from up there.
func _test_second_storey() -> void:
	_reset_area()
	var base := Vector3(40, 0, 14)
	_tower(base)
	await _wait(0.2)
	_place(base + Vector3(0, 2.65, 0.4))
	var wall := await _lay(&"wood_wall", base + Vector3(0, 2.6, -2.9))
	_check(wall != null and absf(wall.global_position.y - 2.55) < 0.05, "a wall upstairs")
	_place(base + Vector3(0.6, 2.65, 0.8))
	var turret := await _lay(&"turret", base + Vector3(-0.9, 2.6, -1.0))
	_check(turret != null and turret.global_position.y > 2.5, "a turret upstairs")
	var edge := await _lay(&"wood_floor", base + Vector3(2.0, 2.5, 0))
	_check(edge != null and absf(edge.global_position.y - 2.4) < 0.05, "a floor beside the floor")
	if wall:
		_place(base + Vector3(0, 2.65, 0.9))
		var up := await _lay(&"wood_floor", wall.global_position + Vector3(0, 2.45, 1.0))
		_check(up != null and up.global_position.y > 4.8, "and a floor on the second storey (%.1f m)" % (up.global_position.y if up else 0.0))
	var saved := _structures().map(func(s: Structure) -> Dictionary: return s.save_state())
	_check(saved.size() >= 10, "%d pieces can be saved" % saved.size())


func _test_collapse() -> void:
	_reset_area()
	var base := Vector3(40, 0, 14)
	var parts := _tower(base)
	var far := _build(&"wood_floor", base + Vector3(2, 2.4, 0))
	var top := _build(&"barricade", base + Vector3(2, 2.55, 0))
	await _wait(0.2)
	parts[0].take_away()
	await _wait(0.6)
	_check(is_instance_valid(far) and _structures().size() == parts.size() + 1, "one wall less: the rest still holds")
	for s in parts.slice(0, 5):
		if is_instance_valid(s) and not Platforms.is_floor(s):
			s.health.take_damage(DamageInfo.create(99999, DamageInfo.Type.ZOMBIE, s.global_position, Vector3.FORWARD, null))
	await _wait(1.6)
	_check(not is_instance_valid(far) and not is_instance_valid(top) and _structures().is_empty(), "nothing left to stand on: it all comes down (%d left)" % _structures().size())


func _test_climbers() -> void:
	_reset_area()
	_player.health.invulnerable = true
	var base := Vector3(40, 0, 14)
	_tower(base)
	var stairs := _build(&"wood_stairs", base + Vector3(0, 0, 3.6))
	await _wait(0.2)
	_place(base + Vector3(0, 2.65, -0.6))
	var z := _manager.spawn(load("res://resources/zombies/walker.tres"), base + Vector3(5, 0, 9), true)
	while z.index % ZombiePerch.WRECKERS == 0:
		z = _manager.spawn(load("res://resources/zombies/walker.tres"), base + Vector3(5, 0, 9), true)
	var took := -1.0
	for i in 60:
		await _wait(0.25)
		if z.global_position.y > 2.3 and z.in_attack_range(0.3):
			took = i * 0.25
			break
	_check(took > 0.0, "a zombie takes the stairs and gets to the player (%.1f s, at %s)" % [took, z.global_position])
	_check(stairs.health_ratio() == 1.0, "and leaves them whole")


func _test_wreckers() -> void:
	_reset_area()
	_player.health.invulnerable = true
	var base := Vector3(40, 0, 14)
	_tower(base)
	await _wait(0.2)
	_place(base + Vector3(0, 2.65, 0))
	for i in 12:
		_manager.spawn(load("res://resources/zombies/walker.tres"), base + Vector3(-6 + i * 1.1, 0, 9), true)
	var fell := -1.0
	for i in 110:
		await _wait(0.5)
		if _player.global_position.y < 1.0 or _structures().is_empty():
			fell = i * 0.5
			break
	_check(fell > 4.0, "without stairs they tear it down under the player (%.0f s, %d pieces left)" % [fell, _structures().size()])
	await _wait(3.0)
	_check(_player.global_position.y < 0.5, "and the player lands between them, not on their heads (%.1f m)" % _player.global_position.y)


func _test_roof() -> void:
	_reset_area()
	_player.health.invulnerable = true
	var roof := _find_roof()
	_check(roof.is_finite(), "a roof in the test range at %s" % roof)
	if not roof.is_finite():
		return
	_place(roof + Vector3.UP * 0.1)
	_player.health.invulnerable = false
	_player.health.reset()
	var crowd: Array[Zombie] = []
	for i in 6:
		crowd.append(_manager.spawn(load("res://resources/zombies/walker.tres"), NavigationServer3D.map_get_closest_point(_manager.nav_map, Vector3(roof.x - 2.5 + i, 0, roof.z + 9)), true))
	var highest := 0.0
	for i in 100:
		await _wait(0.25)
		for z in crowd:
			highest = maxf(highest, z.global_position.y)
	var close := crowd.filter(func(z: Zombie) -> bool: return z.distance_to_player() < 9.0).size()
	_check(highest < roof.y - 1.0, "nobody climbs up to a real roof (%.1f m of %.1f)" % [highest, roof.y])
	_check(_player.health.health == _player.health.max_health, "and nobody can do anything to who is up there")
	_check(close >= 3, "but they are waiting (%d of 6)" % close)


## Something solid between 2.4 and 5 m up with nothing above it.
func _find_roof() -> Vector3:
	var space := _player.get_world_3d().direct_space_state
	for x in range(-40, 41, 2):
		for z in range(-40, 41, 2):
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 12, z), Vector3(x, 2.4, z), Layers.WORLD))
			if hit and hit.position.y < 5.0 and hit.normal.y > 0.95:
				var ok := true
				for d: Vector3 in [Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)]:
					var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 12, z) + d, Vector3(x, 2.4, z) + d, Layers.WORLD))
					ok = ok and h and absf(h.position.y - hit.position.y) < 0.2
				if ok:
					return hit.position
	return Vector3.INF


## Four walls with a 2 x 4 m floor on top: walls at both ends and two on the side.
func _tower(base: Vector3) -> Array[Structure]:
	var parts: Array[Structure] = []
	parts.append(_build(&"wood_wall", base + Vector3(0, 0, 2)))
	parts.append(_build(&"wood_wall", base + Vector3(0, 0, -2)))
	parts.append(_build(&"wood_wall", base + Vector3(-1, 0, 1), PI * 0.5))
	parts.append(_build(&"wood_wall", base + Vector3(-1, 0, -1), PI * 0.5))
	parts.append(_build(&"wood_floor", base + Vector3(0, 2.4, 1)))
	parts.append(_build(&"wood_floor", base + Vector3(0, 2.4, -1)))
	return parts
