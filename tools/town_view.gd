## Takes pictures of the bare town map. Run: godot --path . res://tools/town_view.tscn -- <dir> [names] [t=<hour>]
extends Node

const VIEWS := {
	"air": [Vector3(0, 95, 95), Vector3(0, 0, -5)], "main_w": [Vector3(6, 2.2, 1), Vector3(-30, 2.0, -3)], "main_e": [Vector3(6, 2.4, -2), Vector3(50, 2.5, -4)],
	"elm": [Vector3(-2, 2.4, -50), Vector3(-45, 1.6, -52)], "house": [Vector3(-46, 2.0, -53), Vector3(-39, 1.8, -66)], "gas": [Vector3(-10, 2.4, 6), Vector3(-30, 2.2, 20)],
	"living": [Vector3(-44.5, 1.7, -61.2), Vector3(-37, 1.0, -63.5)], "store": [Vector3(-19, 1.8, -8.5), Vector3(-27, 1.0, -16)], "woods": [Vector3(-86, 2, -20), Vector3(-100, 2, -60)],
	"barn": [Vector3(-40, 3, 62), Vector3(-66, 2, 80)], "police": [Vector3(46, 2.2, 3), Vector3(56, 2, -10)], "ware": [Vector3(42, 2.2, 20), Vector3(32, 1.5, 36)],
	"chapel": [Vector3(-60, 3, 10), Vector3(-60, 6, 34)], 
	"taco": [Vector3(-9, 2.0, -1), Vector3(-13, 2.6, 12)],
	"taco_in": [Vector3(-12.4, 1.75, 11.2), Vector3(-12.6, 1.35, 17)],
	"guns": [Vector3(-60, 2.2, 1), Vector3(-66, 2.2, -9)],
	"guns_in": [Vector3(-64.0, 1.7, -9.0), Vector3(-67.5, 1.4, -15.5)],
	"bbq": [Vector3(1.0, 2.0, 37), Vector3(10, 3.0, 32.8)],
	"bbq_in": [Vector3(10.2, 1.75, 31.6), Vector3(18, 1.4, 34)],
	"bbq_out": [Vector3(17.9, 1.8, 30.4), Vector3(9.5, 1.3, 36)],
	"bbq_food": [Vector3(15.7, 1.9, 34.6), Vector3(16.6, 1.05, 32.9)],
	"cafe": [Vector3(-1.5, 2.0, 41), Vector3(-10, 3.0, 36.5)],
	"cafe_in": [Vector3(-9.9, 1.75, 38.4), Vector3(-18, 1.4, 36)],
	"cafe_out": [Vector3(-17.6, 1.8, 34), Vector3(-9.5, 1.5, 40)],
	"bar": [Vector3(10, 2.0, 0), Vector3(13.5, 2.4, 12)],
	"bar_in": [Vector3(13.9, 1.75, 10.4), Vector3(11.6, 1.2, 18)],
	"sports": [Vector3(63, 2.2, 0), Vector3(68, 2.6, 12)],
	"sports_in": [Vector3(66.5, 1.8, 10.6), Vector3(68, 1.5, 17)],
	"grocery_in": [Vector3(-20.6, 1.8, -8.4), Vector3(-15, 1.0, -13.5)],
	"grocery2": [Vector3(-22, 1.8, -8.6), Vector3(-28.5, 1.1, -14)],
	"hardware_in": [Vector3(-44.6, 1.8, -8.4), Vector3(-51, 1.3, -13.5)],
	"hardware2": [Vector3(-47.5, 1.8, -9.4), Vector3(-43.5, 1.4, -17)],
	"pharmacy_in": [Vector3(33.6, 1.8, -8.2), Vector3(31.6, 1.5, -15)],
	"police_in": [Vector3(55, 1.8, -8.2), Vector3(48, 1.3, -11)],
	"diner_in": [Vector3(17.6, 1.8, -8.2), Vector3(16, 1.3, -14.6)],
	"gas_in": [Vector3(-26.6, 1.7, 21.8), Vector3(-29, 1.2, 27)],
	"fair": [Vector3(66, 2.2, 78), Vector3(92, 8, 82)], "fair_lane": [Vector3(76, 1.9, 80.2), Vector3(107, 8, 79)], "carousel": [Vector3(84, 2.2, 92), Vector3(95, 2, 97)],
	"drive_in": [Vector3(-88, 2.4, 103), Vector3(-126, 7, 106)], "drive_back": [Vector3(-120, 2.4, 100), Vector3(-84, 2, 108)], "drive_sign": [Vector3(-93, 2, 137), Vector3(-92, 4.4, 126)],
	"jam": [Vector3(0, 2.4, 53), Vector3(0.6, 1.8, 66)], "jam_rick": [Vector3(1.0, 1.8, 62.5), Vector3(6, 1.0, 68)], "jam_back": [Vector3(0, 3.5, 100), Vector3(0, 1.5, 80)],
	"wall": [Vector3(-2.6, 1.8, 47), Vector3(-8.2, 1.2, 50.4)], "dinner": [Vector3(-7.6, 1.8, -48.2), Vector3(-14, 1.0, -50.3)], "shoes": [Vector3(-145.4, 1.6, -45), Vector3(-148.5, 0.2, -41)],
	"scare": [Vector3(-79, 2.4, 40), Vector3(-90, 1.4, 47)], "vigil": [Vector3(-60, 1.8, 17), Vector3(-60, 2.0, 30)], "phone": [Vector3(27.5, 1.7, -3.2), Vector3(25.4, 1.3, -6.5)], "stop": [Vector3(-61, 1.7, 2.2), Vector3(-65, 1.2, 6.4)],
	"shelf": [Vector3(4.6, 1.8, 25.6), Vector3(8.8, 1.1, 23.4)], "taco_night": [Vector3(-7.4, 1.9, 4.4), Vector3(-13, 2.4, 9)], "skyline": [Vector3(-3, 1.8, -3), Vector3(60, 10, 45)], "road": [Vector3(0, 2.4, 6), Vector3(-1.6, 0.6, 30)],
	"write": [Vector3(54.2, 1.7, 38), Vector3(60, 1.3, 32)],
	"train": [Vector3(6, 2.2, -172), Vector3(-20, 1.6, -186)], "train_e": [Vector3(4, 2.4, -174), Vector3(34, 1.6, -187)], "coach": [Vector3(-11.6, 2.55, -186), Vector3(-30, 2.0, -186)], "flatcar": [Vector3(46, 2.4, -178), Vector3(60, 1.2, -187)],
	"tunnel": [Vector3(-168, 2.2, -181), Vector3(-196, 3, -186)], "boxcar": [Vector3(-63, 2.2, -177), Vector3(-65, 1.6, -186)],
	"fort_gate": [Vector3(140, 2.2, -49), Vector3(118, 2.4, -45)], "fort": [Vector3(129, 2.2, -45), Vector3(104, 1.4, -50)], "fort_tent": [Vector3(110.5, 1.8, -58), Vector3(98, 1.0, -58.6)], "fort_yard": [Vector3(100, 2.4, -46), Vector3(126, 1.6, -58)],
	"flight": [Vector3(92, 2.4, 46), Vector3(114, 1.8, 29)], "flight_n": [Vector3(128, 2.4, 16), Vector3(110, 1.8, 30)], "flight_in": [Vector3(111, 2.0, 28.2), Vector3(98, 1.4, 29.6)], "flight_tail": [Vector3(134, 2.4, 22), Vector3(124, 3.0, 32)],
	"highway": [Vector3(-3, 2.2, 150), Vector3(-1, 4.0, 178)], "highway_up": [Vector3(20, 7.6, 180), Vector3(-20, 7.0, 177.5)], "highway_s": [Vector3(-20, 2.4, 198), Vector3(-3, 3.4, 180)], "ramp": [Vector3(52, 2.4, 172), Vector3(28, 4, 179)],
	"fire": [Vector3(38, 2.4, 137), Vector3(28, 2.4, 122)], "fire_in": [Vector3(33.4, 1.8, 121), Vector3(24, 1.4, 113)], "lodge": [Vector3(-106, 2.2, -73), Vector3(-117, 2.2, -86)], "lodge_in": [Vector3(-112, 1.8, -84.6), Vector3(-119.6, 1.4, -91)],
	"bb1": [Vector3(132, 2, -1), Vector3(148, 4, -9)], "bb2": [Vector3(1, 2, 94), Vector3(9, 4.5, 108)], "roofs": [Vector3(8, 11, 6), Vector3(-34, 3, -16)], "bb3": [Vector3(-104, 2, 1), Vector3(-120, 4.6, 11)],
	"hut": [Vector3(-169.6, 1.8, -167.6), Vector3(-174, 1.3, -166.2)], "desk": [Vector3(34.4, 1.8, 121.8), Vector3(37.4, 1.0, 119.6)], "fort_desk": [Vector3(100.2, 1.7, -57.8), Vector3(98.4, 0.8, -57.0)],
	"yard1": [Vector3(-60, 1.9, -70.6), Vector3(-64, 1.0, -76)], "yard2": [Vector3(38, 1.9, -71), Vector3(42, 1.0, -76)], "gnomes": [Vector3(-14.4, 1.5, -56.4), Vector3(-19, 0.4, -60.5)],
	"kennel": [Vector3(22.0, 1.2, 35.6), Vector3(23.8, 0.5, 38.6)], "chess": [Vector3(-58.8, 1.7, 3.8), Vector3(-61.4, 0.5, 6.6)], "raft": [Vector3(-145, 1.9, -52), Vector3(-151, 1.0, -57.5)],
	"june": [Vector3(-3.0, 1.8, -30.6), Vector3(-6.4, 0.1, -34.6)], "posters": [Vector3(37.8, 1.7, 15.4), Vector3(36.4, 1.4, 19)], "flies": [Vector3(-84, 1.7, 42), Vector3(-92, 1.0, 50)], "leaves": [Vector3(-3.5, 1.7, -30), Vector3(-9, 1.6, -40)], "eyes": [Vector3(-17.4, 1.5, -28.6), Vector3(-19.2, 0.7, -32)], "camping": [Vector3(-62, 1.7, -27.4), Vector3(-63.6, 1.2, -32)], "deer": [Vector3(-93, 1.8, -89), Vector3(-92, 1.2, -100)],
	"moistpc": [Vector3(110.2, 1.7, 114.8), Vector3(112.6, 0.7, 116.9)], "altar": [Vector3(-61.8, 1.8, 26.8), Vector3(-59.8, 0.9, 23.8)], "cards": [Vector3(78.4, 1.8, -85.4), Vector3(81, 0.5, -88.2)],
	"tarp": [Vector3(27.6, 1.8, 48.6), Vector3(30.6, 1.0, 44.6)], "tail_in": [Vector3(129.4, 1.9, 31.0), Vector3(126.4, 0.5, 31.0)], "mantel": [Vector3(-116.6, 1.8, -88.4), Vector3(-117.4, 1.3, -92)],
	"pole": [Vector3(0, 2.4, -8), Vector3(0, 2.4, 20)],
	"top": [Vector3(0, 175, 0.1), Vector3(0, 0, 0)],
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
		if v == "power":              # the substation has been mended
			await get_tree().process_frame
			get_tree().call_group("street_lights", "restore_power")
		if v.begins_with("rain="):
			clock.rain = float(v.substr(5))
			clock._cover = 0.82
			clock.refresh()
		if v.begins_with("t="):
			clock.set_time(1, float(v.substr(2)))
	for a: String in (args.slice(1) if args.size() > 1 else PackedStringArray(VIEWS.keys())):
		var v := a.get_slice("@", 0)
		if v.begins_with("pages="):
			await _look_at_pages(cam, args[0], int(v.get_slice("=", 1)), int(v.get_slice("=", 2)))
		if not VIEWS.has(v):
			continue
		if "@" in a:
			clock.set_time(1, float(a.get_slice("@", 1)))
		cam.look_at_from_position(VIEWS[v][0], VIEWS[v][1], Vector3.UP if v != "top" else Vector3.FORWARD)
		for i in 3:
			await get_tree().process_frame
		var before := Time.get_ticks_usec()
		for i in 2:
			await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - before) / 2000.0
		get_viewport().get_texture().get_image().save_jpg("%s/%s%s.jpg" % [args[0], v, int(clock.hour)], 0.9)
		print(v, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " ms ", int(ms))
	get_tree().quit()


