## Weighted random loot. Each roll picks one entry (or nothing), and on top of that there may be a gun.
class_name LootTable
extends Resource

const MAGS_MIN := 2          ## a gun is never found without something to load it with
const MAGS_MAX := 4
const PARTS_PER_FRIEND := 0.35     ## everybody wants a gun of their own

@export var entries: Array[LootEntry] = []
@export var min_rolls := 1
@export var max_rolls := 2
@export var nothing_weight := 0.0   ## relative chance that a roll finds nothing
@export var guns: LootTable         ## rolled as well, every so often
@export_range(0, 1) var gun_chance := 0.0
@export var parts: LootTable        ## gun parts, the same way
@export_range(0, 1) var parts_chance := 0.0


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
				_put(result, e)
				break
	if guns and randf() < gun_chance:
		result.append_array(guns.roll())
	if parts and randf() < parts_chance * (1.0 + PARTS_PER_FRIEND * (Net.headcount() - 1)):
		result.append_array(parts.roll())
	return result


func _put(result: Array[ItemStack], e: LootEntry) -> void:
	result.append(ItemStack.create(e.item, randi_range(e.min_count, e.max_count)))
	if e.item.is_weapon() and not e.item.weapon.is_melee():
		var w := e.item.weapon
		var spare := maxi(w.mag_size * randi_range(MAGS_MIN, MAGS_MAX), 6)
		result.append(Items.stack(w.ammo_type, spare))
