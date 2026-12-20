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
	# UI check: pause menu with the settings panel open.
	var pause := get_tree().current_scene.get_node("PauseMenu")
	pause.set_paused(true)
	pause._show_settings(true)
	for f in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("shot_pause.png"))
	print("screenshots saved to ", out_dir)
	get_tree().quit()
