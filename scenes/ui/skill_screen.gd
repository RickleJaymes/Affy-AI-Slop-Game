## Class screen (K): perks to pick as a row of tiles, one line about the selected one, and the
## abilities every class has below.
## Like the backpack, the game keeps running behind it.
class_name SkillScreen
extends CanvasLayer

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")
const WIDTH := 900.0

var _player: Player
var _root: Control
var _head: Control
var _detail: Control
var _current: PerkCard


func _ready() -> void:
	Events.player_died.connect(close)
	Events.pause_toggled.connect(func(paused: bool) -> void:
		if paused:
			close())


func is_open() -> bool:
	return _root != null and _root.visible


func open() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if is_open() or not GameState.running or _player.menu_open or _player.role.data == null or get_tree().paused:
		return
	if _root == null:
		_build()
	_root.visible = true
	_player.menu_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()


func close() -> void:
	if not is_open():
		return
	_root.visible = false
	_player.menu_open = false
	if not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if is_open():
		if event.is_action_pressed("skills") or event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
			close()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("skills") and not is_open():
		open()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	if not is_open():
		return
	_head.queue_redraw()
	_detail.queue_redraw()


func _build() -> void:
	var role := _player.role
	_root = Control.new()
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = FROST
	mat.set_shader_parameter("tint", Color(0.02, 0.024, 0.028, 0.72))
	dim.material = mat
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	_head = _canvas(Vector2(WIDTH, 84), _draw_head)
	column.add_child(_head)
	var perks := _row(column, 12)
	for perk in role.data.perks:
		var card := _card(perks, PerkCard.new(perk, role))
		card.pressed.connect(func() -> void: role.take_perk(perk))
	_detail = _canvas(Vector2(WIDTH, 104), _draw_detail)
	column.add_child(_detail)
	var have := _row(column, 14)
	for passive in role.data.passives:
		_card(have, PerkCard.new(passive, role, true))
	for i in role.data.skills.size():
		_card(have, PerkCard.new(role.data.skills[i], role, true, Controls.key_name("skill_%d" % (i + 1))))
	_select(perks.get_child(0))
	role.changed.connect(_refresh)


func _canvas(size: Vector2, painter: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.draw.connect(painter)
	return c


func _row(parent: Node, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row


func _card(row: Node, card: PerkCard) -> PerkCard:
	card.focused_on.connect(_select)
	row.add_child(card)
	return card


func _select(card: PerkCard) -> void:
	if _current:
		_current.selected = false
	_current = card
	card.selected = true
	_detail.queue_redraw()


## Class, level and a thin experience bar.
func _draw_head() -> void:
	var role := _player.role
	var top := role.level >= PlayerClass.MAX_LEVEL
	HudDraw.text(_head, Vector2(0, 40), role.data.display_name.to_upper(), 44, role.data.color)
	HudDraw.text(_head, Vector2(WIDTH, 40), "LEVEL %d" % role.level, 26, HudDraw.BONE, 1)
	_head.draw_rect(Rect2(0, 56, WIDTH, 3), Color(1, 1, 1, 0.1))
	_head.draw_rect(Rect2(0, 56, WIDTH * (1.0 if top else float(role.xp) / role.xp_needed()), 3), role.data.color)
	var status := "%d perk%s to pick" % [role.points, "" if role.points == 1 else "s"]
	if role.points == 0:
		status = "All perks owned" if top else "Next perk at level %d" % (role.level + 1)
	HudDraw.text(_head, Vector2(0, 80), status, 16, role.data.color if role.points > 0 else HudDraw.MUTED, -1, HudDraw.BODY)
	if not top:
		HudDraw.text(_head, Vector2(WIDTH, 80), "%d / %d XP" % [role.xp, role.xp_needed()], 16, HudDraw.MUTED, 1, HudDraw.BODY)


## The one thing being looked at: name, what it does, and how to get it.
func _draw_detail() -> void:
	var item := _current.item
	var mid := WIDTH * 0.5
	HudDraw.text(_detail, Vector2(mid, 26), item.display_name.to_upper(), 24, HudDraw.BONE, 0)
	var what: String = item.description
	var width := HudDraw.BODY.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	HudDraw.text(_detail, Vector2(mid, 56), what, 18 if width < WIDTH else 16, Color(HudDraw.BONE, 0.8), 0, HudDraw.BODY)
	var note := ""
	var tone := HudDraw.MUTED
	if _current.fixed:
		note = "Skill  ·  ready again after %d seconds" % int(item.cooldown) if item is SkillData else "Always on"
	elif _current.is_open():
		note = "Click to pick"
		tone = _player.role.data.color
	else:
		note = _player.role.perk_problem(item)
	HudDraw.text(_detail, Vector2(mid, 88), note, 16, tone, 0, HudDraw.BODY)
