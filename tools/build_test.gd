## Automated test of crafting, building and zombies against structures.
## Run: godot --headless --fixed-fps 60 --path . -- --build-test   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const SPOT := Vector3(40, 0.1, 20)     ## open grass

var _inv: Inventory
var _manager: ZombieManager
var _screen: InventoryScreen


func _run() -> void:
	seed(777)
	_inv = _player.inventory
	_manager = get_parent().get_node("Zombies")
	_screen = get_parent().get_node("InventoryScreen")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.6)
	_test_data()
	await _test_crafting()
	await _test_placement()
	await _test_doorway()
	await _test_door()
	await _test_upkeep()
	await _test_detour()
	await _test_breaking_in()
	await _test_open_door()
	await _test_spikes()
	await _test_chest()


func _test_data() -> void:
	var problems: Array[String] = []
	for r in Items.recipes:
		if r.result == null or r.ingredients.is_empty() or r.craft_time <= 0.0:
			problems.append(r.resource_path)
		for id: StringName in r.ingredients:
			if Items.get_item(id) == null:
				problems.append("%s needs unknown %s" % [r.resource_path, id])
	for item: ItemData in Items.all():
		if item.is_structure():
			var s := item.structure
			if s.id != item.id or s.max_health <= 0.0 or Items.get_item(s.repair_item) == null:
				problems.append("structure %s" % item.id)
			if not Items.recipes.any(func(r: RecipeData) -> bool: return r.result == item):
				problems.append("%s can't be crafted" % item.id)
	_check(Items.recipes.size() >= 10 and problems.is_empty(), "recipes and structures are complete %s" % [problems])


func _test_crafting() -> void:
	_inv.take(&"wood", 999)
	_inv.take(&"scrap", 999)
	var wall := _recipe(&"wood_wall")
	_inv.add(Items.stack(&"nails", wall.ingredients[&"nails"] * 2))
	_inv.add(Items.stack(&"wood", wall.ingredients[&"wood"] * 2 + 1))
	_check(_player.crafter.enqueue(wall) == 0, "a wall takes a workbench")
	var bench := _build(&"workbench", _player.global_position + Vector3(1.8, 0, 0))
	await _wait(0.2)
	_screen.open()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_screen.crafting_panel.visible, "the crafting list shows next to the backpack")
	var panel := _screen.crafting_panel
	var tile := panel.tiles[panel.tiles.find_custom(func(t: RecipeTile) -> bool: return t.recipe == wall)]
	_check(panel.tiles.size() == Items.recipes.size() and panel._shelf.get_v_scroll_bar().max_value > panel._shelf.size.y, "every recipe is there, on a shelf that scrolls")
	await _test_fit(panel)
	# The mouse wheel used to grab the mouse back (the tests run without a window, so it is checked by the question asked).
	var pause := get_parent().get_node("PauseMenu")
	for button: MouseButton in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var turn := InputEventMouseButton.new()
		turn.button_index = button
		turn.pressed = true
		_check(not pause._wants_mouse_back(turn), "mouse button %d never hides the pointer in a menu" % button)
	_check(tile.can_make == 2 and not panel.chosen == wall, "a tile tells how many the materials reach for")
	_click(tile, MOUSE_BUTTON_LEFT)
	_check(panel.chosen == wall and not panel.craft_button.disabled, "a recipe with enough materials can be crafted")
	panel.change_amount(1)
	panel.change_amount(1)
	_check(panel.amount == 2, "the amount changes, up to what is possible")
	panel.craft_button.pressed.emit()
	_check(_player.crafter.queue.size() == 2 and _player.crafter.batches().size() == 1 and panel.craft_button.disabled, "and two are on the list")
	_player.crafter.cancel_batch(0)
	_check(_player.crafter.queue.is_empty(), "a click takes them off again")
	panel._show_kind("Medical")
	_check(panel.chosen.result.category == ItemData.Category.MEDICAL and not tile.visible, "kinds show only their own")
	panel._show_kind("Weapons")
	var on_page := func(id: StringName) -> bool: return panel.tiles.any(func(t: RecipeTile) -> bool: return t.visible and t.recipe.result.id == id)
	_check([&"lmg", &"m4", &"aa12", &"spas"].all(on_page) and panel.tiles.filter(func(t: RecipeTile) -> bool: return t.visible and t.recipe.result.legendary).size() == 9, "guns made from parts are among the weapons")
	panel._show_kind("Legends")
	await get_tree().process_frame
	await get_tree().process_frame
	_check([&"lmg", &"m4", &"aa12"].all(on_page) and get_viewport().get_visible_rect().encloses(panel.get_global_rect()) and panel.tiles.all(func(t: RecipeTile) -> bool:
		return not t.visible or panel.get_global_rect().encloses(t.get_global_rect())), "and by name on a page of their own, all in view (%s)" % panel.get_global_rect())
	panel._show_kind("All")
	panel.choose(wall)
	panel.craft()
	_screen.close()
	var back := InputEventMouseButton.new()
	back.button_index = MOUSE_BUTTON_LEFT
	back.pressed = true
	_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or pause._wants_mouse_back(back), "but a click into the game does")
	_check(_inv.count(&"wood_wall") == 0, "crafting takes time")
	await _wait(wall.craft_time + 0.3)
	_check(_inv.count(&"wood_wall") == 1 and _inv.count(&"wood") == wall.ingredients[&"wood"] + 1, "crafting uses materials and makes the item")
	_check(_player.crafter.enqueue(wall, 5) == 1, "the queue can't promise more than the materials allow")
	await _wait(wall.craft_time + 0.3)
	_check(_inv.count(&"wood_wall") == 2 and _inv.count(&"wood") == 1, "the queue finishes with the menu closed")
	_check(_player.crafter.enqueue(wall) == 0, "no materials, no crafting")
	bench.take_away()


