## Everything somebody has to say, besides the line they are known for (that one is in NpcData).
## Spoken versions are made by tools/art/lines.py; the name of the file follows from the words, so a
## line that is changed gets a new recording. (No PackedStringArray in data files: the export empties them.)
class_name VoiceSet
extends Resource

const CLIPS := "res://assets/audio/lines/%s_%s.ogg"

@export var id: StringName
## Occasion -> lines. See Banter for the ones said while playing; "talk" and "hail" are for the one in town.
@export var lines := {}
@export var after := {}                   ## finished chapter -> what the one in town says about it
@export var replies := {}                 ## chapter -> what the player answers on the radio


func pick(occasion: StringName) -> String:
	var list: Array = lines.get(occasion, [])
	return list.pick_random() if not list.is_empty() else ""


## The recording of a line, or null if there is none (BD never has one).
func clip(line: String) -> AudioStream:
	return recording(id, line)


static func path_of(who: StringName, line: String) -> String:
	return CLIPS % [who, line.md5_text().left(8)]


static func recording(who: StringName, line: String) -> AudioStream:
	var path := path_of(who, line)
	return load(path) if ResourceLoader.exists(path) else null
