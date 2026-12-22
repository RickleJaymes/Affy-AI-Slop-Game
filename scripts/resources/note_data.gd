## A page lying around in town: a letter, a log, a list. Kept in the journal once read.
class_name NoteData
extends Resource

const FOLDER := "res://resources/story/notes/"
const ORDER: Array[String] = ["clinic", "police", "pharmacy", "school", "mill",
		"taco", "grocery", "hardware", "guns", "bar", "gas", "freight", "chapel", "motel", "cell", "sports"]

@export var id: StringName
@export var title := ""
@export var place := ""                   ## where it was found, shown under the title
@export_multiline var text := ""
@export var story := false                ## part of the main story
@export var paper := Color(0.84, 0.8, 0.7)


static func all() -> Array[NoteData]:
	var list: Array[NoteData] = []
	for id in ORDER:
		list.append(load(FOLDER + id + ".tres"))
	return list