func _click(on: Control, button: MouseButton) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	click.position = on.size * 0.5
	on._gui_input(click)


func _test_placement() -> void:
	_reset_area()
	_give(&"wood_wall", 5)
	var slot := _slot_of(&"wood_wall")
	_check(slot < _inv.hotbar_size, "kits go to the quick bar")
	var b := _player.builder
	await _tap("hotbar_%d" % (slot + 1))
	_look(0.0, -0.45)
	await _wait(0.3)
	_check(b.is_active() and b.problem == "", "build mode shows a valid spot (%s)" % b.problem)
	var mag := _player.weapons.get_mag()
	await _tap("fire")
	await _wait(0.1)
	var walls := _structures()
	_check(walls.size() == 1 and _inv.count(&"wood_wall") == 4, "a click places it and uses one kit")
	_check(_player.weapons.get_mag() == mag, "placing doesn't fire the gun")
	if walls.is_empty():
		return
	await _wait(0.1)
	var first: Structure = walls[0]
	_check(absf(first.global_position.y) < 0.05, "it stands on the ground")

	# Look a bit to the right: the next wall attaches to the end of the first.
	_look(-0.55, -0.42)
	await _wait(0.2)
	await _tap("fire")
	await _wait(0.1)
	walls = _structures()
	_check(walls.size() == 2, "a second wall can be placed")
	if walls.size() == 2:
		_check(_ends_touch(walls[0], walls[1]), "walls snap end to end")
	# Aiming at the middle of the row must offer its free end, never a taken spot.
	var taken: Vector3 = first.global_position
	var offer := b._snap_to_neighbour(first.data, taken + first.global_basis.x * 0.3, first.global_rotation.y)
	_check(not offer.is_finite() or offer.distance_to(taken) > 1.9, "snapping skips spots that are taken")
	var yaw := b._ghost.global_rotation.y
	await _tap("rotate_build")
	await get_tree().physics_frame
	_check(absf(angle_difference(yaw, b._ghost.global_rotation.y)) > 0.7, "R rotates the ghost")

	# Aiming into the first wall is refused and costs nothing.
	b._ghost.global_transform = first.global_transform
	b.problem = "Something is in the way" if b._is_blocked(first.data, first.global_transform) else ""
	_check(b.problem != "" and b.place() == null and _inv.count(&"wood_wall") == 3, "overlapping structures are refused")
	_check(b._is_blocked(first.data, Transform3D(Basis.IDENTITY, _player.global_position)), "can't build on top of the player")
	await _tap("aim")
	_check(not b.is_active(), "right mouse cancels")
	await _wait(0.1)
	_check(_structures().size() == 2 and _inv.count(&"wood_wall") == 3, "cancelling keeps the kit")

	# The last kit ends build mode, and holding the button must not start shooting.
	_inv.take(&"wood_wall", 2)
	_place(SPOT + Vector3(0, 0, 8))
	_player.item_use.activate_slot(_slot_of(&"wood_wall"))
	_look(0.0, -0.45)
	await _wait(0.2)
	_send("fire", true)
	await _wait(0.4)
	_check(not b.is_active() and _player.weapons.get_mag() == mag, "holding the button after the last kit doesn't shoot")
	_send("fire", false)
	await _wait(0.1)


