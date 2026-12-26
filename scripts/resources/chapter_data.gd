## One step of the campaign: where to go, what to do there, and what is said about it on the radio.
## Written by tools/story/campaign.py.
class_name ChapterData
extends Resource

enum Kind {
	READ,      ## find and read a page
	TAKE,      ## something to pick up at the place, with a page beside it
	HOLD,      ## start something loud and stay close while it runs
	LEAVE,     ## get on the train
	MAKE,      ## craft one of a few things
	QUIET,     ## kill some of them from behind
	GATE,      ## open the way into the next sector
	REST,      ## sleep in a shelter
	CHOICE,    ## say one thing or the other
	FAREWELL,  ## Nora
}

const FOLDER := "res://resources/story/chapters/"
const ORDER: Array[String] = ["wake", "edge", "yard", "school", "gate_1", "clinic", "fuses", "gate_2", "strip", "power", "police", "pharmacy", "gate_4",
		"motel", "rest", "gate_5", "home", "tell", "gate_6", "fort", "gate_7", "mill", "gate_8", "nora", "engine", "out"]

@export var id: StringName
@export var title := ""
@export var hint := ""                    ## what to do, one short line
@export var kind := Kind.READ
@export var place := ""                   ## group of the marker to go to, or "gate:<number>"
@export var label := ""                   ## name of the place on the compass
@export var note: NoteData
@export var prompt := ""
@export var prompt_2 := ""                ## for CHOICE
@export var items: Array[StringName] = [] ## for MAKE: any of these
@export var count := 1                    ## for QUIET
@export var sleepers := 0                 ## of the dead standing about at the place
@export var guard := false                ## the Foreman walks his rounds there
@export var opens := 0                    ## up to which sector the town is open afterwards
@export var part := ""                    ## one of the six things the engine needs
@export var hold_seconds := 0.0
@export var hold_hint := ""               ## while it runs
@export var left_hint := ""               ## and when everybody has walked off
@export var hold_calls: Array[String] = []     ## said along the way
@export var calls: Array[String] = []          ## said on the radio when it begins
@export var done_calls: Array[String] = []     ## and once it is done
@export var told_calls: Array[String] = []     ## the same if she knows the truth
@export var told_done: Array[String] = []
@export var told_hint := ""
@export var caller := ""                  ## who speaks, if it isn't Nora on the radio
@export var answers := false              ## the players have something to say to it
@export var summary := ""                 ## what the journal says afterwards
@export var xp := 200
@export var reward := {}                  ## item id -> amount


static func all() -> Array[ChapterData]:
	var list: Array[ChapterData] = []
	for id in ORDER:
		list.append(load(FOLDER + id + ".tres"))
	return list
