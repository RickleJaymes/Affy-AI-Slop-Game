## Automated test of the survival loop: inventory rules, looting, items, needs and the UI.
## Run: godot --headless --fixed-fps 60 --path . -- --loot-test   (exit code 0 = pass)
extends "res://tools/test_base.gd"

var _screen: InventoryScreen
var _inv: Inventory


func _run() -> void:
	seed(4242)
	_screen = get_parent().get_node("InventoryScreen")
	_inv = _player.inventory
	await _wait(0.6)
	_test_inventory_rules()
	_test_item_data()
	_test_starting_kit()
	await _test_every_container()
	await _arm()
	await _test_container_flow()
	await _test_pickup_and_drop()
	await _test_mouse()
	await _test_weapon_slots()
	await _test_consumables()
	await _test_handy()
	await _test_needs()
	await _test_item_keys()
	await _test_restock_and_drops()
	_test_guns()
	await _test_body()


func _test_inventory_rules() -> void:
	var scrap := Items.get_item(&"scrap")
	var a := Inventory.new(8, 10.0, 2)
	var fits := floori(10.0 / scrap.weight)
	_check(a.add(Items.stack(&"scrap", 900)) == fits, "weight limit caps how much can be added")
	_check(absf(a.total_weight() - fits * scrap.weight) < 0.01 and a.count(&"scrap") == fits, "weight is summed")
	_check(a.slots[0] == null and a.slots[2] != null, "materials skip the quick bar")
	_check(a.add(Items.stack(&"medkit")) == 0, "a full load refuses more")
	_check(a.take(&"scrap", 10) == 10 and a.count(&"scrap") == fits - 10, "take removes items")
	_check(a.take(&"scrap", 999) == fits - 10 and a.is_empty(), "take stops at what is there")

	var b := Inventory.new(3)
	_check(b.add(Items.stack(&"rifle_ammo", 9000)) == 3 * Items.get_item(&"rifle_ammo").max_stack, "slots and stack size cap an unlimited container")
	b.clear()
	b.add(Items.stack(&"wood", 15))
	_check(b.move_to(0, b, 1, 5) and b.slots[0].count == 10 and b.slots[1].count == 5, "splitting a stack")
	_check(b.move_to(1, b, 0) and b.slots[0].count == 15 and b.slots[1] == null, "merging stacks")
	b.add(Items.stack(&"medkit"))
	_check(b.move_to(0, b, 1) and b.slots[0].item.id == &"medkit" and b.slots[1].item.id == &"wood", "swapping two stacks")
	var small := Inventory.new(2, 1.0)
	_check(small.add(Items.stack(&"medkit")) == 1 and not b.move_to(1, small, 0), "a swap can't break the weight limit")
	_check(b.move_to(0, small, 1) == false and b.count(&"medkit") == 1, "a move can't break the weight limit")


func _test_item_data() -> void:
	var problems: Array[String] = []
	for item: ItemData in Items.all():
		if item.weight <= 0.0 or item.max_stack < 1 or item.display_name == "":
			problems.append(item.id)
		if item.is_weapon() and not item.weapon.is_melee() and Items.get_item(item.weapon.ammo_type) == null:
			problems.append("%s ammo" % item.id)
		if item.is_consumable() and item.effect_text() == "":
			problems.append("%s does nothing" % item.id)
	_check(Items.all().size() >= 14 and problems.is_empty(), "item data is complete %s" % [problems])


func _test_starting_kit() -> void:
	_check(_inv.count(&"bandage") == 1 and _inv.total_weight() < 0.2 and _player.weapons.current == null, "everybody starts with one bandage (%.1f kg)" % _inv.total_weight())


## The things the next parts need.
func _arm() -> void:
	_player.weapons.unequip()
	_inv.clear()
	for id: StringName in [&"rifle", &"pistol", &"machete"]:
		_inv.slots[[&"rifle", &"pistol", &"machete"].find(id)] = Items.stack(id)
	_inv.add(Items.stack(&"water", 1))
	_player.weapons.equip(0)
	await _wait(0.6)


