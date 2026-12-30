## Draws the icon: a dead man's face, big and plain.  -- <out.png>
extends Node

func _ready() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1024, 1024)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.93, 0.42, 0.16)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.5, 0.55, 0.8)
	e.environment.ambient_light_energy = 0.7
	v.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, PI - 0.9, 0)
	sun.light_color = Color(1.0, 0.86, 0.62)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	v.add_child(sun)
	for x: float in [-1.0, 1.0]:                          # the walls
		var w := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(1.0, 6, 3)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.27, 0.34)
		b.material = m
		w.mesh = b
		w.position = Vector3(x * 0.95 - 0.12, 1.5, 2.2)
		v.add_child(w)
	var d := Body.new()
	d.setup(People.dead(&"dummy", 8), true, 0.3)
	v.add_child(d)
	d.reach = 0.0
	d.animate(0.016)
	var cam := Camera3D.new()
	cam.fov = 21.0
	v.add_child(cam)
	cam.look_at_from_position(Vector3(-0.35, 1.72, -1.75), Vector3(0.0, 1.665, 0))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
