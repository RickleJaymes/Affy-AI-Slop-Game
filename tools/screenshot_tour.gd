## Captures screenshots from several viewpoints for visual review.
## Run (needs a display): godot --path . -- --screenshots=<output dir>
extends Node

## [player position, camera yaw (deg), camera pitch (deg), aiming]
const SHOTS := [
	[Vector3(0, 0, 6), 0.0, -8.0, false],
	[Vector3(-4, 0, -8), 140.0, -5.0, false],
	[Vector3(-15, 0, -20), 180.0, -10.0, false],
	[Vector3(26, 0, -14), 35.0, 5.0, false],
	[Vector3(3, 0, 12), -60.0, -2.0, true],
]

var argument := ""
var out_dir := ""


func _ready() -> void:
	out_dir = argument
	_run.call_deferred()


func _run() -> void:
	if argument.ends_with(":build"):
		out_dir = argument.trim_suffix(":build")
		var who := get_tree().get_first_node_in_group("player") as Player
		who.input_override = true
		await _frames(5)
		await _build_shots(who)
		App.quit(get_tree())
		return
	if argument.ends_with(":loot"):
		out_dir = argument.trim_suffix(":loot")
		var pl := get_tree().get_first_node_in_group("player") as Player
		pl.input_override = true
		await _frames(5)
		await _loot_shots(pl)
		App.quit(get_tree())
		return
	if argument.ends_with(":zombies"):   # --screenshots=<dir>:zombies captures only the horde shots
		out_dir = argument.trim_suffix(":zombies")
		var p := get_tree().get_first_node_in_group("player") as Player
		p.input_override = true
		await _frames(5)
		await _zombie_shots(p)
		App.quit(get_tree())
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	player.input_override = true
	var hint := get_tree().current_scene.get_node_or_null("HUD/Hint")
	for i in SHOTS.size():
		var s: Array = SHOTS[i]
		player.global_position = s[0]
		player.reset_physics_interpolation()
		player.camera_rig.yaw = deg_to_rad(s[1])
		player.camera_rig.pitch = deg_to_rad(s[2])
		player.camera_rig.global_position = s[0] + Vector3.UP * 1.55
		player.model.rotation.y = deg_to_rad(s[1])
		if s[3]:
			Input.action_press("aim")
		for f in 45:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join("shot_%d.png" % i))
		Input.action_release("aim")
	await _combat_shots(player)

	# UI check: pause menu with the settings panel open.
	var pause := get_tree().current_scene.get_node("PauseMenu")
	pause.set_paused(true)
	pause._show_settings(true)
	for f in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("shot_pause.png"))
	print("screenshots saved to ", out_dir)
	App.quit(get_tree())


func _combat_shots(player: Player) -> void:
	var rig := player.camera_rig
	# Rifle, low ready, walking pose at rest.
	_place(player, Vector3(14, 0, 29), 15.0, -6.0)
	await _frames(30)
	_save("combat_low_ready")
	# Aimed full-auto at a dummy: capture mid-burst.
	Input.action_press("aim")
	await _aim_at(player, Vector3(14, 1.15, 20))
	Input.action_press("fire")
	for i in 3:
		await _frames(2)
		_save("combat_fire_%d" % i)
	Input.action_release("fire")
	# Hold a muzzle flash on screen long enough to capture it.
	player.weapons._flash.flash()
	player.weapons._flash._timer = 5.0
	await _frames(3)
	_save("combat_flash")
	# Spray a wall for bullet decals, then look at it.
	_place(player, Vector3(-15, 0, -12), 180.0, 0.0)
	await _frames(10)
	await _aim_at(player, Vector3(-17.5, 1.6, -17))
	Input.action_press("fire")
	await get_tree().create_timer(1.2).timeout
	Input.action_release("fire")
	await _frames(20)
	_save("combat_decals")
	Input.action_release("aim")
	# Pistol aim pose.
	_tap(player, 2)
	_place(player, Vector3(-1, 0, 2), -20.0, -3.0)
	Input.action_press("aim")
	await _frames(40)
	_save("combat_pistol")
	Input.action_release("aim")
	# Machete wind-up.
	_tap(player, 3)
	_place(player, Vector3(-3, 0, -1.4), 0.0, -8.0)
	rig.yaw = deg_to_rad(-35.0)
	await _frames(30)
	rig.yaw = deg_to_rad(80.0)   # side view of the swing
	await _frames(20)
	Input.action_press("fire")
	for i in 6:
		await _frames(1)
		print("swing progress %.2f" % player.weapons.swing_progress())
		_save("combat_melee_%d" % i)
	Input.action_release("fire")


