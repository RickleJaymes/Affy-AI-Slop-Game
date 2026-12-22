## Weighted random loot. Each roll picks one entry (or nothing).
class_name LootTable
extends Resource

@export var entries: Array[LootEntry] = []
@export var min_rolls := 1
@export var max_rolls := 2
@export var nothing_weight := 0.0   ## relative chance that a roll finds nothing


func roll() -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	var total := nothing_weight
	for e in entries:
		total += e.weight
	for i in randi_range(min_rolls, max_rolls):
		var pick := randf() * total
		for e in entries:
			pick -= e.weight
			if pick <= 0.0:
				result.append(_make(e))
				break
	return result


func _make(e: LootEntry) -> ItemStack:
	var stack := ItemStack.create(e.item, randi_range(e.min_count, e.max_count))
	if e.item.is_weapon():
		stack.rounds = randi_range(0, e.item.weapon.mag_size)   # found guns are rarely full
	return stack
