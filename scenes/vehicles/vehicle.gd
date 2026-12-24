## A car the player can drive. Arcade handling: the wheels feel for the ground, speed and sideways
## slide are worked out here, the engine only moves the box and tells what was hit. Runs over the
## dead, takes damage instead of the driver, burns fuel and in the end itself. Asleep while parked.
class_name Vehicle
extends CharacterBody3D

signal driver_changed

const PAINT := preload("res://assets/materials/vehicle.tres")
const WHEEL := preload("res://assets/models/wheel.res")
const WHEEL_RADIUS := 0.33                 ## of the model
const START := preload("res://assets/audio/generated/engine_start.wav")
const DEAD_ENGINE := preload("res://assets/audio/generated/engine_fail.wav")
const HORN := preload("res://assets/audio/generated/horn.wav")
const CRASH := preload("res://assets/audio/generated/car_crash.wav")
const SQUASH := preload("res://assets/audio/generated/car_squash.wav")
const POUR := preload("res://assets/audio/generated/use_drink.wav")
const CLICK := preload("res://assets/audio/generated/mag_out.wav")

const CLEARANCE := 0.36                    ## height of the bumper: what is lower is driven over
const CAN := &"gas_can"
const CAN_LITRES := 20.0
const REPAIR_SCRAP := 10
const REPAIR_SHARE := 0.25
const PLOW_SCRAP := 30
const TURRET_ROUNDS := 200
const AMMO := &"rifle_ammo"
const IDLE_THIRST := 0.02                  ## litres per second
const FUSE := 3.0                          ## seconds from catching fire to the bang
const SEATS := 4
const SMOKES := 0.4                        ## share of the hull below which it smokes

var data: VehicleData
var driver: Player
var riders: Array[Player] = []             ## friends who came along
var fuel := 20.0
var hull := 100.0
var paint := Color(0.4, 0.4, 0.4)
var locked := ""                           ## why nobody can take it, empty = anybody can
var plow := false
var gun: SentryGun
var lights_on := false
var siren_on := false
var wrecked := false
var trunk: LootContainer
## -1 .. 1, what the driver does. Read from the keys, or set by tests.
var throttle := 0.0
var steering := 0.0
var handbrake := false
var kills := 0                             ## run over, all told

var _look: VehicleLook
var _hull_shape := BoxShape3D.new()
var _cabin_shape := BoxShape3D.new()
var _spot: Interactable
var _manager: ZombieManager
var _wheels_down := 4
var _perched := 0.0                        # seconds it still counts as lying on something that isn't under the wheels
var _steer := 0.0                          # wheel angle, radians
var _hits := {}                            # Zombie -> seconds until it can be hit again
var _fuse := -1.0
var _noise := 0.0
var _horn_rest := 0.0
var _crash_rest := 0.0
var _still := 0.0
var _hum := 0.0
var _query := PhysicsShapeQueryParameters3D.new()
var _goal := Vector3.INF                   # where whoever drives it says it is
var _goal_turn := Quaternion.IDENTITY
var _age := 0.0


static func create(p_data: VehicleData, at: Transform3D, p_paint: Color) -> Vehicle:
	var v := Vehicle.new()
	v.data = p_data
	v.name = "Car" + p_data.id.to_pascal_case()
	v.transform = at
	v.paint = p_paint
	v.hull = p_data.hull
	return v


func _ready() -> void:
	add_to_group("vehicle")
	set_meta(&"vehicle", true)
	set_meta(&"surface", &"metal")
	collision_layer = Layers.WORLD
	collision_mask = Layers.WORLD | Layers.STRUCTURE
	motion_mode = MOTION_MODE_FLOATING
	wall_min_slide_angle = deg_to_rad(6.0)
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	var s := data.size
	var belt := s.y * 0.62
	_hull_shape.size = Vector3(s.x * 0.94, belt - CLEARANCE, s.z * 0.97)
	_add_shape(_hull_shape, Vector3(0, (belt + CLEARANCE) * 0.5, 0))
	_cabin_shape.size = Vector3(s.x * 0.8, s.y - belt, s.z * (0.78 if data.id == &"van" else 0.42))
	_add_shape(_cabin_shape, Vector3(0, (s.y + belt) * 0.5, s.z * 0.06))
	var tight := BoxShape3D.new()
	tight.size = _hull_shape.size - Vector3(0.1, 0.1, 0.1)
	_query.shape = tight
	_query.collision_mask = collision_mask
	_query.exclude = [get_rid()]
	_look = VehicleLook.new()
	_look.car = self
	add_child(_look)
	_spot = Interactable.create(Vector3(s.x + 0.5, 1.7, s.z + 0.1), Vector3.UP * 0.9, "", self)
	_spot.around_solid = true
	_spot.interacted.connect(_on_used)
	add_child(_spot)
	_add_trunk()
	update_options()
	_settle.call_deferred()


