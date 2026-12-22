## One class on the class screen: portrait, passives, skills and starting gear.
class_name ClassCard
extends Control

signal picked                   ## selected
signal confirmed                ## double click or Enter: play it

const SIZE := Vector2(362, 704)
const PICTURE := 214.0

var data: ClassData
var selected := false
var _hover := 0.0


func _init(p_data: ClassData) -> void:
	data = p_data
	custom_minimum_size = SIZE
	focus_mode = FOCUS_ALL
	focus_entered.connect(func() -> void: picked.emit())
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		picked.emit()
		if event.double_click:
			confirmed.emit()
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		confirmed.emit()
		accept_event()


func _process(delta: float) -> void:
	var to := 1.0 if selected else (0.45 if get_global_rect().has_point(get_global_mouse_position()) else 0.0)
	if not is_equal_approx(_hover, to):
		_hover = move_toward(_hover, to, delta * 5.0)
		queue_redraw()


func _draw() -> void:
	var color := data.color
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.04, 0.86).lerp(Color(color * 0.16, 0.94), _hover), 16)
	# Portrait, cropped to fill, fading into the card
	var tex := data.portrait
	var pic := Rect2(1, 1, size.x - 2, PICTURE)
	var src_h := tex.get_width() * pic.size.y / pic.size.x
	var src := Rect2(0, (tex.get_height() - src_h) * 0.35, tex.get_width(), src_h)
	draw_texture_rect_region(tex, pic, src, Color.WHITE.darkened(0.22 * (1.0 - _hover)))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(17, 0), Vector2(0, 17)]), Color(0.02, 0.02, 0.025))
	for i in 24:
		draw_rect(Rect2(1, PICTURE - 95 + i * 4, size.x - 2, 4), Color(0.03, 0.035, 0.04, (i / 23.0) * 0.92))
	HudDraw.text(self, Vector2(20, PICTURE - 24), data.display_name.to_upper(), 42, color)
	HudDraw.text(self, Vector2(20, PICTURE - 2), data.tagline, 15, HudDraw.BONE, -1, HudDraw.BODY)
	var y := PICTURE + 20.0
	y = _section(y, "ALWAYS ON")
	for p in data.passives:
		y += HudDraw.ability(self, Vector2(20, y), size.x - 38, p.icon, p.display_name, p.description, color) + 9
	y = _section(y + 4, "SKILLS")
	for i in PlayerClass.SLOTS:
		var s := data.skills[i]
		y += HudDraw.ability(self, Vector2(20, y), size.x - 38, s.icon, s.display_name, s.description, color, Controls.key_name("skill_%d" % (i + 1))) + 9
	HudDraw.text(self, Vector2(20, y + 12), "+ %s" % "  and  ".join(data.skills.slice(PlayerClass.SLOTS).map(func(s: SkillData) -> String: return "%s (level %d)" % [s.display_name, s.level])), 13, Color(color, 0.75), -1, HudDraw.BODY)
	_draw_kit()
	if _hover > 0.0:
		draw_rect(Rect2(0, size.y - 4, size.x * _hover, 4), color)


func _section(y: float, title: String) -> float:
	var w := HudDraw.text(self, Vector2(20, y + 13), title, 14, HudDraw.MUTED)
	draw_line(Vector2(30 + w, y + 8), Vector2(size.x - 20, y + 8), HudDraw.LINE, 1.0)
	return y + 24


## Pictures of the starting gear along the bottom.
func _draw_kit() -> void:
	var step := minf((size.x - 40) / data.kit.size(), 38.0)
	var i := 0
	for id: StringName in data.kit:
		var r := Rect2(20 + i * step, size.y - 50, step - 3, step - 3)
		ItemIcon.paint(self, Items.get_item(id), r)
		if data.kit[id] > 1:
			HudDraw.text(self, r.end + Vector2(0, 6), str(data.kit[id]), 12, HudDraw.BONE, 1)
		i += 1
