## Automated test of the cars, and of what a generator feeds.
## Run: godot --headless --fixed-fps 60 --path . -- --car-test[=drive|power]     on the test range
##      godot --headless --fixed-fps 60 --path . -- --motor-test                 in the town
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const TANK := preload("res://resources/zombies/tank.tres")
const LANE := Vector3(56, 0.05, 14)        ## open ground, room to drive towards -Z

var _manager: ZombieManager
var _car: Vehicle


func _run() -> void:
	seed(9)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.5)
	_player.role.choose(CharacterData.all()[0])
	if get_parent().clock:
		get_parent().clock.running = false
		_player.health.invulnerable = true
		await _test_pool()
		await _test_affy()
		await _test_pumps()
		await _test_saving()
		await _test_perched()
		await _test_drive_around()
		return
	if argument in ["", "drive"]:
		_test_data()
		await _test_getting_in()
		await _test_driving()
		await _test_crash()
		await _test_roadkill()
		await _test_siege()
		await _test_upkeep()
		await _test_fire()
	if argument in ["", "power"]:
		await _test_power()


func _put(id: StringName, at := LANE, yaw := 0.0) -> Vehicle:
	if _player.vehicle:
		_player.vehicle.leave()
	if _car and is_instance_valid(_car):
		_car.queue_free()
	_manager.despawn_all()
	_car = Vehicle.create(VehicleData.find(id), Transform3D(Basis(Vector3.UP, yaw), at), Color(0.4, 0.1, 0.1))
	get_parent().add_child(_car)
	_player.global_position = at + Vector3(-2.0, 0.05, 0)
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	return _car


func _keys(actions: Array, seconds: float) -> void:
	for a: String in actions:
		Input.action_press(a)
	await _wait(seconds)
	for a: String in actions:
		Input.action_release(a)


func _test_data() -> void:
	for id: StringName in [&"sedan", &"police", &"pickup", &"van"]:
		var d := VehicleData.find(id)
		_check(d != null and d.model != null and d.trunk != null and d.id == id and d.tank > 0.0 and d.hull > 0.0, "%s is complete" % id)


func _test_getting_in() -> void:
	_put(&"sedan")
	await _wait(1.5)
	_check(not _car.is_physics_processing(), "a parked car costs nothing")
	await _aim_at(_car.global_position + Vector3.UP * 0.9)
	await _wait(0.2)
	_check(_player.interactor.focused == _car._spot, "standing next to it offers to drive")
	await _tap("interact")
	await _wait(0.2)
	_check(_player.vehicle == _car and not _player.has_control() and _player.can_look() and not _player.model.visible, "E gets in")
	_check(get_parent().get_node("HUD/Dash").visible and get_parent().get_node("HUD/WeaponCard").modulate.a == 0.0, "the dashboard replaces the weapon card")
	await _tap("interact")
	await _wait(0.3)
	_check(_player.vehicle == null and _player.has_control() and _player.model.visible and _car.gap_to(_player.global_position) > 0.2, "and out again, next to the car")
	_check(_player.global_position.x < _car.global_position.x, "through the driver's door")
	await _aim_at(_car.to_global(Vector3(0, 0.7, 2.25)))