func _add_shape(shape: Shape3D, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	add_child(cs)


## The trunk opens like the ones of the wrecks, but has no body of its own.
func _add_trunk() -> void:
	trunk = LootContainer.new()
	trunk.data = data.trunk
	trunk.set_meta(&"in_car", true)
	trunk.position = Vector3(0, 0.6, data.size.z * 0.5)
	add_child(trunk)
	trunk.collision_layer = 0
	for part in trunk.get_children():
		if part is Interactable:
			part.body = self
			part.around_solid = true
		elif part is Node3D:
			part.visible = false


## Finds the ground once, then sleeps.
func _settle() -> void:
	await get_tree().physics_frame
	if is_inside_tree() and driver == null:
		_still = 0.0
		set_physics_process(true)


# ---------------------------------------------------------------- what can be done with it

func update_options() -> void:
	_spot.extras.clear()
	_spot.prompt = ""
	if wrecked or driver:
		if driver and has_seat():
			_spot.prompt = "Ride along"
		return
	if locked != "":
		_spot.prompt = locked
		return
	_spot.prompt = "Drive the %s  ·  %s" % [data.display_name, "no gas" if fuel <= 0.0 else "%d%% gas" % ceili(fuel / data.tank * 100.0)]
	if fuel < data.tank - 1.0:
		_spot.add_option(&"reload", "Pour in a gas can", 1.2, pour)
	if hull < data.hull:
		_spot.add_option(&"repair", "Repair  ·  %d%%  ·  %d Scrap" % [ceili(hull / data.hull * 100.0), REPAIR_SCRAP], 0.8, repair, true)
	if not plow:
		_spot.add_option(&"dismantle", "Weld on a ram  ·  %d Scrap" % PLOW_SCRAP, 1.6, fit_plow)
	elif gun == null:
		_spot.add_option(&"dismantle", "Bolt an Auto Turret to the roof", 1.6, fit_turret)
	elif gun.rounds < TURRET_ROUNDS:
		_spot.add_option(&"dismantle", "Load the turret  ·  %d / %d" % [gun.rounds, TURRET_ROUNDS], 0.6, load_turret)


## Whether it says anything at all to somebody next to it.
func offer(on: bool) -> void:
	_spot.collision_layer = Layers.INTERACTABLE if on else 0


func _on_used(player: Player) -> void:
	if locked != "":
		AudioManager.play_3d(DEAD_ENGINE, global_position, -4.0, 0.05, 6.0, 40.0)
	elif not wrecked:
		enter(player)


func pour(player: Player) -> void:
	if player.inventory.count(CAN) == 0:
		Events.notice.emit("You need a gas can. Garages, trunks and the pumps at GAS have some", Events.NOTICE_WARN)
		return
	player.inventory.take(CAN, 1)
	_do(&"fuel", CAN_LITRES)
	AudioManager.play_3d(POUR, global_position, 0.0, 0.05, 5.0, 25.0, 0.7)


func add_fuel(litres: float) -> void:
	fuel = minf(fuel + litres, data.tank)
	update_options()


func repair(player: Player) -> void:
	if hull >= data.hull:
		return
	if player.inventory.count(&"scrap") < REPAIR_SCRAP:
		Events.notice.emit("Repairing needs %d Scrap" % REPAIR_SCRAP, Events.NOTICE_WARN)
		return
	player.inventory.take(&"scrap", REPAIR_SCRAP)
	_do(&"repair")


func _mend() -> void:
	hull = minf(hull + data.hull * REPAIR_SHARE, data.hull)
	AudioManager.play_3d(Structure.PLACE_SOUND, global_position, -4.0, 0.1, 5.0, 30.0)
	_look.show_damage(hull / data.hull)
	update_options()


func fit_plow(player: Player) -> void:
	if player.inventory.count(&"scrap") < PLOW_SCRAP:
		Events.notice.emit("A ram takes %d Scrap" % PLOW_SCRAP, Events.NOTICE_WARN)
		return
	player.inventory.take(&"scrap", PLOW_SCRAP)
	AudioManager.play_3d(Structure.PLACE_SOUND, global_position, 0.0, 0.05, 6.0, 40.0, 0.8)
	_do(&"plow")


func set_plow() -> void:
	if plow:
		return
	plow = true
	_look.add_plow()
	update_options()


func fit_turret(player: Player) -> void:
	if player.inventory.count(&"turret") == 0:
		Events.notice.emit("You need an Auto Turret for that", Events.NOTICE_WARN)
		return
	player.inventory.take(&"turret", 1)
	_do(&"turret", Items.get_item(&"turret").structure.turret_damage * player.role.mult(&"turret_damage"))


func set_turret(rounds: int, damage: float) -> void:
	if gun:
		return
	gun = SentryGun.new()
	gun.damage = damage
	gun.reach = 22.0
	gun.time_left = INF
	gun.fixed = true
	gun.rounds = rounds
	gun.carrier = get_rid()
	gun.position = data.roof
	gun.fired.connect(func() -> void:
		if gun.rounds == 0:
			Events.notice.emit("The turret on the roof is out of ammo", Events.NOTICE_WARN))
	_look.body.add_child(gun)
	update_options()


func load_turret(player: Player) -> void:
	var amount := mini(mini(50, TURRET_ROUNDS - gun.rounds), player.inventory.count(AMMO))
	if amount <= 0:
		Events.notice.emit("No rifle ammo to load", Events.NOTICE_WARN)
		return
	player.inventory.take(AMMO, amount)
	_do(&"load", amount)


func _load(amount: int) -> void:
	gun.rounds = mini(gun.rounds + amount, TURRET_ROUNDS)
	AudioManager.play_3d(TurretStructure.LOAD_SOUND, global_position, -2.0, 0.08, 5.0, 25.0)
	update_options()


# ---------------------------------------------------------------- getting in and out

func enter(player: Player) -> void:
	if wrecked or player.vehicle or not has_seat():
		return
	if Net.active:
		Net.town.ask_seat(self)
	else:
		take_in(player, true)


func has_seat() -> bool:
	return driver == null or (Net.active and riders.size() < SEATS - 1)


## Everybody in it, whoever drives first.
func inside() -> Array[Player]:
	var all: Array[Player] = riders.duplicate()
	if driver:
		all.push_front(driver)
	return all


## Behind the wheel, or on one of the other seats.
func take_in(player: Player, at_wheel: bool) -> void:
	if not at_wheel:
		riders.append(player)
		player.board(self)
		AudioManager.play_3d(CLICK, global_position, -4.0, 0.05, 5.0, 25.0)
		set_physics_process(true)
		update_options()
		return
	driver = player
	player.board(self)
	_still = 0.0
	throttle = 0.0
	steering = 0.0
	set_physics_process(true)
	AudioManager.play_3d(START if fuel > 0.0 else DEAD_ENGINE, global_position, 0.0, 0.03, 8.0, 60.0)
	if fuel <= 0.0 and not player is Teammate:
		Events.notice.emit("The tank is empty", Events.NOTICE_WARN)
	if mine():
		Events.noise_emitted.emit(global_position, 24.0, self)
	update_options()
	driver_changed.emit()


## Whoever sits in it at this computer.
func _me() -> Player:
	for p in inside():
		if not p is Teammate:
			return p
	return null


## Whether this computer works out where it goes: that of the driver, or the host's.
func mine() -> bool:
	if not Net.active:
		return true
	return not driver is Teammate if driver else not Net.guest


## The player gets out. False if there is no room next to it, unless it has to be.
func leave(forced := false) -> bool:
	var who := _me()
	if who == null:
		return true
	var spot := exit_spot()
	if not spot.is_finite() and forced:            # wedged in: out through the roof, whatever is there
		spot = global_position + Vector3.UP * (data.size.y + 0.1)
	if not spot.is_finite():
		Events.notice.emit("No room to get out here", Events.NOTICE_WARN)
		return false
	var speed := get_speed()
	let_out(who, spot, velocity * 0.4)
	if Net.active:
		Net.town.got_out(self, spot, velocity * 0.4)
	if speed > 8.0 and not who.health.is_dead():
		who.health.take_damage(DamageInfo.create((speed - 7.0) * 3.0, DamageInfo.Type.ENVIRONMENT, spot, velocity.normalized(), null))
	return true


func let_out(who: Player, at: Vector3, speed: Vector3) -> void:
	var drove := who == driver
	if drove:
		driver = null
		throttle = 0.0
		steering = 0.0
		handbrake = false
		_goal = Vector3.INF
	riders.erase(who)
	who.unboard(at, speed)
	set_physics_process(true)
	update_options()
	if drove:
		driver_changed.emit()


## Somewhere to stand next to it: the driver's door first, the roof last.
func exit_spot() -> Vector3:
	var s := data.size
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = Layers.WORLD | Layers.STRUCTURE
	var side := s.x * 0.5 + 0.5
	for at: Vector3 in [Vector3(-side, 0, 0), Vector3(side, 0, 0), Vector3(-side, 0, s.z * 0.3), Vector3(side, 0, s.z * 0.3), Vector3(0, 0, s.z * 0.5 + 0.6),
			Vector3(0, 0, -s.z * 0.5 - 0.6), Vector3(0, s.y, 0.3)]:
		var top := global_transform * (at + Vector3.UP * 1.2)
		var from := top
		from.y += 1.0 if at.y > 0.0 else 0.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.2, q.collision_mask))
		if hit.is_empty():
			continue
		q.transform = Transform3D(Basis.IDENTITY, hit.position + Vector3.UP * 1.05)
		if not space.intersect_shape(q, 1).is_empty():
			continue
		# Nothing between the seat and there.
		var inside := global_position + Vector3.UP * 0.9
		var way := PhysicsRayQueryParameters3D.create(inside, hit.position + Vector3.UP * 0.9, q.collision_mask, [get_rid()])
		if at.y > 0.0 or space.intersect_ray(way).is_empty():
			return hit.position + Vector3.UP * 0.05
	return Vector3.INF


