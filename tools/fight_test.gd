## How dangerous are they? Somebody with a bat, a reaction time and good manners fights one, two or three walkers again
## and again: a step aside when one lunges, a blow when one is open, room when out of breath, and hammering the key when
## one holds on. Nobody runs away for good, which is what one should do from the third on.
## Run: godot --headless --fixed-fps 60 --path . -- --fight-test[=<how many>[:<weapon>]]
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const OPEN := Vector3(40, 0.1, 26)
const REACTS := 13                    ## ticks until it does something about what it sees
const PRESSES := 11                   ## ticks between two presses while one holds on
const ROUNDS := 32
const LONGEST := 40.0                 ## seconds, then the round counts as survived but not won

var _manager: ZombieManager
var _seen := {}                        # zombie -> its last states, one per tick
var _grabs := 0
var _side := ""


func _run() -> void:
	seed(4242)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	_player.struggle.started.connect(func() -> void: _grabs += 1)
	_player.health.refuse_death = func() -> float:        # the round is lost, the next one needs somebody alive
		_lost = true
		return 1.0
	var talk := argument.ends_with(":trace")
	var weapon := &"bat" if talk else StringName(argument.get_slice(":", 1)) if ":" in argument else &"bat"
	var only := int(argument.get_slice(":", 0))
	if talk:
		_trace = true
		await _round(only, weapon)
		return
	for many: int in ([only] if only > 0 else [1, 2, 3]):
		var won := 0
		var lost := 0
		var health := 0.0
		var grabs := 0
		var lasted := 0.0
		for i in ROUNDS:
			_grabs = 0
			var end := await _round(many, weapon)
			won += int(end[0] and not _lost)
			lost += int(_lost)
			health += end[1]
			lasted += end[2]
			grabs += _grabs
		print("  info %d with a %s: %d of %d won, %d dead, %.0f health left when it went well, %.1f grabs and %.0f s a fight" % [many, weapon, won, ROUNDS, lost, health / maxi(won, 1), float(grabs) / ROUNDS, lasted / ROUNDS])
		var share := float(won) / ROUNDS
		if weapon != &"bat":
			continue
		match many:
			1:
				_check(share >= 0.85, "one alone can be beaten with good timing (%d %%)" % roundi(share * 100.0))
			2:
				_check(share >= 0.2 and share <= 0.8, "two at once are a real risk (%d %%)" % roundi(share * 100.0))
			_:
				_check(share <= 0.25, "three are a reason to run (%d %%)" % roundi(share * 100.0))


var _lost := false
var _trace := false
var _told := ""


## [everybody dead, health left, seconds]
func _round(many: int, weapon: StringName) -> Array:
	_manager.despawn_all()
	_release()
	_lost = false
	_seen.clear()
	_player.health.reset()
	_player.wounds.bandage()
	_player.wounds.infection = 0.0
	_player.stats.restore(1000.0)
	_player.global_position = OPEN
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_player.inventory.clear()
	_player.inventory.slots[0] = Items.stack(weapon)
	_player.weapons.unequip()
	_player.weapons.equip(0)
	await _wait(3.0)                       # nobody grabs right after the last one
	for i in many:
		_manager.spawn(WALKER, OPEN + Vector3((i - (many - 1) * 0.5) * 2.2, 0, -8.0 - randf() * 1.5), true)
	var time := 0.0
	var tick := 0
	while time < LONGEST and not _lost:
		var left := _manager.alive_zombies()
		if left.is_empty():
			break
		_decide(left, tick)
		if _trace:
			var line := "%s | me hp %.0f st %.0f %s%s | %s" % ["GRABBED" if _player.struggle.active() else "", _player.health.health, roundf(_player.stats.stamina / 20.0) * 20.0, WeaponHolder.State.keys()[_player.weapons.state], " open" if _player.weapons.is_open() else "",
					" ; ".join(left.map(func(z: Zombie) -> String: return "%s %.0f" % [z.state_id, z.health.health]))]
			if line != _told:
				_told = line
				print("%5.2f  gap %.1f  %s" % [time, _player.gap_to(left[0].global_position), line])
		await get_tree().physics_frame
		tick += 1
		time += 1.0 / 60.0
	_release()
	var out := [_manager.alive_zombies().is_empty(), _player.health.health if not _lost else 0.0, time]
	return out


func _release() -> void:
	for a in ["fire", "move_left", "move_right", "move_back", "move_forward", "sprint"]:
		Input.action_release(a)


func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _decide(all: Array[Zombie], tick: int) -> void:
	for z in all:
		var states: Array = _seen.get_or_add(z, [])
		states.append([z.state_id, z.attack_landed])
		if states.size() > REACTS:
			states.pop_front()
	if _player.struggle.active():
		_release()
		if tick % PRESSES == 0:
			_send("shove", true)
		elif tick % PRESSES == 4:
			_send("shove", false)
		return
	_send("shove", false)
	var at := _player.global_position
	var near := all.duplicate()
	near.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	var z: Zombie = near[0]
	var gap := _player.gap_to(z.global_position)
	var to := z.global_position - at
	_player.camera_rig.yaw = lerp_angle(_player.camera_rig.yaw, atan2(-to.x, -to.z), 0.25)
	_player.camera_rig.pitch = -0.02
	var breath := _player.stats.stamina
	var reach := _player.weapons.current.melee_reach + 0.1 if _player.weapons.current else 1.5
	# Whoever has its arms up is about to jump: sideways until it has.
	var danger := near.filter(func(o: Zombie) -> bool:
		return (_seen[o][0][0] == &"brace" or _seen[o][0][0] == &"attack" and not _seen[o][0][1]) and _player.gap_to(o.global_position) < 4.0)
	if danger.is_empty():
		_side = ""
	elif _side == "":
		_side = "move_left" if randf() < 0.5 else "move_right"
	# One that has missed or been hit is open.
	var prey: Zombie = null
	for o: Zombie in near:
		if _seen[o][0][0] == &"stagger" or _seen[o][0][0] == &"attack" and _seen[o][0][1]:
			prey = o
			break
	if prey:
		to = prey.global_position - at
		_player.camera_rig.yaw = lerp_angle(_player.camera_rig.yaw, atan2(-to.x, -to.z), 0.25)
		gap = _player.gap_to(prey.global_position)
	var goes := prey != null and danger.is_empty() and breath > 26.0
	var rests := breath < 60.0 and prey == null
	_hold("fire", goes and gap < reach)
	_hold("move_left", _side == "move_left")
	_hold("move_right", _side == "move_right")
	_hold("move_back", not goes and danger.is_empty() and (rests and gap < 6.0 or gap < 2.6))
	_hold("move_forward", goes and gap > reach - 0.4 or not goes and danger.is_empty() and not rests and gap > 2.9)
