## Slot grid with stacking and an optional weight limit. Used by the player and by containers.
## The first `hotbar_size` slots double as the quick-use bar.
class_name Inventory
extends RefCounted

signal changed

var slots: Array[ItemStack] = []
var max_weight := 0.0          ## 0 = unlimited
var stack_factor := 1.0        ## how much taller than usual the stacks get
var hotbar_size := 0
## Set where somebody else keeps the books (a container in a visited town, see NetLoot): asks instead of doing it.
var keeper: LootContainer


func _init(slot_count: int, p_max_weight := 0.0, p_hotbar_size := 0) -> void:
	slots.resize(slot_count)
	max_weight = p_max_weight
	hotbar_size = p_hotbar_size


# ---------------------------------------------------------------- queries

func total_weight() -> float:
	var w := 0.0
	for s in slots:
		if s:
			w += s.weight()
	return w


func count(id: StringName) -> int:
	var n := 0
	for s in slots:
		if s and s.item.id == id:
			n += s.count
	return n


func is_empty() -> bool:
	return slots.all(func(s: ItemStack) -> bool: return s == null)


## How many of `item` the weight limit still allows.
func weight_room(item: ItemData) -> int:
	if max_weight <= 0.0 or item.weight <= 0.0:
		return 1 << 30
	return maxi(floori((max_weight - total_weight()) / item.weight + 0.001), 0)


## How many of an item fit into one slot here.
func stack_limit(item: ItemData) -> int:
	return item.max_stack if item.max_stack <= 1 else floori(item.max_stack * stack_factor + 0.001)


# ---------------------------------------------------------------- changes

## How much of `stack` would fit.
func room_for(stack: ItemStack) -> int:
	var room := 0
	for s in slots:
		if s == null:
			room += stack_limit(stack.item)
		elif s.item == stack.item and stack.item.max_stack > 1:
			room += stack_limit(s.item) - s.count
	return mini(stack.count, mini(room, weight_room(stack.item)))


## Moves as much of `stack` as fits into this inventory. `stack.count` is what's left over.
## Returns the number added.
func add(stack: ItemStack) -> int:
	var to_add := mini(stack.count, weight_room(stack.item))
	var before := stack.count
	if to_add > 0 and stack.item.max_stack > 1:
		for s in slots:
			if s and s.item == stack.item and to_add > 0:
				var n := mini(to_add, stack_limit(s.item) - s.count)
				s.count += n
				stack.count -= n
				to_add -= n
	for i in _empty_slots_for(stack.item):
		if to_add <= 0:
			break
		slots[i] = stack.split(mini(to_add, stack_limit(stack.item)))
		to_add -= slots[i].count
	if stack.count != before:
		changed.emit()
	return before - stack.count


## Removes up to `amount` of an item and returns how many were actually removed.
func take(id: StringName, amount: int) -> int:
	var left := amount
	# From the back, so quick-use slots empty last.
	for i in range(slots.size() - 1, -1, -1):
		if left > 0 and slots[i] and slots[i].item.id == id:
			var n := mini(left, slots[i].count)
			slots[i].count -= n
			left -= n
			if slots[i].count <= 0:
				slots[i] = null
	if left != amount:
		changed.emit()
	return amount - left


## Takes items out of one slot. `amount` < 0 takes the whole stack.
func remove_at(index: int, amount := -1) -> ItemStack:
	var s := slots[index]
	if s == null:
		return null
	if amount < 0 or amount >= s.count:
		slots[index] = null
	else:
		s = s.split(amount)
	changed.emit()
	return s


func clear() -> void:
	slots.fill(null)
	changed.emit()


## Drag and drop between slots (of the same or another inventory): merges, moves or swaps.
## Returns false if nothing could move, e.g. because of the weight limit.
func move_to(from: int, target: Inventory, to: int, amount := -1) -> bool:
	var src := slots[from]
	if src == null or (target == self and from == to):
		return false
	if keeper or target.keeper:
		return Net.loot.move(self, from, target, to, amount)
	var want := src.count if amount < 0 else mini(amount, src.count)
	var dst := target.slots[to]
	if dst and not src.can_merge(dst):
		return want == src.count and _swap(from, target, to)
	if target != self:
		want = mini(want, target.weight_room(src.item))
	want = mini(want, target.stack_limit(src.item) - (dst.count if dst else 0))
	if want <= 0:
		return false
	if dst:
		src.count -= want
		dst.count += want
	elif want == src.count:
		target.slots[to] = src      # keep the same object: weapons are tracked by identity
		slots[from] = null
	else:
		target.slots[to] = src.split(want)
	if src.count <= 0:
		slots[from] = null
	_emit_both(target)
	return true


