## A crafting recipe. Instances in resources/recipes/ appear in the crafting menu automatically.
class_name RecipeData
extends Resource

@export var result: ItemData
@export var amount := 1
## Item id -> amount.
@export var ingredients := {}
@export var craft_time := 1.0
@export var order := 0             ## position in the menu


func can_craft(inventory: Inventory) -> bool:
	return times(inventory) > 0


## How often the materials in `inventory` are enough.
func times(inventory: Inventory) -> int:
	var most := 999
	for id: StringName in ingredients:
		most = mini(most, inventory.count(id) / int(ingredients[id]))
	return most
