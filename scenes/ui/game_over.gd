## Shown when the player dies: run stats and restart/quit.
extends CanvasLayer

@onready var stats_label: Label = %Stats
@onready var root_control: Control = $Root


func _ready() -> void:
	root_control.visible = false
	Events.player_died.connect(_show)
	%RestartButton.pressed.connect(func() -> void: get_tree().reload_current_scene())
	%QuitButton.pressed.connect(func() -> void: App.quit(get_tree()))


func _show() -> void:
	await get_tree().create_timer(1.6, false).timeout
	var secs := int(GameState.time_survived)
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	var reached := "You lasted until day %d, %s" % [clock.day, clock.clock_text()] if clock else "Wave reached: %d" % GameState.wave
	var role := (get_tree().get_first_node_in_group("player") as Player).role
	if role.data:
		reached = "%s, level %d\n" % [role.data.display_name, role.level] + reached
	stats_label.text = reached + "\nZombies killed: %d  (%d headshots)\nTime survived: %d:%02d" % [
			GameState.kills, GameState.headshots, secs / 60, secs % 60]
	root_control.visible = true
	root_control.modulate.a = 0.0
	create_tween().tween_property(root_control, "modulate:a", 1.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%RestartButton.grab_focus()
