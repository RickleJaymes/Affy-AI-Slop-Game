## Everything that can be picked up belongs to everybody: what lies on the ground, what the dead drop,
## and what is in drawers, crates and trunks. The host rolls it and keeps the books. Guests ask before
## they take or store something, so nothing is ever handed out twice.
class_name NetLoot
extends Node

const SWEEP := 12                     ## physics ticks between two looks at what is gone from the ground

var _tick := 0
var _loose := {}                      # net id -> Pickup
var _drops := 0
var _news := []                       # host: dropped since the last tick, not told yet
var _boxes := {}                      # key -> LootContainer
var _touched := {}                    # host: containers whose contents changed
var _visitors := {}                   # peer -> container they look into
var _asked: LootContainer             # guest: waits for the host to open it


## A new game scene: nothing from the last one counts any more.
func clear() -> void:
	for d: Dictionary in [_loose, _boxes, _touched, _visitors]:
		d.clear()
	_news.clear()
	_asked = null


func _in_charge() -> bool:
	return Net.active and not Net.guest


func _physics_process(_delta: float) -> void:
	_tick += 1
	if Net.guest:
		return
	if _tick % SWEEP == 0:
		_sweep()
	if not Net.active or multiplayer.get_peers().is_empty():
		_news.clear()
		_touched.clear()
		return
	if not _news.is_empty():
		_put_down.rpc(_news)
		_news = []
	for box: Variant in _touched:
		if is_instance_valid(box):
			_contents.rpc(key(box), box.searched, box.inventory.save_state(), box.picked_over)
	_touched.clear()


## Host: somebody has just come in.
func greet(id: int) -> void:
	var lying := []
	for net_id: int in _loose:
		var p: Variant = _loose[net_id]
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			lying.append([net_id, p.stack.save_state(), p.global_position])
	_put_down.rpc_id(id, lying)
	var known := []
	for box in _all():
		if box.searched:
			known.append([key(box), box.inventory.save_state(), box.picked_over])
	_all_contents.rpc_id(id, known)


func gone(peer: int) -> void:
	_leave(peer)


# ---------------------------------------------------------------- on the ground

## Puts something down where everybody can see it, and whoever is first can take it.
func drop(stack: ItemStack, at: Vector3, lifetime := 0.0) -> Pickup:
	var p := Pickup.spawn(Party.me(get_tree()).get_parent() as Node3D, stack, at, lifetime)
	_drops += 1
	p.net_id = Net.my_id() * 1048576 + _drops
	_loose[p.net_id] = p
	if Net.guest:
		_guest_drops.rpc_id(1, p.net_id, stack.save_state(), p.global_position)
	else:
		_news.append([p.net_id, stack.save_state(), p.global_position])
	return p


@rpc("any_peer", "reliable")
func _guest_drops(id: int, state: Array, at: Vector3) -> void:
	if Net.guest:
		return
	_lay(id, state, at)
	for peer in multiplayer.get_peers():
		if peer != multiplayer.get_remote_sender_id():
			_put_down.rpc_id(peer, [[id, state, at]])


@rpc("authority", "reliable")
func _put_down(news: Array) -> void:
	for entry: Array in news:
		_lay(entry[0], entry[1], entry[2])


func _lay(id: int, state: Array, at: Vector3) -> void:
	var stack := ItemStack.from_state(state)
	var me := Party.me(get_tree())
	if stack == null or me == null or _loose.has(id):
		return
	var p := Pickup.spawn(me.get_parent() as Node3D, stack, at)
	p.net_id = id
	_loose[id] = p


## Zombies' drops don't lie around for ever.
func _sweep() -> void:
	var lost := []
	for id: int in _loose:
		if not is_instance_valid(_loose[id]) or _loose[id].is_queued_for_deletion():
			lost.append(id)
	for id: int in lost:
		_loose.erase(id)
	if not lost.is_empty() and _in_charge():
		_vanished.rpc(lost)


@rpc("authority", "reliable")
func _vanished(ids: Array) -> void:
	for id: int in ids:
		if is_instance_valid(_loose.get(id)):
			_loose[id].queue_free()
		_loose.erase(id)


## Two may reach for the same thing: the host says who got it.
func claim(p: Pickup) -> void:
	if Net.guest:
		_claim.rpc_id(1, p.net_id)
	else:
		_award(p.net_id, 1)


@rpc("any_peer", "reliable")
func _claim(id: int) -> void:
	if not Net.guest:
		_award(id, multiplayer.get_remote_sender_id())


func _award(id: int, peer: int) -> void:
	if is_instance_valid(_loose.get(id)) and not _loose[id].is_queued_for_deletion():
		if not _news.is_empty():             # nobody gets something they haven't seen
			_put_down.rpc(_news)
			_news = []
		_taken.rpc(id, peer)
		_taken(id, peer)


@rpc("authority", "reliable")
func _taken(id: int, peer: int) -> void:
	var p: Variant = _loose.get(id)
	_loose.erase(id)
	if not is_instance_valid(p):
		return
	if peer == Net.my_id():
		p.take(Party.me(get_tree()))
	p.queue_free()


# ---------------------------------------------------------------- in boxes

## The town's containers, and the chests people built.
func _all() -> Array[LootContainer]:
	var out: Array[LootContainer] = []
	out.assign(get_tree().get_nodes_in_group("loot_container") + get_tree().get_nodes_in_group("chest_box"))
	return out


