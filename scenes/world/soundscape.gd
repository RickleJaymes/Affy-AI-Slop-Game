## The world's continuous sound: wind, birds by day, crickets by night, and the music: one song, all the
## time. It doesn't care what happens, so it gives nothing away.
class_name Soundscape
extends Node

const SONG := preload("res://assets/audio/music/town_loop.mp3")
const SONG_VOLUME := 0.34
const NIGHT_FALLS := preload("res://assets/audio/generated/night_falls.wav")
const DAWN_BREAKS := preload("res://assets/audio/generated/dawn_breaks.wav")
const SILENT := -60.0
const DANGER_RANGE := 38.0
const FULL_DANGER := 5.0        ## this many hunters close by = as bad as it gets

## 0 calm .. 1 overrun. Smoothed; read by tests.
var intensity := 0.0
var indoors := false

var _player: Player
var _manager: ZombieManager
var _clock: DayNight
var _wind: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _music: AudioStreamPlayer
var _target := 0.0
var _shelter := 0.0
var _room := 1.0                 # how much of the music is left while a song from a jukebox plays
var _room_target := 1.0
var _timer := 0.0


func _ready() -> void:
	_wind = _loop(preload("res://assets/audio/loops/wind.ogg"), AudioManager.AMBIENCE)
	_birds = _loop(preload("res://assets/audio/loops/birds.ogg"), AudioManager.AMBIENCE)
	_crickets = _loop(preload("res://assets/audio/loops/crickets.ogg"), AudioManager.AMBIENCE)
	_music = _song(SONG)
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
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.3
		_target = _measure_danger()
		indoors = _has_roof()
		_room_target = 0.0 if Jukebox.is_on(get_tree()) else 1.0
	# Danger builds quickly and fades slowly.
	intensity = move_toward(intensity, _target, delta * (0.35 if _target > intensity else 0.07))
	_shelter = move_toward(_shelter, 1.0 if indoors else 0.0, delta * 2.5)
	_room = move_toward(_room, _room_target, delta * 0.8)
	_mix_ambience()
	_music.volume_db = _db(SONG_VOLUME * _room)
	_music.stream_paused = _music.volume_db <= SILENT          # goes on where it left off, after a jukebox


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


static func _db(volume: float) -> float:
	return maxf(linear_to_db(maxf(volume, 0.0001)), SILENT)
