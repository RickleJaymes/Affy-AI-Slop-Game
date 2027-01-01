## Pictures of the running game: -- <out prefix> <step,step,...>
## Steps: title page:<p> yard zone:<n> wait:<s> at:<x>:<z>:<yaw degrees>:<pitch> cell:<n> fight as:<id> shot:<name> open:<notebook|mirror> note:<i> map puzzle:<i>
extends Node

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Game.testing = true
	var main: Node = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	for step: String in a[1].split(","):
		var w := step.split(":")
		match w[0]:
			"title":
				await main.call("show_menu")
			"page":
				main.menu.show_page(w[1])
			"as":
				Game.character = StringName(w[1])
			"rich":
				if Game.run.is_empty():
					Game.run = Game.fresh()
					Game.run.seed = 5
				Game.run.scrap = 900
				Game.run.nerve = 12
				Game.run.yard = {"bench": 3, "locker": 2, "kitchen": 2, "tower": 2, "bunks": 2}
				Game.run.hours = [true, true, true, true, false]
				Game.run.clears = [1, 1, 1, 1, 0]
			"yard", "zone":
				if Game.run.is_empty():
					Game.run = Game.fresh()
					Game.run.seed = 5
				await main.call("show_level", {"zone": 5 if w[0] == "yard" else int(w[1]), "seed": int(w[2]) if w.size() > 2 else 3, "heat": 0, "serial": 1})
			"wait":
				await get_tree().create_timer(float(w[1])).timeout
			"quiet":
				Game.world.hud._lines.clear()
				Game.world.hud._next_line()
				Game.world.hud._big = 0.0
				Game.world.hud._hints.clear()
			"solved":                                   # all three; "solved:1": and the clock is in somebody's pocket
				Game.world.st.solved = [true, true, true]
				if w.size() > 1:
					Game.world.st.vault = true
					Game.world.st.hour = true
			"walked":                                   # a good part of the map
				for i in Game.world.plan.size * Game.world.plan.size:
					if i % 7 != 0:
						Game.world.st.cells[i] = true
			"part":                                     # right in front of one part of a puzzle: puzzle:part
				var t := Game.world.maze.puzzles[int(w[1])].parts[int(w[2])]
				var c := Game.world.plan.room_middle(Game.world.plan.room("puzzle", int(w[1])))
				var way := ((c - t.global_position) * Vector3(1, 0, 1)).normalized()
				Game.world.player.position = t.global_position * Vector3(1, 0, 1) + way * 1.5 + Vector3(0, 0.1, 0)
				Game.world.player.reset_physics_interpolation()
				Game.world.player.cam.reset(Game.world.player.position, atan2(way.x, way.z))
			"grabbed":
				var g := Game.world.horde.spawn(Game.world.player.position + Game.world.player.flat_way() * 0.9, 0)
				g.look_at(Game.world.player.position)
				g.prey = 1
				g.set_state(Dead.GRIP)
				Game.world.player.bot = false
				Game.world.player.held_by = g.id
				Game.world.player.struggle = 0.45
			"floored":
				var g := Game.world.horde.spawn(Game.world.player.position + Game.world.player.flat_way() * 1.5, 0)
				g.set_state(Dead.FLOOR)
			"god":
				Game.world.player.god = true
			"slip":
				Game.world.director._slip_left = 999.0
				Net.tell("slip", [w[1] == "1"])
				Game.world.local.mood.night = float(w[1])
			"mow":                                      # so many seconds in
				if Game.world.st.mow == 0:
					Net.tell("mow", [])
				Game.world.rows.mow_t = float(w[1])
				Game.world.maze.rows.put_harvester(float(w[1]))
				Game.world.maze.rows.cut_until(float(w[1]))
			"surge":                                    # so many seconds in
				var f := Game.world.freight
				if Game.world.st.surge == 0:
					Net.tell("surge", [f._by_distance(Game.world.player.position)])
				while f.surge_t < float(w[1]) - 0.1:
					f._run_surge(0.05)
				f.mood.night = float(f.mood.out)
				f.mood._move(1.0)
			"open":                                     # so many seconds after the clocks are right; or a page of the screen
				if not w[1].is_valid_float():
					Game.world.hud.call(w[1])
				else:
					var ms := Game.world.street
					if Game.world.st.open == 0:
						Net.tell("open", [range(Game.world.plan.shops.size())])
					while ms.open_t > -50.0 and ms.open_t < float(w[1]) - 0.1:
						ms._run_opening(0.05)
			"shop":                                     # in front of one
				var sh: Dictionary = Game.world.plan.shops[int(w[1])]
				Game.world.player.position = sh.at + sh.out * 4.6 + Vector3(0, 0.1, 0)
				Game.world.player.reset_physics_interpolation()
				Game.world.player.cam.reset(Game.world.player.position, atan2(sh.out.x, sh.out.z) + 0.25)
			"dollat":
				var dl: Dictionary = Game.world.plan.dolls[int(w[1])]
				var mid := Game.world.plan.middle(dl.cell)
				var way := ((mid - dl.at) as Vector3).normalized()
				Game.world.player.position = dl.at + way * 4.0 + Vector3(0, 0.1, 0)
				Game.world.player.reset_physics_interpolation()
				Game.world.player.cam.reset(Game.world.player.position, atan2(way.x, way.z) + 0.2)
			"man":                                      # in front of whoever stands under a lamp
				var m: Node3D = Game.world.freight.watcher
				if m:
					var way := (Game.world.plan.origin("yard") + Vector3(15, 0, 15) - m.position).normalized()
					Game.world.player.position = m.position + way * 8.0 + Vector3(0, 0.1, 0)
					Game.world.player.reset_physics_interpolation()
					Game.world.player.cam.reset(Game.world.player.position, atan2(way.x, way.z) + 0.12)
			"box":
				Net.ask("box", [int(w[1]), false])
			"tobox":
				var b := Game.world.plan.boxes[int(w[1])]
				var o := Basis(Vector3.UP, b.yaw) * Vector3(0.5, 0, -3.4)
				Game.world.player.position = b.at + o + Vector3(0, 0.1, 0)
				Game.world.player.reset_physics_interpolation()
				Game.world.player.cam.reset(Game.world.player.position, b.yaw + PI)
			"cellof":                                   # tunnel or steel
				var c: int = Game.world.plan.tunnels[int(w[1])]
				var along := Game.world.plan.open[Game.world.plan.edge(c, c + 1)] == 1
				Game.world.player.position = Game.world.plan.middle(c) + (Vector3(6, 0.1, 0) if along else Vector3(0, 0.1, 6))
				Game.world.player.reset_physics_interpolation()
				Game.world.player.cam.reset(Game.world.player.position, PI / 2 if along else 0.0)
			"tell":
				Net.tell(w[1], [int(w[2])] if w.size() > 2 else [])
			"by":                                       # in front of a wall the story opens
				var e: int = Game.world.plan.extra[w[1]]
				var cs := Game.world.plan.ends(e)
				var from := Game.world.plan.middle(cs.x if Game.world.plan.room_of(cs.x) < 0 else cs.y)
				var to := Game.world.plan.edge_at(e) - from
				Game.world.player.position = from - to * 0.55 + Vector3(0, 0.1, 0)
				Game.world.player.reset_physics_interpolation()
				Game.world.player.cam.reset(Game.world.player.position, atan2(-to.x, -to.z))
			"lore":
				Game.run.lore = Lore.PAGES.keys()
				Game.run.wear = {String(Game.character): "straw"}
				Game.world.player.refit()
			"page_":
				Game.world.hud.read_page(Lore.PAGES[w[1]][0], Lore.PAGES[w[1]][1])
			"watch":
				Net.tell("watch", [Game.world.player.position + Game.world.player.flat_way() * 13.0 + Game.world.player.cam.basis.x * 1.3, Game.world.player.cam.yaw + PI])
			"extra":
				Net.tell("found", [w[1]])
			"at", "cell", "puzzle", "in":
				var p := Vector3.ZERO
				var yaw := 0.0
				if w[0] == "at":
					p = Vector3(float(w[1]), 0.1, float(w[2]))
					yaw = deg_to_rad(float(w[3]))
				elif w[0] == "in":                          # place:x:z:yaw:pitch, in the place's own metres
					p = Game.world.plan.origin(w[1]) + Vector3(float(w[2]), 0.1, float(w[3]))
					yaw = deg_to_rad(float(w[4]))
				elif w[0] == "puzzle":
					p = Game.world.plan.room_middle(Game.world.plan.room("puzzle", int(w[1]))) + Vector3(0.6, 0.1, 5.0)
				else:
					var c := int(w[1])
					p = Game.world.plan.middle(c)
					for n in Game.world.plan.neighbours(c):
						if Game.world.plan.open[Game.world.plan.edge(c, n)]:
							var to := Game.world.plan.middle(n) - p
							yaw = atan2(-to.x, -to.z)
				var pl := Game.world.player
				pl.position = p
				pl.reset_physics_interpolation()
				pl._yaw = yaw
				pl.cam.reset(p, yaw)
				if w[0] == "at" and w.size() > 4:
					pl.cam.pitch = float(w[4])
				elif w[0] == "in" and w.size() > 5:
					pl.cam.pitch = float(w[5])
			"swing":
				Game.world.player.cam.yaw += deg_to_rad(float(w[1]))
				Game.world.player.cam.pitch = float(w[2])
			"fight":
				var pl := Game.world.player
				for i in 3:
					var d := Game.world.horde.spawn(pl.position + pl.flat_way() * (2.4 + i * 1.5) + pl.cam.basis.x * (i - 1) * 0.9, i if w.size() < 2 else int(w[1]))
					d.look_at(pl.position)
					Game.world.horde.wake(d, 1)
			"strike":
				Game.world.player.strike(w.size() > 1)
			"note":
				Game.world.hud.read(Game.world.plan.notes[int(w[1])])
			"map":
				Game.world.hud.map.visible = true
			"seen":
				for c in Game.world.plan.size * Game.world.plan.size:
					if c % 3 > 0 or c < 90:
						Game.world.st.cells[c] = true
			"results":
				Game.world.hud.results({"zone": Game.world.zone, "time": 512, "fast": true, "clean": true, "marks": false, "dare": true, "scrap": 80, "nerve": 3, "kills": 4, "deaths": 0})
			"ending":
				Game.world.hud.show_ending(w[1])
			"shot":
				for i in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], w[1]])
				print(w[1], " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