func _test_driving() -> void:
	_put(&"sedan")
	await _wait(0.2)
	_car.enter(_player)
	var start := _car.global_position
	var fuel := _car.fuel
	await _keys(["move_forward"], 2.5)
	var top := _car.get_speed()
	_check(top > 9.0 and start.z - _car.global_position.z > 10.0, "W drives (%.0f m/s after 2.5 s, %.0f m)" % [top, start.z - _car.global_position.z])
	_check(_car.fuel < fuel, "which takes gas (%.2f litres)" % (fuel - _car.fuel))
	_check(absf(_car.global_position.y) < 0.12 and _car._wheels_down == 4, "with four wheels on the ground (y %.2f)" % _car.global_position.y)
	var behind := (_player.camera_rig.camera.global_position - _car.global_position).dot(_car.global_basis.z)
	_check(behind > 4.0 and _player.camera_rig.camera.global_position.y > 1.6, "seen from behind (%.1f m)" % behind)
	_check(_player.global_position.distance_to(_car.global_position) < 1.2, "the driver comes along")
	await _keys(["move_back"], 1.0)
	_check(_car.get_speed() < top * 0.4, "S brakes (%.1f m/s)" % _car.get_speed())
	await _keys(["move_back"], 1.6)
	_check(_car.forward_speed() < -2.0, "and then backs up (%.1f m/s)" % _car.forward_speed())
	for turn: Array in [["move_left", 1.0], ["move_right", -1.0]]:
		_put(&"sedan")
		await _wait(0.1)
		_car.enter(_player)
		await _keys(["move_forward"], 1.0)
		await _keys(["move_forward", turn[0]], 0.9)
		_check(_car.global_rotation.y * turn[1] > 0.25, "%s steers that way (%.0f degrees)" % [turn[0], rad_to_deg(_car.global_rotation.y)])
	_put(&"police")
	await _wait(0.1)
	_car.enter(_player)
	await _keys(["move_forward"], 1.4)
	await _keys(["move_left", "jump"], 0.5)
	_check(absf(_car.velocity.dot(_car.global_basis.x)) > 1.0, "the handbrake makes it slide (%.1f m/s)" % _car.velocity.dot(_car.global_basis.x))
	await _keys(["jump"], 2.5)
	_check(_car.get_speed() < 0.5, "and stops it")
	_car.fuel = 0.05
	await _keys(["move_forward"], 2.0)
	var z := _car.global_position.z
	await _wait(3.0)
	await _keys(["move_forward"], 1.0)
	_check(_car.fuel == 0.0 and _car.get_speed() < 1.0, "without gas it rolls to a stop")


func _test_crash() -> void:
	_put(&"sedan")
	var root := get_tree().get_first_node_in_group("structure_root")
	var wall := Structure.spawn(root, Items.get_item(&"wood_wall").structure, Transform3D(Basis.IDENTITY, LANE + Vector3(0, 0, -16)))
	var before := wall.health.health
	await _wait(0.1)
	_car.enter(_player)
	var hull := _car.hull
	await _keys(["move_forward"], 2.6)
	_check(_car.hull < hull and _car.hull > hull * 0.5, "a crash hurts the car (%.0f of %.0f left)" % [_car.hull, hull])
	_check(not is_instance_valid(wall) or wall.health.health < before, "and what it hits")
	if is_instance_valid(wall):
		wall.queue_free()
	# Against something that doesn't give: no way through, and no way under it either.
	var block := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(12, 3, 1)
	block.add_child(cs)
	block.position = LANE + Vector3(0, 1.5, -14)
	get_parent().add_child(block)
	_put(&"van")
	await _wait(0.1)
	_car.enter(_player)
	await _keys(["move_forward"], 4.0)
	_check(_car.global_position.z > block.position.z + 2.4 and absf(_car.global_position.y) < 0.15, "a wall stops it (%.1f m off)" % (_car.global_position.z - block.position.z))
	await _keys(["move_back", "move_left"], 1.6)
	_check(_car.global_position.z > block.position.z + 4.0, "and it backs away again (%.1f m)" % (_car.global_position.z - block.position.z))
	block.queue_free()


