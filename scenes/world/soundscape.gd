## The world's continuous sound: wind, birds by day, crickets by night, and the music: one song all the
## time, and another one that takes over while there is a fight or a horde on the way.
class_name Soundscape
extends Node

const CALM := preload("res://assets/audio/music/dusk_walk.mp3")
const FIGHT := preload("res://assets/audio/music/black_basement.mp3")
const CALM_VOLUME := 0.34
const FIGHT_VOLUME := 0.58
const FADE_IN := 1.4             ## seconds until the fight's song has taken over
const FADE_OUT := 4.0
const LINGER := 9.0              ## a fight isn't over the moment the last one falls
const FRESH_AFTER := 40.0        ## a song that was away longer than this starts from the top
const BRAWL := 0.52              ## danger that counts as a fight: more than one of them close by (or any that hits or gets hit)
const NIGHT_FALLS := preload("res://assets/audio/generated/night_falls.wav")
const DAWN_BREAKS := preload("res://assets/audio/generated/dawn_breaks.wav")
const SILENT := -60.0
const DANGER_RANGE := 38.0
const FULL_DANGER := 5.0        ## this many hunters close by = as bad as it gets

## 0 calm .. 1 overrun. Smoothed; read by tests.
var intensity := 0.0
var indoors := false
## The fight's song is on.
var fighting := false

var _player: Player
var _manager: ZombieManager
var _clock: DayNight
var _wind: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _spawner: WaveSpawner
var _calm: AudioStreamPlayer
var _fight: AudioStreamPlayer
var _swap := 0.0                 # 0 = calm song .. 1 = fight song
var _linger := 0.0
var _away := INF                 # how long the fight's song has been silent
var _struck := 0.0               # somebody was hit a moment ago, by the player or the other way round
var _target := 0.0
var _shelter := 0.0
var _room := 1.0                 # how much of the music is left while a song from a jukebox plays
var _room_target := 1.0
var _timer := 0.0


func _ready() -> void:
	_wind = _loop(preload("res://assets/audio/loops/wind.ogg"), AudioManager.AMBIENCE)
	_birds = _loop(preload("res://assets/audio/loops/birds.ogg"), AudioManager.AMBIENCE)
	_crickets = _loop(preload("res://assets/audio/loops/crickets.ogg"), AudioManager.AMBIENCE)
	_calm = _song(CALM)
	_fight = _song(FIGHT)
	Events.hit_confirmed.connect(func(_at: Vector3, _damage: float, _head: bool, _killed: bool) -> void: _struck = 1.5)
	Events.player_damaged.connect(func(_info: DamageInfo) -> void: _struck = 1.5)
	Events.night_started.connect(func(_day: int) -> void: AudioManager.play_2d(NIGHT_FALLS, -5.0))
	Events.day_started.connect(func(_day: int) -> void: AudioManager.play_2d(DAWN_BREAKS, -8.0))


func _loop(stream: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = SILENT
	p.add_to_group(&"long_sound")
	add_child(p)
	p.play()
	return p


func _song(stream: AudioStreamMP3) -> AudioStreamPlayer:
	stream.loop = true
	return _loop(stream, AudioManager.MUSIC)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.3
		_target = _measure_danger()
		indoors = _has_roof()
		_watch_fight()
		_room_target = 0.0 if Jukebox.is_on(get_tree()) else 1.0
	# Danger builds quickly and fades slowly.
	intensity = move_toward(intensity, _target, delta * (0.35 if _target > intensity else 0.07))
	_shelter = move_toward(_shelter, 1.0 if indoors else 0.0, delta * 2.5)
	_room = move_toward(_room, _room_target, delta * 0.8)
	_mix_ambience()
	_struck = maxf(_struck - delta, 0.0)
	_linger = maxf(_linger - delta, 0.0)
	_mix_music(delta)


## Combat, or a horde out there.
func _watch_fight() -> void:
	var horde := _spawner != null and _spawner.phase in [WaveSpawner.Phase.SPAWNING, WaveSpawner.Phase.CLEARING, WaveSpawner.Phase.SIEGE]
	if GameState.running and (horde or _target >= BRAWL or (_struck > 0.0 and _target > 0.0)):
		_linger = LINGER
	fighting = _linger > 0.0


func _measure_danger() -> float:
	if not GameState.running:
		return 0.0
	var hunters := 0.0
	for z in _manager.alive_zombies():
		if z.state_id in [&"chase", &"brace", &"attack", &"break", &"grapple"]:
			var d := z.global_position.distance_to(_player.global_position)
			hunters += clampf(1.3 - d / DANGER_RANGE, 0.0, 1.0)
	var danger := sqrt(minf(hunters / FULL_DANGER, 1.0))
	if hunters > 0.0 and _player.health.health < _player.health.max_health * 0.3:
		danger += 0.15
	return minf(danger, 1.0)


func _has_roof() -> bool:
	var from := _player.global_position + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 9.0, Layers.WORLD)
	return not _player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _mix_ambience() -> void:
	var dark := _clock.darkness if _clock else 0.0
	var hush := 1.0 - intensity * 0.6            # nature goes quiet around a horde
	_wind.volume_db = _db(0.75 + dark * 0.15 - _shelter * 0.35)
	_birds.volume_db = _db(clampf(1.0 - dark * 2.2, 0.0, 1.0) * hush * (1.0 - _shelter * 0.4))
	_crickets.volume_db = _db(clampf(dark * 1.6 - 0.5, 0.0, 1.0) * hush * (1.0 - _shelter * 0.4))
	AudioManager.set_ambience_cutoff(lerpf(20000.0, 1100.0, sqrt(_shelter)))


func _mix_music(delta: float) -> void:
	if fighting and _swap == 0.0 and _away > FRESH_AFTER:
		_fight.play()
	_swap = move_toward(_swap, 1.0 if fighting else 0.0, delta / (FADE_IN if fighting else FADE_OUT))
	_away = 0.0 if _swap > 0.0 else _away + delta
	_calm.volume_db = _db(CALM_VOLUME * cos(_swap * PI * 0.5) * _room)
	_fight.volume_db = _db(FIGHT_VOLUME * sin(_swap * PI * 0.5) * _room)
	# Neither goes on unheard: each picks up where it left off.
	_calm.stream_paused = _calm.volume_db <= SILENT
	_fight.stream_paused = _fight.volume_db <= SILENT


static func _db(volume: float) -> float:
	return maxf(linear_to_db(maxf(volume, 0.0001)), SILENT)
