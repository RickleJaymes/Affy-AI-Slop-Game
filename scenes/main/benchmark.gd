## How fast the game runs on this computer: goes round the same six places in every quality, then switches the costly
## effects on and off one at a time. Started from the graphics settings of the main menu. The result is shown and
## kept in user://benchmark.txt. Nobody can play meanwhile, nothing is saved, and the settings are what they were afterwards.
## Without the menu: -- --benchmark[=quick]
class_name Benchmark
extends Node

## name -> [camera, what it looks at, field of view from top to bottom]. tools/fixed_views.gd takes its pictures here.
const SPOTS := {
	"1_main_street": [Vector3(0.2, 1.95, 0.4), Vector3(30, 3.6, 0.4), 50.0],
	"2_gas_station": [Vector3(-17.5, 1.9, 5.4), Vector3(-31, 2.3, 20), 55.0],
	"3_elm_street": [Vector3(-2, 1.9, -50), Vector3(-45, 2.4, -53), 50.0],
	"4_hardware_store": [Vector3(-44.6, 1.75, -8.4), Vector3(-51, 1.3, -13.5), 55.0],
	"5_big_wall": [Vector3(156, 1.9, 6), Vector3(199, 20, -6), 60.0],
	"6_farm": [Vector3(-40, 2.0, 62), Vector3(-66, 2.6, 80), 50.0],
}
const PATH := "user://benchmark.txt"
const GOAL := 60.0
const READY := 12.0                   ## seconds the walking map may take
const WARM := 0.7                     ## seconds until everything there has been loaded
const TIME := 1.6                     ## seconds measured at each place
const SWAY := 0.2                     ## the camera looks about, as a player does
const DEAD := 10                      ## that many stand in the street
## Switched one at a time in High: name, effect, how far.
const EFFECTS: Array[Array] = [["Anti-aliasing off", "aa", 0], ["FSR 2 at full size", "aa", 4], ["MSAA 4x", "aa", 6], ["Shadows low", "shadows", 0], ["Contact shade off", "ssao", 0],
	["Bounced light on", "ssil", 1], ["Reflections on", "ssr", 1], ["Global illumination on", "gi", 1], ["Grass low", "grass", 0], ["Distant detail low", "detail", 0]]

static var wanted := false            ## the next game that starts is one of these
static var hurry := false             ## for tests: two frames at each place

var argument := ""
var lines: PackedStringArray = []
var best := 0                         ## the highest quality that reaches the goal

var _from_menu := false
var _logic := 0.0                     # ms the game itself took in the last frame, from its start until it is drawn
var _began := 0
var _camera := Camera3D.new()
var _word: Label
var _layer: CanvasLayer
var _kept := {}


func _ready() -> void:
	_from_menu = wanted
	wanted = false
	process_mode = PROCESS_MODE_ALWAYS
	for key: String in Settings.DEFAULTS:
		if key == "quality" or key == "render_scale" or key.begins_with(Graphics.PREFIX):
			_kept[key] = Settings.get_value(key)
	get_tree().process_frame.connect(func() -> void: _began = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(_on_drawing)
	_run.call_deferred()


func _on_drawing() -> void:
	_logic = (Time.get_ticks_usec() - _began) / 1000.0


func _exit_tree() -> void:
	restore()


## Everything as it was before. The quality first, because it resets the rest.
func restore() -> void:
	if _kept.is_empty():
		return
	Settings.set_value("quality", _kept.quality, false)
	for key: String in _kept:
		Settings.set_value(key, _kept[key], false)
	_kept = {}
	Display.apply_timing()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _from_menu:
		get_viewport().set_input_as_handled()
		_leave()


func _run() -> void:
	var game := get_parent() as Game
	_prepare(game)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	var until := Time.get_ticks_msec() + READY * 1000.0
	while not manager.is_ready_to_spawn() and Time.get_ticks_msec() < until:     # before that nobody can be put down
		_say("Getting ready")
		await get_tree().process_frame
	var view := get_viewport()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	var quick := argument == "quick" or hurry
	lines = ["AFFY AI SLOP %s  -  how fast it runs" % ProjectSettings.get_setting("application/config/version"), "%s, %s, %d x %d" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name().strip_edges(), get_window().size.x, get_window().size.y], ""]
	lines.append("%-22s%10s%10s%13s%14s" % ["Quality", "FPS", "worst 1%", "graphics ms", "processor ms"])
	Settings.set_value("render_scale", 1.0, false)
	for q in ([2] if argument == "quick" else range(Graphics.NAMES.size())):
		Settings.set_value("quality", float(q), false)
		var all: Array[Vector3] = []
		var names := SPOTS.keys()
		for i in names.size():
			_say("Measuring %s, place %d of %d" % [Graphics.NAMES[q], i + 1, names.size()])
			all.append_array(await _measure(game, names[i], quick))
			if not is_inside_tree():
				return
		var r := summary(all)
		lines.append(_line(Graphics.NAMES[q], r))
		if r[0] >= GOAL:
			best = maxi(best, q)
	lines.append_array(["", "One effect at a time, on Main Street, in High", _line("High", summary(await _effect(game, {}, quick)))])
	for e in EFFECTS:
		_say("Measuring: %s" % e[0])
		lines.append(_line(e[0], summary(await _effect(game, {e[1]: e[2]}, quick))))
		if not is_inside_tree():
			return
	restore()
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines) + "\n")
	if not _from_menu:
		print("\n".join(lines))
		App.quit(get_tree())
		return
	_show_result()


