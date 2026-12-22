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
	for id: StringName in ingredients:
		if inventory.count(id) < ingredients[id]:
			return false
	return true