func _unhandled_input(event: InputEvent) -> void:
	var me := _me()
	if me == null or not me.can_look():
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		leave()
	elif me != driver:
		return
	elif event.is_action_pressed("flashlight"):
		set_lights(not lights_on)
		AudioManager.play_2d(CLICK, -14.0, 0.1)
	elif event.is_action_pressed("horn"):
		honk()


func set_lights(value: bool) -> void:
	lights_on = value
	_look.update_lights()


## Everything in earshot comes. The police car's siren keeps calling until it is switched off.
func honk() -> void:
	if data.siren:
		siren_on = not siren_on
		_look.update_lights()
	elif _horn_rest <= 0.0:
		_horn_rest = 0.7
		sound_horn()
		Net.town.honk(self)
		_call(38.0, 3.0)


func sound_horn() -> void:
	AudioManager.play_3d(HORN, global_position, 4.0, 0.0, 18.0, 150.0, 1.0 if data.mass < 1.3 else 0.8)


## Draws them to the car, even those who were after the player.
func _call(reach: float, seconds: float) -> void:
	Events.noise_emitted.emit(global_position, reach * 1.6, self)
	if driver == null:
		for z in _manager.alive_zombies():
			if not z.data.boss and z.global_position.distance_to(global_position) < reach:
				z.lure(global_position, seconds)


