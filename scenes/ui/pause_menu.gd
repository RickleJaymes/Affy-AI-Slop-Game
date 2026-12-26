## Owns pause state and mouse capture. Esc toggles pause; clicking the game recaptures the mouse.
extends CanvasLayer

@onready var main_box: VBoxContainer = %MainBox
@onready var settings_panel: SettingsPanel = %SettingsPanel
@onready var root_control: Control = $Root

var _friends: VBoxContainer
var _friends_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	%ResumeButton.pressed.connect(set_paused.bind(false))
	%SettingsButton.pressed.connect(_show_settings.bind(true))
	%MenuButton.pressed.connect(_leave)
	%QuitButton.pressed.connect(func(): App.quit(get_tree()))
	settings_panel.back_pressed.connect(_show_settings.bind(false))
	_build_friends()
	set_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.running:
		return   # the game over screen owns the mouse
	if event.is_action_pressed("pause"):
		if App.is_frozen(get_tree()) and not main_box.visible:
			_show_settings(false)
		else:
			set_paused(not App.is_frozen(get_tree()))
		get_viewport().set_input_as_handled()
	elif _wants_mouse_back(event):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


## A click into the game, never the wheel and never while a screen needs the cursor.
func _wants_mouse_back(event: InputEvent) -> bool:
	if App.is_frozen(get_tree()) or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not event is InputEventMouseButton:
		return false
	var player := get_tree().get_first_node_in_group("player") as Player
	return event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not (player and player.menu_open)


func _notification(what: int) -> void:
	# Losing window focus mid-game opens the pause menu instead of leaving the player helpless.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and GameState.running and not App.is_frozen(get_tree()) \
			and not DisplayServer.get_name() == "headless":
		set_paused(true)


func set_paused(paused: bool) -> void:
	App.freeze(get_tree(), paused)
	root_control.visible = paused
	_show_settings(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		%Status.visible = GameState.running
		%Status.text = _status()
		%ResumeButton.grab_focus()
	Events.pause_toggled.emit(paused)


func _show_settings(show: bool) -> void:
	settings_panel.visible = show
	main_box.visible = not show
	_friends.visible = false
	_friends_button.text = "FRIENDS" if Net.active else "INVITE FRIENDS"
	(main_box.get_node("Title") as Label).text = "PAUSED" if not Net.active else "THE TOWN GOES ON"
	%MenuButton.text = "LEAVE THE GAME" if Net.guest else "SAVE & MAIN MENU"
	%QuitButton.text = "QUIT" if Net.guest else "SAVE & QUIT"


## Hosting starts here, in the middle of a run: whoever has the code comes in next to the player.
func _build_friends() -> void:
	_friends_button = %SettingsButton.duplicate(0) as Button
	_friends_button.pressed.connect(func() -> void:
		if not Net.active and not Net.host():
			%Status.text = "No free network port. Is another copy of the game open?"
			return
		main_box.visible = false
		_friends.visible = true
		(_friends.get_child(-1) as Button).grab_focus())
	main_box.add_child(_friends_button)
	main_box.move_child(_friends_button, %ResumeButton.get_index() + 1)
	_friends = VBoxContainer.new()
	_friends.add_theme_constant_override("separation", 10)
	main_box.get_parent().add_child(_friends)
	var head := (main_box.get_node("Title") as Label).duplicate() as Label
	head.text = "PLAY WITH FRIENDS"
	_friends.add_child(head)
	_friends.add_child(InvitePanel.new())
	var back := %SettingsButton.duplicate(0) as Button
	back.text = "BACK"
	back.pressed.connect(_show_settings.bind(false))
	_friends.add_child(back)


func _leave() -> void:
	SaveSystem.save_run()
	App.to_menu(get_tree())


func _status() -> String:
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	var kills := "%d kills" % GameState.kills
	var story := get_tree().get_first_node_in_group("story") as StoryLine
	var todo := "\nObjective: " + story.hint().get_slice("\n", 0) if story and story.current() else ""
	return "Day %d, %s   ·   %s%s" % [clock.day, clock.clock_text(), kills, todo] if clock else kills