func _test_roadkill() -> void:
	_put(&"pickup")
	await _wait(0.1)
	_car.enter(_player)
	for i in 5:
		_manager.spawn(WALKER, LANE + Vector3((i - 2) * 0.35, 0, -16 - i * 1.6))
	_car.velocity = Vector3(0, 0, -13)
	var hull := _car.hull
	await _keys(["move_forward"], 1.8)
	_check(_car.kills >= 4, "walkers in the way die (%d of 5)" % _car.kills)
	_check(_car.hull < hull and _car.get_speed() > 4.0, "that costs some paint and some speed (%.0f, %.1f m/s)" % [hull - _car.hull, _car.get_speed()])
	_put(&"sedan")
	await _wait(0.1)
	_car.enter(_player)
	var tank := _manager.spawn(TANK, LANE + Vector3(0, 0, -14))
	_car.velocity = Vector3(0, 0, -15)
	await _keys(["move_forward"], 0.9)
	_check(tank.health.health < tank.health.max_health and _car.get_speed() < 14.0, "a big one slows it down (%.1f m/s, it has %d%%)" % [_car.get_speed(), roundi(100.0 * tank.health.health / tank.health.max_health)])
	_put(&"sedan")
	await _wait(0.1)
	_car.enter(_player)
	_manager.spawn(WALKER, LANE + Vector3(0, 0, -3.4))
	await _wait(0.6)
	_check(_manager.alive_count == 1, "standing still runs over nobody")


## A crowd gets at a car that doesn't move, and the driver is safer inside than out.
func _test_siege() -> void:
	_put(&"sedan")
	await _wait(0.1)
	_car.enter(_player)
	for i in 6:
		_manager.spawn(WALKER, LANE + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0) * 5.0, true)
	_player.health.reset()
	var hull := _car.hull
	var health := _player.health.health
	await _wait(9.0)
	_check(_car.hull < hull - 40.0, "zombies tear at a car that stands (%.0f of %.0f left)" % [_car.hull, hull])
	_check(_player.health.health < health and _player.health.health > health * 0.55, "the driver only gets a little of it (%.0f of %.0f)" % [_player.health.health, health])
	_player.health.reset()


func _test_upkeep() -> void:
	var inv := _player.inventory
	inv.take(&"scrap", 999)
	_put(&"pickup")
	_car.fuel = 4.0
	_car.hull = 100.0
	await _wait(0.2)
	_car.pour(_player)
	_check(_car.fuel == 4.0, "no gas can, no gas")
	inv.add(Items.stack(&"gas_can", 1))
	await _aim_at(_car.global_position + Vector3.UP * 0.9)
	await _wait(0.2)
	await _keys(["reload"], 1.5)
	_check(_car.fuel > 23.0 and inv.count(&"gas_can") == 0, "R pours in a can (%.0f litres)" % _car.fuel)
	inv.add(Items.stack(&"scrap", 60))
	await _keys(["repair"], 1.0)
	_check(_car.hull > 200.0 and inv.count(&"scrap") == 50, "F mends it (%.0f)" % _car.hull)
	await _keys(["dismantle"], 1.8)
	_check(_car.plow and inv.count(&"scrap") == 20, "X welds on a ram")
	inv.add(Items.stack(&"turret", 1))
	await _wait(0.1)
	await _keys(["dismantle"], 1.8)
	_check(_car.gun != null and inv.count(&"turret") == 0, "and then a turret")
	_manager.spawn(WALKER, _car.global_position + Vector3(9, 0, 0), true)
	await _wait(2.5)
	_check(_car.gun.rounds < 100 and _manager.alive_count == 0, "which shoots (%d rounds left)" % _car.gun.rounds)
	_check(_car.trunk._interactable.body == _car and _car.trunk.collision_layer == 0, "the trunk is no obstacle")
	_car.trunk.open_for(_player)
	(get_parent().get_node("InventoryScreen") as InventoryScreen).close()
	_check(_car.trunk.searched, "and can be searched")


