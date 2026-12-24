## One step of the story: where to go, what to do there, and what the radio says about it.
class_name ChapterData
extends Resource

enum Kind {
	READ,      ## find and read a page
	BOSS,      ## put the Foreman down
	TAKE,      ## something to pick up at the place, with a page beside it
	HOLD,      ## start something and stay close while it runs
	LEAVE,     ## get out of town
}

const FOLDER := "res://resources/story/chapters/"
const ORDER: Array[String] = ["message", "shift", "grove", "children", "train", "fort", "foreman", "case", "valve", "dispatch", "wren", "out"]

@export var id: StringName
@export var title := ""
@export var hint := ""                    ## what to do, one short line
@export var kind := Kind.READ
@export var place := ""                   ## group of the marker to go to
@export var label := ""                   ## name of the place on the compass
@export var note: NoteData
@export var prompt := ""                  ## for TAKE and HOLD
@export var hold_seconds := 0.0
@export var hold_hint := ""               ## while it runs
@export var left_hint := ""               ## and when the player has walked off
@export var hold_calls: Array[String] = []     ## said along the way
@export var calls: Array[String] = []          ## said on the radio when it begins
@export var done_calls: Array[String] = []     ## and once it is done
@export var answer_first := false         ## the player answers when it begins instead of when it is done
@export var summary := ""                 ## what the journal says afterwards
@export var xp := 200
@export var reward := {}                  ## item id -> amount


static func all() -> Array[ChapterData]:
	var list: Array[ChapterData] = []
	for id in ORDER:
		list.append(load(FOLDER + id + ".tres"))
	return list
