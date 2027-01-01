## The special ones side by side, front and back: -- <out.png> [clip overrides]
extends Node3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.3, 0.34, 0.4)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.6, 0.66, 0.78)
	e.environment.ambient_light_energy = 0.8
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var show := [[1, &"tow_wind", 0.3], [1, &"tow_pull", 0.2], [2, &"carry", 0.0], [2, &"heave", 0.75], [3, &"cart", 0.1], [4, &"bell_walk", 0.1], [4, &"ring", 0.45], [5, &"plates", 0.1], [6, &"stand", 0.0], [6, &"jog", 0.1], [7, &"carl_run", 0.1], [7, &"carl_slam", 0.7], [8, &"watch", 0.5]]
	for y in 2:
		for x in show.size():
			var z := Zed.new()
			add_child(z)
			z.become(x, show[x][0], x, Vector3((x - show.size() * 0.5 + 0.5) * 2.1, -y * 3.9, 0), PI + 0.5 if y == 0 else 0.5)
			z.play(show[x][1], 0.0)
			z.clip = show[x][1]
			z.phase = [0, 1, 2][0] if x != 0 else 1
			z.anim.advance(show[x][2])
			if z.gear:
				Gear.frame(z, 0.0)
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	cam.position = Vector3(0, -0.6, 36)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