func _build_shots(player: Player) -> void:
	var screen := get_parent().get_node("InventoryScreen") as InventoryScreen
	for id: StringName in [&"wood", &"scrap", &"wood_wall", &"door", &"metal_wall", &"spikes"]:
		player.pick_up(Items.stack(id, {&"wood": 22, &"scrap": 9}.get(id, 3)))
	# A small base on the grass, one piece of each kind, walls at different damage.
	var root := get_tree().get_first_node_in_group("structure_root")
	var pieces := [["wood_wall", -3.65, 1.0], ["door", -2.0, 1.0], ["wood_wall", -0.35, 0.45], ["metal_wall", 1.65, 1.0],
			["metal_wall", 3.65, 0.3], ["barricade", 5.3, 1.0]]
	for p in pieces:
		var s := Structure.spawn(root, Items.get_item(p[0]).structure, Transform3D(Basis.IDENTITY, Vector3(40 + p[1], 0, 14)))
		s.health.health = s.data.max_health * p[2]
		s._on_health_changed()
	Structure.spawn(root, Items.get_item(&"spikes").structure, Transform3D(Basis.IDENTITY, Vector3(41.5, 0, 16.2)))
	_place(player, Vector3(39.6, 0, 19.5), 0.0, -9.0)
	await _frames(12)
	_save("build_pieces")
	screen.open()
	player.crafter.enqueue(Items.recipes[0], 2)
	await _frames(6)
	_save("build_crafting")
	screen.close()
	await get_tree().create_timer(2.5).timeout   # let the pickup messages fade
	# Ghost snapping onto the end of the row.
	_place(player, Vector3(46.4, 0, 17.6), 0.0, -14.0)
	player.item_use.activate_slot(player.inventory.slots.find_custom(func(s: ItemStack) -> bool:
		return s and s.item.id == &"wood_wall"))
	await _frames(12)
	_save("build_ghost")
	player.builder.cancel()
	# Damaged wall prompt, zombies at the wall.
	var manager := get_parent().get_node("Zombies") as ZombieManager
	player.health.invulnerable = true
	for i in 9:
		manager.spawn(load("res://resources/zombies/walker.tres"), Vector3(37 + i * 0.8, 0, 11.5), true)
	_place(player, Vector3(39.8, 0, 16.0), -8.0, -10.0)
	await _frames(30)
	_save("build_siege")


