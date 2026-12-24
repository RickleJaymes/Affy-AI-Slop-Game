## Somebody to play as. Files in resources/characters/ show up on the choice screen automatically.
## Looks and voice come from the same NpcData as the one standing in town, so the two always match.
class_name CharacterData
extends Resource

const FOLDER := "res://resources/characters/"
## Saves from before the townspeople became playable.
const FORMER := {&"gunner": &"moist", &"bruiser": &"bunny", &"mechanic": &"old_man", &"drifter": &"bd"}

@export var id: StringName
@export var display_name := ""
@export var tagline := ""
@export var color := Color.WHITE
@export var order := 0
@export var passives: Array[PerkData] = []
@export var skills: Array[SkillData] = []
@export var perks: Array[PerkData] = []
@export var kit := {}                     ## item id -> amount at the start; the first weapons go on the quick bar
@export var known_for_skill := false      ## known for the first skill instead of the first passive
@export var looks: NpcData
@export var portrait: Texture2D

static var _all: Array[CharacterData] = []


## The one thing that makes them who they are: a PerkData or a SkillData.
func known_for() -> Resource:
	return skills[0] if known_for_skill else passives[0]


## Everybody, in menu order. Read once and kept: loading them again takes tens of milliseconds.
static func all() -> Array[CharacterData]:
	if not _all.is_empty():
		return _all.duplicate()
	for file in ResourceLoader.list_directory(FOLDER):
		var data := load(FOLDER + file) as CharacterData
		if data:
			_all.append(data)
	_all.sort_custom(func(a: CharacterData, b: CharacterData) -> bool: return a.order < b.order)
	return _all.duplicate()


## Null if there is nobody by that name.
static func find(who: StringName) -> CharacterData:
	who = FORMER.get(who, who)
	if _all.is_empty():
		all()
	for data in _all:
		if data.id == who:
			return data
	return null
