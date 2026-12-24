## Fetches recordings in the background, one after the other, and keeps them. The first time a file is
## read the disk can take a quarter of a second, which would stop the game while somebody speaks.
class_name VoiceShelf
extends Node

var _wanted: Array[String] = []
var _coming := ""
var _kept := {}                    # path -> recording


func _ready() -> void:
	for file in ResourceLoader.list_directory(Radio.VOICES.get_base_dir()):
		want(Radio.VOICES.get_base_dir().path_join(file))


## Leaving while one is on its way: it has to arrive first.
func _exit_tree() -> void:
	if _coming != "":
		ResourceLoader.load_threaded_get(_coming)
		_coming = ""


## Everything this person may say.
func fetch(words: VoiceSet) -> void:
	if words == null:
		return
	for part: Dictionary in [words.lines, words.after, words.replies]:
		for said: Variant in part.values():
			for line: String in (said if said is Array else [said]):
				want(VoiceSet.path_of(words.id, line))


func want(path: String) -> void:
	if not _kept.has(path):
		_kept[path] = null
		_wanted.append(path)


func is_done() -> bool:
	return _coming == "" and _wanted.is_empty()


func _process(_delta: float) -> void:
	if _coming != "":
		if ResourceLoader.load_threaded_get_status(_coming) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_kept[_coming] = ResourceLoader.load_threaded_get(_coming)
		_coming = ""
	while _coming == "" and not _wanted.is_empty():
		var next: String = _wanted.pop_front()
		if ResourceLoader.exists(next) and ResourceLoader.load_threaded_request(next) == OK:
			_coming = next
