## Runs the horde: rest → spawn a wave from a few directions → wait until it is dead → repeat.
## With a day/night clock the rest is the day and each night brings one big wave; by day a few
## wanderers and small packs roam about. All numbers come from a WaveConfig resource.
class_name WaveSpawner
extends Node

enum Phase { STOPPED, RESTING, SPAWNING, CLEARING, SIEGE }

const MIN_SPAWN_DISTANCE := 30.0
const LURKER_REACH := 85.0       ## houses are filled when the player gets this close, once a day
const NEIGHBOURHOOD := 105.0     ## most loners walk about within this distance of the player
const FORGOTTEN := 150.0         ## loners further away are moved closer
const RESERVE := 14              ## pool kept free for side jobs and packs
const SKIP_HOLD := 0.55

@export var config: WaveConfig
@export var manager: ZombieManager
@export var autostart := true

## Set by the game where day and night exist; null means fixed breaks between waves.
var clock: DayNight

var wave := 0
## Below 1 once the story has cut off the water: everyone has less health.
var weakness := 1.0
var phase := Phase.STOPPED
var timer := 0.0

var _to_spawn := 0
var _day_timer := 0.0
var _pack_timer := 0.0
var _skip := 0.0
var _siege_alive := 40
var _boss_due := false
var _quiet_night := false      # continued in a night whose horde was already dead
var _looked_in := {}         # lurk marker -> true, since dawn
var _members := {}                    # living zombies of the current wave
var _entry_points: Array[Vector3] = []


func _ready() -> void:
	if autostart:
		_begin.call_deferred()


func _begin() -> void:
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	if clock == null:
		spawn_ambient(config.ambient_count)
		_rest(config.first_wave_delay)
		return
	Events.night_started.connect(_on_night)
	Events.day_started.connect(_on_day)
	spawn_ambient(config.day_wanderers)
	_fill_buildings()
	_pack_timer = config.pack_interval
	if clock.is_night and _quiet_night:
		phase = Phase.STOPPED
		clock.speed = 9.0
	elif clock.is_night:
		_on_night(clock.day)
	else:
		_rest(clock.seconds_until_dusk())


func _physics_process(delta: float) -> void:
	_watch_skip(delta)
	match phase:
		Phase.RESTING:
			if clock:
				timer = clock.seconds_until_dusk()
				_update_day(delta)
				return
			timer -= delta
			if timer <= 0.0:
				start_wave(wave + 1)
		Phase.SPAWNING:
			timer -= delta
			if timer <= 0.0:
				_spawn_next()
		Phase.CLEARING:
			if _members.is_empty():
				_finish_wave()
		Phase.SIEGE:
			timer -= delta
			if timer <= 0.0:
				timer = 0.45
				if manager.alive_count < _siege_alive:
					_entry_points = _choose_entry_points(4)
					_spawn_at(_entry_points.pick_random(), maxi(wave, 6))


## True when there is only waiting left: by day, or once the night's horde is dead.
func can_skip() -> bool:
	if clock == null:
		return phase == Phase.RESTING
	return clock.running and not clock.hurrying and GameState.running and (not clock.is_night if phase == Phase.RESTING else phase == Phase.STOPPED and clock.is_night)


## 0..1 while the skip key is held.
func skip_progress() -> float:
	return clampf(_skip / SKIP_HOLD, 0.0, 1.0)


## Straight to the next wave (or the next morning). Waiting less is worth some experience.
func skip_wait() -> void:
	if not can_skip():
		return
	var saved := timer
	if clock:
		saved = clock.hurry()
	else:
		timer = 0.0
	Events.wait_skipped.emit(saved)


## Holding out for the helicopter: they keep coming until it is over.
func start_siege(alive: int) -> void:
	phase = Phase.SIEGE
	_siege_alive = alive
	timer = 0.0


## Back to the usual rhythm of days and nights.
func end_siege() -> void:
	if clock and clock.is_night:
		phase = Phase.STOPPED
		clock.speed = 9.0
	else:
		_rest(clock.seconds_until_dusk() if clock else config.rest_time)


func _watch_skip(delta: float) -> void:
	if can_skip() and manager.player.has_control() and Input.is_action_pressed("skip_wait"):
		_skip += delta
		if _skip >= SKIP_HOLD:
			_skip = 0.0
			skip_wait()
	else:
		_skip = 0.0


func remaining() -> int:
	return _to_spawn + _members.size()


func stop() -> void:
	phase = Phase.STOPPED


func start_wave(number: int) -> void:
	wave = number
	GameState.wave = wave
	_to_spawn = config.count_for(wave)
	_members.clear()
	_boss_due = wave in config.boss_waves
	_entry_points = _choose_entry_points(mini(3 + wave / 2, 7))
	phase = Phase.SPAWNING
	timer = 0.0
	Events.wave_started.emit(wave, _to_spawn)


## Idle wanderers scattered over the map, away from the player.
func spawn_ambient(count: int) -> void:
	var tries := count * 40
	while count > 0 and tries > 0:
		tries -= 1
		var p := NavigationServer3D.map_get_random_point(manager.nav_map, 1, true)
		var d := p.distance_to(manager.player.global_position)
		if p.y > 0.5 or d < MIN_SPAWN_DISTANCE or (d > NEIGHBOURHOOD and count % 3 != 0):
			continue   # skip rooftops, crate tops and spots too close or too far out
		manager.spawn(config.pick(1), p)
		count -= 1


