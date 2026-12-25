## Something one of the townspeople wants back. Whoever gets it for them can count on them at the end.
class_name FavourData
extends Resource

const FOLDER := "res://resources/story/favours/"
const ORDER: Array[String] = ["moist", "bunny", "tdog", "affy", "rick", "old_man", "bd", "lapper"]

@export var id: StringName                ## who asks; the thing lies at the marker group "favour_<id>"
@export var title := ""
@export var thing := ""                   ## "the memory card"
@export var label := ""                   ## the place, on the compass
@export var hint := ""
@export var talks := 0                    ## conversations before they bring it up
@export var ask: Array[String] = []
@export var found := ""                   ## what the thing looks like up close
@export var thanks: Array[String] = []
@export var arrives := ""                 ## said when they turn up at the landing zone
@export var weapon: StringName            ## and what they bring
@export var later := ""                   ## a line of the ending
@export var xp := 200
@export var reward := {}                  ## item id -> amount


static func all() -> Array[FavourData]:
	var list: Array[FavourData] = []
	for who in ORDER:
		list.append(load(FOLDER + who + ".tres"))
	return list