# ---------------------------------------------------------------- driving

func get_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Along its nose, below zero when backing up.
func forward_speed() -> float:
	return velocity.dot(-global_basis.z)


func running() -> bool:
	return driver != null and fuel > 0.0 and not wrecked


func _physics_process(delta: float) -> void:
	if not mine():
		_follow(delta)
		return
	if driver:
		_read_input()
		if driver.health.is_dead():
			throttle = 0.0
			steering = 0.0
			handbrake = true
	_horn_rest -= delta
	_crash_rest -= delta
	_drive(delta)
	_burn_fuel(delta)
	_make_noise(delta)
	_run_over(delta)
	if _fuse >= 0.0:
		_fuse -= delta
		if _fuse < 0.0:
			_blow_up()
	_carry()
	_look.tick(delta)
	_still = 0.0 if get_speed() > 0.1 or driver or siren_on or _fuse >= 0.0 or _wheels_down == 0 else _still + delta
	if _still > 1.0:
		velocity = Vector3.ZERO
		set_physics_process(false)


## Everybody in it comes along. Two in front, the others behind them.
func _carry() -> void:
	if driver:
		driver.ride(global_transform * data.seat, velocity)
	for i in riders.size():
		riders[i].ride(global_transform * (data.seat * Vector3(-1.0 if i % 2 == 0 else 1.0, 1, 1) + Vector3(0, 0, 0.0 if i == 0 else 0.8)), velocity)


