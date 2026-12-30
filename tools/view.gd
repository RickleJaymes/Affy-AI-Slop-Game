## A picture of a zone from a seed: -- <zone> <out.png> [place=puzzle0|gate|vault|lantern0|cell<n>|top] [seed] [back]
extends Node3D

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var t := Time.get_ticks_msec()
	var maze := Maze.new()
	add_child(maze)
	var plan := MazePlan.make(int(a[0]), int(a[3]) if a.size() > 3 else 3)
	maze.build(plan)
	print("built in %d ms, %d nodes" % [Time.get_ticks_msec() - t, get_tree().get_node_count()])
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 58
	cam.far = 900
	for shot: String in a[2].split(","):
		var at := plan.gate
		var look := at + Vector3(0, 0, -10)
		if shot.begins_with("puzzle"):
			at = plan.room_middle(plan.room("puzzle", int(shot.right(1))))
			look = at + Vector3(0, 0.9, 0)
			at += Vector3(1.0, 0, 7.6)
		elif shot.begins_with("lantern"):
			at = plan.room_middle(plan.room("lantern", int(shot.right(1))))
			maze.light_lantern(int(shot.right(1)))
			look = at + Vector3(0, 1, 0)
			at += Vector3(3, 0, 4)
		elif shot == "vault":
			at = plan.edge_at(plan.vault_edge)
			var c := plan.ends(plan.vault_edge)
			var out := plan.middle(c.x if not plan._is_vault(c.x) else c.y)
			look = at + Vector3(0, 2.6, 0)
			at = at.lerp(out, 1.55)
		elif shot.begins_with("cell"):
			var c := int(shot.trim_prefix("cell"))
			at = plan.middle(c)
			for n in plan.neighbours(c):
				if plan.open[plan.edge(c, n)]:
					look = plan.middle(n) + Vector3(0, 1.4, 0)
					at = at.lerp(plan.middle(n), -0.35)
		cam.position = at + Vector3(0.4, 2.0, 0)
		cam.look_at(look + Vector3(0, 0.6, 0))
		if shot == "top":
			var w := plan.size * 6.0
			cam.position = Vector3(w * 0.5, 95, w * 1.25)
			cam.look_at(Vector3(w * 0.5, 0, w * 0.5))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[1], shot])
		print(shot, " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
