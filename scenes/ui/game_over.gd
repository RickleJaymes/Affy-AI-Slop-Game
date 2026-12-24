## Shown when the player dies or gets out: run stats and what to do next.
extends CanvasLayer

@onready var stats_label: Label = %Stats
@onready var root_control: Control = $Root

var _stay: Button
var _morning: Button


func _ready() -> void:
	root_control.visible = false
	Events.player_died.connect(_show.bind(false))
	Events.extracted.connect(_show.bind(true))
	_stay = _add_button("KEEP SURVIVING", _keep_playing)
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
		for b: Button in [_stay, _morning, %RestartButton]:
			b.visible = false


func _show(escaped: bool) -> void:
	if not escaped:
		SaveSystem.lose_run()
	await get_tree().create_timer(6.0 if escaped else 1.6, false).timeout
	var title := $Root/Center/Panel/Box/Title as Label
	var story := get_tree().get_first_node_in_group("story") as StoryLine
	var ending: Array[String] = ["YOU MADE IT OUT", ""]
	if story:
		ending = story.epilogue()
	title.text = ending[0] if escaped else ("YOU DIED" if Net.headcount() == 1 else "NOBODY MADE IT")
	title.add_theme_color_override("font_color", Color(0.62, 0.88, 0.45) if escaped else Color(0.92, 0.24, 0.17))
	($Root/Dim.material as ShaderMaterial).set_shader_parameter("tint", Color(0.02, 0.05, 0.03, 0.6) if escaped else Color(0.09, 0.008, 0.006, 0.62))
	%RestartButton.text = "NEW RUN"
	_stay.visible = escaped
	_morning.visible = not escaped and SaveSystem.enabled and not SaveSystem.read(SaveSystem.MORNING).is_empty()
	var secs := int(GameState.time_survived)
	var clock := get_tree().get_first_node_in_group("day_night") as DayNight
	var reached := ("You survived %d nights" % GameState.wave if escaped else "You lasted until night %d" % maxi(GameState.wave, 1)) if clock else "Wave reached: %d" % GameState.wave
	var role := (get_tree().get_first_node_in_group("player") as Player).role
	if role.data:
		reached = "%s, level %d\n" % [role.data.display_name, role.level] + reached
	reached += "\nSide jobs done: %d" % (get_tree().get_first_node_in_group("job_board") as JobBoard).finished
	if story:
		reached = (ending[1] + "\n\n" if escaped else "") + reached + "\nStory: %d of %d chapters, %d of %d pages" % [mini(story.step, story.chapters.size()), story.chapters.size(), story.found.size(), NoteData.ORDER.size()]
	stats_label.text = reached + "\nZombies killed: %d  (%d headshots)\nTime survived: %d:%02d" % [
			GameState.kills, GameState.headshots, secs / 60, secs % 60]
	if Net.guest:
		stats_label.text += "\n\n%s decides how it goes on. One moment." % Net.name_of(1)
	_offer()
	root_control.visible = true
	root_control.modulate.a = 0.0
	create_tween().tween_property(root_control, "modulate:a", 1.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(%MenuButton if Net.guest else _stay if escaped else _morning if _morning.visible else %RestartButton).grab_focus()
	if escaped and Net.guest:
		(get_tree().get_first_node_in_group("extraction") as Extraction).reopened.connect(_close, CONNECT_ONE_SHOT)


func _back_to_morning() -> void:
	App.continue_run(get_tree(), SaveSystem.read(SaveSystem.MORNING))


func _close() -> void:
	root_control.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _keep_playing() -> void:
	_close()
	(get_tree().get_first_node_in_group("extraction") as Extraction).stay()
