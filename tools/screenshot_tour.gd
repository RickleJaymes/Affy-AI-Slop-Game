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

var out_dir := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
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
	_place(player, Vector3(1, 0, 2), 15.0, -6.0)
	await _frames(30)
	_save("combat_low_ready")
	# Aimed full-auto at a dummy: capture mid-burst.
	Input.action_press("aim")
	await _aim_at(player, Vector3(3, 1.15, -8))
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
