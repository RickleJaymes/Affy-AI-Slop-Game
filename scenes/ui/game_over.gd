## Shown when the player dies or gets out: run stats and what to do next.
extends CanvasLayer

@onready var stats_label: Label = %Stats
@onready var root_control: Control = $Root

var _stay: Button


func _ready() -> void:
	root_control.visible = false
	Events.player_died.connect(_show.bind(false))
	Events.extracted.connect(_show.bind(true))
	_stay = %RestartButton.duplicate(0)
	_stay.text = "KEEP SURVIVING"
	%RestartButton.add_sibling(_stay)
	_stay.pressed.connect(_keep_playing)
	%RestartButton.pressed.connect(func() -> void: get_tree().reload_current_scene())
	%QuitButton.pressed.connect(func() -> void: App.quit(get_tree()))


func _show(escaped: bool) -> void:
	await get_tree().create_timer(6.0 if escaped else 1.6, false).timeout
	var title := $Root/Center/Panel/Box/Title as Label
	title.text = "YOU MADE IT OUT" if escaped else "YOU DIED"
	title.add_theme_color_override("font_color", Color(0.62, 0.88, 0.45) if escaped else Color(0.92, 0.24, 0.17))
	($Root/Dim.material as ShaderMaterial).set_shader_parameter("tint", Color(0.02, 0.05, 0.03, 0.6) if escaped else Color(0.09, 0.008, 0.006, 0.62))
	%RestartButton.text = "PLAY AGAIN" if escaped else "TRY AGAIN"
	_stay.visible = escaped
	var secs := int(GameState.time_survived)
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	var reached := ("You survived %d nights" % GameState.wave if escaped else "You lasted until night %d" % maxi(GameState.wave, 1)) if clock else "Wave reached: %d" % GameState.wave
	var role := (get_tree().get_first_node_in_group("player") as Player).role
	if role.data:
		reached = "%s, level %d\n" % [role.data.display_name, role.level] + reached
	reached += "\nSide jobs done: %d" % (get_tree().get_first_node_in_group("job_board") as JobBoard).finished
	stats_label.text = reached + "\nZombies killed: %d  (%d headshots)\nTime survived: %d:%02d" % [
			GameState.kills, GameState.headshots, secs / 60, secs % 60]
	root_control.visible = true
	root_control.modulate.a = 0.0
	create_tween().tween_property(root_control, "modulate:a", 1.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%RestartButton.grab_focus()


func _keep_playing() -> void:
	root_control.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	(get_tree().get_first_node_in_group("extraction") as Extraction).stay()