## Every container on the map must be usable from somewhere the player can walk to.
func _test_every_container() -> void:
	var nav := _player.get_world_3d().navigation_map
	var bad: Array[String] = []
	var containers := get_tree().get_nodes_in_group("loot_container")
	for c: LootContainer in containers:
		var front := c.global_position + c.global_basis.z * (c.data.size.z * 0.5 + 0.7)
		var spot := NavigationServer3D.map_get_closest_point(nav, front)
		var path := NavigationServer3D.map_get_path(nav, Vector3(0, 0, 6), spot, true)
		var reachable := not path.is_empty() and path[-1].distance_to(spot) < 0.5
		_place(spot + Vector3.UP * 0.05)
		await _aim_at(c.global_position + Vector3.UP * c.data.size.y * 0.6, 4)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if _player.interactor.focused != c._interactable:      # too close for the crosshair: just face it
			var to := c.global_position - _player.global_position
			_player.camera_rig.yaw = atan2(-to.x, -to.z)
			_player.camera_rig.pitch = -0.35
			await _wait(0.3)
		if not reachable or _player.interactor.focused != c._interactable:
			bad.append("%s at %s (reachable %s)" % [c.name, c.global_position, reachable])
	_check(containers.size() >= 18 and bad.is_empty(), "all %d containers can be reached and focused %s" % [containers.size(), bad])


func _test_container_flow() -> void:
	var c := _new_container("medbox")
	await _face(c)
	Input.action_press("interact")
	await _wait(0.2)
	_check(not _screen.is_open() and _player.interactor.hold_progress() > 0.0, "searching takes a moment")
	await _wait(0.8)
	Input.action_release("interact")
	_check(_screen.is_open() and c.searched, "searching opens the container")
	c.inventory.add(Items.stack(&"cloth", 2))
	_check(not _player.has_control(), "controls are off while the screen is open")
	var before := _player.global_position
	Input.action_press("move_forward")
	await _wait(0.4)
	Input.action_release("move_forward")
	_check(_player.global_position.distance_to(before) < 0.05, "the player stands still while looting")
	var weight := _inv.total_weight()
	await _tap("interact")
	_check(c.inventory.is_empty() and _inv.total_weight() > weight, "E takes everything")
	_check(not _screen.is_open() and _player.has_control(), "an emptied container closes")

	# Storing something: right-click moves it into the open container.
	await _tap("interact")
	_check(_screen.is_open(), "a searched container opens at once")
	_inv.take(&"wood", 999)                 # the box may have had some
	var wood := Items.stack(&"wood", 5)
	_inv.add(wood)
	var slot := _slot_with(&"wood")
	_screen._on_slot_pressed(slot, MOUSE_BUTTON_RIGHT, false)
	_check(c.inventory.count(&"wood") == 5 and _inv.count(&"wood") == 0, "items can be stored in a container")
	await _tap("pause")
	_check(not _screen.is_open() and not get_tree().paused, "Esc closes the screen without pausing")
	c.queue_free()


func _test_pickup_and_drop() -> void:
	_place(Vector3(40, 0.1, 20))
	_player.model.rotation.y = 0.0
	var p := Pickup.spawn(get_parent(), Items.stack(&"scrap", 7), Vector3(40, 0, 18.8))
	await _aim_at(p.global_position + Vector3.UP * 0.2)
	await _wait(0.1)
	var had := _inv.count(&"scrap")
	await _tap("interact")
	_check(_inv.count(&"scrap") == had + 7 and not is_instance_valid(p), "picking up loose loot")

	var index := _inv.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item.id == &"scrap")
	_player.drop_slot(index)
	await _wait(0.1)
	var dropped := _nearest_pickup()
	_check(_inv.count(&"scrap") == 0 and dropped and dropped.stack.count == had + 7, "dropping puts the stack on the ground")
	_check(dropped and absf(dropped.global_position.y) < 0.1, "dropped items land on the ground")
	if dropped:
		dropped.queue_free()

	# Nearly full: only part of a stack fits, the rest stays.
	var filler := Items.stack(&"wood", 1000)
	while _inv.weight_room(filler.item) > 0 and _inv.add(filler) > 0:
		pass
	_inv.take(&"wood", 1)
	p = Pickup.spawn(get_parent(), Items.stack(&"scrap", 10), Vector3(40, 0, 18.8))
	await _aim_at(p.global_position + Vector3.UP * 0.2)
	await _wait(0.1)
	await _tap("interact")
	_check(is_instance_valid(p) and p.stack.count < 10 and p.stack.count > 0, "what is too heavy stays on the ground")
	_check(_inv.total_weight() <= _inv.max_weight + 0.01, "never above the carry limit (%.2f kg)" % _inv.total_weight())
	p.queue_free()
	_inv.take(&"wood", 9999)
	_inv.take(&"scrap", 9999)


