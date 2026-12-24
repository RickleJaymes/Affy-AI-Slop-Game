## Window mode, resolution, vertical sync and frame limit, applied from the settings.
extends Node

const HEIGHTS: Array[int] = [720, 900, 1080, 1440, 2160]

var _controlled := false      # a test tool or the command line decides about the window


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_controlled = DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty()
	Settings.changed.connect(func(key: String, _value: Variant) -> void:
		if key in ["fullscreen", "resolution"]:
			_apply_window()
		elif key in ["wait_for_screen", "fps_limit"]:
			_apply_timing())
	_apply_window()
	_apply_timing()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		Settings.set_value("fullscreen", not Settings.get_value("fullscreen"))
		get_viewport().set_input_as_handled()


## Share of the full 3D resolution to render at: in full screen a lower resolution means a
## smaller 3D picture, while the interface stays sharp.
func render_share() -> float:
	var wanted := float(Settings.get_value("resolution"))
	if _controlled or wanted <= 0.0 or not Settings.get_value("fullscreen"):
		return 1.0
	return clampf(wanted / DisplayServer.screen_get_size(get_window().current_screen).y, 0.3, 1.0)


func _apply_window() -> void:
	if _controlled:
		return
	var window := get_window()
	if Settings.get_value("fullscreen"):
		window.mode = Window.MODE_FULLSCREEN
		return
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	var height := int(Settings.get_value("resolution"))
	if height <= 0:
		height = 900
	# Never larger than the screen has room for, title bar included.
	height = mini(height, mini(area.size.y - 40, area.size.x * 9 / 16))
	window.size = Vector2i(height * 16 / 9, height)
	window.position = area.position + (area.size - window.size) / 2


func _apply_timing() -> void:
	if _controlled:
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Settings.get_value("wait_for_screen") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(Settings.get_value("fps_limit"))
