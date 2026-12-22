## Looks at every building in turn with real rendering, to catch crashes that only show up once the
## renderer has seen the whole town. Needs a display, a few minutes with software rendering.
## Run: godot --path . -- --roam-test
extends "res://tools/test_base.gd"


func _run() -> void:
	var game := get_parent()
	game.clock.running = false
	_player.health.invulnerable = true
	game.get_node("HUD").visible = false
	var cam := Camera3D.new()
	cam.far = 25.0
	game.add_child(cam)
	cam.make_current()
	var stops := get_tree().get_nodes_in_group("interior_probe")
	var seen := 0
	for p: Node3D in stops:
		cam.look_at_from_position(p.global_position + p.global_basis.z * 4.0 + Vector3.UP * 0.5, p.global_position)
		for i in 7:                  # a probe takes a frame per side
			await get_tree().process_frame
		seen += 1
		if seen % 8 == 0 or seen > 46:
			print("  info %d buildings" % seen)
	_check(seen == stops.size() and seen > 40, "the renderer survives a look at all %d buildings" % seen)