func _test_fire() -> void:
	_put(&"sedan")
	await _wait(0.1)
	_car.enter(_player)
	var health := _player.health.health
	_car.hurt(9999.0)
	_check(_car.burning() and not _car.wrecked, "a car that has had enough burns first")
	_check(_car.leave(), "time to get out")
	await _go(LANE + Vector3(-14, 0.05, 0))
	await _wait(Vehicle.FUSE - 0.5)
	var z := _manager.spawn(WALKER, _car.global_position + Vector3(2.6, 0, 0))
	await _wait(0.8)
	_check(_car.wrecked and _player.health.health == health, "then it blows up, harmless from far away")
	_check(not z.is_alive(), "but not for those next to it")
	_car.enter(_player)
	_check(_player.vehicle == null and _car._spot.options().is_empty(), "nobody drives a wreck")
	_put(&"sedan")
	await _wait(0.1)
	_car.enter(_player)
	_car.hurt(9999.0)
	await _wait(Vehicle.FUSE + 0.3)
	_check(_player.vehicle == null and _player.health.health < health and not _player.health.is_dead() and _player.has_control(), "staying in hurts, but throws the driver out (%.0f health)" % _player.health.health)
	_player.health.reset()


func _go(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await get_tree().physics_frame


func _test_power() -> void:
	_manager.despawn_all()
	var root := get_tree().get_first_node_in_group("structure_root")
	var make := func(id: StringName, at: Vector3) -> Structure:
		return Structure.spawn(root, Items.get_item(id).structure, Transform3D(Basis.IDENTITY, LANE + at))
	var gen := make.call(&"generator", Vector3(-6, 0, 0)) as GeneratorStructure
	var lamp := make.call(&"floodlight", Vector3(-3, 0, 0)) as PoweredStructure
	var fence := make.call(&"wire_fence", Vector3(0, 0, -6)) as PoweredStructure
	for x: float in [-2.0, 2.0]:
		make.call(&"wire_fence", Vector3(x, 0, -6))
	var far := make.call(&"floodlight", Vector3(0, 0, -30)) as PoweredStructure
	await _go(LANE + Vector3(-6, 0.05, 2.0))
	await _wait(1.0)
	_check(not lamp.live and not fence.live, "nothing works without power")
	await _aim_at(gen.global_position + Vector3.UP * 0.5)
	await _wait(0.2)
	await _tap("interact")
	await _wait(1.0)
	_check(gen.running and lamp.live and lamp._lamp.visible and fence.live, "E starts the generator, lamp and fence come on")
	_check(not far.live, "but not the ones too far away")
	await _go(LANE + Vector3(0, 0.05, -3.0))
	var gas := gen.fuel
	var z := _manager.spawn(WALKER, fence.global_position + Vector3(0, 0, -2.5), true)
	await _wait(8.0)
	_check(not z.is_alive() or z.health.health < z.health.max_health - 60.0, "the fence cooks what touches it")
	_check(gen.fuel < gas - 0.1 and gen.fuel > gas - 0.6, "and all of it takes gas, though not much (%.2f litres)" % (gas - gen.fuel))
	_check(z.global_position.z < fence.global_position.z or not z.is_alive(), "nobody gets through")
	_player.inventory.add(Items.stack(&"gas_can", 1))
	gen.fuel = 5.0
	gen._pour(_player)
	_check(gen.fuel == 25.0, "a can fills it up")
	var state := gen.save_state()
	var again := Structure.spawn(root, gen.data, Transform3D(Basis.IDENTITY, LANE + Vector3(-9, 0, 0))) as GeneratorStructure
	again.load_state(state, _player.role)
	_check(again.running and again.fuel == 25.0, "it goes on where it was saved")
	again.queue_free()
	gen.fuel = 0.01
	await _wait(1.6)
	_check(not gen.running and not lamp.live and not lamp._lamp.visible, "an empty one turns everything off")
	for s: Node in [gen, lamp, fence, far]:
		s.queue_free()


# ---------------------------------------------------------------- in the town

func _pool() -> MotorPool:
	return MotorPool.of(get_tree())


func _test_pool() -> void:
	var pool := _pool()
	_check(pool.cars.size() >= 12, "%d cars still drive" % pool.cars.size())
	var before := pool.cars[0].driver_changed.get_connections().size()
	var banter := Banter.create(get_parent().story.radio)
	add_child(banter)
	_check(pool.cars[0].driver_changed.get_connections().size() == before + 1, "somebody has something to say about it")
	banter.queue_free()
	await _wait(1.6)
	var problems: Array[String] = []
	for car in pool.cars:
		var what := "%s at %s" % [car.data.id, car.global_position.round()]
		if absf(car.global_position.y) > 0.2 or car.global_rotation.x != 0.0:
			problems.append(what + " doesn't stand on the ground")
		if car._overlaps(car.global_transform):
			problems.append(what + " sticks in something")
		if car.is_physics_processing():
			problems.append(what + " never comes to rest")
		if not car.exit_spot().is_finite():
			problems.append(what + " can't be got out of")
		# Room to pull out, forwards or backwards.
		var room := 0.0
		for way: float in [-1.0, 1.0]:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = car._query.shape
			q.collision_mask = car.collision_mask
			q.exclude = [car.get_rid()]
			q.transform = car.global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * 0.65)
			q.motion = car.global_basis.z * way * 6.0
			room = maxf(room, car.get_world_3d().direct_space_state.cast_motion(q)[0] * 6.0)
		if room < 1.5:
			problems.append(what + " is boxed in (%.1f m)" % room)
	_check(problems.is_empty(), "all of them stand free %s" % [problems])