## The 1.3 m pieces must fit the building doorways, placed by looking at them.
func _test_doorway() -> void:
	_reset_area()
	_give(&"barricade", 1)
	_place(Vector3(-16.4, 0.1, -15.3))
	_player.item_use.activate_slot(_slot_of(&"barricade"))
	await _aim_at(Vector3(-16.4, 0.05, -17.1), 6)
	await _wait(0.2)
	_check(_player.builder.problem == "", "a barricade fits the house doorway (%s)" % _player.builder.problem)
	var built := _player.builder.place()
	_check(built != null and absf(built.global_position.x + 16.4) < 0.2, "and is built inside it")


func _test_door() -> void:
	_reset_area()
	var door := _build(&"door", Vector3(40, 0, 18)) as DoorStructure
	await _wait(0.2)
	await _walk_forward(1.2)
	_check(_player.global_position.z > 18.2, "a closed door blocks the way (z %.1f)" % _player.global_position.z)
	_place(Vector3(40, 0.1, 19.6))
	await _aim_at(Vector3(40, 1.1, 18), 6)
	await _wait(0.1)
	await _tap("interact")
	_check(door.is_open, "E opens the door")
	_look(0.0, 0.0)
	await _walk_forward(1.2)
	_check(_player.global_position.z < 17.5, "an open door lets the player through (z %.1f)" % _player.global_position.z)
	_place(Vector3(40, 0.1, 18))
	await _wait(0.1)
	door.toggle()
	_check(door.is_open, "a door doesn't close on someone")
	_place(SPOT)
	await _wait(0.1)
	door.toggle()
	_check(not door.is_open and door.collision_layer == Layers.STRUCTURE, "closing makes it solid again")


func _test_upkeep() -> void:
	_reset_area()
	var wall := _build(&"wood_wall", Vector3(40, 0, 18.4))
	_inv.take(&"wood", 999)
	wall.health.take_damage(DamageInfo.create(300, DamageInfo.Type.ZOMBIE, wall.global_position, Vector3.FORWARD, null))
	await _aim_at(Vector3(40, 1.2, 18.4), 6)
	await _wait(0.1)
	Input.action_press("repair")
	await _wait(1.0)
	_check(wall.health.health == 200.0, "repairing without materials does nothing")
	Input.action_release("repair")
	_inv.add(Items.stack(&"wood", 10))
	await _wait(0.1)
	Input.action_press("repair")
	await _wait(0.9)
	_check(is_equal_approx(wall.health.health, 375.0) and _inv.count(&"wood") == 9, "holding F repairs for materials")
	await _wait(1.6)
	Input.action_release("repair")
	_check(wall.health.health == 500.0 and _inv.count(&"wood") == 8, "it goes on until whole, then stops (%d hp, %d wood)" % [
			wall.health.health, _inv.count(&"wood")])
	_inv.take(&"wood_wall", 99)
	Input.action_press("dismantle")
	await _wait(1.3)
	Input.action_release("dismantle")
	_check(not is_instance_valid(wall) and _inv.count(&"wood_wall") == 1, "dismantling an intact wall returns the kit")


