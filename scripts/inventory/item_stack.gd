## Some amount of one item in one slot. Weapons also remember the rounds in their magazine.
class_name ItemStack
extends RefCounted

var item: ItemData
var count := 1
var rounds := 0


static func create(p_item: ItemData, p_count := 1) -> ItemStack:
	var s := ItemStack.new()
	s.item = p_item
	s.count = p_count
	if p_item.is_weapon():
		s.rounds = p_item.weapon.mag_size
	return s


func weight() -> float:
	return item.weight * count


func can_merge(other: ItemStack) -> bool:
	return other != null and other.item == item and item.max_stack > 1


## Takes `amount` off this stack and returns it as a new one.
func split(amount: int) -> ItemStack:
	var s := ItemStack.create(item, mini(amount, count))
	s.rounds = rounds
	count -= s.count
	return s


func save_state() -> Array:
	return [item.id, count, rounds]


## Null if the item no longer exists.
static func from_state(s: Array) -> ItemStack:
	if not Items.has(s[0]):
		return null
	var stack := ItemStack.create(Items.get_item(s[0]), s[1])
	stack.rounds = s[2]
	return stack
