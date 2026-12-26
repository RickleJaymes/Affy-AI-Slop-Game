## A crafting recipe. Instances in resources/recipes/ appear in the crafting menu automatically.
class_name RecipeData
extends Resource

@export var result: ItemData
@export var amount := 1
## Item id -> amount.
@export var ingredients := {}
@export var craft_time := 1.0
@export var order := 0             ## position in the menu
@export_enum("Hands", "Fire", "Workbench", "Gunsmith") var station := 0       ## where it has to be made
@export var chapter := 0           ## how many steps of the campaign it takes to learn it

const STATIONS: Array[String] = ["", "A FIRE", "A WORKBENCH", "A GUNSMITH BENCH"]

static var learned := 999          ## steps of the campaign behind everybody, see StoryLine


func is_known() -> bool:
	return chapter <= learned


func can_craft(inventory: Inventory) -> bool:
	return times(inventory) > 0


## How often the materials in `inventory` are enough.
func times(inventory: Inventory) -> int:
	var most := 999
	for id: StringName in ingredients:
		most = mini(most, inventory.count(id) / int(ingredients[id]))
	return most
