## Something the road taught: one of three can be taken after certain steps of the campaign.
class_name BoonData
extends PerkData

enum Rarity { COMMON, RARE, EPIC }

const COLORS: Array[Color] = [Color(0.78, 0.78, 0.74), Color(0.36, 0.68, 0.95), Color(0.98, 0.62, 0.2)]
const NAMES: Array[String] = ["LESSON", "HARD LESSON", "SCAR"]

@export var rarity := Rarity.COMMON
@export var stacks := 1                   ## how often it can be taken
@export var gifts := {}                   ## item id -> amount, handed over at once

static var _all: Array[BoonData] = []


func color() -> Color:
	return COLORS[rarity]


static func all() -> Array[BoonData]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory("res://resources/boons/"):
			var data := load("res://resources/boons/" + file) as BoonData
			if data:
				_all.append(data)
	return _all


static func find(p_id: StringName) -> BoonData:
	for b in all():
		if b.id == p_id:
			return b
	return null
