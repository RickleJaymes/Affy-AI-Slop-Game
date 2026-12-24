## A tile on the skill screen (K): just a picture and a name. What it does is told in one place,
## below the tiles, for the one the mouse is on. Perks can be picked with a click; passives and
## skills (`fixed`) are only there to look at.
class_name PerkCard
extends Control

signal pressed
signal focused_on(card: PerkCard)

var item: Resource               ## PerkData or SkillData
var role: PlayerRole
var fixed := false
var key := ""                    ## key cap in the corner (skills)
var selected := false:
	set(value):
		selected = value
		queue_redraw()


func _init(p_item: Resource, p_role: PlayerRole, p_fixed := false, p_key := "") -> void:
	item = p_item
	role = p_role
	fixed = p_fixed
	key = p_key
	custom_minimum_size = Vector2(150, 100) if p_item is SkillData and p_item.deed == &"" else Vector2(118, 100) if fixed else Vector2(136, 118)
	focus_mode = FOCUS_ALL
	mouse_entered.connect(focused_on.emit.bind(self))
	focus_entered.connect(focused_on.emit.bind(self))
	role.changed.connect(queue_redraw)


## Can be bought right now.
func is_open() -> bool:
	return not fixed and not is_skill() and role.perk_problem(item) == ""


func is_skill() -> bool:
	return item is SkillData


## A skill: on a key, ready to be put on one, or still locked.
func _draw_skill(color: Color, mid: float) -> void:
	var skill := item as SkillData
	var slot := role.equipped.find(role.skills.find(skill))
	var open := role.is_unlocked(skill)
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), Color(color, 0.2 + (0.07 if selected else 0.0)) if slot >= 0 else Color(1, 1, 1, 0.08 if selected else 0.03), 10)
	HudDraw.glyph(self, Rect2(mid - 19, 14, 38, 38), skill.icon, Color(color if slot >= 0 else HudDraw.BONE, 1.0 if slot >= 0 else (0.75 if open else 0.22)))
	HudDraw.text(self, Vector2(mid, 78), skill.display_name, _name_size(), Color(HudDraw.BONE, 1.0 if open else 0.4), 0)
	if slot >= 0:
		HudDraw.key_cap(self, Vector2(8, 8), Controls.key_name("skill_%d" % (slot + 1)), 21, color)
	elif not open:
		HudDraw.text(self, Vector2(mid, 94), "SKILL" if skill.deed else "LEVEL %d" % skill.level, 12, HudDraw.MUTED, 0)


func is_owned() -> bool:
	return fixed or role.owned.has(item.id) or role.legends.has(item.id)


func _gui_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not fixed and (click or event.is_action_pressed("ui_accept")):
		pressed.emit()
		accept_event()


func _draw() -> void:
	var color := HudDraw.GOLD if item.get("deed") else role.data.color
	var mid := size.x * 0.5
	if fixed:
		if selected:
			HudDraw.plate(self, Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.05), 8)
		HudDraw.glyph(self, Rect2(mid - 17, 14, 34, 34), item.icon, Color(color, 1.0 if selected else 0.8))
		HudDraw.text(self, Vector2(mid, 78), item.display_name, 14, HudDraw.BONE if selected else Color(HudDraw.BONE, 0.7), 0)
		if key != "":
			HudDraw.key_cap(self, Vector2(mid + 20, 8), key, 19, color)
		return
	if is_skill():
		_draw_skill(color, mid)
		return
	var owned := is_owned()
	var open := is_open()
	var back := Color(color, 0.2) if owned else Color(1, 1, 1, 0.045 if open else 0.02)
	if selected:
		back.a += 0.07
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), back, 12)
	var strength := 1.0 if owned else (0.9 if open else 0.3)
	HudDraw.glyph(self, Rect2(mid - 22, 20, 44, 44), item.icon, Color(color if owned else HudDraw.BONE, strength))
	HudDraw.text(self, Vector2(mid, 95), item.display_name, _name_size(), Color(HudDraw.BONE, maxf(strength, 0.45)), 0)
	if owned:
		draw_polyline(PackedVector2Array([Vector2(size.x - 24, 15), Vector2(size.x - 19, 20), Vector2(size.x - 10, 10)]), color, 2.5, true)
	elif open:                                       # this one is yours if you want it
		var glow := 0.55 + 0.35 * sin(Time.get_ticks_msec() * 0.004)
		draw_rect(Rect2(mid - 26, size.y - 9, 52, 3), Color(color, 1.0 if selected else glow))


## As big as the tile allows.
func _name_size() -> int:
	for points: int in [15, 14, 13, 12, 11]:
		if HudDraw.HEAD.get_string_size(item.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x <= size.x - 14.0:
			return points
	return 10


func _process(_delta: float) -> void:
	if is_visible_in_tree() and is_open():
		queue_redraw()
