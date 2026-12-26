## A page lying around in town: a letter, a log, a list, or one of Walt's tapes. Kept in the journal once found.
class_name NoteData
extends Resource

const FOLDER := "res://resources/story/notes/"
const ORDER: Array[String] = ["shelter_1", "shelter_2", "shelter_3", "shelter_4", "shelter_5", "shelter_6", "shelter_7", "shelter_8", "shelter_9",
		"school", "clinic", "dispatch", "strip", "police", "pharmacy", "motel", "home", "fort", "mill", "tape_5", "tape_4", "tape_2", "tape_1",
		"trailers", "fair", "drive_in", "highway", "barn", "plane", "grocery", "hardware", "gas", "guns", "bar", "chapel", "cell", "taco", "cafe", "bbq", "sports", "freight", "lodge"]

@export var id: StringName
@export var title := ""
@export var place := ""                   ## where it was found, shown under the title
@export_multiline var text := ""
@export var story := false                ## part of the main story
@export var tape := false                 ## spoken by Walt; every paragraph is one recording
@export var group := ""                   ## marker it lies at, if it isn't the usual one
@export var paper := Color(0.84, 0.8, 0.7)


## The group of the map marker it lies at.
func place_group() -> String:
	return group if group != "" else ("story_" if story else "note_") + id


func spoken_lines() -> Array[String]:
	var list: Array[String] = []
	list.assign(text.split("\n\n"))
	return list


static func all() -> Array[NoteData]:
	var list: Array[NoteData] = []
	for id in ORDER:
		list.append(load(FOLDER + id + ".tres"))
	return list