## Real mouse events through the GUI: drag between slots, drag out to drop, right-click to use.
func _test_mouse() -> void:
	_inv.take(&"wood", 9999)
	_inv.add(Items.stack(&"wood", 8))
	_screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	var from := _slot_with(&"wood")
	var to: ItemSlot = _screen.bag_grid.get_child(12)
	await _drag(from.get_global_rect().get_center(), to.get_global_rect().get_center())
	_check(to.stack() and to.stack().item.id == &"wood" and from.stack() == null, "dragging moves a stack")
	await _drag(to.get_global_rect().get_center(), Vector2(20, 300))
	await _wait(0.1)
	var dropped := _nearest_pickup()
	_check(_inv.count(&"wood") == 0 and dropped and dropped.stack.count == 8, "dragging off the panel drops it")
	if dropped:
		dropped.queue_free()
	_player.needs.water = 40.0
	await _click(_slot_with(&"water").get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	_check(_player.item_use.is_active(), "right-click uses an item")
	_player.item_use.cancel()
	await _tap("inventory")
	_check(not _screen.is_open(), "Tab closes the inventory")


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse_button(from, MOUSE_BUTTON_LEFT, true)
	for i in 6:
		var move := InputEventMouseMotion.new()
		move.position = from.lerp(to, (i + 1) / 6.0)
		move.global_position = move.position
		move.relative = (to - from) / 6.0
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(move, true)
		await get_tree().process_frame
	_mouse_button(to, MOUSE_BUTTON_LEFT, false)
	await get_tree().process_frame


func _click(pos: Vector2, button: MouseButton) -> void:
	_mouse_button(pos, button, true)
	await get_tree().process_frame
	_mouse_button(pos, button, false)
	await get_tree().process_frame


func _mouse_button(pos: Vector2, button: MouseButton, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = down
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
	get_viewport().push_input(ev, true)


func _test_weapon_slots() -> void:
	var w := _player.weapons
	await _tap("hotbar_2")
	await _wait(0.5)
	_check(w.current and w.current.id == &"pistol", "number keys draw the weapon in that slot")
	await _tap("fire")
	await _wait(0.3)
	var rounds := w.get_mag()
	_inv.move_to(1, _inv, 5)
	_check(w.active_slot == 5 and w.current.id == &"pistol", "moving the drawn weapon keeps it drawn")
	await _tap("hotbar_1")
	await _wait(0.6)
	await _tap("hotbar_6")
	await _wait(0.5)
	_check(w.get_mag() == rounds and rounds == w.current.mag_size - 1, "each gun remembers its magazine (%d)" % w.get_mag())
	_player.drop_slot(5)
	await _wait(0.1)
	_check(w.current == null and w.active_slot == -1, "dropping the drawn weapon leaves empty hands")
	Input.action_press("fire")
	Input.action_press("aim")
	await _wait(0.3)
	await _tap("reload")
	Input.action_release("fire")
	Input.action_release("aim")
	_check(w.current == null, "empty hands ignore fire, aim and reload")
	var dropped := _nearest_pickup()
	_check(dropped and dropped.stack.rounds == rounds, "a dropped gun keeps its rounds")
	if dropped:
		_player.pick_up(dropped.stack)
		dropped.queue_free()
	await _tap("weapon_next")
	await _wait(0.5)
	_check(w.current != null, "the wheel draws the next weapon")


func _test_consumables() -> void:
	_player.health.reset()
	_player.wounds.load_state({})
	_player.needs.food = 60.0
	_inv.take(&"bandage", 99)
	_inv.add(Items.stack(&"bandage", 2))
	var slot := _inv.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item.id == &"bandage")
	_check(slot < _inv.hotbar_size, "medicine goes to the quick bar")
	_player.item_use.activate_slot(slot)
	_check(not _player.item_use.is_active(), "a bandage is refused at full health")
	_hurt(50.0)
	await _tap("hotbar_%d" % (slot + 1))
	_check(_player.item_use.is_active(), "bandaging starts")
	await _tap("fire")
	_check(not _player.item_use.is_active() and _inv.count(&"bandage") == 2, "attacking cancels it without using it up")
	await _wait(0.8)
	await _tap("hotbar_%d" % (slot + 1))
	await _wait(2.0)
	_check(_player.health.health > 55.0 and not _player.wounds.bleeding and _inv.count(&"bandage") == 1,
			"a bandage closes the wound and heals a little (%.0f hp)" % _player.health.health)

	_player.needs.food = 30.0
	_player.needs.water = 30.0
	for id: StringName in [&"canned_food", &"water"]:
		_inv.take(id, 99)
		_inv.add(Items.stack(id))
		_player.item_use.activate_slot(_inv.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item.id == id))
		await _wait(2.3)
	_check(_player.needs.food > 65.0 and _player.needs.water > 70.0, "eating and drinking fill the meters")
	_check(_inv.count(&"canned_food") == 0 and _inv.count(&"water") == 0, "food and water are used up")


