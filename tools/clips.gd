## The moves of the dead as strips of pictures: -- <out.png> <clip,clip,...>
extends Node3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.42, 0.48, 0.55)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.6, 0.66, 0.78)
	e.environment.ambient_light_energy = 0.8
	add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var t0 := Time.get_ticks_msec()
	ZedClips.library()
	print("baked in %d ms" % (Time.get_ticks_msec() - t0))
	var list: Array = a[1].split(",")
	const N := 8
	for y in list.size():
		for x in N:
			var z := Zed.new()
			z.position = Vector3((x - (N - 1) * 0.5) * 1.5, -y * 2.15, 0)
			z.rotation.y = -PI / 2 + 0.5
			add_child(z)
			z.dress(People.dead(&"dummy", y))
			z.play(StringName(list[y]), 0.0)
			z.anim.advance(ZedClips.CLIPS[StringName(list[y])][0] * x / (N - 0.999))
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	var view := get_viewport().get_visible_rect().size
	var need := maxf(list.size() * 2.2, N * 1.55 * view.y / view.x) * 0.5 / tan(deg_to_rad(12))
	cam.position = Vector3(0, 0.95 - (list.size() - 1) * 1.07, need)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