func _test_detour() -> void:
	_reset_area()
	_player.health.invulnerable = true
	var wall := _build(&"wood_wall", Vector3(40, 0, 14))
	var z := _manager.spawn(load("res://resources/zombies/walker.tres"), Vector3(40, 0, 10), true)
	await _until(func() -> bool: return z.distance_to_player() < 2.0, 11.0)       # the last steps are a lunge, and it takes its time before that
	_check(z.distance_to_player() < 2.0, "a zombie walks around a lone wall (%.1f m away)" % z.distance_to_player())
	_check(wall.health.health == wall.health.max_health, "without wasting time on it")


func _test_breaking_in() -> void:
	_reset_area()
	_player.health.invulnerable = true
	_ring(&"wood_wall")
	await _wait(0.2)
	var walls := _structures().size()
	for i in 6:
		_manager.spawn(load("res://resources/zombies/walker.tres"), Vector3(36 + i * 1.6, 0, 8), true)
	var hurt := 0
	for i in 16:
		await _wait(1.0)
		hurt = _structures().filter(func(s: Structure) -> bool: return s.health_ratio() < 1.0).size()
		if hurt > 0 and i >= 7:
			break
	var close := _manager.alive_zombies().filter(func(z: Zombie) -> bool: return z.distance_to_player() < 1.6).size()
	_check(close == 0 and hurt > 0, "a closed ring holds at first while they tear at it (%d walls hit)" % hurt)
	var breached := -1.0
	for i in 50:
		await _wait(1.0)
		if _manager.alive_zombies().any(func(z: Zombie) -> bool: return z.in_attack_range(0.3)):
			breached = 8.0 + i
			break
	_check(breached > 0.0 and _structures().size() < walls, "six walkers break through after %.0f s" % breached)


func _test_open_door() -> void:
	_reset_area()
	_player.health.invulnerable = true
	var door := _ring(&"wood_wall", true)
	door.toggle()
	await _wait(0.2)
	var z := _manager.spawn(load("res://resources/zombies/walker.tres"), Vector3(40, 0, 10), true)
	await _wait(7.0)
	_check(z.distance_to_player() < 1.8, "zombies walk through an open door (%.1f m)" % z.distance_to_player())


func _test_spikes() -> void:
	_reset_area()
	_player.health.invulnerable = true
	var trap := _build(&"spikes", Vector3(40, 0, 15))
	var with_spikes := _manager.spawn(load("res://resources/zombies/runner.tres"), Vector3(40, 0, 11), true)
	await _wait(3.0)
	_check(with_spikes.health.health < with_spikes.health.max_health - 15.0 or not with_spikes.is_alive(),
			"spikes hurt zombies (%.0f hp left)" % with_spikes.health.health)
	_check(trap.health_ratio() < 1.0 and trap.health_ratio() > 0.5, "and wear out slowly (%.0f%%)" % (trap.health_ratio() * 100.0))
	_manager.despawn_all()
	_player.health.invulnerable = false
	_player.health.reset()
	_place(Vector3(40, 0.1, 15))
	await _wait(1.0)
	_check(_player.health.health == 100.0 and _player.global_position.y < 0.3, "the player can cross them safely")
	_reset_area()