## What every computer calls a container: where it stands, which crate or whose chest.
func key(box: LootContainer) -> Variant:
	if box.home:
		return "chest%d" % Net.town.number_of(box.home)
	return box.get_meta(&"crate") if box.has_meta(&"crate") else box.place()


func _box(id: Variant) -> LootContainer:
	if not is_instance_valid(_boxes.get(id)):
		for box in _all():
			_boxes[key(box)] = box
	var found: Variant = _boxes.get(id)
	return found if is_instance_valid(found) else null


## Host: the contents changed, or it is worth searching again.
func touched(box: LootContainer) -> void:
	if _in_charge():
		_touched[box] = true


@rpc("authority", "reliable")
func _contents(id: Variant, searched: bool, items: Array, picked_over: bool) -> void:
	var box := _box(id)
	if box:
		box.show_contents(searched, items, picked_over)


@rpc("authority", "reliable")
func _all_contents(known: Array) -> void:
	for entry: Array in known:
		_contents(entry[0], true, entry[1], entry[2])


## Guest: the player wants to look into it.
func open(box: LootContainer) -> void:
	_asked = box
	_open.rpc_id(1, key(box), false)


## Guest: goes through one that has been searched, and finds what was missed.
func look_again(box: LootContainer) -> void:
	_asked = box
	_open.rpc_id(1, key(box), true)


@rpc("any_peer", "reliable")
func _open(id: Variant, again: bool) -> void:
	var box := _box(id)
	var peer := multiplayer.get_remote_sender_id()
	if Net.guest or box == null:
		return
	var first := not box.searched
	box.fill(Net.town.person(peer))
	if again:
		box.look_again(Net.town.person(peer))
	_visitors[peer] = box
	box.visitors += 1
	box.swing(true)
	_opened.rpc_id(peer, id, box.inventory.save_state(), first, box.picked_over)
	touched(box)


@rpc("authority", "reliable")
func _opened(id: Variant, items: Array, first: bool, picked_over: bool) -> void:
	var box := _box(id)
	if box == null:
		return
	box.show_contents(true, items, picked_over)
	if first:
		Events.container_searched.emit()
	if box == _asked and Party.me(get_tree()).has_control():
		box.look_inside()
	else:
		_closed.rpc_id(1)
	_asked = null


## Guest: done with it.
func close() -> void:
	_closed.rpc_id(1)


@rpc("any_peer", "reliable")
func _closed() -> void:
	_leave(multiplayer.get_remote_sender_id())


func _leave(peer: int) -> void:
	var box: Variant = _visitors.get(peer)
	_visitors.erase(peer)
	if is_instance_valid(box):
		box.visitors -= 1
		box.swing(false)


## Guest: moves things in, out of or around in a container. What goes in leaves the own pockets at once; what
## comes out arrives when the host has found it still there. `to` < 0: wherever there is room.
func move(from: Inventory, index: int, target: Inventory, to: int, amount: int) -> bool:
	var stack := from.slots[index]
	if stack == null:
		return false
	var want := stack.count if amount < 0 else mini(amount, stack.count)
	if from.keeper and target.keeper:
		_shift.rpc_id(1, key(from.keeper), index, to, want)
		return true
	if target.keeper:
		if to >= 0 and target.slots[to] and not stack.can_merge(target.slots[to]):
			to = -1                          # there is something else: beside it
		if to < 0 and target.room_for(stack) <= 0:
			return false
		var given := from.remove_at(index, want)
		_put.rpc_id(1, key(target.keeper), to, given.save_state())
		return true
	var part := ItemStack.from_state(stack.save_state())
	part.count = want
	want = target.room_for(part)
	if want <= 0:
		return false
	_take.rpc_id(1, key(from.keeper), index, stack.item.id, want)
	return true


@rpc("any_peer", "reliable")
func _take(id: Variant, index: int, item: StringName, amount: int) -> void:
	var box := _box(id)
	if Net.guest or box == null or amount <= 0 or index < 0 or index >= box.inventory.slots.size():
		return
	var there := box.inventory.slots[index]
	if there and there.item.id == item:
		_given.rpc_id(multiplayer.get_remote_sender_id(), box.inventory.remove_at(index, amount).save_state())


@rpc("authority", "reliable")
func _given(state: Array) -> void:
	var stack := ItemStack.from_state(state)
	var me := Party.me(get_tree())
	if stack == null or me == null:
		return
	me.pick_up(stack)
	if stack.count > 0:                      # the pockets filled up meanwhile
		drop(stack, me.global_position + Vector3.UP * 0.3)


@rpc("any_peer", "reliable")
func _put(id: Variant, to: int, state: Array) -> void:
	var box := _box(id)
	var stack := ItemStack.from_state(state)
	if Net.guest or stack == null:
		return
	if box:
		if to >= 0 and to < box.inventory.slots.size() and box.inventory.slots[to] == null and stack.count <= box.inventory.stack_limit(stack.item):
			box.inventory.slots[to] = stack
			box.inventory.changed.emit()
			return
		box.inventory.add(stack)
	if stack.count > 0:
		_given.rpc_id(multiplayer.get_remote_sender_id(), stack.save_state())


@rpc("any_peer", "reliable")
func _shift(id: Variant, index: int, to: int, amount: int) -> void:
	var box := _box(id)
	var many := box.inventory.slots.size() if box else 0
	if not Net.guest and index >= 0 and index < many and to >= 0 and to < many:
		box.inventory.move_to(index, box.inventory, to, amount)