func _read_input() -> void:
	if not driver.can_look():
		throttle = 0.0
		steering = 0.0
		return
	throttle = Input.get_axis("move_back", "move_forward")
	steering = Input.get_axis("move_left", "move_right")
	handbrake = Input.is_action_pressed("jump")


func _drive(delta: float) -> void:
	var ahead := -global_basis.z
	var side := global_basis.x
	var along := velocity.dot(ahead)
	var slide := velocity.dot(side)
	var grounded := _wheels_down >= 2 or _perched > 0.0
	if grounded:
		var push := 0.0
		if absf(throttle) > 0.05 and signf(throttle) != signf(along) and absf(along) > 0.6:
			push = signf(throttle) * 17.0                                 # braking
		elif running() and absf(throttle) > 0.05:
			var top := data.top_speed if throttle > 0.0 else data.reverse_speed
			push = throttle * data.acceleration * clampf(1.15 - absf(along) / top, 0.0, 1.0) * (0.55 if hull < data.hull * 0.2 else 1.0)
		var drag := 1.1 + absf(along) * 0.05 + (6.5 if handbrake else 0.0) + (3.0 if driver == null else 0.0)
		along = move_toward(along + push * delta, 0.0, drag * delta) if push == 0.0 or handbrake else along + push * delta
		var grip := data.grip * (0.22 if handbrake else 1.0)
		var kept := slide * exp(-grip * delta)
		# What the tyres take out of a slide partly turns into speed again, so corners don't stop it.
		along += signf(along) * absf(slide - kept) * 0.35 if absf(along) > 3.0 else 0.0
		slide = kept
	# Wheels turn slowly, and less the faster it goes.
	var lock := deg_to_rad(data.steer_deg) * lerpf(1.0, 0.24, clampf(absf(along) / 22.0, 0.0, 1.0))
	_steer = move_toward(_steer, -steering * lock, delta * (2.2 if steering != 0.0 else 3.4))
	if grounded and absf(along) > 0.15:
		var turn := along * tan(_steer) / (data.axle * 2.0) * (1.55 if handbrake else 1.0)
		_turn(clampf(turn, -2.4, 2.4) * delta)
	var up := _feel_ground(delta)
	velocity = ahead * along + side * slide
	velocity.y = up
	var before := velocity
	move_and_slide()
	_perched -= delta
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().y > 0.6:
			_perched = 0.25
	if get_slide_collision_count() > 0:            # against a wall the wheels may spin, the car stands
		var real := get_real_velocity()
		velocity = Vector3(real.x, velocity.y, real.z).limit_length(before.length())
	_check_crash(before)


## Turns on the spot unless that would push a corner into something.
func _turn(angle: float) -> void:
	var turned := Transform3D(Basis(Vector3.UP, angle) * global_basis, global_position)
	if _overlaps(turned) and not _overlaps(global_transform):
		velocity *= 0.96
		return
	global_basis = turned.basis.orthonormalized()


func _overlaps(at: Transform3D) -> bool:
	_query.transform = at * Transform3D(Basis.IDENTITY, Vector3.UP * (data.size.y * 0.62 + CLEARANCE) * 0.5)
	return not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty()


## Rays at the four wheels: holds the car at their height, leans it, or lets it fall.
func _feel_ground(delta: float) -> float:
	var space := get_world_3d().direct_space_state
	var heights := PackedFloat32Array()
	_wheels_down = 0
	for i in 4:
		var hub := global_transform * _look.hub(i)
		var from := Vector3(hub.x, global_position.y + CLEARANCE + 0.25, hub.z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.5, collision_mask, [get_rid()]))
		var h := -0.35
		if hit and hit.position.y - global_position.y > -0.3:
			_wheels_down += 1
			h = hit.position.y - global_position.y
		heights.append(h)
	_look.lean_to(heights)
	if _wheels_down < 2 and _perched > 0.0:
		return -0.4                                # slides over it under its own power
	if _wheels_down == 0:
		return velocity.y - 14.0 * delta
	var ground := 0.0
	for h in heights:
		ground += h * 0.25
	return clampf(ground / delta * 0.3, -6.0, 6.0)


