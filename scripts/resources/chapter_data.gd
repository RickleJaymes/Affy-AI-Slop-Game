## One step of the campaign: where to go, what to do there, and what is said about it.
## Written by tools/story/campaign.py.
class_name ChapterData
extends Resource

enum Kind {
	READ,      ## find and read a page
	TAKE,      ## something to pick up at the place, with a page beside it
	HOLD,      ## start something loud and stay close while it runs
	LEAVE,     ## climb over the wall
	MAKE,      ## craft one of a few things
	QUIET,     ## kill some of them from behind
	GATE,      ## open the way into the next sector
	REST,      ## sleep in a shelter
	CHOICE,    ## say one thing or the other
	LOOK,      ## look around: done after a while, or once somebody walks off
	BUILD,     ## carry material to the tower, then hammer while they come
}

const FOLDER := "res://resources/story/chapters/"
const ORDER: Array[String] = ["wake", "crate", "store", "tally", "edge", "drop", "taco", "save", "gate_1", "strip", "up_1", "power", "gate_2", "clinic", "fuses", "up_2",
		"gate_3", "yard", "school", "gate_4", "motel", "rest", "police", "pharmacy", "tell", "up_3", "gate_5", "home", "gate_6", "fort", "gate_7",
		"mill", "gate_8", "ladders", "up_4", "climb", "out"]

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
@export var needs := {}                    ## for BUILD: item id -> amount, from whoever has it
@export var stage := 0                    ## halves of a stage of the tower that stand afterwards
@export var part := ""                    ## one of the six things it takes to get over the wall
@export var hold_seconds := 0.0
@export var hold_hint := ""               ## while it runs
@export var left_hint := ""               ## and when everybody has walked off
@export var hold_calls: Array[String] = []     ## said along the way
@export var calls: Array[String] = []          ## said when it begins
@export var done_calls: Array[String] = []     ## and once it is done
@export var when: StringName              ## a CHOICE; if its first answer was given, what follows counts instead
@export var alt_done: Array[String] = []
@export var alt_reward := {}
@export var loud := 0.0                   ## how far doing it is heard
@export var caller := ""                  ## who speaks, if it isn't the blank one
@export var answers := false              ## the players have something to say to it
@export var summary := ""                 ## what the journal says afterwards
@export var xp := 200
@export var reward := {}                  ## item id -> amount


static func all() -> Array[ChapterData]:
	var list: Array[ChapterData] = []
	for id in ORDER:
		list.append(load(FOLDER + id + ".tres"))
	return list
