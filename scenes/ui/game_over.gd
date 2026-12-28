## Shown when the player dies or gets out: run stats and what to do next.
extends CanvasLayer

@onready var stats_label: Label = %Stats
@onready var root_control: Control = $Root

var _morning: Button


func _ready() -> void:
	root_control.visible = false
	Events.player_died.connect(_show.bind(false))
	Events.extracted.connect(_show.bind(true))
	_morning = _add_button("BACK TO THIS MORNING", _back_to_morning)
	%RestartButton.pressed.connect(func() -> void:
		SaveSystem.clear()
		App.new_run(get_tree()))
	Net.changed.connect(_offer)
	%MenuButton.pressed.connect(App.to_menu.bind(get_tree()))


func _add_button(text: String, action: Callable) -> Button:
	var b := %RestartButton.duplicate(0) as Button
	b.text = text
	b.pressed.connect(action)
	%RestartButton.get_parent().add_child(b)
	%RestartButton.get_parent().move_child(b, %RestartButton.get_index())
	return b


## Guests leave it to the host what happens next.
func _offer() -> void:
	if Net.guest:
		for b: Button in [_morning, %RestartButton]:
			b.visible = false


func _show(escaped: bool) -> void:
	if not escaped:
		SaveSystem.lose_run()
	await get_tree().create_timer(6.0 if escaped else 1.6, false).timeout
	var title := $Root/Center/Panel/Box/Title as Label
	var story := get_tree().get_first_node_in_group("story") as StoryLine
	var ending: Array[String] = ["THE END OF THE LINE", ""]
	if story:
		ending = story.epilogue()
	title.text = ending[0] if escaped else ("YOU DIED" if Net.headcount() == 1 else "NOBODY MADE IT")
	title.add_theme_color_override("font_color", Color(0.92, 0.78, 0.55) if escaped else Color(0.92, 0.24, 0.17))
	($Root/Dim.material as ShaderMaterial).set_shader_parameter("tint", Color(0.0, 0.0, 0.0, 0.88) if escaped else Color(0.09, 0.008, 0.006, 0.62))
	%RestartButton.text = "NEW RUN"
	_morning.visible = not escaped and SaveSystem.enabled and not SaveSystem.read(SaveSystem.MORNING).is_empty()
	var secs := int(GameState.time_survived)
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	var reached := ("%d nights in Brannock" % GameState.wave) if clock else "Wave reached: %d" % GameState.wave
	var role := (get_tree().get_first_node_in_group("player") as Player).role
	if role.data:
		reached = "%s, level %d\n" % [role.data.display_name, role.level] + reached
	if story:
		reached = (ending[1] + "\n\n" if escaped else "") + reached + "\nStory: %d of %d steps, %d of %d pages" % [mini(story.step, story.chapters.size()), story.chapters.size(), story.found.size(), NoteData.ORDER.size()]
	if not escaped and GameState.cause != "":
		reached = GameState.cause + "\n\n" + reached
	stats_label.text = reached + "\nZombies killed: %d  (%d headshots)\nTime survived: %d:%02d" % [
			GameState.kills, GameState.headshots, secs / 60, secs % 60]
	var me := get_tree().get_first_node_in_group("player") as Player
	stats_label.text += "\nSmall goals: %d   ·   Longest unseen: %d  (best ever %d)" % [me.goals.done, me.unseen.best, maxi(Records.values.best_unseen, me.unseen.best)]
	if not escaped and Records.values.best_night > GameState.wave:
		stats_label.text += "\nThe most nights so far: %d" % Records.values.best_night
	if Net.guest:
		stats_label.text += "\n\n%s decides how it goes on. One moment." % Net.name_of(1)
	_offer()
	root_control.visible = true
	root_control.modulate.a = 0.0
	create_tween().tween_property(root_control, "modulate:a", 1.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(%MenuButton if Net.guest else _morning if _morning.visible else %RestartButton).grab_focus()


func _back_to_morning() -> void:
	App.continue_run(get_tree(), SaveSystem.read(SaveSystem.MORNING))