## The small things that save time: a tidy bag, storing alike, quick healing, ammunition underfoot, tracking.
func _test_handy() -> void:
	_inv.clear()
	var bar := _inv.hotbar_size
	for entry: Array in [[bar + 9, &"scrap", 5], [bar + 2, &"wood", 4], [bar + 5, &"scrap", 7], [bar + 12, &"revolver", 1], [bar + 1, &"shells", 6], [3, &"scrap", 2]]:
		_inv.slots[entry[0]] = Items.stack(entry[1], entry[2])
	var gun := _inv.slots[bar + 12]
	gun.rounds = 3
	_inv.changed.emit()
	_screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	await _click(_screen.sort_button.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	_check(_inv.slots[bar] == gun and gun.rounds == 3 and _inv.slots[bar + 1].item.id == &"shells" and _inv.slots[bar + 2].count == 12 and _inv.slots[bar + 3].item.id == &"wood" and _inv.slots[bar + 4] == null,
			"SORT puts the bag in order and stacks together")
	_check(_inv.slots[3].count == 2 and _inv.count(&"scrap") == 14, "and leaves the quick bar alone")
	_check(_inv.hop(bar) and _inv.slots[0] == gun and _inv.hop(0) and _inv.slots[0] == null and not _inv.hop(bar + 2), "things hop to the quick bar and back, scrap doesn't")
	_screen.close()

	var c := _new_container("crate")
	c.searched = true
	c.inventory.add(Items.stack(&"scrap", 1))
	await _face(c)
	await _tap("interact")
	await _click(_screen.store_button.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
	_check(c.inventory.count(&"scrap") == 13 and _inv.count(&"wood") == 4 and _inv.slots[3].count == 2, "matching things are stored, the rest stays")
	_screen.close()
	c.queue_free()

	_inv.clear()
	_inv.add(Items.stack(&"medkit"))
	_inv.add(Items.stack(&"bandage", 2))
	_player.health.reset()
	await _tap("heal")
	_check(not _player.item_use.is_active(), "nothing is wasted at full health")
	_hurt(12.0)
	_check(_player.item_use.best_medicine().item.id == &"bandage", "a scratch gets a bandage")
	_hurt(60.0)
	_player.wounds.bandage()
	await _tap("heal")
	_check(_player.item_use.is_active() and _player.item_use.current_item().id == &"medkit", "a bad wound the first aid kit, with one key")
	_player.item_use.cancel()
	_player.health.reset()

	_inv.clear()
	_inv.add(Items.stack(&"revolver"))
	var kind: StringName = _inv.slots[0].item.weapon.ammo_type
	_place(Vector3(40, 0.1, 20))
	await _wait(0.3)
	var other: StringName = &"shells" if kind != &"shells" else &"rifle_ammo"
	var useless := Pickup.spawn(get_parent(), Items.stack(other, 5), Vector3(40.4, 0, 20))
	Pickup.spawn(get_parent(), Items.stack(kind, 9), Vector3(40, 0, 20.4))
	await _wait(0.4)
	_check(_inv.count(kind) == 9 and is_instance_valid(useless) and _inv.count(other) == 0, "walking over ammunition for the own gun takes it")
	useless.queue_free()
	_player.drop_slot(_inv.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item.id == kind))
	_place(Vector3(40, 0.1, 19.2))
	await _wait(0.4)
	_check(_inv.count(kind) == 0, "but not what was put down on purpose")
	_nearest_pickup().queue_free()

	var recipe: RecipeData = load("res://resources/recipes/bandage.tres")
	var crafter := _player.crafter
	crafter.track(recipe)
	_check(crafter.save_state() == &"bandage" and not recipe.can_craft(_inv), "a recipe can be tracked, and is saved")
	for id: StringName in recipe.ingredients:
		_inv.add(Items.stack(id, recipe.ingredients[id]))
	crafter.enqueue(recipe)
	await _wait(crafter.time_for(recipe) + 0.5)
	_check(crafter.goal == null and _inv.count(&"bandage") > 0, "until it is made")

	Settings.set_value("toggle_aim", true, false)
	await _tap("aim")
	await _wait(0.1)
	var aims := _player.is_aiming
	await _tap("aim")
	await _wait(0.1)
	_check(aims and not _player.is_aiming, "aiming can be switched on and off instead of held")
	Settings.set_value("toggle_aim", false, false)
	await _aim_at(_player.global_position + Vector3(3, -1.0, -8))
	await _tap("point")
	var marks := Waypoint.all(get_tree()).filter(func(w: Waypoint) -> bool: return w.color == HudDraw.BONE)
	_check(marks.size() == 1 and marks[0].global_position.distance_to(_player.global_position) < 40.0, "pointing leaves one marker")


func _test_needs() -> void:
	var needs := _player.needs
	_player.health.reset()
	needs.food = 60.0
	needs.water = 60.0
	await _wait(3.0)
	_check(needs.food < 60.0 and needs.water < needs.food, "hunger and thirst grow, thirst faster")
	needs.water = 0.0
	await _wait(4.0)
	_check(_player.health.health < 99.0 and _player.health.health > 95.0,
			"an empty meter hurts slowly (%.1f hp)" % _player.health.health)
	_check(_player.stats.regen_multiplier < 1.0, "thirst slows stamina recovery")
	_hurt(20.0)
	_player.wounds.load_state({})
	needs.food = 90.0
	needs.water = 90.0
	var hp := _player.health.health
	await _wait(8.0)
	_check(_player.health.health == hp, "no healing right after a hit")
	needs.food = 90.0
	needs.water = 90.0
	await _wait(24.0)
	_check(_player.health.health > hp, "being well fed heals slowly")


func _test_restock_and_drops() -> void:
	var c := _new_container("crate")
	c.searched = true
	c.data = c.data.duplicate()
	c.data.restock_chance = 1.0
	_check(c.try_restock() and not c.searched, "an empty searched container can be restocked")
	c.searched = true
	c.inventory.add(Items.stack(&"wood", 2))
	_check(not c.try_restock(), "stored items are never overwritten")
	c.queue_free()

	var manager := get_parent().get_node("Zombies") as ZombieManager
	while not manager.is_ready_to_spawn():
		await get_tree().physics_frame
	var before := get_tree().get_nodes_in_group("pickup").size()
	var z := manager.spawn(load("res://resources/zombies/tank.tres"), Vector3(50, 0, 40))
	z.health.take_damage(DamageInfo.create(9999, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, _player))
	await _wait(0.2)
	_check(get_tree().get_nodes_in_group("pickup").size() >= before, "the big ones may have something on them (%d)" % (get_tree().get_nodes_in_group("pickup").size() - before))


## Guns are hard to come by, and so is what goes into them.
func _test_guns() -> void:
	const TIMES := 2000
	var is_gun := func(s: ItemStack) -> bool: return s.item.is_weapon() and not s.item.weapon.is_melee()
	for kind: String in ["locker", "weapon_crate", "supply", "crate", "cabinet", "fridge", "toolbox", "trunk", "medbox"]:
		var table: LootTable = load("res://resources/containers/%s.tres" % kind).loot
		var guns := 0
		var rounds := 0
		var empty := 0
		for i in TIMES:
			var found := table.roll()
			empty += int(found.is_empty())
			for s in found:
				guns += int(is_gun.call(s))
				rounds += s.count if s.item.category == ItemData.Category.AMMO else 0
		_check(guns <= TIMES * 0.06 and rounds < TIMES * 2.5 and (empty > TIMES * 0.15 or kind == "supply"), "%s: a gun in %.1f%%, %.2f rounds each, %d%% empty" % [kind, 100.0 * guns / TIMES, rounds / float(TIMES), 100 * empty / TIMES])
	var made := Items.recipes.filter(func(r: RecipeData) -> bool: return r.result.legendary)
	_check(made.size() == 9 and made.all(func(r: RecipeData) -> bool: return r.ingredients.keys().any(func(id: StringName) -> bool: return Items.get_item(id).icon == ItemData.Icon.PARTS) and not r.result.weapon.modifiers.is_empty()), "%d legendary guns can be made from gun parts, and each does something of its own" % made.size())
	var problems: Array[String] = []
	for r in Items.recipes:
		if r.ingredients.is_empty() or r.amount < 1:
			problems.append(r.result.id)
		for id: StringName in r.ingredients:
			if not Items.has(id) or r.ingredients[id] > Items.get_item(id).max_stack * 3:
				problems.append("%s: %d %s" % [r.result.id, r.ingredients[id], id])
	_check(problems.is_empty(), "every recipe can be gathered in one backpack %s" % [problems])
	var makeshift := Items.recipes.filter(func(r: RecipeData) -> bool: return r.result.is_weapon() and r.result.weapon.is_melee() and r.result.weapon.lasts > 0)
	_check(makeshift.size() >= 4, "%d makeshift weapons that wear out" % makeshift.size())
	var loot := get_parent().get_node("Loot") as LootDirector
	loot.max_drops = 100000
	var armed := 0
	for i in 3000:
		loot._on_zombie_killed(load("res://resources/zombies/walker.tres"), false, Vector3.ZERO)
	for p: Variant in loot._drops:
		armed += int(is_gun.call(p.stack))
	_check(loot._drops.size() < 900 and armed <= 10, "the dead have little on them (%d things and %d guns from 3000)" % [loot._drops.size(), armed])
	loot.max_drops = 0
	loot._on_zombie_killed(load("res://resources/zombies/tank.tres"), false, Vector3.ZERO)
	loot.max_drops = 30
	var stack := Items.stack(&"rifle_ammo", 60)
	_inv.clear()
	_inv.add(Items.stack(&"shotgun"))
	AmmoLuck.fit(stack, _player, 1.0)
	_check(stack.item.id == &"shells" and stack.count == 22, "found ammunition mostly fits the gun in the backpack")
	stack = Items.stack(&"arrows", 4)
	AmmoLuck.fit(stack, _player, 1.0)
	_check(stack.item.id == &"shells" and stack.count >= 1, "arrows too")


# ---------------------------------------------------------------- helpers

func _place(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_player.camera_rig.global_position = pos + Vector3.UP * 1.55


func _new_container(kind: String) -> LootContainer:
	var c: LootContainer = load("res://scenes/inventory/loot_container.tscn").instantiate()
	c.data = load("res://resources/containers/%s.tres" % kind)
	c.position = Vector3(40, 0, 18.5)
	get_parent().add_child(c)
	return c


func _face(c: LootContainer) -> void:
	_place(Vector3(40, 0.1, 20))
	await _wait(0.2)
	await _aim_at(c.global_position + Vector3.UP * 0.3)
	await _wait(0.1)


func _hurt(amount: float) -> void:
	_player.health.take_damage(DamageInfo.create(amount, DamageInfo.Type.ZOMBIE, _player.global_position, Vector3.FORWARD, null))


func _slot_with(id: StringName) -> ItemSlot:
	for grid: GridContainer in [_screen.bag_grid, _screen.hotbar_grid]:
		for slot: ItemSlot in grid.get_children():
			if slot.stack() and slot.stack().item.id == id:
				return slot
	return null


func _nearest_pickup() -> Pickup:
	var best: Pickup = null
	for p: Pickup in get_tree().get_nodes_in_group("pickup"):
		if p.is_queued_for_deletion() or p.global_position.distance_to(_player.global_position) > 3.0:
			continue
		if best == null or p.global_position.distance_to(_player.global_position) < best.global_position.distance_to(_player.global_position):
			best = p
	return best


## What used to be wrong with medicine, infection and the most health there can be.
func _test_body() -> void:
	var w := _player.wounds
	var use := _player.item_use
	_player.role.choose(CharacterData.find(&"affy"))      # nobody in particular falls ill
	_player.needs.food = 90.0
	_player.needs.water = 90.0
	w.load_state({})
	_player.health.reset()
	_inv.clear()
	_inv.add(Items.stack(&"cloth", 3))
	_inv.add(Items.stack(&"bandage"))
	w.bleed()
	_check(use.best_medicine().item.id == &"bandage", "a clean bandage goes before a dirty rag")
	_inv.take(&"bandage", 9)
	_check(use.best_medicine().item.id == &"cloth", "and the rag before bleeding to death")
	w.bandage()
	_inv.add(Items.stack(&"bandage"))
	_inv.add(Items.stack(&"poultice"))
	w.infection = 30.0
	_check(use.best_medicine().item.id == &"poultice", "with nothing but a fever it is the medicine against that")
	w.load_state({"infection": 4.0})
	await _wait(5.0)
	_check(w.infection < 3.95 and w.fights(), "whoever is fed gets over a scratch (%.2f of 4)" % w.infection)
	_player.needs.water = 10.0
	var had := w.infection
	await _wait(5.0)
	_check(w.infection > had, "but not on an empty stomach")
	_player.needs.water = 90.0
	w.load_state({"infection": 4.0, "marks": [{"part": &"chest", "what": "Bite", "tended": true, "age": 0.0}]})
	await _wait(5.0)
	_check(w.infection > 4.0, "and never over a bite")
	w.load_state({})
	_player.health.reset()
	var most := _player.health.max_health
	w.infect(70.0)
	_check(_player.health.max_health == most + Wounds.SICK_COSTS and _player.health.health == _player.health.max_health, "the sickness takes health away")
	_player.health.health = 40.0
	w.treat(100.0)
	_check(_player.health.max_health == most and _player.health.health == 40.0, "getting well again is no first aid (%.0f)" % _player.health.health)
	_check(DamageInfo.create(1.0, DamageInfo.Type.STARVATION, Vector3.ZERO, Vector3.DOWN, null).because("You bled out").cause() == "You bled out"
			and DamageInfo.create(Struggle.DEADLY, DamageInfo.Type.ZOMBIE, Vector3.ZERO, Vector3.DOWN, null).cause() == "One bite was enough", "the end says what it was")
	_inv.clear()
	for id: StringName in [&"canned_food", &"energy_bar", &"dirty_water", &"soda"]:
		_inv.add(Items.stack(id))
	var says := func(drink: bool) -> StringName: return _inv.slots[use.best_meal(drink)].item.id
	_player.needs.food = 85.0
	_player.needs.water = 20.0
	_check(says.call(false) == &"energy_bar" and says.call(true) == &"soda", "a small hunger takes a small bite, and clean goes before dirty")
	_player.needs.food = 20.0
	_check(says.call(false) == &"canned_food", "a big one the whole tin")
	_player.needs.food = 90.0
	_player.needs.water = 90.0
	_player.health.reset()


## Keys for what is under the mouse in the backpack, and prompts that say beforehand why something won't work.
func _test_item_keys() -> void:
	_inv.clear()
	var bar := _inv.hotbar_size
	_inv.slots[bar + 3] = Items.stack(&"scrap", 5)
	_inv.changed.emit()
	_screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	_hover(_slot_with(&"scrap"))
	await get_tree().process_frame
	_check(_screen.item_name.text == "%s x5" % Items.get_item(&"scrap").display_name, "the mouse over something is enough to read about it")
	await _tap("hotbar_4")
	_check(_inv.slots[3] and _inv.slots[3].item.id == &"scrap", "a number puts it on that key")
	_hover(_slot_with(&"scrap"))
	await get_tree().process_frame
	_screen._drop(_screen._under_mouse, 1)
	await get_tree().process_frame
	_check(_inv.count(&"scrap") == 4, "one of them can be dropped")
	await _tap("throw")
	_check(_inv.count(&"scrap") == 0, "or all of them, with a key")
	await _wait(0.1)
	_screen.close()
	for p in get_tree().get_nodes_in_group("pickup"):
		if (p as Node3D).global_position.distance_to(_player.global_position) < 4.0:
			p.queue_free()
	var filler := Items.stack(&"wood", 1000)
	while _inv.weight_room(filler.item) > 0 and _inv.add(filler) > 0:
		pass
	var heavy := Pickup.spawn(get_parent(), Items.stack(&"wood", 10), _player.global_position + Vector3(0, 0, 1))
	await get_tree().process_frame
	_check("heavy" in heavy._interactable.prompt, "a prompt says beforehand what is too heavy (%s)" % heavy._interactable.prompt)
	heavy.queue_free()
	_inv.clear()


func _hover(slot: ItemSlot) -> void:
	var move := InputEventMouseMotion.new()
	move.position = slot.get_global_rect().get_center()
	move.global_position = move.position
	move.relative = Vector2(3, 0)
	get_viewport().push_input(move, true)
