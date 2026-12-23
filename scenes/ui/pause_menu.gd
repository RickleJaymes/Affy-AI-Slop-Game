## Owns pause state and mouse capture. Esc toggles pause; clicking the game recaptures the mouse.
extends CanvasLayer

@onready var main_box: VBoxContainer = %MainBox
@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var root_control: Control = $Root


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	%ResumeButton.pressed.connect(set_paused.bind(false))
	%SettingsButton.pressed.connect(_show_settings.bind(true))
	%MenuButton.pressed.connect(_leave)
	%QuitButton.pressed.connect(func(): App.quit(get_tree()))
	settings_panel.back_pressed.connect(_show_settings.bind(false))
	set_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.running:
		return   # the game over screen owns the mouse
	if event.is_action_pressed("pause"):
		if get_tree().paused and settings_panel.visible:
			_show_settings(false)
		else:
			set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()
	elif _wants_mouse_back(event):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


## A click into the game, never the wheel and never while a screen needs the cursor.
func _wants_mouse_back(event: InputEvent) -> bool:
	if get_tree().paused or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not event is InputEventMouseButton:
		return false
	var player := get_tree().get_first_node_in_group("player") as Player
	return event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not (player and player.menu_open)


func _notification(what: int) -> void:
	# Losing window focus mid-game opens the pause menu instead of leaving the player helpless.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and GameState.running and not get_tree().paused \
			and not DisplayServer.get_name() == "headless":
		set_paused(true)


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	root_control.visible = paused
	_show_settings(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		%Status.text = _status()
		%ResumeButton.grab_focus()
	Events.pause_toggled.emit(paused)


func _show_settings(show: bool) -> void:
	settings_panel.visible = show
	main_box.visible = not show


func _leave() -> void:
	SaveSystem.save_run()
	App.to_menu(get_tree())


func _status() -> String:
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	var kills := "%d kills" % GameState.kills
	return "Day %d, %s   ·   %s" % [clock.day, clock.clock_text(), kills] if clock else kills
