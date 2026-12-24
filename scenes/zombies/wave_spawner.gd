## Runs the horde: rest → spawn a wave from a few directions → wait until it is dead → repeat.
## With a day/night clock the rest is the day and each night brings one big wave; by day a few
## wanderers and small packs roam about. All numbers come from a WaveConfig resource.
class_name WaveSpawner
extends Node

enum Phase { STOPPED, RESTING, SPAWNING, CLEARING, SIEGE }

const LONER_DISTANCE := 40.0
const LURKER_DISTANCE := 28.0    ## behind walls and closed doors
const LURKER_REACH := 85.0       ## houses are filled when the player gets this close, once a day
const NEIGHBOURHOOD := 105.0     ## most loners walk about within this distance of the player
const FORGOTTEN := 150.0         ## loners further away are moved closer
const RESERVE := 14              ## pool kept free for side jobs and packs
const SURGE_GAP := 0.1          ## seconds between two of the same bunch
const SURGE_MOST := 60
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
var _surge := 0                         # left of the bunch that is coming in right now
var _surge_from := Vector3.ZERO
var _breath := 0.0                      # how long to wait after it
var _wave_size := 1
var _day_timer := 0.0
var _pack_timer := 0.0
var _skip := 0.0
var _siege_alive := 40
var _quiet_night := false      # continued in a night whose horde was already dead
var _looked_in := {}         # lurk marker -> settled for today?
var _members := {}                    # living zombies of the current wave
var _entry_points: Array[Vector3] = []


func _ready() -> void:
	if autostart and not Net.guest:
		_begin.call_deferred()


func _begin() -> void:
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	if clock == null:
		spawn_ambient(config.ambient_count, true)
		_rest(config.first_wave_delay)
		return
	Events.night_started.connect(_on_night)
	Events.day_started.connect(_on_day)
	spawn_ambient(config.day_wanderers, true)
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
	if Net.guest:                       # the horde is the host's
		timer = clock.seconds_until_dusk() if clock else 0.0
		return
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
					_entry_points = SpawnScout.entries(manager.player, 4)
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
	if Net.guest:
		Net.plot.skip_wait()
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
	_siege_alive = mini(roundi(alive * crowd() * 1.4), manager.pool_size - RESERVE)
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


func nights_done() -> int:
	return wave - int(phase in [Phase.SPAWNING, Phase.CLEARING])


func remaining() -> int:
	return _to_spawn + _members.size()


## How much more of everything there is when friends are around.
func crowd() -> float:
	return 1.0 + 0.45 * (Net.headcount() - 1)


## A night alone brings five times what the numbers in the config say, and every friend once more of them.
static func nights() -> float:
	return 4.0 + Net.headcount()


func size_of(number: int) -> int:
	return roundi(config.count_for(number) * (nights() if clock else crowd()))


## How many of the night's horde may be up at the same time.
func room() -> int:
	return mini(roundi(config.alive_cap(wave) * (nights() if clock else crowd())), config.most_at_once)


## Zombies in a group stand a little more, too: everybody shoots at the same ones.
func toughness() -> float:
	return weakness * (1.0 + 0.1 * (Net.headcount() - 1))


## Guest: how the host's horde is doing.
func follow(state: Array) -> void:
	wave = state[0]
	GameState.wave = wave
	phase = state[1]
	_to_spawn = state[2]


func stop() -> void:
	phase = Phase.STOPPED


func start_wave(number: int) -> void:
	wave = number
	GameState.wave = wave
	_to_spawn = size_of(wave)
	_wave_size = _to_spawn
	_surge = 0
	_members.clear()
	_entry_points = SpawnScout.entries(manager.player, mini(3 + wave / 2, 7))
	phase = Phase.SPAWNING
	timer = 0.0
	Events.wave_started.emit(wave, _to_spawn)


## Idle wanderers scattered over the map, away from the player. At the very start, `unseen` or not.
func spawn_ambient(count: int, at_start := false) -> void:
	var tries := count * 40
	var who := Party.random(get_tree())
	while count > 0 and tries > 0:
		tries -= 1
		var p := NavigationServer3D.map_get_random_point(manager.nav_map, 1, true)
		var d := p.distance_to(who.global_position)
		if p.y > 0.5 or d < LONER_DISTANCE or (d > NEIGHBOURHOOD and count % 3 != 0) or not (at_start or SpawnScout.hidden(manager.player, p, LONER_DISTANCE)):
			continue   # skip rooftops, crate tops and spots too close or too far out
		manager.spawn(config.pick(1), p)
		count -= 1


