## Ammunition mostly turns out to fit a gun the player is carrying, instead of one they never found.
class_name AmmoLuck

const CHANCE := 0.7
## About as many shots' worth of each: keeps a swapped find as valuable as the original.
const WORTH := {&"rifle_ammo": 60.0, &"pistol_ammo": 60.0, &"shells": 22.0, &"heavy_ammo": 15.0, &"crossbow_bolts": 12.0, &"arrows": 16.0}


## Kinds of ammunition the player's guns take.
static func carried(inventory: Inventory) -> Array[StringName]:
	var kinds: Array[StringName] = []
	for s in inventory.slots:
		if s and s.item.is_weapon() and not s.item.weapon.is_melee() and s.item.weapon.ammo_type not in kinds:
			kinds.append(s.item.weapon.ammo_type)
	return kinds


static func fit(stack: ItemStack, player: Player, chance := CHANCE) -> void:
	if player == null or stack.item.category != ItemData.Category.AMMO or randf() > chance:
		return
	var kinds := (player as Teammate).ammo if player is Teammate else carried(player.inventory)
	if kinds.is_empty() or stack.item.id in kinds:
		return
	var kind: StringName = kinds.pick_random()
	stack.count = maxi(roundi(stack.count * WORTH[kind] / WORTH[stack.item.id]), 1)
	stack.item = Items.get_item(kind)
