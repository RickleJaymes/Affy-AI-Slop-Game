## The hand radio: Wren's lines, one after the other, with a subtitle. Waits its turn when more
## is said at once.
class_name Radio
extends Node

const WHO := "Wren  (radio)"
const VOICES := "res://assets/audio/radio/%s.ogg"
const CLICK := preload("res://assets/audio/generated/radio.wav")
const GAP := 0.5

var said := 0

var _queue: Array[Array] = []        # [clip name, line]
var _busy := 0.0
var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	_voice.bus = AudioManager.EFFECTS
	_voice.volume_db = -2.0
	add_child(_voice)
	Events.player_died.connect(hush)


## `name` + "_<number>" are the recordings that go with these lines.
func say(name: String, lines: PackedStringArray, after := 0.0) -> void:
	if lines.is_empty():
		return
	if _queue.is_empty():
		_busy = maxf(_busy, after)
	for i in lines.size():
		_queue.append(["%s_%d" % [name, i], lines[i]])


func say_one(name: String, lines: PackedStringArray, index: int, after := 0.0) -> void:
	if index >= 0 and index < lines.size() and lines[index] != "":
		if _queue.is_empty():
			_busy = maxf(_busy, after)
		_queue.append(["%s_%d" % [name, index], lines[index]])


func is_talking() -> bool:
	return _busy > 0.0 or not _queue.is_empty()


func hush() -> void:
	_queue.clear()
	_voice.stop()


func _process(delta: float) -> void:
	_busy = maxf(_busy - delta, 0.0)
	if _busy > 0.0 or _queue.is_empty() or not GameState.running:
		return
	var next: Array = _queue.pop_front()
	var length: float = 1.4 + next[1].length() * 0.055
	if not _voice.playing:
		AudioManager.play_2d(CLICK, -16.0)
	var path: String = VOICES % next[0]
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()
		length = maxf(_voice.stream.get_length(), 1.0)
	_busy = length + GAP
	said += 1
	Events.spoken.emit(WHO, next[1], length + 0.4)
