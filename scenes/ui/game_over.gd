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
	stats_label.text = "Wave reached: %d\nZombies killed: %d  (%d headshots)\nTime survived: %d:%02d" % [
			GameState.wave, GameState.kills, GameState.headshots, secs / 60, secs % 60]
	root_control.visible = true
	root_control.modulate.a = 0.0
	create_tween().tween_property(root_control, "modulate:a", 1.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%RestartButton.grab_focus()