func _prepare(game: Game) -> void:
	game.player.input_override = true
	game.player.health.invulnerable = true
	game.player.hide()
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	for layer in game.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).hide()
	game.clock.running = false
	_camera.near = 0.08
	_camera.far = game.player.camera_rig.camera.far
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_word = Label.new()
	_word.theme = preload("res://assets/ui/theme.tres")
	_word.position = Vector2(40, 32)
	_word.add_theme_font_size_override("font_size", 22)
	_word.add_theme_color_override("font_shadow_color", Color.BLACK)
	_layer.add_child(_word)


func _say(what: String) -> void:
	_word.text = what + ("\nEsc stops it" if _from_menu else "")


func _effect(game: Game, change: Dictionary, quick: bool) -> Array[Vector3]:
	Settings.set_value("quality", 2.0, false)
	for effect: String in change:
		Settings.set_value(Graphics.PREFIX + effect, float(change[effect]), false)
	return await _measure(game, "1_main_street", quick)


## Every frame there: how long it took, and how long the graphics card and the processor were busy with it, in milliseconds.
func _measure(game: Game, spot: String, quick: bool) -> Array[Vector3]:
	var v: Array = SPOTS[spot]
	_camera.fov = v[2]
	_camera.look_at_from_position(v[0], v[1])
	var ahead := _camera.basis
	_crowd(game, spot)
	var frames: Array[Vector3] = []
	var rid := get_viewport().get_viewport_rid()
	for i in 1 if quick else 4:                # the first ones may have to prepare shaders, that says nothing
		await get_tree().process_frame
		if not is_inside_tree():
			return frames
	var from := Time.get_ticks_usec()
	var last := from
	while true:
		await get_tree().process_frame
		if not is_inside_tree():
			return frames
		var now := Time.get_ticks_usec()
		var t := (now - from) / 1000000.0
		_camera.basis = Basis(Vector3.UP, sin(t * 2.4) * SWAY) * ahead
		if t > (0.0 if quick else WARM):
			frames.append(Vector3((now - last) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(rid),
					RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu() + _logic))
		last = now
		if t > WARM + TIME or (quick and frames.size() >= 2):
			return frames
	return frames


func _crowd(game: Game, spot: String) -> void:
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	manager.despawn_all()
	if not manager.is_ready_to_spawn() or spot == "4_hardware_store" or spot == "5_big_wall":
		return
	var v: Array = SPOTS[spot]
	var from: Vector3 = v[0]
	var to: Vector3 = ((v[1] - from) * Vector3(1, 0, 1)).normalized()
	for i in DEAD:
		var z := manager.spawn(preload("res://resources/zombies/walker.tres"), from * Vector3(1, 0, 1) + to * (7.0 + i * 2.2) + to.cross(Vector3.UP) * sin(i * 2.4) * 4.0)
		if z:
			z.pinned = true


## Frames per second on average and in the worst hundredth, graphics card, processor.
static func summary(frames: Array[Vector3]) -> Array[float]:
	if frames.is_empty():
		return [0.0, 0.0, 0.0, 0.0]
	var total := Vector3.ZERO
	var times: Array[float] = []
	for f in frames:
		total += f
		times.append(f.x)
	times.sort()
	total /= frames.size()
	return [1000.0 / maxf(total.x, 0.001), 1000.0 / maxf(times[mini(int(times.size() * 0.99), times.size() - 1)], 0.001), total.y, total.z]


static func _line(what: String, r: Array[float]) -> String:
	return "%-22s%10.0f%10.0f%13.1f%14.1f" % [what, r[0], r[1], r[2], r[3]]


func _show_result() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_word.hide()
	var root := Control.new()
	root.theme = _word.theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.012, 0.015, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var text := Label.new()
	text.text = "\n".join(lines)
	var mono := SystemFont.new()
	mono.font_names = ["Consolas", "DejaVu Sans Mono", "Liberation Mono", "monospace"]
	text.add_theme_font_override("font", mono)
	text.add_theme_font_size_override("font_size", 18)
	box.add_child(text)
	var word := Label.new()
	word.text = "Best quality with %d frames per second here: %s" % [GOAL, Graphics.NAMES[best]] if best > 0 or _fast_enough() else "Low doesn't reach %d frames per second here. A smaller render scale helps." % GOAL
	word.add_theme_color_override("font_color", HudDraw.AMBER)
	box.add_child(word)
	for entry: Array in [["USE %s" % Graphics.NAMES[best].to_upper(), func() -> void:
			Settings.set_value("quality", float(best))
			_leave()], ["COPY THE RESULT", func() -> void: DisplayServer.clipboard_set("\n".join(lines))], ["BACK TO THE MENU", _leave]]:
		var e := MenuEntry.new(entry[0])
		e.custom_minimum_size.x = 400
		e.pressed.connect(entry[1])
		box.add_child(e)
	(box.get_child(-1) as Control).grab_focus()


func _fast_enough() -> bool:
	return lines[4].substr(22, 10).to_float() >= GOAL


func _leave() -> void:
	restore()
	App.to_menu(get_tree())