## Zombies standing around inside houses, waiting for someone to open the door.
func _fill_buildings() -> void:
	for m: Node3D in get_tree().get_nodes_in_group("zombie_lurk"):
		if _looked_in.get(m, false) or not Party.anybody_near(get_tree(), m.global_position, LURKER_REACH) or manager.alive_count > manager.pool_size - RESERVE:
			continue
		if not _looked_in.has(m) and (randf() >= config.lurker_chance or _is_taken(m.global_position)):
			_looked_in[m] = true         # nobody home today
		elif SpawnScout.hidden(manager.player, m.global_position, LURKER_DISTANCE):
			_looked_in[m] = true
			manager.spawn(config.pick(1), m.global_position)
		else:
			_looked_in[m] = false        # somebody, but not before you look away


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
		send(config.pack_size + clock.day / 2, clock.day, 1.0)


func _on_night(_day: int) -> void:
	# Loners far out of sight make room for the horde.
	for z in manager.alive_zombies():
		if not z.hunting and not z.pinned and z.distance_to_player() > 60.0 and SpawnScout.hidden(manager.player, z.global_position):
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
	if _members.size() >= room() or manager.alive_count > manager.pool_size - RESERVE:
		timer = 0.25           # as soon as there is room again
		return
	if randf() < 0.04:         # now and then the horde comes from somewhere else
		_entry_points = SpawnScout.entries(manager.player, maxi(_entry_points.size(), 3))
	var from: Vector3 = _entry_points.pick_random()
	if clock:
		if _surge <= 0:
			_start_surge()
		from = _surge_from if randf() < 0.8 else from
		_surge -= 1
		timer = SURGE_GAP if _surge > 0 else _breath * randf_range(0.7, 1.2)
	var z := _spawn_at(from, wave)
	if z == null:
		return
	_members[z] = true
	if not z.died.is_connected(_on_member_gone):      # it may have left an earlier horde without dying
		z.died.connect(_on_member_gone, CONNECT_ONE_SHOT)
	_to_spawn -= 1
	if _to_spawn <= 0:
		phase = Phase.CLEARING


## A horde comes in waves of its own: a whole bunch from one side, then time to breathe, then the next.
func _start_surge() -> void:
	_surge = clampi(roundi(_wave_size * randf_range(0.08, 0.14)), 10, SURGE_MOST)
	_surge_from = _entry_points.pick_random()
	_breath = maxf(_surge * (clock.night_seconds * config.night_share / _wave_size - SURGE_GAP), 1.0)


## The boss, from far away and with company. Whoever sends him decides when.
func send_boss() -> Zombie:
	var from: Vector3 = SpawnScout.entries(manager.player, 1)[0]
	var z := manager.spawn(config.boss, from, true, (0.7 + 0.06 * maxi(wave, 1)) * weakness * (1.0 + 0.6 * (Net.headcount() - 1)))
	if z:
		z.pinned = true
		_crowd(from, 5, maxi(wave, 2), config.health_multiplier(maxi(wave, 1)) * toughness())
		Events.boss_appeared.emit(z)
	return z


## A wailer was heard: more of them come running.
func call_reinforcements(count: int) -> void:
	send(count, 2, config.health_multiplier(maxi(wave, 1)) * toughness())


## A group that sets out for the player from somewhere out of sight.
func send(count: int, strength: int, health := 1.0, hunting := true) -> Array[Zombie]:
	return _crowd(SpawnScout.entries(manager.player, 1)[0], count, strength, health, hunting)


func _crowd(from: Vector3, count: int, strength: int, health: float, hunting := true) -> Array[Zombie]:
	var out: Array[Zombie] = []
	for i in count:
		if manager.alive_count > manager.pool_size - RESERVE:
			break
		var at := SpawnScout.around(manager.player, from, 3.0)
		var z := manager.spawn(config.pick(strength, manager.count_of), at if at.is_finite() else from, hunting, health)
		if z:
			out.append(z)
	return out


func _spawn_at(base: Vector3, strength: int) -> Zombie:
	var at := SpawnScout.around(manager.player, base)
	if not at.is_finite():          # the player has come closer or looks that way
		_entry_points = SpawnScout.entries(manager.player, maxi(_entry_points.size(), 3))
		at = _entry_points[0]
	return manager.spawn(config.pick(strength, manager.count_of), at, true, config.health_multiplier(strength) * toughness())


func _on_member_gone(z: Zombie) -> void:
	_members.erase(z)


func _finish_wave() -> void:
	Events.wave_cleared.emit(wave)
	if clock:
		clock.speed = 9.0      # nothing left to fear tonight
		phase = Phase.STOPPED
		return
	_rest(config.rest_time)


## A night that isn't over yet starts again from its first zombie when the run is continued.
func save_state() -> Dictionary:
	var fighting := phase == Phase.SPAWNING or phase == Phase.CLEARING
	return {"wave": wave - 1 if fighting else wave, "quiet": not fighting}


func load_state(s: Dictionary) -> void:
	wave = s.wave
	GameState.wave = wave
	_quiet_night = s.quiet
