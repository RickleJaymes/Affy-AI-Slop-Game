## Plays the real game from one night to the next with the real keys: shoots what it sees, backs off, uses its
## skills, holds N by day and flies out after the last night. It never runs out of ammo or health, but keeps
## count of what a player would have lost.
## Run: godot --headless --fixed-fps 60 --path . -- --character=moist --play-test=1-10[:90]
## (nights 1 to 10, here squeezed into 90 seconds each; without it a night is as long as in the game)
extends "res://tools/test_base.gd"

const SIGHT := 38.0
const BACK_OFF := 4.5
const HELD: Array[String] = ["fire", "move_back", "move_left", "skip_wait"]

var _game: Game
var _from := 1
var _to := 1
var _kills := 0
var _hurt := 0.0
var _deaths := 0
var _cleared: Array[int] = []
var _slowest := 0.0          # milliseconds between two ticks, so far tonight
var _last_tick := 0
var _time := 0.0
var _playing := false
var _quiet := 0.0            # seconds since anybody was hurt while a horde is out
var _lonely := 0             # times nobody came for a long while


## Runs before the horde wakes up, so it can start in any night.
func _ready() -> void:
	_game = get_parent()
	var nights := argument.get_slice(":", 0)
	_from = int(nights.get_slice("-", 0))
	_to = int(nights.get_slice("-", 1)) if "-" in nights else _from
	if ":" in argument:
		_game.clock.night_seconds = float(argument.get_slice(":", 1))
	_game.spawner.wave = _from - 1
	_game.clock.set_time(_from, 15.0)
	Events.zombie_killed.connect(func(_d: ZombieData, _h: bool, _p: Vector3) -> void: _kills += 1; _quiet = 0.0)
	Events.player_damaged.connect(func(info: DamageInfo) -> void: _hurt += info.amount; _quiet = 0.0)
	Events.wave_cleared.connect(func(wave: int) -> void: _cleared.append(wave))
	super()


func _run() -> void:
	_player.health.refuse_death = func() -> float:
		_deaths += 1
		return _player.health.max_health
	_playing = true
	var start := {}
	for night in range(_from, _to + 1):
		var sent := _game.spawner.size_of(night)
		_kills = 0
		_hurt = 0.0
		_deaths = 0
		var ok := await _until(func() -> bool: return _game.clock.is_night, 90.0)
		_slowest = 0.0
		_check(ok and _game.spawner.wave == night, "night %d begins" % night)
		ok = await _until(func() -> bool: return not _game.clock.is_night, _game.clock.night_seconds + 30.0)
		_check(ok and _cleared.count(night) == 1, "night %d ends once" % night)
		await _wait(4.0)
		var now := _measure()
		if start.is_empty():
			start = now
		print("  info night %d: %d killed of %d sent, %.0f damage taken (%d times deadly), level %d, slowest frame %.0f ms, %d nodes, %d orphans, %.0f MB, at %s, %d falls caught" % [
				night, _kills, sent, _hurt, _deaths, _player.role.level, _slowest, now.nodes, now.orphans, now.memory, _player.global_position.snapped(Vector3.ONE * 0.1), _player.rescues])
		if _kills <= 15:
			var z := _nearest()
			print("  info gun %s %d/%d, %d alive, nearest in sight %.1f m, structures %d, floor %s" % [_player.weapons.current.resource_path.get_file() if _player.weapons.current else "none", _player.weapons.get_mag(), _player.weapons.get_reserve(),
					_game.get_node("Zombies").alive_count, z.distance_to_player() if z else -1.0, get_tree().get_nodes_in_group("structure").size(), _player.is_on_floor()])
		# Playing Big Moist the bot gets 19 to 42, now as in 1.4.0. BD and his crossbow get by with 11 to 19.
		_check(_kills > (9 if _player.role.data.looks.id == &"bd" else 15), "the horde can be fought (%d killed)" % _kills)
		_check_save()
	if _to > _from:
		var end := _measure()
		_check(_lonely == 0, "the horde always gets to the player")
		_check(end.nodes < start.nodes * 1.15 + 300 and end.orphans <= start.orphans + 20 and end.memory < start.memory * 1.2 + 20.0, "nothing piles up over the nights %s -> %s" % [start, end])
	if _to == _game.spawner.config.last_wave:
		await _escape()
	_playing = false
	_release()


## What is saved in the morning must be readable and lead to the same morning.
func _check_save() -> void:
	var state := RunState.capture(_game)
	var back: Dictionary = bytes_to_var(var_to_bytes(state))
	_check(back.hash() == state.hash() and back.waves.wave == _game.spawner.wave and back.clock.day == _game.clock.day, "the morning can be saved: %s" % RunState.describe(back))