func _burn_fuel(delta: float) -> void:
	if not running():
		return
	fuel = maxf(fuel - (IDLE_THIRST + get_speed() * 0.001 * data.thirst * (0.4 + 0.6 * absf(throttle))) * delta, 0.0)
	if fuel <= 0.0:
		AudioManager.play_3d(DEAD_ENGINE, global_position, 0.0, 0.03, 8.0, 60.0)
		Events.notice.emit("Out of gas", Events.NOTICE_WARN)


func _make_noise(delta: float) -> void:
	_noise -= delta
	if _noise > 0.0:
		return
	_noise = 0.6
	if siren_on:
		_call(60.0, 1.6)
	elif running():
		Events.noise_emitted.emit(global_position, 14.0 + get_speed() * 1.3, self)


# ---------------------------------------------------------------- hitting things

func _check_crash(before: Vector3) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var n := hit.get_normal()
		var into := -Vector3(before.x, 0, before.z).dot(n)
		if n.y > 0.6 or into < 3.0:
			continue
		velocity += Vector3(n.x, 0, n.z) * into * 0.25          # bounces off a little
		if _crash_rest > 0.0:
			return
		_crash_rest = 0.35
		var hard := into - 3.0
		AudioManager.play_3d(CRASH, hit.get_position(), clampf(hard - 8.0, -10.0, 4.0), 0.1, 12.0, 90.0)
		Events.noise_emitted.emit(global_position, 20.0 + into, self)
		for k in 2:
			Fx.impact(hit.get_position() + Vector3.UP * k * 0.3, n, &"metal", false)
		var wall := hit.get_collider() as Structure
		if wall:
			wall.health.take_damage(DamageInfo.create(hard * 38.0 * data.mass, DamageInfo.Type.ENVIRONMENT, hit.get_position(), -n, null))
		hurt(hard * hard * (0.9 if plow else 1.3))
		if driver:
			driver.camera_rig.jolt(clampf(into * 0.09, 0.2, 1.4))
			if into > 13.0:
				driver.health.take_damage(DamageInfo.create((into - 12.0) * 2.0, DamageInfo.Type.ENVIRONMENT, driver.get_shoulder_position(), before.normalized(), null))
		_look.dip(global_basis.inverse() * -before.normalized() * minf(into * 0.012, 0.16))
		return


## The dead in the way: thrown aside when it is fast, only shoved when it crawls.
func _run_over(delta: float) -> void:
	for z: Zombie in _hits.keys():
		_hits[z] -= delta
		if _hits[z] <= 0.0:
			_hits.erase(z)
	var half := Vector2(data.size.x * 0.5 + 0.28, data.size.z * 0.5 + 0.3)
	var speed := get_speed()
	if speed < 0.3:
		return
	var to_car := global_transform.affine_inverse()
	for z in _manager.alive_zombies():
		if z.global_position.distance_squared_to(global_position) > 12.0 or _hits.has(z):
			continue
		var at := to_car * z.global_position
		var wide := 0.12 * (z.data.width_scale - 1.0)
		if absf(at.x) > half.x + wide or absf(at.z) > half.y + wide + speed * delta or absf(at.y) > 1.4:
			continue
		var out := (global_basis * Vector3(at.x, 0, 0)).normalized() if absf(at.x) > 0.05 else global_basis.x
		var closing := velocity.dot((z.global_position - global_position).normalized())
		if closing < 2.6:
			if closing > 0.2:
				if not Net.guest:
					z.add_knockback(out * 2.2)
				elif Engine.get_physics_frames() % 8 == 0:
					z.add_knockback(out * 5.0)
				velocity *= 1.0 - 0.05 / data.mass            # wades through the crowd
			continue
		_hit(z, closing, out)


func _hit(z: Zombie, closing: float, out: Vector3) -> void:
	_hits[z] = 0.45
	var heavy := z.data.width_scale * z.data.width_scale * (3.0 if z.data.elite else 1.0)
	var way := (velocity.normalized() + out * 0.55 + Vector3.UP * 0.35).normalized()
	var at := z.global_position + Vector3.UP * 0.9
	var info := DamageInfo.create(pow(closing - 1.0, 1.7) * 5.0 * sqrt(data.mass) * (1.6 if plow else 1.0), DamageInfo.Type.ENVIRONMENT, at, way, driver)
	info.impulse = closing * 1.1
	var dealt := z.health.take_damage(info)
	Fx.damage_number(at + Vector3.UP * 0.6, dealt, false, not z.is_alive())
	Fx.impact(at, -way, &"flesh", false)
	AudioManager.play_3d(SQUASH, at, clampf(closing - 12.0, -9.0, 1.0), 0.12, 9.0, 60.0)
	if z.is_alive():
		z.add_knockback(way * closing * 0.9 * z.data.knockback)
		if not z.data.boss:
			z.stagger()
	else:
		kills += 1
		Events.run_over.emit(z.data)
	var cost := heavy * (0.5 if plow else 1.0)
	velocity *= maxf(1.0 - 0.055 * cost / data.mass, 0.3) if not z.data.boss else 0.35
	hurt((4.4 + closing * 0.25) * cost if not z.data.boss else 70.0)
	_look.splash()
	if driver:
		driver.camera_rig.jolt(0.1 + minf(cost, 4.0) * 0.07)