## What people put into their own chest is theirs: no morning refills or empties it, and breaking it loses nothing.
func _test_chest() -> void:
	_reset_area()
	_inv.clear()
	for made: StringName in [&"chest", &"turret"]:
		for id: StringName in _recipe(made).ingredients:
			_inv.add(Items.stack(id, _recipe(made).ingredients[id]))
	_build(&"toolbench", _player.global_position + Vector3(1.8, 0, 0))
	await _wait(0.2)
	_check(_player.crafter.enqueue(_recipe(&"chest")) == 1 and _player.crafter.enqueue(_recipe(&"turret")) == 1, "a chest and a turret, at a gunsmith bench")
	await _wait(_recipe(&"chest").craft_time + _recipe(&"turret").craft_time + 0.5)
	_check(_inv.count(&"chest") == 1 and _inv.count(&"turret") == 1 and _inv.count(&"scrap") == 0, "both are made")
	var chest := _build(&"chest", Vector3(40, 0, 18.2)) as ChestStructure
	await _wait(0.4)
	await _aim_at(Vector3(40, 0.5, 18.2), 6)
	await _wait(0.2)
	_check(chest.box.inventory.is_empty() and chest.box not in get_tree().get_nodes_in_group("loot_container"), "a new chest is empty, and none of the town's")
	await _tap("interact")
	await _wait(0.3)
	_check(_screen.container == chest.box, "E opens it")
	_inv.transfer(_slot_of(&"turret"), chest.box.inventory)
	chest.box.inventory.add(Items.stack(&"scrap", 20))
	await _tap("interact")
	await _wait(0.2)
	_check(not _screen.is_open() and chest.box.inventory.count(&"scrap") == 20, "and closes it again without emptying it")
	var loot := get_parent().get_node("Loot") as LootDirector
	for i in 12:
		loot.restock()
	_check(chest.box.inventory.count(&"scrap") == 20 and chest.box.inventory.count(&"turret") == 1 and chest.box.inventory.slots.filter(func(s: ItemStack) -> bool: return s != null).size() == 2, "twelve mornings later it holds the same")
	chest.dismantle(_player)
	await _wait(0.1)
	_check(is_instance_valid(chest), "a full chest can't be taken apart")
	var state: Dictionary = bytes_to_var(var_to_bytes(chest.save_state()))
	var twin := _build(&"chest", Vector3(44, 0, 18.2)) as ChestStructure
	twin.load_state(state, _player.role)
	_check(twin.box.inventory.count(&"scrap") == 20 and twin.box.inventory.count(&"turret") == 1, "a saved chest comes back with what was in it")
	twin.box.inventory.clear()
	twin.dismantle(_player)
	chest.box.open_for(_player)
	await _wait(0.1)
	var before := get_tree().get_nodes_in_group("pickup").size()
	chest.health.take_damage(DamageInfo.create(9999.0, DamageInfo.Type.MELEE, chest.global_position, Vector3.FORWARD, null))
	await _wait(0.3)
	_check(not is_instance_valid(chest) and not _screen.is_open() and get_tree().get_nodes_in_group("pickup").size() == before + 2, "smashed: the lid closes, everything lies on the ground")
	_inv.clear()


# ---------------------------------------------------------------- helpers

func _reset_area() -> void:
	_manager.despawn_all()
	_player.builder.cancel()
	for s in _structures():
		s.take_away()
	_place(SPOT)
	_look(0.0, 0.0)


func _place(pos: Vector3) -> void:
	_player.global_position = pos
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_player.camera_rig.global_position = pos + Vector3.UP * 1.55


func _look(yaw: float, pitch: float) -> void:
	_player.camera_rig.yaw = yaw
	_player.camera_rig.pitch = pitch


func _walk_forward(seconds: float) -> void:
	Input.action_press("move_forward")
	await _wait(seconds)
	Input.action_release("move_forward")
	await _wait(0.1)


func _give(id: StringName, count: int) -> void:
	_inv.take(id, 999)
	_inv.add(Items.stack(id, count))


func _slot_of(id: StringName) -> int:
	return _inv.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item.id == id)


func _recipe(id: StringName) -> RecipeData:
	return Items.recipes.filter(func(r: RecipeData) -> bool: return r.result.id == id)[0]


func _structures() -> Array:
	return get_tree().get_nodes_in_group("structure")


