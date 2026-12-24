## A page lying around in town: a letter, a log, a list, or one of June's tapes. Kept in the journal once found.
class_name NoteData
extends Resource

const FOLDER := "res://resources/story/notes/"
const ORDER: Array[String] = ["clinic", "police", "pharmacy", "school", "mill",
		"train", "fort", "dispatch",
		"tape_1", "tape_2", "tape_3", "tape_4", "tape_5", "tape_6",
		"taco", "grocery", "hardware", "guns", "bar", "gas", "freight", "chapel", "motel", "cell", "sports",
		"plane", "highway", "lodge", "barn", "trailers", "cafe", "bbq", "fair", "drive_in"]

@export var id: StringName
@export var title := ""
@export var place := ""                   ## where it was found, shown under the title
@export_multiline var text := ""
@export var story := false                ## part of the main story
@export var tape := false                 ## spoken by June; every paragraph is one recording
@export var needs: StringName             ## not there before this chapter is done
@export var paper := Color(0.84, 0.8, 0.7)



## The group of the map marker it lies at.
func place_group() -> String:
	return ("story_" if story else "note_") + id


func spoken_lines() -> Array[String]:
	var list: Array[String] = []
	list.assign(text.split("\n\n"))
	return list


static func all() -> Array[NoteData]:
	var list: Array[NoteData] = []
	for id in ORDER:
		list.append(load(FOLDER + id + ".tres"))
	return list
