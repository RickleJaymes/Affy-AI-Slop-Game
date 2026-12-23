## Takes the portrait on the app icon. Run through tools/make_app_icon.sh (needs a display).
extends "res://tools/preview.gd"


func _initialize() -> void:
	await process_frame
	out = OS.get_cmdline_user_args()[0]
	stage = Node3D.new()
	var view := SubViewport.new()
	view.size = Vector2i(1024, 1024)
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.7, 0.8)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	# A cold key from the left, and the fire behind it on both edges.
	for l: Array in [[Vector3(-30, 205, 0), 3.4, Color(0.8, 0.95, 0.85)], [Vector3(-8, 62, 0), 5.0, Color(1, 0.36, 0.1)], [Vector3(-8, -62, 0), 5.0, Color(1, 0.36, 0.1)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = true
		stage.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 10.4
	stage.add_child(cam)
	_person("zombie_runner", Vector3.ZERO)
	var sk := stage.get_child(-1) as Skeleton3D
	sk.set_bone_pose_rotation(sk.find_bone("head"), Quaternion.from_euler(Vector3(-0.12, 0.1, 0.2)))
	cam.look_at_from_position(Vector3(0.3, 1.5, -1.75), Vector3(0.0, 1.655, 0))
	for i in 6:
		await process_frame
	view.get_texture().get_image().save_png(out + "/portrait.png")
	quit()
