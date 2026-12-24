## Mixer buses with their volume settings, and pooled one-shot sound playback.
## Long-running sound (ambience, music) lives in scenes/world/soundscape.gd.
extends Node

const EFFECTS := &"Effects"
const AMBIENCE := &"Ambience"
const MUSIC := &"Music"
const JUKEBOX := &"Jukebox"       ## goes through Music, and is measured for the lights
## Setting that controls each bus.
const VOLUMES := {"volume_master": &"Master", "volume_effects": EFFECTS, "volume_ambience": AMBIENCE, "volume_music": MUSIC}
const POOL_3D := 40
const POOL_2D := 8

var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _next_3d := 0
var _next_2d := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_polyphony = 1
		p.bus = EFFECTS
		# Far sounds lose their treble as well as their volume.
		p.attenuation_filter_cutoff_hz = 4500.0
		p.attenuation_filter_db = -26.0
		add_child(p)
		_pool_3d.append(p)
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		p.bus = EFFECTS
		add_child(p)
		_pool_2d.append(p)


## Waits for a mix in progress. Godot 4.8 frees replaced volume data a frame later even if the audio
## thread is still reading it (AudioServer::update), which is a rare crash; this closes the gap.
func _process(_delta: float) -> void:
	AudioServer.lock()
	AudioServer.unlock()


func _make_buses() -> void:
	for bus: StringName in [EFFECTS, AMBIENCE, MUSIC]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.get_bus_index(bus), &"Master")
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, JUKEBOX)
	AudioServer.set_bus_send(AudioServer.get_bus_index(JUKEBOX), MUSIC)
	AudioServer.add_bus_effect(AudioServer.get_bus_index(JUKEBOX), AudioEffectSpectrumAnalyzer.new())
	# Walls: opened and closed by the soundscape.
	var walls := AudioEffectLowPassFilter.new()
	walls.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(AMBIENCE), walls)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	for key: String in VOLUMES:
		_set_volume(key, Settings.get_value(key))
	Settings.changed.connect(_set_volume)


func _set_volume(key: String, value: Variant) -> void:
	if VOLUMES.has(key):
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(VOLUMES[key]), pow(value, 1.6))


## What the song on the jukebox sounds like right now.
func jukebox_spectrum() -> AudioEffectSpectrumAnalyzerInstance:
	return AudioServer.get_bus_effect_instance(AudioServer.get_bus_index(JUKEBOX), 0) as AudioEffectSpectrumAnalyzerInstance


## Muffles outdoor sounds. `cutoff` in Hz.
func set_ambience_cutoff(cutoff: float) -> void:
	(AudioServer.get_bus_effect(AudioServer.get_bus_index(AMBIENCE), 0) as AudioEffectLowPassFilter).cutoff_hz = cutoff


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
	if Net.ghost:                      # a friend's own sounds come from where they are
		play_3d(stream, Net.ghost_at, volume_db, pitch_jitter)
		return
	var p := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % POOL_2D
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## Stops every pooled sound. Called before quitting so no playback outlives its stream.
func stop_all() -> void:
	get_tree().call_group(&"long_sound", &"stop")
	for p in _pool_3d:
		p.stop()
		p.stream = null
	for p in _pool_2d:
		p.stop()
		p.stream = null
