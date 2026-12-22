## Class overview (K): passives and skills on the left, perks to pick on the right.
## Like the backpack, the game keeps running behind it.
class_name SkillScreen
extends CanvasLayer

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")

var _player: Player
var _root: Control
var _overview: Control
var _points: Label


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
	var role := _player.role
	_overview.queue_redraw()
	if role.points > 0:
		_points.text = "%d PERK%s TO PICK" % [role.points, "" if role.points == 1 else "S"]
	else:
		_points.text = "ALL PERKS OWNED" if role.level >= PlayerClass.MAX_LEVEL else "NEXT PERK AT LEVEL %d" % (role.level + 1)
	_points.add_theme_color_override("font_color", role.data.color if role.points > 0 else HudDraw.MUTED)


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
	mat.set_shader_parameter("tint", Color(0.03, 0.035, 0.04, 0.55))
	dim.material = mat
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	center.add_child(row)

	_overview = Control.new()
	_overview.custom_minimum_size = Vector2(430, 560)
	_overview.draw.connect(_draw_overview)
	row.add_child(_overview)

	var panel := PanelContainer.new()
	row.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.theme_type_variation = &"Title"
	title.text = "PERKS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_points = Label.new()
	_points.theme_type_variation = &"Title"
	_points.add_theme_font_size_override("font_size", 18)
	head.add_child(_points)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for perk in role.data.perks:
		var card := PerkCard.new(perk, role)
		card.pressed.connect(func() -> void: role.take_perk(perk))
		grid.add_child(card)
	var hint := Label.new()
	hint.text = "You get experience for kills, for searching containers and for every night you survive."
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", HudDraw.MUTED)
	box.add_child(hint)
	role.changed.connect(_refresh)


func _draw_overview() -> void:
	var role := _player.role
	var data := role.data
	var ci := _overview
	var w := ci.size.x
	HudDraw.plate(ci, Rect2(Vector2.ZERO, ci.size), Color(0.045, 0.05, 0.055, 0.93), 14, data.color)
	var tex := data.portrait
	var src_h := tex.get_width() * 150.0 / (w - 2)
	ci.draw_texture_rect_region(tex, Rect2(1, 1, w - 2, 150), Rect2(0, (tex.get_height() - src_h) * 0.25, tex.get_width(), src_h), Color(0.8, 0.8, 0.8))
	for i in 20:
		ci.draw_rect(Rect2(1, 71 + i * 4, w - 2, 4), Color(0.045, 0.05, 0.055, i / 19.0 * 0.95))
	HudDraw.text(ci, Vector2(22, 140), data.display_name.to_upper(), 40, data.color)
	var top := role.level >= PlayerClass.MAX_LEVEL
	HudDraw.text(ci, Vector2(w - 22, 140), "LEVEL %d" % role.level, 24, HudDraw.BONE, 1)
	HudDraw.bar(ci, Rect2(22, 156, w - 48, 9), 1.0 if top else float(role.xp) / role.xp_needed(), data.color, 0.0, 1, 4.0)
	HudDraw.text(ci, Vector2(w - 22, 184), "MAX LEVEL" if top else "%d / %d XP" % [role.xp, role.xp_needed()], 14, HudDraw.MUTED, 1)
	var y := 200.0
	HudDraw.text(ci, Vector2(22, y), "ALWAYS ON", 14, HudDraw.MUTED)
	y += 12
	for p in data.passives:
		y += HudDraw.ability(ci, Vector2(22, y), w - 44, p.icon, p.display_name, p.description, data.color) + 10
	y += 18
	HudDraw.text(ci, Vector2(22, y), "SKILLS", 14, HudDraw.MUTED)
	y += 12
	for i in data.skills.size():
		var s := data.skills[i]
		y += HudDraw.ability(ci, Vector2(22, y), w - 44, s.icon, s.display_name, "%s Ready again after %d seconds." % [s.description, int(s.cooldown)], data.color, Controls.key_name("skill_%d" % (i + 1))) + 10