# ---------------------------------------------------------------- damage

## Takes a blow meant for the driver. Returns the share that gets through to them.
func shield(info: DamageInfo) -> float:
	if info.type != DamageInfo.Type.ZOMBIE:
		return 1.0
	hurt(info.amount * 0.35)
	AudioManager.play_3d(Structure.HIT_SOUNDS[&"metal"], info.position, -5.0, 0.12, 6.0, 50.0)
	_look.dip(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.02)
	return 0.08 if hull > data.hull * 0.35 else 0.25       # windows gone


func hurt(amount: float) -> void:
	if wrecked or amount <= 0.0:
		return
	if not mine():
		Net.town.ask_car(self, &"dent", amount)
		return
	hull = maxf(hull - amount, 0.0)
	_look.show_damage(hull / data.hull)
	if hull <= 0.0 and _fuse < 0.0:
		_catch_fire()
	elif driver == null:
		update_options()


func _catch_fire() -> void:
	_fuse = FUSE
	_look.burn()
	Events.car_burning.emit(self)
	if _me():
		Events.notice.emit("IT'S ON FIRE! GET OUT!", Events.NOTICE_WARN)
	set_physics_process(true)


func burning() -> bool:
	return _fuse >= 0.0


func _blow_up() -> void:
	Net.town.bang(self)
	go_up(true)


## `real`: this is where the bang does its damage to the dead. Every player's own computer looks
## after what it does to them.
func go_up(real: bool) -> void:
	_fuse = -1.0
	var trapped := _me() != null
	if trapped:
		leave(true)
	for p in inside():
		let_out(p, global_position + Vector3.UP * 0.2, Vector3.ZERO)
	wreck()
	Net.as_ghost(not real, global_position, func() -> void: Blast.explode(self, global_position + Vector3.UP * 0.6, 6.5, 320.0))
	var player := _manager.player
	var away := player.global_position - global_position
	if trapped or away.length() < 5.0:
		player.health.take_damage(DamageInfo.create(55.0 if trapped else 45.0 * (1.0 - away.length() / 6.5), DamageInfo.Type.EXPLOSION, player.get_shoulder_position(), away.normalized(), null))
		player.shove(Vector3(away.x, 0, away.z).normalized() * 6.0 + Vector3.UP * 2.0)
	driver_changed.emit()


## Burnt out for good.
func wreck() -> void:
	wrecked = true
	hull = 0.0
	fuel = 0.0
	siren_on = false
	lights_on = false
	if gun:
		gun.queue_free()
		gun = null
	_look.scorch()
	trunk.queue_free()
	trunk = null
	update_options()


func nudge(push: Vector3) -> void:
	if not mine():
		return
	velocity += Vector3(push.x, 0, push.z) * 0.25 / data.mass
	set_physics_process(true)


## How far a point on the ground is from the bodywork.
func gap_to(at: Vector3) -> float:
	var p := global_transform.affine_inverse() * at
	return Vector2(maxf(absf(p.x) - data.size.x * 0.47, 0.0), maxf(absf(p.z) - data.size.z * 0.485, 0.0)).length()


# ---------------------------------------------------------------- with friends, see NetTown

## Something was done to it by the player here: at once, or by asking the host.
func _do(what: StringName, amount := 0.0) -> void:
	if Net.guest:
		Net.town.ask_car(self, what, amount)
	else:
		do_for_friend(what, amount)


func do_for_friend(what: StringName, amount: float) -> void:
	match what:
		&"fuel":
			add_fuel(amount)
		&"repair":
			_mend()
		&"plow":
			set_plow()
		&"turret":
			set_turret(100, amount)
		&"load":
			if gun:
				_load(int(amount))
		&"dent":
			hurt(amount)


