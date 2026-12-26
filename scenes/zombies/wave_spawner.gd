## Decides how many of the dead there are, and where. In the town they are few, and each one is trouble:
## some stand in the dark of a house, some sleep on their feet, some walk their rounds. Packs come by, more
## often at night, and noise calls them (see `heat`). Without a day/night clock, on the test range, there
## are plain waves instead. All numbers come from a WaveConfig resource.
class_name WaveSpawner
extends Node

enum Phase { STOPPED, RESTING, SPAWNING, CLEARING, SIEGE }

const LONER_DISTANCE := 40.0
const LURKER_DISTANCE := 28.0    ## behind walls and closed doors
const LURKER_REACH := 85.0       ## houses are filled when the player gets this close, once a day
const NEIGHBOURHOOD := 105.0     ## most loners walk about within this distance of the player
const PACK_PAUSE := 11.0         ## seconds after a pack before noise brings the next one: a magazine isn't an army
const FORGOTTEN := 150.0         ## loners further away are moved closer
const LOUDNESS := 0.55            ## heat for each metre that a noise carries...
const QUIET := 9.0                ## ...beyond these
const COOLING := 0.9              ## heat lost each second
const SLEEPERS := 0.34            ## share of loners that stand and sleep, and of those that walk a round
const ROUNDS := 0.36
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

## How much noise there has been lately. At 100 a pack comes to see.
var heat := 0.0
var _pause := 0.0

var _to_spawn := 0
var _day_timer := 0.0
var _pack_timer := 0.0
var _skip := 0.0
var _siege_alive := 40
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
	Events.day_started.connect(_on_day)
	Events.noise_emitted.connect(_on_noise)
	_looked_in.clear()
	phase = Phase.RESTING
	spawn_ambient(wanted(), true)
	_fill_buildings()
	_pack_timer = config.pack_interval


func _physics_process(delta: float) -> void:
	_watch_skip(delta)
	if Net.guest:                       # the horde is the host's
		timer = clock.seconds_until_dusk() if clock else 0.0
		return
	match phase:
		Phase.RESTING:
			if clock:
				timer = clock.seconds_until_dusk()
				_roam(delta)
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
				timer = 1.6
				if manager.alive_count < _siege_alive:
					_entry_points = SpawnScout.entries(manager.player, 4)
					_spawn_at(_entry_points.pick_random(), strength())


## Without a clock: true while there is only waiting left. In the town only sleep makes time pass.
func can_skip() -> bool:
	if clock == null:
		return phase == Phase.RESTING
	return clock.running and not clock.hurrying and GameState.running and phase == Phase.RESTING


## 0..1 while the skip key is held.
func skip_progress() -> float:
	return clampf(_skip / SKIP_HOLD, 0.0, 1.0)


## Straight to the next wave, or through the night (or the day) in a shelter.
func skip_wait() -> void:
	if not can_skip():
		return
	if clock and Shelter.trouble(get_tree()) != "":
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


## Something loud that can't be stopped: they keep coming until it is over.
func start_siege(alive: int) -> void:
	phase = Phase.SIEGE
	_siege_alive = roundi(alive * crowd())
	timer = 0.0


## Back to the usual rhythm of days and nights.
func end_siege() -> void:
	heat = 0.0
	phase = Phase.RESTING
	if clock == null:
		_rest(config.rest_time)


func _watch_skip(delta: float) -> void:
	if clock == null and can_skip() and manager.player.has_control() and Input.is_action_pressed("skip_wait"):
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


func size_of(number: int) -> int:
	return roundi(config.count_for(number) * crowd())


## How many of a wave may be up at the same time.
func room() -> int:
	return mini(roundi(config.alive_cap(wave) * crowd()), config.most_at_once)


## How far the players have come, 1 to 9: what kinds there are, how many, and how much they stand.
func strength() -> int:
	return Sectors.of(manager.player.global_position) if clock else maxi(wave, 1)


## How many the town around the players holds.
func wanted() -> int:
	var n := (config.day_wanderers + config.day_wanderers_per_day * (strength() - 1)) * crowd()
	return mini(roundi(n * (1.35 if clock and clock.is_night else 1.0)), config.max_wanderers)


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
	_members.clear()
	_entry_points = SpawnScout.entries(manager.player, mini(3 + wave / 2, 7))
	phase = Phase.SPAWNING
	timer = 0.0
	Events.wave_started.emit(wave, _to_spawn)


## Loners scattered over the players' own sector, away from them. At the very start, `unseen` or not.
func spawn_ambient(count: int, at_start := false) -> void:
	var tries := count * 60
	var who := Party.random(get_tree())
	var sector := Sectors.of(who.global_position)
	while count > 0 and tries > 0:
		tries -= 1
		var p := NavigationServer3D.map_get_random_point(manager.nav_map, 1, true) if clock == null else Ground.nearest(manager.nav_map, _somewhere(sector))
		var d := p.distance_to(who.global_position)
		if p.y > 0.5 or d < LONER_DISTANCE or (d > NEIGHBOURHOOD and count % 3 != 0) or not (at_start or SpawnScout.hidden(manager.player, p, LONER_DISTANCE)):
			continue   # skip rooftops, crate tops and spots too close or too far out
		if clock and Sectors.of(p) != sector:
			continue
		var z := manager.spawn(config.pick(strength() if clock else 1), p, false, config.health_multiplier(strength()) * toughness() if clock else 1.0)
		if z and clock:
			_give_habit(z)
		count -= 1


