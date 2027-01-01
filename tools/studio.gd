## Pictures of single models on a turntable, no level needed.  godot --path . res://tools/studio.tscn -- <out dir> <name,name>
extends Node3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.52, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.62, 0.75)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.75, 0)
	sun.light_energy = 1.7
	sun.light_color = Color(1, 0.93, 0.82)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var s := Shape.new()
	s.box(Vector3(0, -0.05, 0), Vector3(60, 0.1, 60), Color(0.33, 0.33, 0.34))
	floor_mesh.mesh = s.commit()
	add_child(floor_mesh)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 32
	var tests := {}
	var x := 0.0
	var sheet: Array = args[1].split(",")
	var wide := 0.0
	var tall := 0.3
	for name: String in sheet:
		var what := name.split(":")
		var mesh: Mesh
		if People.CAST.has(StringName(what[0])):
			mesh = People.survivor(StringName(what[0]))
		elif what[0] in ["dummy", "dont_know", "pretender", "warm", "dukes"]:
			mesh = People.dead(StringName(what[0]), int(what[1]) if what.size() > 1 else 0)
		elif Arsenal.is_gun(StringName(what[0])):
			mesh = Guns.whole(StringName(what[0]))
		elif what[0] in ["deer", "crow", "rat"]:
			mesh = (Critters as GDScript).call(what[0])
		elif what[0] == "pine":
			mesh = Flora.pine(int(what[1]), what.size() > 2)
		elif what[0] in ["corn", "dead_tree"]:
			mesh = (Flora as GDScript).call(what[0], 3)
		elif what[0] == "grass":
			mesh = Flora.grass(3, [Color(0.34, 0.42, 0.17), Color(0.45, 0.48, 0.24)])
		elif what[0] == "bush":
			mesh = Flora.bush(3, [Color(0.3, 0.4, 0.16), Color(0.4, 0.46, 0.2)])
		else:
			mesh = Props.get_mesh(what[0], int(what[1]) if what.size() > 1 else 0)
		var box := mesh.get_aabb()
		var gap := maxf(box.size.x, 0.1) + 0.3
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = Vector3(x - box.position.x, 0, 0)
		if Arsenal.is_gun(StringName(what[0])):
			node.rotation.y = PI / 2
			node.position = Vector3(x - box.position.z, 0.3, 0)
			gap = box.size.z + 0.15
		if "back" in what:
			node.rotation.y = PI
			node.position.x = x + box.end.x
		add_child(node)
		x += gap
		wide = x
		tall = maxf(tall, box.end.y)
		tests[name] = "%d tris, %.1f x %.1f x %.1f m" % [mesh.surface_get_arrays(0)[0].size() / 3, box.size.x, box.size.y, box.size.z]
	print(tests)
	var view := get_viewport().get_visible_rect().size
	var need := maxf(tall * 1.15, wide * view.y / view.x) * 0.5 / tan(deg_to_rad(16))
	cam.position = Vector3(wide * 0.5 - need * 0.35, tall * 0.62, -need * 1.02)
	cam.look_at(Vector3(wide * 0.5 - 0.2, tall * 0.46, 0))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
