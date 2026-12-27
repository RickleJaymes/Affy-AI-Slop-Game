## Takes the same pictures from the same six places every time, to compare the look of the town before and after a change.
## Nobody walks through them, and the clouds stand still. Also counts what the renderer has to draw there.
## Run (needs a display): godot --path . --resolution 1920x1080 -- --fixed-views=<dir>[:name,name...]
## A name can also be a place, x/y/z/x/y/z: from where, and at what.
## FIXED_VIEWS_QUALITY=0..3 picks the preset (Low .. Ultra); without it, High.
extends Node

const CLOUDS := 0.36                  ## the middle of what the weather picks
const DRIFT := 500.0
const SETTLE := 24                    ## frames until shadows, fog and probes are done
const RICK := Vector3(5.4, 0.05, 0.4)

## name -> [camera, what it looks at, field of view from top to bottom]
const VIEWS := {
	"1_main_street": [Vector3(0.2, 1.95, 0.4), Vector3(30, 3.6, 0.4), 50.0],
	"2_gas_station": [Vector3(-17.5, 1.9, 5.4), Vector3(-31, 2.3, 20), 55.0],
	"3_elm_street": [Vector3(-2, 1.9, -50), Vector3(-45, 2.4, -53), 50.0],
	"4_hardware_store": [Vector3(-44.6, 1.75, -8.4), Vector3(-51, 1.3, -13.5), 55.0],
	"5_big_wall": [Vector3(156, 1.9, 6), Vector3(199, 20, -6), 60.0],
	"6_farm": [Vector3(-40, 2.0, 62), Vector3(-66, 2.6, 80), 50.0],
}

## Only on request: things Milestone 1 mended.
const MENDED := {
	"cell": [Vector3(51.0, 1.7, -16.2), Vector3(53.4, 1.1, -19.6), 60.0],
	"tent": [Vector3(188, 1.7, 36.2), Vector3(188, 1.0, 43), 55.0],
	"booth": [Vector3(79.0, 1.8, 71.0), Vector3(75, 1.1, 73.4), 55.0],
	"wreck": [Vector3(-9.0, 2.2, -8.5), Vector3(4, 0.8, -3), 60.0],
	"ladder": [Vector3(35.5, 1.7, -25.5), Vector3(31, 2.6, -19.3), 60.0],                # Milestone 2
	"ladder_south": [Vector3(45.0, 1.7, 162.0), Vector3(40.5, 2.6, 155.5), 60.0],
	"shards": [Vector3(0, 1.6, 0), Vector3(0, 0, 0), 60.0],                              # Milestone 3, stands before the first broken window
	"tower_foot": [Vector3(158, 2.6, 4.0), Vector3(199, 6, 3), 40.0],
	"heap_west": [Vector3(-47.0, 1.8, 1.0), Vector3(-60, 1.2, 0), 60.0],                 # Milestone 4
	"heap_east": [Vector3(55.0, 1.8, -1.5), Vector3(68, 1.2, -1), 60.0],
	"fields": [Vector3(-150, 2.2, 150), Vector3(-120, 1.0, 172), 60.0],
	"ridge": [Vector3(20, 2.2, -108), Vector3(-20, 1.0, -112), 60.0],
	"junk": [Vector3(-16.0, 1.8, -47.5), Vector3(-9.8, 1.0, -51.2), 60.0],
	"south": [Vector3(66, 2.2, 96), Vector3(100, 1.0, 112), 60.0],
	"rails": [Vector3(20, 2.2, -180), Vector3(60, 1.0, -178), 60.0],
	"ruin": [Vector3(83, 2.0, -6), Vector3(71, 1.0, -16), 60.0],
}

var argument := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := get_parent() as Game
	var player := game.player
	var dir := argument.get_slice(":", 0)
	var wanted: PackedStringArray = argument.get_slice(":", 1).split(",") if ":" in argument else PackedStringArray(VIEWS.keys())
	Settings.set_value("quality", float(OS.get_environment("FIXED_VIEWS_QUALITY")) if OS.has_environment("FIXED_VIEWS_QUALITY") else 2.0, false)
	DirAccess.make_dir_recursive_absolute(dir)
	player.input_override = true
	player.health.invulnerable = true
	player.role.choose(CharacterData.find(&"rick"))
	player.global_position = RICK
	player.model.rotation.y = -PI / 2.0
	player.camera_rig.yaw = -PI / 2.0
	var zombies := game.get_node("Zombies") as Node3D
	zombies.process_mode = Node.PROCESS_MODE_DISABLED
	zombies.hide()
	for layer in game.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).hide()
	game.clock.running = false
	game.clock.set_process(false)
	game.clock._cover = CLOUDS
	game.clock._drift = DRIFT
	game.clock.set_time(1, 16.0)
	await _frames(12)
	var camera := Camera3D.new()
	camera.near = 0.08
	camera.far = player.camera_rig.camera.far
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for id in wanted:
		var v: Array = VIEWS.get(id, MENDED.get(id, []))
		if v.is_empty():                       # any place: x/y/z/x/y/z, from where and at what
			var n := id.split_floats("/")
			v = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), 70.0]
		camera.fov = v[2]
		camera.look_at_from_position(v[0], v[1])
		if id == "shards":
			var near := get_tree().get_nodes_in_group("shards").filter(func(m: Node3D) -> bool: return m.global_position.length() < 45.0)
			var m: Node3D = near[0]
			camera.look_at_from_position(m.global_position + m.global_basis * Vector3(1.0, 1.5, 2.4), m.global_position)
		player.visible = id == "1_main_street"
		await _frames(SETTLE)
		get_viewport().get_texture().get_image().save_png(dir.path_join(id.replace("/", "_") + ".png"))
		var shade := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
		print("%s: %d draw calls, %d triangles; shadows %d draw calls, %d triangles; %.1f ms on %s; %d MB textures, %d MB meshes" % [id,
				RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
				RenderingServer.viewport_get_render_info(view, shade, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(view, shade, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
				RenderingServer.viewport_get_measured_render_time_gpu(view), RenderingServer.get_video_adapter_name(),
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
	App.quit(get_tree())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
