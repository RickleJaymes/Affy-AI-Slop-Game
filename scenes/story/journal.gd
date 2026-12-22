## The journal (J): what happened so far on the left, the page in hand on the right. Pages found in
## town open here as well. The game waits while it is open.
class_name Journal
extends CanvasLayer

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")
const INK := Color(0.13, 0.11, 0.09)
const SHEET := Vector2(560, 700)

var story: StoryLine

var _player: Player
var _root: Control
var _note: NoteData
var _alone := false              # only the page, just picked up


func _ready() -> void:
	layer = 6
	process_mode = PROCESS_MODE_ALWAYS
	_player = get_tree().get_first_node_in_group("player") as Player
	story.page_found.connect(func(note: NoteData) -> void:
		if story.automatic and not story.unattended:
			open(note, true))
	Events.player_died.connect(close)


func is_open() -> bool:
	return _root != null


func open(note: NoteData = null, alone := false) -> void:
	if is_open() or _player.health.is_dead() or not GameState.running:
		return
	_note = note
	_alone = alone
	_build()
	_player.menu_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not is_open():
		return
	_root.queue_free()
	_root = null
	_player.menu_open = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("journal") or event.is_action_pressed("interact") or (_alone and event is InputEventMouseButton and event.pressed):
		close()
	if not event is InputEventMouse and not event.is_action("ui_up") and not event.is_action("ui_down") and not event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("journal") and not is_open() and _player.has_control() and not get_tree().paused:
		open(_latest())
		get_viewport().set_input_as_handled()


func _latest() -> NoteData:
	var pages := _pages()
	var last: Variant = story.found.keys().back() if not story.found.is_empty() else null
	for n in pages:
		if n.id == last:
			return n
	return null


func _pages() -> Array[NoteData]:
	return NoteData.all().filter(func(n: NoteData) -> bool: return story.found.has(n.id))


# ---------------------------------------------------------------- layout

func _build() -> void:
	_root = Control.new()
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = FROST
	mat.set_shader_parameter("tint", Color(0.02, 0.022, 0.025, 0.6))
	dim.material = mat
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	center.add_child(row)
	if not _alone:
		row.add_child(_make_index())
	var sheet := Control.new()
	sheet.name = "Sheet"
	sheet.custom_minimum_size = SHEET
	sheet.draw.connect(_draw_sheet.bind(sheet))
	row.add_child(sheet)


## Chapters so far, then every page that was found.
func _make_index() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, SHEET.y)
	box.add_theme_constant_override("separation", 14)
	var chapters := Control.new()
	var shown := mini(story.step + 1, story.chapters.size())
	chapters.custom_minimum_size = Vector2(620, 60 + shown * 50)
	chapters.draw.connect(_draw_chapters.bind(chapters, shown))
	box.add_child(chapters)
	var head := Label.new()
	head.text = "PAGES   %d / %d" % [story.found.size(), NoteData.ORDER.size()]
	head.add_theme_color_override("font_color", HudDraw.AMBER)
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for note in _pages():
		var b := Button.new()
		b.text = note.title
		b.clip_text = true
		b.custom_minimum_size = Vector2(300, 36)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			_note = note
			(_root.find_child("Sheet", true, false) as Control).queue_redraw())
		grid.add_child(b)
		if note == _note:
			b.grab_focus.call_deferred()
	return box


func _draw_chapters(c: Control, shown: int) -> void:
	HudDraw.text(c, Vector2(0, 34), "JOURNAL", 38, HudDraw.BONE)
	var y := 60.0
	for i in shown:
		var ch := story.chapters[i]
		var done := i < story.step
		var tone := HudDraw.MUTED if done else StoryLine.COLOR
		HudDraw.plate(c, Rect2(0, y, 620, 44), Color(HudDraw.PLATE, 0.7), 7, tone)
		HudDraw.text(c, Vector2(16, y + 19), ch.title.to_upper(), 17, HudDraw.BONE if done else tone)
		HudDraw.text(c, Vector2(16, y + 37), ch.summary if done else ch.hint, 14, Color(HudDraw.BONE, 0.75), -1, HudDraw.BODY)
		HudDraw.text(c, Vector2(606, y + 27), "DONE" if done else "NOW", 13, tone, 1)
		y += 50.0


func _draw_sheet(c: Control) -> void:
	if _note == null:
		HudDraw.text(c, SHEET * 0.5, "Pages you find in town are kept here.", 18, HudDraw.MUTED, 0, HudDraw.BODY)
		return
	var tilt := (hash(_note.id) % 9 - 4) * 0.003
	c.draw_set_transform(Vector2(0, -tilt * 260.0), tilt)
	c.draw_rect(Rect2(Vector2(10, 14), SHEET), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(Vector2.ZERO, SHEET), _note.paper)
	# Age: darker towards the edges, a fold across, a few stains
	for i in 14:
		c.draw_rect(Rect2(Vector2.ONE * i * 2.0, SHEET - Vector2.ONE * i * 4.0), Color(0.3, 0.2, 0.08, 0.05 - i * 0.003), false, 2.0)
	c.draw_line(Vector2(0, SHEET.y * 0.5), Vector2(SHEET.x, SHEET.y * 0.5 + 2), Color(0.2, 0.15, 0.05, 0.16), 2.0)
	c.draw_line(Vector2(0, SHEET.y * 0.5 + 2), Vector2(SHEET.x, SHEET.y * 0.5 + 4), Color(1, 1, 1, 0.14), 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_note.id)
	for i in 4:
		var at := Vector2(rng.randf() * SHEET.x, rng.randf() * SHEET.y).clamp(Vector2(70, 70), SHEET - Vector2(70, 70))
		c.draw_circle(at, rng.randf_range(18, 62), Color(0.35, 0.2, 0.06, 0.06))
	HudDraw.text(c, Vector2(44, 72), _note.title, 30, INK)
	HudDraw.text(c, Vector2(44, 98), _note.place, 15, Color(INK, 0.6), -1, HudDraw.BODY)
	c.draw_line(Vector2(44, 112), Vector2(SHEET.x - 44, 112), Color(INK, 0.35), 1.5)
	HudDraw.paragraph(c, Vector2(44, 132), _note.text, SHEET.x - 88, 19, INK)
	HudDraw.text(c, Vector2(SHEET.x - 44, SHEET.y - 28), "[%s]  put it away" % Controls.key_name(&"interact"), 15, Color(INK, 0.6), 1, HudDraw.BODY)
	c.draw_set_transform(Vector2.ZERO)
