## Takes pictures of the bare town map. Run: godot --path . res://tools/town_view.tscn -- <dir> [names] [t=<hour>]
extends Node

const VIEWS := {
	"air": [Vector3(0, 95, 95), Vector3(0, 0, -5)], "main_w": [Vector3(6, 2.2, 1), Vector3(-30, 2.0, -3)], "main_e": [Vector3(6, 2.4, -2), Vector3(50, 2.5, -4)],
	"elm": [Vector3(-2, 2.4, -50), Vector3(-45, 1.6, -52)], "house": [Vector3(-46, 2.0, -53), Vector3(-39, 1.8, -66)], "gas": [Vector3(-10, 2.4, 6), Vector3(-30, 2.2, 20)],
	"living": [Vector3(-44.5, 1.7, -61.2), Vector3(-37, 1.0, -63.5)], "store": [Vector3(-19, 1.8, -8.5), Vector3(-27, 1.0, -16)], "woods": [Vector3(-86, 2, -20), Vector3(-100, 2, -60)],
	"barn": [Vector3(-40, 3, 62), Vector3(-66, 2, 80)], "police": [Vector3(46, 2.2, 3), Vector3(56, 2, -10)], "ware": [Vector3(42, 2.2, 20), Vector3(32, 1.5, 36)],
	"chapel": [Vector3(-60, 3, 10), Vector3(-60, 6, 34)], "top": [Vector3(0, 175, 0.1), Vector3(0, 0, 0)],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var cam := Camera3D.new()
	cam.fov = 72
	cam.far = 600
	var clock := DayNight.new()
	clock.environment = load("res://assets/environment/town_environment.tres")
	clock.running = false
	add_child(clock)
	var world: Node = load("res://scenes/world/town.scn").instantiate()
	add_child(world)
	add_child(cam)
	for v: String in args.slice(1):
		if v.begins_with("t="):
			clock.set_time(1, float(v.substr(2)))
	for a: String in (args.slice(1) if args.size() > 1 else PackedStringArray(VIEWS.keys())):
		var v := a.get_slice("@", 0)
		if not VIEWS.has(v):
			continue
		if "@" in a:
			clock.set_time(1, float(a.get_slice("@", 1)))
		cam.look_at_from_position(VIEWS[v][0], VIEWS[v][1], Vector3.UP if v != "top" else Vector3.FORWARD)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s%s.jpg" % [args[0], v, int(clock.hour)], 0.9)
		print(v, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
