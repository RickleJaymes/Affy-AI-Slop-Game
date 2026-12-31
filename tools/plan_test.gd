## Mazes and puzzles from many seeds: everything reachable in every phase, every puzzle solvable, clues true.  godot --headless --path . -s tools/plan_test.gd
extends SceneTree

func _init() -> void:
	var bad := 0
	var rounds := 40
	var t := Time.get_ticks_msec()
	var slowest := 0
	for zone in 5:
		var ends := 0
		var longest := 0
		for s in rounds:
			var t1 := Time.get_ticks_msec()
			var p := MazePlan.make(zone, s)
			slowest = maxi(slowest, Time.get_ticks_msec() - t1)
			ends += p.dead_ends.size()
			if p.rooms.size() != (10 if zone == 0 else 8):
				bad += 1
				print("rooms missing: ", zone, " ", s, " ", p.rooms.size())
			for ph in 8:
				var far := p.distances(p.cell_at(p.gate))
				for c in p.size * p.size:
					if far[c] < 0 and not p._is_shut(c):
						bad += 1
						print("cut off: zone %d seed %d phase %d cell %d" % [zone, s, ph, c])
				if ph == 0:
					longest += Array(far).max()
				var moved := p.shift_to(ph + 1)
				if moved[0].size() < 2 or moved[0].size() != moved[1].size():
					bad += 1
					print("dull shift ", moved)
			# On the tiles, too, with the vault open.
			p.set_vault(true)
			for name: String in p.extra:
				p.set_extra(name, true)
			for n in p.notes:
				bad += int(p.walk(p.gate, n.at).is_empty())
			for r in p.rooms:
				bad += int(p.walk(p.gate, p.room_middle(r)).is_empty())
			for r in p.riddles:
				var st := Riddles.fresh(r)
				var way := Riddles.solution(r, st)
				var last := ""
				for k in way:
					last = Riddles.use(r, st, k)
					if last == "done":
						break
				if last != "done" or way.is_empty():
					bad += 1
					print("unsolved: ", r.kind, " ", r.goal if r.has("goal") else "")
		print("zone %d: %.1f dead ends, farthest cell %.0f steps" % [zone, float(ends) / rounds, float(longest) / rounds])
	print("%d ms in all, slowest plan %d ms" % [Time.get_ticks_msec() - t, slowest])
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for z in 5:
		for it in Riddles.for_zone(z, r):
			print("--- ", it.title, " -> ", it.goal if it.has("goal") else it.start)
			for n: Dictionary in it.notes:
				print("[", n.title, "] ", (n.text as String).replace("\n", " / "))
			if it.has("says"):
				print(it.says)
	print("PLAN TEST ", "PASSED" if bad == 0 else "FAILED (%d)" % bad)
	quit(int(bad > 0))
