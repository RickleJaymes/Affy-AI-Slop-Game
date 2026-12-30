## Mixer buses with their volume settings and pooled one-shot sounds, by file name.
extends Node

const EFFECTS := &"Effects"
const AMBIENCE := &"Ambience"
const MUSIC := &"Music"
const VOLUMES := {"volume_master": &"Master", "volume_effects": EFFECTS, "volume_ambience": AMBIENCE, "volume_music": MUSIC}

var _streams := {}
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _next_3d := 0
var _next_2d := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in [EFFECTS, AMBIENCE, MUSIC]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.get_bus_index(bus), &"Master")
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	for key: String in VOLUMES:
		_set_volume(key, Settings.get_value(key))
	Settings.changed.connect(_set_volume)
	for i in 32:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.bus = EFFECTS
		p.attenuation_filter_cutoff_hz = 4500.0
		p.attenuation_filter_db = -26.0
		add_child(p)
		_pool_3d.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = EFFECTS
		add_child(p)
		_pool_2d.append(p)


## Waits for a mix in progress. Godot 4.8 frees replaced volume data a frame later even if the audio
## thread is still reading it (AudioServer::update), which is a rare crash; this closes the gap.
func _process(_delta: float) -> void:
	AudioServer.lock()
	AudioServer.unlock()


func _set_volume(key: String, value: Variant) -> void:
	if VOLUMES.has(key):
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(VOLUMES[key]), pow(value, 1.6))


func stream(name: String) -> AudioStream:
	if not _streams.has(name):
		var path := "res://assets/audio/%s.wav" % name
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
		if _streams[name] == null:
			push_error("No sound " + name)
	return _streams[name]


## A sound in the world. `far` = how loud it stays with distance (metres at full volume).
func at(name: String, place: Vector3, volume := 0.0, far := 5.0, pitch := 1.0, jitter := 0.07) -> void:
	var p := _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _pool_3d.size()
	p.stream = stream(name)
	p.global_position = place
	p.volume_db = volume
	p.unit_size = far
	p.max_distance = far * 14.0
	p.pitch_scale = maxf(pitch + randf_range(-jitter, jitter), 0.05)
	p.play()


func ui(name: String, volume := 0.0, pitch := 1.0) -> void:
	var p := _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % _pool_2d.size()
	p.stream = stream(name)
	p.volume_db = volume
	p.pitch_scale = pitch
	p.play()


## A loop that belongs to a node and ends with it.
func loop(name: String, into: Node, volume := 0.0, bus := AMBIENCE, far := 0.0) -> Node:
	var path := "res://assets/loops/" + name
	var s: AudioStream = load(path + (".mp3" if ResourceLoader.exists(path + ".mp3") else ".ogg"))
	s.set("loop", true)
	var p: Node = AudioStreamPlayer3D.new() if far > 0.0 else AudioStreamPlayer.new()
	p.set("stream", s)
	p.set("volume_db", volume)
	p.set("bus", bus)
	if far > 0.0:
		p.set("unit_size", far)
		p.set("max_distance", far * 9.0)
	into.add_child(p)
	p.call("play", randf() * maxf(s.get_length() - 1.0, 0.0))
	return p


## Called before quitting so no playback outlives its stream.
func stop_all() -> void:
	for p: Node in _pool_3d + _pool_2d:
		p.call("stop")
		p.set("stream", null)