func _somewhere(sector: int) -> Vector3:
	for a: Array in SectorMap.AREAS:
		if a[0] == sector:
			return Vector3(clampf(a[1] + randf() * a[3], -195, 195), 0.1, clampf(a[2] + randf() * a[4], -195, 195))
	return Vector3.ZERO


## Some sleep on their feet, some walk round and round the same few places: both can be learned and used.
func _give_habit(z: Zombie) -> void:
	var roll := randf()
	if roll < SLEEPERS:
		z.still = true
	elif roll < SLEEPERS + ROUNDS:
		var turn := randf() * TAU
		for i in 3:
			var at := Ground.nearest(manager.nav_map, z.global_position + Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 3.0) * randf_range(6.0, 13.0))
			if at.y < 0.6 and Sectors.of(at) == Sectors.of(z.global_position):
				z.beat.append(at)


## Zombies standing around inside houses, waiting for someone to open the door.
func _fill_buildings() -> void:
	for m: Node3D in get_tree().get_nodes_in_group("zombie_lurk"):
		if _looked_in.get(m, false) or not Sectors.is_open(get_tree(), m.global_position) or not Party.anybody_near(get_tree(), m.global_position, LURKER_REACH) or manager.alive_count > manager.pool_size - RESERVE:
			continue
		if not _looked_in.has(m) and (randf() >= config.lurker_chance or _is_taken(m.global_position)):
			_looked_in[m] = true         # nobody home today
		elif SpawnScout.hidden(manager.player, m.global_position, LURKER_DISTANCE):
			_looked_in[m] = true
			var z := manager.spawn(config.pick(strength() if clock else 1), m.global_position)
			if z and clock:
				z.still = true
		else:
			_looked_in[m] = false        # somebody, but not before you look away


## Loners the player left far behind are of no use there.
func _bring_closer() -> void:
	for z in manager.alive_zombies():
		if not z.hunting and not z.pinned and (z.distance_to_player() > FORGOTTEN or clock and Sectors.of(z.global_position) != strength() and z.distance_to_player() > 60.0):
			z.release()
			return


func _is_taken(spot: Vector3) -> bool:
	return manager.alive_zombies().any(func(z: Zombie) -> bool: return z.global_position.distance_to(spot) < 4.0)


## The town slowly fills up again with loners, and now and then a small pack comes by. They have no idea
## where anybody is; they go and look.
func _roam(delta: float) -> void:
	heat = maxf(heat - COOLING * delta, 0.0)
	_pause = maxf(_pause - delta, 0.0)
	_day_timer -= delta
	if _day_timer <= 0.0:
		_day_timer = 2.0
		_fill_buildings()
		_bring_closer()
		if manager.alive_count < wanted():
			spawn_ambient(1)
	_pack_timer -= delta
	if _pack_timer <= 0.0:
		var night := clock.is_night
		_pack_timer = config.pack_interval * randf_range(0.8, 1.4) * (0.45 if night else 1.0)
		if Shelter.around(get_tree(), manager.player.global_position) == null:
			prowl(config.pack_size + int(night) * 2 + strength() / 4)


## A pack on its way to about where somebody is. It hears and sees like all the others.
func prowl(count: int, off := 16.0) -> void:
	var who := Party.random(get_tree())
	var goal := who.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * off
	for z in send(roundi(count * crowd()), strength(), config.health_multiplier(strength()) * toughness(), false):
		z.hear(Ground.nearest(manager.nav_map, goal))
		z.searches = ZombieAwareness.LOOKS + 2


## Every loud thing people do adds up. A shot is worth half a pack.
func _on_noise(_at: Vector3, radius: float, source: Node) -> void:
	if phase != Phase.RESTING or radius <= QUIET or source is Zombie:
		return
	heat += (radius - QUIET) * LOUDNESS * (0.35 if radius < 20.0 else 1.0)
	heat = minf(heat, 100.0)
	if heat >= 100.0 and _pause <= 0.0:
		heat = 15.0
		_pause = PACK_PAUSE
		prowl(config.pack_size + 3 + strength() / 3, 5.0)
		Events.pack_called.emit()


func _on_day(_day: int) -> void:
	_looked_in.clear()
	_fill_buildings()
	wave += 1                      # a night survived
	GameState.wave = wave
	Events.wave_cleared.emit(wave)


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
	var z := _spawn_at(from, wave)
	if z == null:
		return
	_members[z] = true
	if not z.died.is_connected(_on_member_gone):      # it may have left an earlier horde without dying
		z.died.connect(_on_member_gone, CONNECT_ONE_SHOT)
	_to_spawn -= 1
	if _to_spawn <= 0:
		phase = Phase.CLEARING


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
	send(count, strength(), config.health_multiplier(strength()) * toughness())


## A group that sets out for the player from somewhere out of sight.
func send(count: int, strength: int, health := 1.0, hunting := true) -> Array[Zombie]:
	return _crowd(SpawnScout.entries(manager.player, 1)[0], count, strength, health, hunting)


func _crowd(from: Vector3, count: int, strength: int, health: float, hunting := true) -> Array[Zombie]:
	var out: Array[Zombie] = []
	for i in count:
		if manager.alive_count > manager.pool_size - RESERVE or clock and manager.alive_count >= config.most_at_once:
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
	_rest(config.rest_time)


func save_state() -> Dictionary:
	return {"wave": wave}


func load_state(s: Dictionary) -> void:
	wave = s.wave
	GameState.wave = wave
