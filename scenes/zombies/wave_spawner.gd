## Runs the horde: rest → spawn a wave from a few directions → wait until it is dead → repeat.
## All numbers come from a WaveConfig resource.
class_name WaveSpawner
extends Node

enum Phase { STOPPED, RESTING, SPAWNING, CLEARING }

const MIN_SPAWN_DISTANCE := 30.0

@export var config: WaveConfig
@export var manager: ZombieManager
@export var autostart := true

var wave := 0
var phase := Phase.STOPPED
var timer := 0.0

var _to_spawn := 0
var _members := {}                    # living zombies of the current wave
var _entry_points: Array[Vector3] = []


func _ready() -> void:
	if autostart:
		_begin.call_deferred()


func _begin() -> void:
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	spawn_ambient(config.ambient_count)
	_rest(config.first_wave_delay)


func _physics_process(delta: float) -> void:
	match phase:
		Phase.RESTING:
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


func remaining() -> int:
	return _to_spawn + _members.size()


func stop() -> void:
	phase = Phase.STOPPED


func start_wave(number: int) -> void:
	wave = number
	GameState.wave = wave
	_to_spawn = config.count_for(wave)
	_members.clear()
	_entry_points = _choose_entry_points(mini(2 + wave / 3, 5))
	phase = Phase.SPAWNING
	timer = 0.0
	Events.wave_started.emit(wave, _to_spawn)


## Idle wanderers scattered over the map, away from the player.
func spawn_ambient(count: int) -> void:
	var tries := count * 12
	while count > 0 and tries > 0:
		tries -= 1
		var p := NavigationServer3D.map_get_random_point(manager.nav_map, 1, true)
		if p.y > 0.5 or p.distance_to(manager.player.global_position) < MIN_SPAWN_DISTANCE:
			continue   # skip rooftops, crate tops and spots too close
		manager.spawn(config.pick(1), p)
		count -= 1


func _rest(seconds: float) -> void:
	phase = Phase.RESTING
	timer = seconds
	Events.wave_incoming.emit(wave + 1, seconds)


func _spawn_next() -> void:
	timer = config.interval_for(wave)
	if manager.alive_count >= config.max_alive:
		return
	var base: Vector3 = _entry_points.pick_random()
	var jitter := Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	var z := manager.spawn(config.pick(wave), base + jitter, true, config.health_multiplier(wave))
	if z == null:
		return
	_members[z] = true
	z.died.connect(_on_member_gone, CONNECT_ONE_SHOT)
	_to_spawn -= 1
	if _to_spawn <= 0:
		phase = Phase.CLEARING


func _on_member_gone(z: Zombie) -> void:
	_members.erase(z)


func _finish_wave() -> void:
	Events.wave_cleared.emit(wave)
	for ammo_type: StringName in config.ammo_reward:
		manager.player.weapons.add_ammo(ammo_type, config.ammo_reward[ammo_type])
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