func _test_affy() -> void:
	var truck := MotorPool.affys(get_tree())
	_check(truck != null and truck.locked != "" and truck.fuel == 0.0, "Affy's truck has no gas in it")
	truck._on_used(_player)
	_check(_player.vehicle == null, "and nobody drives it")
	var board := get_parent().jobs as JobBoard
	board.automatic = false
	var job := board.start(&"fuel")
	job.search()
	for it: Interactable in job._cans.values():
		it.interacted.emit(_player)
	var pour := job.get_children().filter(func(n: Node) -> bool: return n is Interactable and n.prompt == "Fill the tank")
	_check(pour.size() == 1, "three cans later it can be filled")
	pour[0].interacted.emit(_player)
	await _wait(0.2)
	_check(truck._spot.collision_layer != 0 and truck.locked == "" and truck.fuel == truck.data.tank and truck.lights_on, "and it runs")
	truck.enter(_player)
	_check(_player.vehicle == truck, "Affy lends it out")
	var from := truck.global_position
	Input.action_press("move_forward")
	await _wait(1.2)
	Input.action_release("move_forward")
	var out := truck.global_position.distance_to(from)
	Input.action_press("move_back")
	await _wait(2.2)
	Input.action_release("move_back")
	_check(maxf(out, truck.global_position.distance_to(from)) > 2.5, "it gets out of its parking spot (%.1f m)" % out)
	truck.velocity = Vector3.ZERO
	truck.leave()


func _test_pumps() -> void:
	var pool := _pool()
	var pumps := pool._pumps
	_check(pumps.size() == 2, "two pumps at the station")
	var had := _player.inventory.count(&"gas_can")
	pool._crank(_player, pumps[0])
	_check(_player.inventory.count(&"gas_can") == had + 1 and pool.left == MotorPool.TANK - 20.0, "a pump fills a can")
	var car := pool.cars[0]
	var home := car.global_transform
	car.global_position = pumps[1].global_position + Vector3(0, -0.9, 3.0)
	car.fuel = 5.0
	pool._crank(_player, pumps[1])
	_check(car.fuel == 25.0 and pool.left == MotorPool.TANK - 40.0, "or the car next to it")
	pool.left = 0.0
	pool._crank(_player, pumps[1])
	_check(car.fuel == 25.0, "until it is dry")
	pool.load_state({"left": 45.0, "cars": pool.save_state().cars})
	_check(is_equal_approx(pool.left, MotorPool.TANK * 0.5), "a tank half full in an older save is half full")
	car.global_transform = home


