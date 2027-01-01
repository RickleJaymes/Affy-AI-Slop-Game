## Builds whole mazes and checks on foot, square by square, that everything can be got to in every phase: -- <zone> [mazes] [from which on]
extends Node

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var zone := int(a[0])
	var bad := 0
	var t := Time.get_ticks_msec()
	for s in range(int(a[2]) if a.size() > 2 else 0, (int(a[2]) if a.size() > 2 else 0) + (int(a[1]) if a.size() > 1 else 12)):
		var plan := MazePlan.make(zone, s * 77 + 3)
		var m := Maze.new()
		add_child(m)
		m.build(plan)
		if plan.tiles.is_point_solid(plan.tile(plan.gate)):
			bad += 1
			print("something stands on the gate, seed ", s)
		for name: String in plan.extra:                   # what the story opens is open; the harvester is where it ends up
			m.open_extra(name, true, true)
		if m.rows and s % 2 == 0:
			m.rows.start_harvest()
			m.rows.end_harvest()
		for ph in 7:
			if ph > 0:
				m.shift_to(ph, true)
			var goals := []
			for i in plan.notes.size():
				goals.append(["note %d" % i, plan.notes[i].at, 1.9])
			for l in plan.loot:
				goals.append([l.kind, l.at, 1.15])
			for i in 3:
				for k in m.puzzles[i].parts.size():
					goals.append(["%s part %d" % [plan.riddles[i].title, k], m.puzzles[i].parts[k].global_position, m.puzzles[i].parts[k].reach])
			for l in m.lanterns:
				goals.append(["lantern", l.at, 2.2])
			if m.site:
				var more: Array = m.site.page_things + [m.site.fall_thing]
				if m.rows:
					more += m.rows.lie_things + m.rows.crank_things + [m.rows.knife_thing]
				elif m.site is Street:
					var st := m.site as Street
					more += st.clerk_things + [st.gear_thing, st.way_out, st.camera_thing, st.juke]
					for q: Vector3 in [st.photo_at, st.glass_at + Vector3(0, 0, 3.0)]:
						goals.append(["marks", q, 1.1])
				else:
					more += m.site.box_things + [m.site.gear_thing, m.site.way_out]
					for q: Vector3 in m.site.flood_at + [m.site.scale_at]:
						goals.append(["lamp or scale", q, 1.1])
				for k: Thing in more:
					goals.append([k.what, k.position, k.reach])
			goals.append(["vault", m.vault_thing.global_position, 2.8])
			for g: Array in goals:
				var p: Vector3 = g[1]
				var best := 99.0
				for y in range(-3, 4):
					for x in range(-3, 4):
						var q := plan.tile(p) + Vector2i(x, y)
						var d := Vector2(q.x + 0.5 - p.x, q.y + 0.5 - p.z).length()
						if d < best and d < g[2] - 0.05 and plan.tiles.is_in_boundsv(q) and not plan.tiles.is_point_solid(q) and plan.clear(Vector3(q.x + 0.5, 0, q.y + 0.5), p, true) and not plan.tiles.get_id_path(plan.free_near(plan.gate), q).is_empty():
							best = d
				if best > 90.0:
					bad += 1
					if bad < 12:
						print("can't get to %s at %s, cell %d, seed %d phase %d" % [g[0], p, plan.cell_at(p), s, ph])
		m.queue_free()
		remove_child(m)
	print("REACH zone %d: %s in %d ms" % [zone, "PASSED" if bad == 0 else "FAILED %d" % bad, Time.get_ticks_msec() - t])
	get_tree().quit(int(bad > 0))
