## Shown before a run: pick one of the classes. The game waits behind it.
extends CanvasLayer

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")

var _player: Player
var _cards: Array[ClassCard] = []
var _chosen: ClassCard
var _start: Button


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	visible = false


func open(player: Player) -> void:
	_player = player
	_build()
	visible = true
	GameState.running = false      # HUD hidden, no pause menu yet
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var last: String = Settings.get_value("last_class")
	var at := _cards.find_custom(func(c: ClassCard) -> bool: return c.data.id == last)
	_cards[maxi(at, 0)].grab_focus()


func start() -> void:
	if _chosen == null or not visible:
		return
	visible = false
	Settings.set_value("last_class", String(_chosen.data.id))
	_player.role.choose(_chosen.data)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.start_run()
	Events.run_started.emit()
	queue_free()


func _build() -> void:
	var root := Control.new()
	root.theme = THEME
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = FROST
	mat.set_shader_parameter("tint", Color(0.02, 0.025, 0.03, 0.6))
	dim.material = mat
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"Title"
	title.text = "WHO MAKES IT THROUGH THE NIGHT?"
	title.add_theme_font_size_override("font_size", 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for data in ClassData.all():
		var card := ClassCard.new(data)
		card.picked.connect(_select.bind(card))
		card.confirmed.connect(start)
		row.add_child(card)
		_cards.append(card)
	_start = Button.new()
	_start.custom_minimum_size = Vector2(420, 52)
	_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start.pressed.connect(start)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(150, 52)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(App.to_menu.bind(get_tree()))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	buttons.add_child(back)
	buttons.add_child(_start)
	box.add_child(buttons)


func _select(card: ClassCard) -> void:
	_chosen = card
	for c in _cards:
		c.selected = c == card
	_start.text = "PLAY AS %s" % card.data.display_name.to_upper()