func _loot_shots(player: Player) -> void:
	var screen := get_parent().get_node("InventoryScreen") as InventoryScreen
	# Kitchen corner of the house, looking at the fridge.
	_place(player, Vector3(-18.0, 0, -22.6), 40.0, -12.0)
	await _frames(14)
	_save("loot_prompt")
	var fridge := player.interactor.focused.body as LootContainer
	for id: StringName in [&"scrap", &"wood", &"medkit", &"energy_bar", &"soda", &"bat", &"canned_food"]:
		player.pick_up(Items.stack(id, 14 if id in [&"scrap", &"wood"] else 1))
	player.needs.water = 21.0
	fridge._on_interacted(player)
	await _frames(12)
	screen._on_slot_pressed(screen.hotbar_grid.get_child(3), MOUSE_BUTTON_LEFT, false)
	await _frames(2)
	_save("loot_container")
	screen.close()
	await _frames(8)
	_save("loot_open_fridge")
	# Every kind of pickup laid out on the road, with every kind of container behind it.
	_place(player, Vector3(20, 0, 4.5), 0.0, -14.0)
	var all := Items.all()
	for i in all.size():
		Pickup.spawn(get_parent(), ItemStack.create(all[i]), Vector3(17.4 + (i % 7) * 0.9, 0, 1.6 - (i / 7) * 1.0))
	var kinds := ["crate", "fridge", "cabinet", "medbox", "toolbox", "locker", "trunk"]
	for i in kinds.size():
		var c: LootContainer = load("res://scenes/inventory/loot_container.tscn").instantiate()
		c.data = load("res://resources/containers/%s.tres" % kinds[i])
		c.position = Vector3(15.6 + i * 1.5, 0, -1.6)
		get_parent().add_child(c)
	await _frames(14)
	_save("loot_items")
	_place(player, Vector3(-4.6, 0, -0.6), 20.0, -10.0)   # behind the red car
	await _frames(12)
	_save("loot_trunk")


func _zombie_shots(player: Player) -> void:
	var manager := get_parent().get_node("Zombies") as ZombieManager
	var types := []
	for id in ["walker", "runner", "tank"]:
		types.append(load("res://resources/zombies/%s.tres" % id))
	player.health.invulnerable = true
	player.weapons.equip(0)
	# Line-up of the three types.
	_place(player, Vector3(0, 0, 14), 0.0, -4.0)
	for i in 3:
		var z := manager.spawn(types[i], Vector3(-0.6 + i * 1.7, 0, 9.0))
		z.rotation.y = PI
		z.change_state(&"idle")
	await _frames(12)
	_save("zombie_types")
	manager.despawn_all()
	# Horde closing in, with a tank and corpses.
	_place(player, Vector3(0, 0, 8), 0.0, -7.0)
	for i in 34:
		var p := Vector3(randf_range(-9, 10), 0, randf_range(-22, 1))
		manager.spawn(types[2] if i == 0 else (types[1] if i % 6 == 0 else types[0]), p, true)
	await _frames(14)
	_save("horde")
	for i in 6:
		var z: Zombie = manager.alive_zombies()[i]
		z.health.take_damage(DamageInfo.create(9999, DamageInfo.Type.BULLET, z.global_position, Vector3.FORWARD, player))
	await _frames(12)
	_save("horde_close")
	player.health.invulnerable = false
	player.health.take_damage(DamageInfo.create(75, DamageInfo.Type.ZOMBIE, player.global_position, Vector3.FORWARD, null))
	await _frames(3)
	_save("hurt")
	player.health.take_damage(DamageInfo.create(75, DamageInfo.Type.ZOMBIE, player.global_position, Vector3.FORWARD, null))
	await get_tree().create_timer(2.6).timeout
	_save("game_over")


func _place(player: Player, pos: Vector3, yaw_deg: float, pitch_deg: float) -> void:
	player.global_position = pos
	player.reset_physics_interpolation()
	player.camera_rig.yaw = deg_to_rad(yaw_deg)
	player.camera_rig.pitch = deg_to_rad(pitch_deg)
	player.camera_rig.global_position = pos + Vector3.UP * 1.55
	player.model.rotation.y = deg_to_rad(yaw_deg)


func _tap(player: Player, slot: int) -> void:
	player.weapons.equip(slot - 1)


func _aim_at(player: Player, target: Vector3) -> void:
	var rig := player.camera_rig
	for i in 20:
		var dir := target - rig.camera.global_position
		rig.yaw = atan2(-dir.x, -dir.z)
		rig.pitch = asin(dir.normalized().y)
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(id: String) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Player
	print("%s: player %s cam %s yaw %.2f pitch %.2f" % [id, pl.global_position, pl.camera_rig.camera.global_position, pl.camera_rig.yaw, pl.camera_rig.pitch])
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(id + ".png"))
