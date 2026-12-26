## Everything that is said while the game goes on, one line after the other: Nora on the hand radio,
## Walt's tapes, and what the player has to say to it. Waits its turn when more is said at once.
class_name Radio
extends Node

const WHO := "Nora  (radio)"
const VOICES := "res://assets/audio/radio/%s.ogg"
const CLICK := preload("res://assets/audio/generated/radio.wav")
const PEN := preload("res://assets/audio/generated/marker.wav")
const GAP := 0.5

var said := 0

var _queue: Array[Array] = []        # [who, line, recording or null]
var _busy := 0.0
var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	_voice.bus = AudioManager.EFFECTS
	_voice.volume_db = -2.0
	add_child(_voice)
	Events.player_died.connect(hush)


## `name` + "_<number>" are the recordings that go with these lines.
func say(name: String, lines: Array[String], after := 0.0, who := "") -> void:
	for i in lines.size():
		say_one(name, lines, i, after, who)


func say_one(name: String, lines: Array[String], index: int, after := 0.0, who := "") -> void:
	if index >= 0 and index < lines.size() and lines[index] != "":
		var path := VOICES % ("%s_%d" % [name, index])
		add(who if who != "" else WHO, lines[index], load(path) if ResourceLoader.exists(path) else null, after)


## Any line by anybody.
func add(who: String, line: String, recording: AudioStream, after := 0.0) -> void:
	if _queue.is_empty():
		_busy = maxf(_busy, after)
	_queue.append([who, line, recording])


## The player says something, in the voice of whoever they play. BD writes it down.
func add_player(role: PlayerRole, line: String, after := 0.0) -> void:
	if role.data and line != "":
		add(role.data.display_name, line, role.data.looks.words.clip(line), after)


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
	if next[0] == WHO:
		AudioManager.play_2d(CLICK, -16.0)
	elif next[2] == null:
		AudioManager.play_2d(PEN, -12.0, 0.1)
	if next[2]:
		_voice.stream = next[2]
		_voice.play()
		length = maxf(_voice.stream.get_length(), 1.0)
	_busy = length + GAP
	said += 1
	Events.spoken.emit(next[0], next[1], length + 0.4)
