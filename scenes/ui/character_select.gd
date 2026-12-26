## Shown before a run: pick who to be. The game waits behind it.
## On the left whoever is chosen, on the right what they can do, below everybody's face.
extends CanvasLayer

signal picked

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")
const SHEET := Vector2(900, 590)

var _player: Player
var _cards: Array[CharacterCard] = []
var _chosen: CharacterCard
var _start: Button
var _stage: CharacterStage
var _sheet: Control


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	visible = false


func open(player: Player) -> void:
	_player = player
	_build()
	visible = true
	player.health.invulnerable = true      # with friends around the world doesn't wait
	GameState.running = false      # HUD hidden, no pause menu yet
	App.freeze(get_tree(), true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var last: String = Settings.get_value("last_character")
	var at := _cards.find_custom(func(c: CharacterCard) -> bool: return c.data.id == last)
	_cards[0 if at < 0 or _cards[at].locked else at].grab_focus()


func start() -> void:
	if _chosen == null or not visible or _chosen.locked:
		return
	visible = false
	Settings.set_value("last_character", String(_chosen.data.id))
	_player.role.choose(_chosen.data)
	App.freeze(get_tree(), false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player.health.invulnerable = false
	GameState.start_run()
	Events.run_started.emit()
	picked.emit()
	queue_free()


func _build() -> void:
	var root := Control.new()
	root.theme = THEME
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = FROST
	mat.set_shader_parameter("tint", Color(0.02, 0.022, 0.028, 0.8))
	dim.material = mat
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var top := _row(box, 24)
	_stage = CharacterStage.new()
	top.add_child(_stage)
	_sheet = Control.new()
	_sheet.custom_minimum_size = SHEET
	_sheet.draw.connect(_draw_sheet)
	top.add_child(_sheet)

	var faces := _row(box, 10)
	var people := CharacterData.all()
	var unknown := func(c: CharacterData) -> bool: return c.id == &"moist" and not Records.values.met_moist
	people = people.filter(func(c: CharacterData) -> bool: return not unknown.call(c)) + people.filter(unknown)
	for data in people:
		var card := CharacterCard.new(data)
		card.locked = unknown.call(data)
		card.picked.connect(_select.bind(card))
		card.confirmed.connect(start)
		faces.add_child(card)
		_cards.append(card)

	var buttons := _row(box, 12)
	buttons.add_child(_button("BACK", 150, App.to_menu.bind(get_tree())))
	_start = _button("", 420, start)
	buttons.add_child(_start)


func _row(parent: Node, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _button(what: String, width: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = what
	b.custom_minimum_size = Vector2(width, 50)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(action)
	return b


func _select(card: CharacterCard) -> void:
	if card == _chosen:
		return
	_chosen = card
	for c in _cards:
		c.selected = c == card
	_start.disabled = card.locked
	_start.text = "NOT HERE YET" if card.locked else "PLAY AS %s" % card.data.display_name.to_upper()
	_stage.visible = not card.locked
	if not card.locked:
		_stage.show_character(card.data)
	_sheet.queue_redraw()


# ---------------------------------------------------------------- what they can do

func _draw_sheet() -> void:
	if _chosen == null:
		return
	if _chosen.locked:
		HudDraw.text(_sheet, Vector2(0, 62), "???", 68, HudDraw.MUTED)
		HudDraw.text(_sheet, Vector2(2, 100), "Get over the wall once. Then he can come along.", 21, HudDraw.BONE, -1, HudDraw.BODY)
		return
	var data := _chosen.data
	var w := SHEET.x
	HudDraw.text(_sheet, Vector2(0, 62), data.display_name.to_upper(), 68, data.color)
	HudDraw.text(_sheet, Vector2(2, 92), data.tagline, 19, HudDraw.BONE, -1, HudDraw.BODY)
	# What they are known for gets the big plate.
	var known := data.known_for()
	var plate := Rect2(0, 112, w, 112)
	HudDraw.plate(_sheet, plate, Color(data.color, 0.13), 14, data.color)
	HudDraw.glyph(_sheet, Rect2(24, 134, 68, 68), known.icon, data.color)
	var end := 116 + HudDraw.text(_sheet, Vector2(116, 151), known.display_name.to_upper(), 27, HudDraw.BONE)
	if known is SkillData:
		HudDraw.key_cap(_sheet, Vector2(end + 14, 130), Controls.key_name("skill_1"), 25, data.color)
	HudDraw.paragraph(_sheet, Vector2(116, 161), known.description, w - 140, 17, Color(HudDraw.BONE, 0.85))
	var half := (w - 28) * 0.5
	var y := 244.0
	var others := data.passives.filter(func(p: PerkData) -> bool: return p != known)
	for i in others.size():
		HudDraw.ability(_sheet, Vector2(i * (half + 28), y), w if others.size() == 1 else half, others[i].icon, others[i].display_name, others[i].description, data.color)
	y = _section(y + 58, "SKILLS")
	var at := 0
	for i in data.skills.size():
		var s := data.skills[i]
		if s == known:
			continue
		var key := Controls.key_name("skill_%d" % (i + 1)) if i < PlayerRole.SLOTS else "LEVEL %d" % s.level
		at += 1
		HudDraw.ability(_sheet, Vector2(((at - 1) % 2) * (half + 28), y + ((at - 1) / 2) * 92), half, s.icon, s.display_name, s.description, data.color, key)
	y = _section(y + 186, "STARTS WITH")
	var x := 0.0
	for id: StringName in data.kit:
		var r := Rect2(x, y, 50, 50)
		HudDraw.plate(_sheet, r, Color(1, 1, 1, 0.045), 6)
		ItemIcon.paint(_sheet, Items.get_item(id), r.grow(-3))
		if data.kit[id] > 1:
			HudDraw.text(_sheet, r.end - Vector2(4, 4), str(data.kit[id]), 14, HudDraw.BONE, 1)
		x += 57


func _section(y: float, title: String) -> float:
	var from := HudDraw.text(_sheet, Vector2(0, y + 13), title, 15, HudDraw.MUTED)
	_sheet.draw_line(Vector2(from + 12, y + 8), Vector2(SHEET.x, y + 8), HudDraw.LINE, 1.0)
	return y + 26