## Every page, tape and lost thing from close by, to see that each lies on something: pages=<from>=<how many>
func _look_at_pages(cam: Camera3D, dir: String, from: int, count: int) -> void:
	var at := {}
	for note in NoteData.all():
		var m := get_tree().get_first_node_in_group(note.place_group()) as Node3D
		if m:
			var p := Page.new()
			p.data = note
			add_child(p)
			p.global_transform = m.global_transform
			at[note.id] = m.global_position
	for f in FavourData.all():
		var m := get_tree().get_first_node_in_group("favour_" + f.id) as Node3D
		if m:
			var thing := Keepsake.make(f.id)
			add_child(thing)
			thing.global_transform = m.global_transform
			at["favour_" + f.id] = m.global_position
	var lamp := OmniLight3D.new()
	lamp.omni_range = 6.0
	cam.add_child(lamp)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for id: String in at.keys().slice(from, from + count):
		var p: Vector3 = at[id]
		var best := p + Vector3(0, 1.2, 0.4)
		var room := 0.0
		for i in 12:
			var to := p + Vector3(sin(i * TAU / 12.0) * 1.3, 0.9, cos(i * TAU / 12.0) * 1.3)
			var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.12, to))
			var free: float = p.distance_to(hit.position) if hit else 2.0
			if free > room:
				room = free
				best = p.lerp(to, clampf((free - 0.15) / 1.58, 0.3, 1.0))
		cam.look_at_from_position(best, p)
		for i in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [dir, at.keys().find(id), id], 0.9)
