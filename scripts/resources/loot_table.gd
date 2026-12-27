## Weighted random loot. Each roll picks one entry (or nothing), and on top of that there may be a gun.
class_name LootTable
extends Resource

const RARE := 0.5                  ## of what the entries weigh on average: anything below is a rare find
const PARTS_PER_FRIEND := 0.35     ## everybody wants a gun of their own

@export var entries: Array[LootEntry] = []
@export var min_rolls := 1
@export var max_rolls := 2
@export var nothing_weight := 0.0   ## relative chance that a roll finds nothing
@export var guns: LootTable         ## rolled as well, every so often
@export_range(0, 1) var gun_chance := 0.0
@export var parts: LootTable        ## gun parts, the same way
@export_range(0, 1) var parts_chance := 0.0


## With luck (0.5 = half as much again) rare things turn up more often, and so do guns and their parts.
func roll(luck := 0.0) -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	var total := nothing_weight
	var rare := _rare_below()
	for e in entries:
		total += _weight(e, rare, luck)
	for i in randi_range(min_rolls, max_rolls):
		var pick := randf() * total
		for e in entries:
			pick -= _weight(e, rare, luck)
			if pick <= 0.0:
				_put(result, e)
				break
	if guns and randf() < gun_chance * (1.0 + luck):
		result.append_array(guns.roll(luck))
	if parts and randf() < parts_chance * (1.0 + luck) * (1.0 + PARTS_PER_FRIEND * (Net.headcount() - 1)):
		result.append_array(parts.roll(luck))
	return result


func _rare_below() -> float:
	var sum := 0.0
	for e in entries:
		sum += e.weight
	return RARE * sum / maxi(entries.size(), 1)


func _weight(e: LootEntry, rare: float, luck: float) -> float:
	return e.weight * (1.0 + luck) if e.weight < rare else e.weight


func _put(result: Array[ItemStack], e: LootEntry) -> void:
	result.append(ItemStack.create(e.item, randi_range(e.min_count, e.max_count)))
	if e.item.is_weapon() and not e.item.weapon.is_melee():
		var w := e.item.weapon
		result[-1].rounds = randi_range(1, maxi(w.mag_size / 2, 1))          # what its last owner didn't get to
		if w.mag_size == 1:
			result.append(Items.stack(w.ammo_type, randi_range(2, 4)))
