## Everything that is said while the game goes on, one text box after the other: the blank one, Big Moist,
## and what the players have to say to it. Waits its turn when more is said at once.
class_name Radio
extends Node

const WHO := "???"                    ## the blank one
const BLIP := preload("res://assets/audio/generated/radio.wav")
const PEN := preload("res://assets/audio/generated/marker.wav")
const GAP := 0.45

var said := 0

var _queue: Array[Array] = []        # [who, line, recording or null]
var _busy := 0.0
var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	_voice.bus = AudioManager.EFFECTS
	_voice.volume_db = -2.0
	add_child(_voice)
	Events.player_died.connect(hush)


func say(lines: Array[String], after := 0.0, who := "") -> void:
	for line in lines:
		add(who if who != "" else WHO, line, null, after)


## Any line by anybody. `recording` is only heard by those who want voices (see Settings).
func add(who: String, line: String, recording: AudioStream = null, after := 0.0) -> void:
	if line == "":
		return
	if _queue.is_empty():
		_busy = maxf(_busy, after)
	_queue.append([who, line, recording])


## The player says something, or somebody they are with. BD writes it down.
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
	var length: float = 1.7 + next[1].length() * 0.058
	if next[0] == WHO:
		AudioManager.play_2d(BLIP, -18.0, 0.02)
	else:
		AudioManager.play_2d(PEN, -15.0, 0.1)
	if next[2] and Settings.get_value("voices"):
		_voice.stream = next[2]
		_voice.play()
		length = maxf(_voice.stream.get_length(), 1.0)
	_busy = length + GAP
	said += 1
	Events.spoken.emit(next[0], next[1], length + 0.4)
