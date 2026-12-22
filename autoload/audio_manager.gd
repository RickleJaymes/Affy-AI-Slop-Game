## Pooled one-shot sound playback. Music layers and buses arrive in M6/M7.
extends Node

const POOL_3D := 32
const POOL_2D := 8

var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _next_3d := 0
var _next_2d := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_polyphony = 1
		add_child(p)
		_pool_3d.append(p)
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool_2d.append(p)


## Plays a positional sound. `unit_size` controls how far it stays loud.
func play_3d(stream: AudioStream, position: Vector3, volume_db := 0.0, pitch_jitter := 0.06,
		unit_size := 8.0, max_distance := 120.0, pitch := 1.0) -> void:
	if stream == null:
		return
	var p := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % POOL_3D
	p.stream = stream
	p.global_position = position
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.max_distance = max_distance
	p.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## Plays a non-positional sound (UI, the player's own weapon, hit markers).
func play_2d(stream: AudioStream, volume_db := 0.0, pitch_jitter := 0.0) -> void:
	if stream == null:
		return
	var p := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % POOL_2D
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## Stops every pooled sound. Called before quitting so no playback outlives its stream.
func stop_all() -> void:
	for p in _pool_3d:
		p.stop()
		p.stream = null
	for p in _pool_2d:
		p.stop()
		p.stream = null