func _escape() -> void:
	var out := _game.extraction
	_check(out.state == Extraction.State.OPEN, "the landing zone is open")
	_playing = false
	_release()
	_player.global_position = NavigationServer3D.map_get_closest_point(_game.get_node("Zombies").nav_map, out._radio.global_position + Vector3(1.9, 0, 0)) + Vector3.UP * 0.1
	await _look_until_offered(out._radio)
	_send("interact", true)
	await _wait(2.5)
	_send("interact", false)
	_check(out.state == Extraction.State.CALLED, "the radio calls the helicopter")
	_kills = 0
	_hurt = 0.0
	_playing = true
	var ok := await _until(func() -> bool: return out.state == Extraction.State.LANDED, Extraction.WAIT + 20.0)
	_check(ok, "it lands (%d killed meanwhile, %.0f damage taken)" % [_kills, _hurt])
	_playing = false
	_release()
	# A charger or a bursting gasbag may knock it away from the door: step back in and try again.
	var tries := 0
	while out.state == Extraction.State.LANDED and tries < 6:
		tries += 1
		_player.global_position = out._pad + Vector3(3.8, 0.1, 0)
		await _look_until_offered(out._door)
		_send("interact", true)
		await _wait(1.2)
		_send("interact", false)
		await _wait(0.1)
	print("  info boarded after %d tries" % tries)
	await _wait(6.0)
	var screen := _game.get_node_or_null("GameOver") as CanvasLayer
	_check(out.state == Extraction.State.GONE and screen != null and screen.visible, "and flies out")


## The camera needs a moment to catch up after a jump across the map.
func _look_until_offered(it: Interactable) -> void:
	for i in 12:
		await _aim_at(it.global_position, 20)
		if _player.interactor.focused == it:
			return
		await _wait(0.2)


func _until(done: Callable, seconds: float) -> bool:
	var end := _time + seconds
	while _time < end:
		if done.call():
			return true
		await get_tree().physics_frame
	var c := _game.clock
	print("  info stuck: day %d %s, clock running %s, speed %.1f, hurrying %s, phase %d, wave %d, can skip %s, alive %d, paused %s, menu %s, running %s, dead %s" % [c.day, c.clock_text(), c.running, c.speed, c.hurrying,
			_game.spawner.phase, _game.spawner.wave, _game.spawner.can_skip(), _game.get_node("Zombies").alive_count, get_tree().paused, _player.menu_open, GameState.running, _player.health.is_dead()])
	return false


func _measure() -> Dictionary:
	return {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"memory": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6, 0.1)}


# ---------------------------------------------------------------- the player

func _physics_process(delta: float) -> void:
	_time += delta
	var now := Time.get_ticks_usec()
	if _last_tick > 0:
		_slowest = maxf(_slowest, (now - _last_tick) / 1000.0)
	_last_tick = now
	if not _playing:
		return
	_watch_horde(delta)
	_player.health.heal(1000.0)
	_player.needs.food = 100.0
	_player.needs.water = 100.0
	_hold("skip_wait", _game.spawner.can_skip())
	var target := _nearest()
	var close := target != null and target.distance_to_player() < BACK_OFF
	_hold("move_back", close)
	_hold("move_left", close and fmod(_time, 6.0) < 3.0)
	var on_target := false
	if target:
		var rig := _player.camera_rig
		# Up close the crosshair hangs too far to the side; shots leave from the shoulder, so face it like a player would.
		var eye := _player.get_shoulder_position() if target.distance_to_player() < 3.5 and not OS.has_environment("CLUMSY") else rig.camera.global_position
		var to := target.global_position + Vector3.UP * 1.15 - eye
		rig.yaw = lerp_angle(rig.yaw, atan2(-to.x, -to.z), 0.3)
		rig.pitch = lerpf(rig.pitch, asin(to.normalized().y), 0.3)
		on_target = (-rig.camera.global_basis.z).angle_to(to) < (0.2 if target.distance_to_player() < 3.5 else 0.06)
	# Lets go for a moment now and then, which is also what guns without automatic fire need.
	_hold("fire", on_target and fmod(_time, 0.4) < 0.3)
	if fmod(_time, 5.0) < delta:
		var gun := _player.weapons.current
		if gun and not gun.is_melee() and _player.weapons.get_reserve() < 60:
			_player.inventory.add(Items.stack(gun.ammo_type, 60))
		if target:
			_tap("skill_1" if fmod(_time, 10.0) < 5.0 else "skill_2")


## A horde that can't get to the player means a hole in the map or in their heads.
func _watch_horde(delta: float) -> void:
	var zombies := (_game.get_node("Zombies") as ZombieManager).alive_zombies().duplicate()
	var fighting := _game.spawner.phase in [WaveSpawner.Phase.SPAWNING, WaveSpawner.Phase.SIEGE]
	_quiet = _quiet + delta if fighting and zombies.size() > 12 else 0.0
	if _quiet < 45.0:
		return
	_quiet = -60.0
	_lonely += 1
	zombies.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.distance_to_player() < b.distance_to_player())
	print("  info nobody comes: player at %s on %s, hidden %s, %d alive" % [_player.global_position, _player.get_last_slide_collision().get_collider() if _player.get_last_slide_collision() else "?", _player.role.hidden, zombies.size()])
	for z: Zombie in zombies.slice(0, 4):
		print("       %s %.1f m away at %s, %s, sees %s, blocked by %s, path ends %s" % [z.data.id, z.distance_to_player(), z.global_position.snapped(Vector3.ONE * 0.1), z.state_id, z.can_see_player, z._blocked_by, z.nav._path[-1] if not z.nav._path.is_empty() else "-"])


func _nearest() -> Zombie:
	var best: Zombie = null
	var distance := SIGHT
	for z in (_game.get_node("Zombies") as ZombieManager).alive_zombies():
		if z.can_see_player and z.distance_to_player() < distance:
			distance = z.distance_to_player()
			best = z
	return best


func _hold(action: String, on: bool) -> void:
	if Input.is_action_pressed(action) != on:
		_send(action, on)


func _release() -> void:
	for action in HELD:
		_hold(action, false)
