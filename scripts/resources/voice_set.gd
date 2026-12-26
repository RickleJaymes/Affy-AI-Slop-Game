## Everything somebody has to say, besides the line they are known for (that one is in NpcData).
## Spoken versions are made by tools/art/lines.py; the name of the file follows from the words, so a
## line that is changed gets a new recording. (No PackedStringArray in data files: the export empties them.)
class_name VoiceSet
extends Resource

const CLIPS := "res://assets/audio/lines/%s_%s.ogg"

@export var id: StringName
## Occasion -> lines. See Banter for the ones said while playing.
@export var lines := {}
@export var replies := {}                 ## chapter -> what they make of it


func pick(occasion: StringName) -> String:
	var list: Array = lines.get(occasion, [])
	return list.pick_random() if not list.is_empty() else ""


## The recording of a line, or null if there is none (BD never has one) or nobody wants to hear any.
func clip(line: String) -> AudioStream:
	return recording(id, line) if Settings.get_value("voices") else null


static func path_of(who: StringName, line: String) -> String:
	return CLIPS % [who, line.md5_text().left(8)]


static func recording(who: StringName, line: String) -> AudioStream:
	var path := path_of(who, line)
	return load(path) if ResourceLoader.exists(path) else null