## Quick transfer of a whole slot into another inventory. Returns the number moved.
func transfer(from: int, target: Inventory) -> int:
	var src := slots[from]
	if src == null:
		return 0
	if keeper or target.keeper:
		return src.count if Net.loot.move(self, from, target, -1, -1) else 0
	var moved := target.add(src)
	if src.count <= 0:
		slots[from] = null
	if moved > 0:
		changed.emit()
	return moved


## Puts the bag in order: loose stacks together, then by kind and name. The quick bar stays as it is.
func tidy() -> void:
	var bag: Array[ItemStack] = []
	for i in range(hotbar_size, slots.size()):
		var s := slots[i]
		slots[i] = null
		if s == null:
			continue
		for other in bag:
			if other.item == s.item and s.item.max_stack > 1 and s.count > 0:
				var n := mini(s.count, stack_limit(s.item) - other.count)
				other.count += n
				s.count -= n
		if s.count > 0:
			bag.append(s)              # the same object: weapons are tracked by identity
	bag.sort_custom(func(a: ItemStack, b: ItemStack) -> bool:
		if a.item.category != b.item.category:
			return a.item.category < b.item.category
		return a.item.display_name < b.item.display_name if a.item != b.item else a.count > b.count)
	for i in bag.size():
		slots[hotbar_size + i] = bag[i]
	changed.emit()


## From the quick bar into the bag or the other way round.
func hop(index: int) -> bool:
	var s := slots[index]
	if s == null or (index >= hotbar_size and not s.item.is_usable()):
		return false
	var others := range(hotbar_size, slots.size()) if index < hotbar_size else range(hotbar_size)
	for i: int in others:
		if slots[i] and slots[i].item == s.item and s.item.max_stack > 1 and slots[i].count < stack_limit(s.item):
			move_to(index, self, i)
			if slots[index] == null:
				return true
	for i: int in others:
		if slots[i] == null:
			return move_to(index, self, i)
	return slots[index] != s


## Stores everything `target` already has some of. Guns and the quick bar stay. Returns how many stacks moved.
func store_alike(target: Inventory) -> int:
	var kinds := {}
	for s in target.slots:
		if s:
			kinds[s.item] = true
	var moved := 0
	for i in range(hotbar_size, slots.size()):
		if slots[i] and not slots[i].item.is_weapon() and kinds.has(slots[i].item):
			moved += int(transfer(i, target) > 0)
	return moved


# ---------------------------------------------------------------- helpers

func _swap(from: int, target: Inventory, to: int) -> bool:
	var a := slots[from]
	var b := target.slots[to]
	if target != self:
		var delta := a.weight() - b.weight()
		if target.max_weight > 0.0 and target.total_weight() + delta > target.max_weight + 0.001:
			return false
		if max_weight > 0.0 and total_weight() - delta > max_weight + 0.001:
			return false
	slots[from] = b
	target.slots[to] = a
	_emit_both(target)
	return true


func _emit_both(target: Inventory) -> void:
	changed.emit()
	if target != self:
		target.changed.emit()


## Empty slots in filling order: usable things go to the hotbar first, everything else last.
func _empty_slots_for(item: ItemData) -> Array[int]:
	var bar: Array[int] = []
	var bag: Array[int] = []
	for i in slots.size():
		if slots[i] == null:
			(bar if i < hotbar_size else bag).append(i)
	return bar + bag if item.is_usable() else bag + bar


func save_state() -> Array:
	var list := []
	for i in slots.size():
		if slots[i]:
			list.append([i, slots[i].save_state()])
	return list


func load_state(list: Array) -> void:
	slots.fill(null)
	for entry: Array in list:
		var s := ItemStack.from_state(entry[1])
		if s and entry[0] < slots.size():
			slots[entry[0]] = s
	changed.emit()