func _test_saving() -> void:
	var pool := _pool()
	var car := pool.cars[1]
	car.global_position += Vector3(0, 0, 1.0)
	car.fuel = 11.0
	car.set_plow()
	car.set_turret(77, 20.0)
	car.trunk.open_for(_player)
	(get_parent().get_node("InventoryScreen") as InventoryScreen).close()
	pool.cars[2].wreck()
	var state: Dictionary = bytes_to_var(var_to_bytes(pool.save_state()))
	var other := MotorPool.new()
	get_parent().add_child(other)
	other.load_state(state)
	var twin := other.cars[1]
	_check(twin.global_position.is_equal_approx(car.global_position) and twin.fuel == 11.0 and twin.plow and twin.gun.rounds == 77 and twin.trunk.searched, "a saved car comes back as it was")
	_check(other.cars[2].wrecked and other.cars[0].locked == pool.cars[0].locked, "and a wreck stays one")
	other.queue_free()
	await _wait(0.2)
	car.enter(_player)
	var at: Vector3 = _player.save_state().at
	_check(car.gap_to(at) > 0.2, "saved at the wheel, the run goes on next to the car")
	car.leave()


## Lying on a barrier it can still get off again.
func _test_perched() -> void:
	var car := _pool().cars[0]
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.4, 0.6, 8.0))
	car.fuel = 40.0
	car.enter(_player)
	await _keys(["move_back"], 2.5)
	await _keys(["move_forward"], 1.0)
	_check(car._wheels_down >= 3 and car.global_position.y < 0.25, "a car stuck on a barrier gets off again (y %.2f)" % car.global_position.y)
	car.velocity = Vector3.ZERO
	car.leave()


## Down Main Street with the keys, a simple hand on the wheel: nothing may throw it through the world.
func _test_drive_around() -> void:
	var car := _pool().cars[0]
	car.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-60, 0.05, 0))
	car.fuel = 40.0
	car.enter(_player)
	var lowest := INF
	var highest := -INF
	var way := 0.0
	var last := car.global_position
	var stuck := 0.0
	var back := 0.0
	for i in 60 * 40:
		var nose := car.global_position + Vector3.UP * 0.7
		var feel := func(turn: float) -> float:
			var dir := -car.global_basis.z.rotated(Vector3.UP, turn)
			var hit := car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(nose, nose + dir * 14.0, car.collision_mask, [car.get_rid()]))
			return 14.0 if hit.is_empty() else nose.distance_to(hit.position)
		var left: float = feel.call(0.45)
		var right: float = feel.call(-0.45)
		var wheel := clampf((right - left) * 0.25, -1.0, 1.0)
		stuck = stuck + 1.0 / 60.0 if car.get_speed() < 0.8 else 0.0
		if stuck > 0.7:
			back = 1.3
			stuck = 0.0
		back -= 1.0 / 60.0
		Input.action_release("move_left")
		Input.action_release("move_right")
		if back > 0.0:
			Input.action_release("move_forward")
			Input.action_press("move_back")
			Input.action_press("move_left" if wheel > 0.0 else "move_right")
		else:
			Input.action_release("move_back")
			Input.action_press("move_forward")
			Input.action_press("move_right" if wheel > 0.0 else "move_left", absf(wheel))
		await get_tree().physics_frame
		way += car.global_position.distance_to(last)
		last = car.global_position
		lowest = minf(lowest, last.y)
		highest = maxf(highest, last.y)
		car.hull = car.data.hull
	for a in ["move_left", "move_right", "move_back", "move_forward"]:
		Input.action_release(a)
	_check(way > 120.0 and lowest > -0.6 and highest < 1.2, "forty seconds of bad driving stay on the ground (%.0f m, y %.2f to %.2f)" % [way, lowest, highest])
