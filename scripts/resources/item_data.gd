## Data for one kind of item. Instances live in resources/items/ and are found by id through
## the Items autoload, so adding a .tres file is all it takes to add an item.
class_name ItemData
extends Resource

enum Category { WEAPON, AMMO, MEDICAL, FOOD, DRINK, MATERIAL, STRUCTURE }
## Which drawing ItemIcon uses.
enum Icon { RIFLE, PISTOL, BLADE, BAT, BULLETS, BANDAGE, MEDKIT, CAN, BAR, BOTTLE, SCRAP, WOOD,
		WALL, METAL_WALL, BARRICADE, DOOR, SPIKES, TURRET, BOLTS, MOLOTOV, PIPE_BOMB, KEY, GAS_CAN, PARTS,
		CLOTH, TAPE, NAILS, ROPE, GLASS, HERB, PILLS, STONE }

@export var id: StringName
@export var display_name := "Item"
@export_multiline var description := ""
@export var category := Category.MATERIAL
@export var weight := 0.1               ## kg per unit
@export var max_stack := 1
@export var icon := Icon.SCRAP
@export var color := Color(0.7, 0.7, 0.7)
@export var legendary := false          ## can't be found, only made from gun parts

@export_group("Weapon")
@export var weapon: WeaponData

@export_group("Thrown")
@export var thrown: ThrownData          ## thrown straight from the quick bar

@export_group("Structure")
@export var structure: StructureData    ## placeable with build mode

@export_group("Consumable")
@export var use_time := 0.0             ## seconds to use; 0 = not usable
@export var use_verb := "Using"
@export var use_sound: AudioStream
@export var heal := 0.0
@export var food := 0.0
@export var water := 0.0
@export var stamina := 0.0
@export var stops_bleeding := false
@export var cures := 0.0                ## infection it takes away
@export_range(0, 1) var infects := 0.0  ## chance to make it worse: dirty water, old rags


func is_weapon() -> bool:
	return weapon != null


func is_structure() -> bool:
	return structure != null


## Belongs on the quick bar.
func is_usable() -> bool:
	return is_weapon() or is_structure() or is_consumable() or thrown != null


func is_consumable() -> bool:
	return use_time > 0.0


## One-line summary of what using it does, e.g. "+40 health".
func effect_text() -> String:
	var parts: Array[String] = []
	for pair in [[heal, "health"], [food, "food"], [water, "water"], [stamina, "stamina"]]:
		if pair[0] != 0.0:
			parts.append("%+d %s" % [pair[0], pair[1]])
	if stops_bleeding:
		parts.append("stops bleeding")
	if cures > 0.0:
		parts.append("-%d infection" % cures)
	if infects > 0.0:
		parts.append("%d%% risk of infection" % roundi(infects * 100.0))
	return ", ".join(parts)