func _build(id: StringName, pos: Vector3, yaw := 0.0) -> Structure:
	return Structure.spawn(get_tree().get_first_node_in_group("structure_root"), Items.get_item(id).structure,
			Transform3D(Basis(Vector3.UP, yaw), pos))


## Closes a 4 x 4 m square around the player. With a door, one side gets it plus shorter pieces.
func _ring(id: StringName, with_door := false) -> DoorStructure:
	var door: DoorStructure = null
	for side in 4:
		var yaw := side * PI * 0.5
		var out := Vector3(0, 0, -2).rotated(Vector3.UP, yaw)
		var along := Vector3.RIGHT.rotated(Vector3.UP, yaw)
		if side == 0 and with_door:
			door = _build(&"door", Vector3(40, 0, 20) + out) as DoorStructure
			_build(id, Vector3(40, 0, 20) + out + along * 1.65)
			_build(id, Vector3(40, 0, 20) + out - along * 1.65)
			continue
		for k in [-1.0, 1.0]:
			_build(id, Vector3(40, 0, 20) + out + along * k, yaw)
	return door


func _ends_touch(a: Structure, b: Structure) -> bool:
	for i in [-0.5, 0.5]:
		for j in [-0.5, 0.5]:
			var pa: Vector3 = a.global_position + a.global_basis.x * a.data.size.x * i
			var pb: Vector3 = b.global_position + b.global_basis.x * b.data.size.x * j
			if pa.distance_to(pb) < 0.05:
				return true
	return false


## The backpack, crafting and health are on the screen in full, whatever the window looks like.
func _test_fit(panel: CraftingPanel) -> void:
	var root := _screen.root_control
	var row := _screen.get_node("Root/Center/Row") as Control
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for size_: Vector2 in [Vector2(1600, 900), Vector2(1600, 1200), Vector2(2100, 900), Vector2(1280, 720), Vector2(1024, 600), Vector2(800, 600)]:
		root.size = size_
		root.position = Vector2.ZERO
		for health in [false, true]:
			_screen.show_page(health)
			for i in 4:
				await get_tree().process_frame
			var r := row.get_global_rect()
			_check(Rect2(Vector2.ZERO, size_).encloses(r) and r.size.x > size_.x * 0.45, "%s fits into %d x %d (%s)" % ["health" if health else "crafting", size_.x, size_.y, r])
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sick := _screen.health_panel
	var w := _player.wounds
	_check(sick.is_visible_in_tree() and not panel.is_visible_in_tree(), "health has a page of its own")
	w.mark("Claw marks", [&"left leg"] as Array[StringName])
	w.bleed()
	w.infect(30.0)
	_check(HealthPanel.trouble(_player) and sick._color_of(&"left leg") == HudDraw.RED, "it shows what is wrong, and where")
	_check(HealthPanel.minutes_left(0.0, 1.0) > HealthPanel.minutes_left(40.0, 1.0) and HealthPanel.minutes_left(40.0, 1.0) > 8.0, "and how long is left (%.0f minutes after a bite)" % HealthPanel.minutes_left(40.0, 1.0))
	_check(sick.remedy("sick") < 0, "no medicine, no cure")
	_inv.add(Items.stack(&"antibiotics"))
	_inv.add(Items.stack(&"bandage"))
	await _wait(0.1)
	_check(not (sick._buttons.sick as Button).disabled and not (sick._buttons.wound as Button).disabled, "with it there is a button")
	(sick._buttons.wound as Button).pressed.emit()
	await _wait(4.5)
	_check(not w.bleeding and w.marks[0].tended, "one press bandages it")
	(sick._buttons.sick as Button).pressed.emit()
	await _wait(6.0)
	_check(w.infection < 15.0, "and another takes the medicine (%.0f)" % w.infection)
	w.marks.clear()
	w.treat(100.0)
	_player.health.reset()
	_screen.show_page(false)
	await get_tree().process_frame
