## Decides how many of the dead there are, and where. In the town they are few and each one is trouble; who they
## are and where they stand is up to Residents. Noise brings those that hear it, and after a lot of it a small
## group from further away (see `heat`). Without a day/night clock, on the test range, there are plain waves
## instead. All numbers come from a WaveConfig resource.
class_name WaveSpawner
extends Node

enum Phase { STOPPED, RESTING, SPAWNING, CLEARING, SIEGE }

const LONER_DISTANCE := 40.0
const PACK_PAUSE := 75.0         ## seconds after a group before noise brings the next one
const LOUDNESS := 0.5             ## heat for each metre that a noise carries...
const QUIET := 12.0               ## ...beyond these
const COOLING := 1.1              ## heat lost each second
const RESERVE := 14               ## pool kept free for the story and side jobs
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

## How much noise there has been lately. At 100 a group comes to see.
var heat := 0.0
var residents: Residents
var _pause := 0.0

var _to_spawn := 0
var _look_timer := 0.0
var _skip := 0.0
var _siege_alive := 8
var _members := {}                    # living zombies of the current wave
var _entry_points: Array[Vector3] = []


func _ready() -> void:
	if autostart and not Net.guest:
		_begin.call_deferred()


func _begin() -> void:
	if clock and residents == null:
		residents = Residents.new(self)
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	if clock == null:
		spawn_ambient(config.ambient_count)
		_rest(config.first_wave_delay)
		return
	Events.day_started.connect(_on_day)
	Events.noise_emitted.connect(_on_noise)
	phase = Phase.RESTING
	residents.update(0.0, false)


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
				timer = 4.0
				if manager.alive_count < _siege_alive:
					_entry_points = SpawnScout.entries(manager.player, 3)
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
	return 1.0 + 0.3 * (Net.headcount() - 1)


func size_of(number: int) -> int:
	return roundi(config.count_for(number) * crowd())


## How many of a wave may be up at the same time.
func room() -> int:
	return mini(roundi(config.alive_cap(wave) * crowd()), config.most_at_once)


## How far the players have come, 1 to 9: what kinds there are, how many, and how much they stand.
func strength() -> int:
	return Sectors.of(manager.player.global_position) if clock else maxi(wave, 1)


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


## The test range: a few that stand around from the start.
func spawn_ambient(count: int) -> void:
	for attempt in count * 60:
		if count <= 0:
			return
		var p := NavigationServer3D.map_get_random_point(manager.nav_map, 1, true)
		if p.y < 0.5 and p.distance_to(manager.player.global_position) > LONER_DISTANCE:
			manager.spawn(config.pick(1), p)
			count -= 1


## One of the dead of the town, as tough as they are this far in.
func raise(data: ZombieData, at: Vector3, hunting := false) -> Zombie:
	return manager.spawn(data, at, hunting, config.health_multiplier(strength()) * toughness())


func _roam(delta: float) -> void:
	heat = maxf(heat - COOLING * delta, 0.0)
	_pause = maxf(_pause - delta, 0.0)
	_look_timer -= delta
	if _look_timer <= 0.0 and residents:
		_look_timer = 1.0
		residents.update(1.0)


## A few on their way to about where somebody is. They hear and see like all the others.
func prowl(count: int, off := 16.0) -> void:
	var who := Party.random(get_tree())
	var goal := who.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * off
	for z in send(roundi(count * crowd()), strength(), config.health_multiplier(strength()) * toughness(), false):
		z.hear(Ground.nearest(manager.nav_map, goal))
		z.searches = ZombieAwareness.LOOKS + 1


## Every loud thing people do adds up. Three shots are worth a group.
func _on_noise(_at: Vector3, radius: float, source: Node) -> void:
	if phase != Phase.RESTING or radius <= QUIET or source is Zombie:
		return
	heat += (radius - QUIET) * LOUDNESS * (0.35 if radius < 20.0 else 1.0)
	heat = minf(heat, 100.0)
	if heat >= 100.0 and _pause <= 0.0:
		heat = 15.0
		_pause = PACK_PAUSE
		prowl(config.pack_size + strength() / 4, 5.0)
		Events.pack_called.emit()


func _on_day(_day: int) -> void:
	wave += 1                      # a night survived
	GameState.wave = wave
	if residents:
		residents.morning()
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
		_crowd(from, 2, maxi(wave, 2), config.health_multiplier(maxi(wave, 1)) * toughness())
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
	return {"wave": wave, "residents": residents.save_state() if residents else {}}


func load_state(s: Dictionary) -> void:
	wave = s.wave
	GameState.wave = wave
	if clock:
		if residents == null:
			residents = Residents.new(self)
		residents.load_state(s.get("residents", {}))
