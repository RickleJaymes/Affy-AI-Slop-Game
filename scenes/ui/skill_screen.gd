## Skill screen (K): perks to pick as tiles on three pages (the character's own, the ones for
## everybody, and the legends the story hands out), one line about the selected one, and below it the
## skills to put on the two keys, the passives, and what was found on this run.
## Like the backpack, the game keeps running behind it.
class_name SkillScreen
extends CanvasLayer

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")
const WIDTH := 1012.0
const PER_ROW := 7

var _player: Player
var _root: Control
var _head: Control
var _detail: Control
var _found: Control
var _current: PerkCard
var _tabs: Array[Button] = []
var _pages: Array[VBoxContainer] = []


func _ready() -> void:
	Events.player_died.connect(close)
	Events.pause_toggled.connect(func(paused: bool) -> void:
		if paused:
			close())


func is_open() -> bool:
	return _root != null and _root.visible


func open() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	if is_open() or not GameState.running or _player.menu_open or _player.role.data == null or App.is_frozen(get_tree()):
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
	if not App.is_frozen(get_tree()):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if is_open():
		for slot in PlayerRole.SLOTS:
			if event.is_action_pressed("skill_%d" % (slot + 1)) and _current.is_skill():
				_player.role.equip(_current.item, slot)
				get_viewport().set_input_as_handled()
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
	_found.queue_redraw()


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
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)

	_head = _canvas(Vector2(WIDTH, 84), _draw_head)
	column.add_child(_head)
	var tab_row := _row(column, 6)
	_add_page(column, tab_row, role.data.display_name, role.data.perks)
	_add_page(column, tab_row, "For everybody", PlayerRole.BASICS.perks)
	_add_page(column, tab_row, "Legends", (PlayerRole.LEGENDS.skills as Array) + (PlayerRole.LEGENDS.perks as Array))
	_detail = _canvas(Vector2(WIDTH, 104), _draw_detail)
	column.add_child(_detail)
	var have := _row(column, 14)
	for skill in role.data.skills:
		var card := _card(have, PerkCard.new(skill, role))
		card.pressed.connect(func() -> void: _put_on_key(skill))
	for passive in role.data.passives:
		_card(have, PerkCard.new(passive, role, true))
	_found = _canvas(Vector2(WIDTH, 58), _draw_found)
	column.add_child(_found)
	show_page(0)
	role.changed.connect(_refresh)


func _add_page(column: Node, tab_row: Node, title: String, items: Array) -> void:
	var role := _player.role
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	column.add_child(page)
	var row: HBoxContainer = null
	var per_row := maxi(PER_ROW, ceili(items.size() / 3.0))      # never more than three rows
	for i in items.size():
		if i % per_row == 0:
			row = _row(page, 10)
		var item: Resource = items[i]
		var card := _card(row, PerkCard.new(item, role))
		card.pressed.connect(func() -> void: _put_on_key(item) if item is SkillData else role.take_perk(item))
	var tab := Button.new()
	tab.text = title.to_upper()
	tab.toggle_mode = true
	tab.focus_mode = Control.FOCUS_NONE
	tab.custom_minimum_size = Vector2(200, 34)
	tab.pressed.connect(show_page.bind(_pages.size()))
	tab_row.add_child(tab)
	_tabs.append(tab)
	_pages.append(page)


func show_page(which: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == which
		_tabs[i].button_pressed = i == which
	_select(_pages[which].get_child(0).get_child(0))


func _canvas(size: Vector2, painter: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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


## A click brings a skill onto the first key; what was there moves to the second.
func _put_on_key(skill: SkillData) -> void:
	var role := _player.role
	if not role.is_unlocked(skill):
		return
	var before := role.skill_in(0)
	if role.is_unlocked(skill) and before != skill:
		if role.skill_in(1) != skill:
			role.equip(before, 1)            # trades places first, so the old second one leaves
		role.equip(skill, 0)


## Finds of this run as small symbols with a count.
func _draw_found() -> void:
	var boons := _player.boons.list().filter(func(b: BoonData) -> bool: return b.gifts.is_empty())
	var step := 46.0
	HudDraw.text(_found, Vector2(WIDTH * 0.5, 12), "FOUND ON THIS RUN" if boons else "Survive a night to pick a find for this run", 13, HudDraw.MUTED, 0)
	var x := WIDTH * 0.5 - boons.size() * step * 0.5
	for b: BoonData in boons:
		HudDraw.glyph(_found, Rect2(x + 8, 22, 30, 30), b.icon, b.color())
		if _player.boons.owned[b.id] > 1:
			HudDraw.text(_found, Vector2(x + 42, 54), str(_player.boons.owned[b.id]), 14, HudDraw.BONE, 1)
		x += step


## Name, level and a thin experience bar.
func _draw_head() -> void:
	var role := _player.role
	var top := role.level >= PlayerRole.MAX_LEVEL
	HudDraw.text(_head, Vector2(0, 40), role.data.display_name.to_upper(), 44, role.data.color)
	HudDraw.text(_head, Vector2(WIDTH, 40), "LEVEL %d" % role.level, 26, HudDraw.BONE, 1)
	_head.draw_rect(Rect2(0, 56, WIDTH, 3), Color(1, 1, 1, 0.1))
	_head.draw_rect(Rect2(0, 56, WIDTH * (1.0 if top else float(role.xp) / role.xp_needed()), 3), role.data.color)
	var status := "%d perk%s to pick" % [role.points, "" if role.points == 1 else "s"]
	if role.points == 0:
		status = "All perks owned" if top else "Next perk at level %d  ·  %d of %d legends earned" % [role.level + 1, role.legends.size(), PlayerRole.LEGENDS.perks.size() + PlayerRole.LEGENDS.skills.size()]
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
	if _current.is_skill():
		var role := _player.role
		note = "Ready again after %d seconds  ·  " % roundi(role.rest(item))
		if not role.is_unlocked(item):
			note += "comes with level %d" % item.level if item.deed == &"" else Deed.text(item.deed)
		else:
			note += "press %s or %s to put it on that key" % [Controls.key_name(&"skill_1"), Controls.key_name(&"skill_2")]
			tone = role.data.color
	elif _current.fixed:
		note = "Always on"
	elif item.deed != &"":
		note = _player.role.perk_problem(item)
		tone = HudDraw.GOLD
	elif _current.is_open():
		note = "Click to pick"
		tone = _player.role.data.color
	else:
		note = _player.role.perk_problem(item)
	HudDraw.text(_detail, Vector2(mid, 88), note, 16, tone, 0, HudDraw.BODY)
