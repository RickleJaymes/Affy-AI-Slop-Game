## A playable class. Files in resources/classes/ show up on the class screen automatically.
class_name ClassData
extends Resource

@export var id: StringName
@export var display_name := ""
@export var tagline := ""
@export var color := Color.WHITE
@export var order := 0
@export var passives: Array[PerkData] = []
@export var skills: Array[SkillData] = []
@export var perks: Array[PerkData] = []
@export var kit := {}                     ## item id -> amount at the start; the first weapons go on the quick bar
@export_group("Looks")
@export var body: CharacterBody
@export var hair_shade := 0.2                            ## 0 black, 0.6 fair, 1 grey
@export var skin_color := Color(0.72, 0.52, 0.4)
@export var jacket_color := Color(0.27, 0.31, 0.22)
@export var pants_color := Color(0.2, 0.21, 0.24)
@export var accent_color := Color(0.44, 0.235, 0.19)   ## the colourful bits of the outfit
@export var portrait: Texture2D


## Every class, in menu order.
static func all() -> Array[ClassData]:
	var list: Array[ClassData] = []
	for file in ResourceLoader.list_directory("res://resources/classes/"):
		var data := load("res://resources/classes/" + file) as ClassData
		if data:
			list.append(data)
	list.sort_custom(func(a: ClassData, b: ClassData) -> bool: return a.order < b.order)
	return list