## Zombies standing around inside houses, waiting for someone to open the door.
func _fill_buildings() -> void:
	for m: Node3D in get_tree().get_nodes_in_group("zombie_lurk"):
		if _looked_in.has(m) or m.global_position.distance_to(manager.player.global_position) > LURKER_REACH or manager.alive_count > manager.pool_size - RESERVE:
			continue
		_looked_in[m] = true
		if randf() < config.lurker_chance and m.global_position.distance_to(manager.player.global_position) > 14.0 and not _is_taken(m.global_position):
			manager.spawn(config.pick(1), m.global_position)


## Loners the player left far behind are of no use there.
func _bring_closer() -> void:
	for z in manager.alive_zombies():
		if not z.hunting and not z.pinned and z.distance_to_player() > FORGOTTEN:
			z.release()
			spawn_ambient(1)
			return


func _is_taken(spot: Vector3) -> bool:
	return manager.alive_zombies().any(func(z: Zombie) -> bool: return z.global_position.distance_to(spot) < 4.0)


## By day the map slowly refills with loners, and now and then a small pack picks up the trail.
func _update_day(delta: float) -> void:
	if clock.is_night:
		return
	_day_timer -= delta
	if _day_timer <= 0.0:
		_day_timer = 2.0
		_fill_buildings()
		_bring_closer()
		var wanted := mini(config.day_wanderers + config.day_wanderers_per_day * (clock.day - 1), config.max_wanderers)
		if manager.alive_count < wanted:
			spawn_ambient(1)
	_pack_timer -= delta
	if _pack_timer <= 0.0:
		_pack_timer = config.pack_interval * randf_range(0.8, 1.4)
		var from: Vector3 = _choose_entry_points(1)[0]
		for i in config.pack_size + clock.day / 2:
			manager.spawn(config.pick(clock.day, manager.count_of), from + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), true)


func _on_night(_day: int) -> void:
	# Loners far out of sight make room for the horde.
	for z in manager.alive_zombies():
		if not z.hunting and not z.pinned and z.distance_to_player() > 60.0:
			z.release()
	if phase != Phase.SIEGE:
		start_wave(wave + 1)


## The sun ends the night whatever is left: stragglers stay, but no more come.
func _on_day(_day: int) -> void:
	if phase == Phase.SIEGE:
		return
	if phase == Phase.SPAWNING or phase == Phase.CLEARING:
		_to_spawn = 0
		_members.clear()
		Events.wave_cleared.emit(wave)
	_looked_in.clear()
	_fill_buildings()
	_pack_timer = config.pack_interval
	_rest(clock.seconds_until_dusk())


func _rest(seconds: float) -> void:
	phase = Phase.RESTING
	timer = seconds
	Events.wave_incoming.emit(wave + 1, seconds)


func _spawn_next() -> void:
	timer = config.interval_for(wave)
	if clock:
		timer = clock.night_seconds * config.night_share / config.count_for(wave) * randf_range(0.3, 1.7)
	if _members.size() >= config.alive_cap(wave) or manager.alive_count > manager.pool_size - RESERVE:
		timer = 0.25           # as soon as there is room again
		return
	if randf() < 0.04:         # now and then the horde comes from somewhere else
		_entry_points = _choose_entry_points(_entry_points.size())
	if _boss_due and _to_spawn < config.count_for(wave) * 0.7:
		_send_boss()
	var z := _spawn_at(_entry_points.pick_random(), wave)
	if z == null:
		return
	_members[z] = true
	z.died.connect(_on_member_gone, CONNECT_ONE_SHOT)
	_to_spawn -= 1
	if _to_spawn <= 0:
		phase = Phase.CLEARING


## Comes on top of the horde, a third into the night. The second one is tougher.
func _send_boss() -> void:
	_boss_due = false
	var z := manager.spawn(config.boss, _entry_points[0], true, (1.0 + 0.6 * config.boss_waves.find(wave)) * weakness)
	if z:
		z.pinned = true
		_members[z] = true
		z.died.connect(_on_member_gone, CONNECT_ONE_SHOT)
		Events.boss_appeared.emit(z)


## A wailer was heard: more of them come running from close by.
func call_reinforcements(count: int) -> void:
	var from := _choose_entry_points(1)
	for i in count:
		if from.is_empty() or manager.alive_count > manager.pool_size - RESERVE:
			return
		manager.spawn(config.pick(2), from[0] + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), true, config.health_multiplier(maxi(wave, 1)) * weakness)


func _spawn_at(base: Vector3, strength: int) -> Zombie:
	var jitter := Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	return manager.spawn(config.pick(strength, manager.count_of), base + jitter, true, config.health_multiplier(strength) * weakness)


func _on_member_gone(z: Zombie) -> void:
	_members.erase(z)


func _finish_wave() -> void:
	Events.wave_cleared.emit(wave)
	if clock:
		clock.speed = 9.0      # nothing left to fear tonight
		phase = Phase.STOPPED
		return
	_rest(config.rest_time)


## A few of the closest spawn markers that are still far enough not to pop in next to the player.
func _choose_entry_points(count: int) -> Array[Vector3]:
	var origin := manager.player.global_position
	var points: Array[Vector3] = []
	for m: Node3D in get_tree().get_nodes_in_group("zombie_spawn"):
		if m.global_position.distance_to(origin) >= MIN_SPAWN_DISTANCE:
			points.append(m.global_position)
	points.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return a.distance_squared_to(origin) < b.distance_squared_to(origin))
	points = points.slice(0, maxi(count * 2, 4))
	points.shuffle()
	return points.slice(0, count)


## A night that isn't over yet starts again from its first zombie when the run is continued.
func save_state() -> Dictionary:
	var fighting := phase == Phase.SPAWNING or phase == Phase.CLEARING
	return {"wave": wave - 1 if fighting else wave, "quiet": not fighting}


func load_state(s: Dictionary) -> void:
	wave = s.wave
	GameState.wave = wave
	_quiet_night = s.quiet
