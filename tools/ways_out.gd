## Is there a place on a map one gets into and not out of?  godot --headless --fixed-fps 60 --path . res://tools/ways_out.tscn -- map=clinic seed=5
extends Node
func _enter_tree(): Game.testing = true
func _ready():
	var map := "detour"
	var sd := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("map="): map = a.trim_prefix("map=")
		if a.begins_with("seed="): sd = int(a.trim_prefix("seed="))
	Game.character = &"rick"
	Game.run = {"hard": 1, "friendly": false, "bots": []}
	var w := World.new()
	add_child(w)
	Game.world = w
	w.build({"map": StringName(map), "seed": sd, "hard": 1, "serial": sd})
	w.director.scripted = true
	for i in 150: await get_tree().physics_frame
	var goal: Vector3 = w.level.route[-1]
	var v := w.nav.mesh.get_vertices()
	var bad := {}
	var n := w.nav.mesh.get_polygon_count()
	for i in n:
		var p := w.nav.mesh.get_polygon(i)
		var m := Vector3.ZERO
		for k in p.size(): m += v[p[k]] / p.size()
		var al: float = w.level.along(m, -1.0)
		var ok := false
		var last := Vector3.ZERO
		for g: Vector3 in [goal, w.level.start, w.level.route[mini(w.level.route.size() - 1, w.level.route.size() / 2)]]:
			var y: Array = w.nav.way(m, g, true)
			if y:
				last = y[-1][0]
				if last.distance_to(g) < 2.5: ok = true; break
		if not ok:
			var c := Vector3i((m / 6.0).round())
			if not bad.has(c): bad[c] = [0, m, last]
			bad[c][0] += 1
	print("TRAP %s seed %d: %d of polygons" % [map, sd, n])
	for c in bad: print("TRAP   %d polys at %.1v ends %.1v" % bad[c])
	get_tree().quit()