## Everything a parked one has to say. While somebody drives it, their word counts.
func net_state() -> Dictionary:
	var s := {"plow": plow, "gun": -1 if gun == null else (gun.rounds if gun.rounds < 8 else snappedi(gun.rounds, 8)), "gun_damage": gun.damage if gun else 0.0, "wrecked": wrecked, "locked": locked}
	if driver == null and not is_physics_processing():
		s.at = global_transform
		s.fuel = snappedf(fuel, 0.1)
		s.hull = snappedf(hull, 0.1)
		s.lights = lights_on
		s.siren = siren_on
	return s


func show_state(s: Dictionary) -> void:
	if wrecked:
		return
	if s.wrecked:
		wreck()
		return
	locked = s.locked
	if s.plow and not plow:
		set_plow()
	if s.gun >= 0 and gun == null:
		set_turret(s.gun, s.gun_damage)
	elif gun and (absi(gun.rounds - s.gun) > 12 or s.gun < 8):
		gun.rounds = s.gun
	if s.has("at") and driver == null:
		if global_position.distance_to(s.at.origin) > 0.05 or global_basis.z.dot(s.at.basis.z) < 0.999:
			global_transform = s.at
			reset_physics_interpolation()
		fuel = s.fuel
		hull = s.hull
		_goal = Vector3.INF
		velocity = Vector3.ZERO
		siren_on = s.siren
		set_lights(s.lights)
		_look.show_damage(hull / data.hull)
	update_options()


## What the driver does, for the others to see and hear.
func controls() -> Vector3i:
	return Vector3i(roundi(throttle * 100.0), roundi(_steer * 1000.0), int(handbrake) | int(lights_on) << 1 | int(siren_on) << 2 | int(_fuse >= 0.0) << 3)


func hear(at: Vector3, turn: Quaternion, speed: Vector3, how: Vector3i, p_hull: float, p_fuel: float) -> void:
	_goal = at
	_goal_turn = turn
	_age = 0.0
	velocity = speed
	throttle = how.x * 0.01
	_steer = how.y * 0.001
	handbrake = how.z & 1
	if bool(how.z & 2) != lights_on or bool(how.z & 4) != siren_on:
		siren_on = how.z & 4
		set_lights(how.z & 2)
	if absf(p_hull - hull) > 0.1:
		if p_hull < hull - 12.0:
			AudioManager.play_3d(CRASH, global_position, -4.0, 0.1, 12.0, 90.0)
		hull = p_hull
		_look.show_damage(hull / data.hull)
	fuel = p_fuel
	if how.z & 8 and _fuse < 0.0:
		_catch_fire()
	set_physics_process(true)


## Somebody else's computer drives it.
func _follow(delta: float) -> void:
	_age += delta
	if _goal.is_finite():
		var to := _goal + velocity * minf(_age, 0.25)
		if global_position.distance_to(to) > 7.0:
			global_transform = Transform3D(Basis(_goal_turn), to)
			reset_physics_interpolation()
		else:
			global_position = global_position.lerp(to, 1.0 - exp(-14.0 * delta))
			global_basis = Basis(global_basis.get_rotation_quaternion().slerp(_goal_turn, 1.0 - exp(-14.0 * delta)))
	var speed := velocity
	_feel_ground(delta)
	velocity = speed
	_carry()
	_look.tick(delta)
	if _age > 1.5:
		velocity = Vector3.ZERO
		if inside().is_empty() and _fuse < 0.0:
			set_physics_process(false)


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	return {"at": global_transform, "fuel": fuel, "hull": hull, "plow": plow, "gun": gun.rounds if gun else -1, "gun_damage": gun.damage if gun else 0.0,
			"wrecked": wrecked, "locked": locked, "lights": lights_on, "kills": kills,
			"trunk": trunk.inventory.save_state() if trunk and trunk.searched else null}


func load_state(s: Dictionary) -> void:
	global_transform = s.at
	reset_physics_interpolation()
	fuel = s.fuel
	hull = s.hull
	locked = s.locked
	kills = s.kills
	if s.wrecked:
		wreck()
		return
	if s.plow:
		set_plow()
	if s.gun >= 0:
		set_turret(s.gun, s.gun_damage)
	if s.trunk != null:
		trunk.load_state({"items": s.trunk})
	set_lights(s.lights)
	_look.show_damage(hull / data.hull)
	update_options()
