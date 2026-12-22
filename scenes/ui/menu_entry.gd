## Line of the main menu: plain text that slides out and gets a bar when chosen.
class_name MenuEntry
extends Button

var _lit := 0.0


func _init(p_text: String) -> void:
	text = p_text
	flat = true
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.y = 46
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)
	for style: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	for part: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		add_theme_color_override(part, Color.TRANSPARENT)     # drawn here instead


func _process(delta: float) -> void:
	var to := 1.0 if has_focus() else 0.0
	if _lit != to:
		_lit = move_toward(_lit, to, delta * 7.0)
		queue_redraw()


func _draw() -> void:
	var x := 18.0 * _lit
	if _lit > 0.0:
		draw_rect(Rect2(0, 10, 4, size.y - 20), Color(HudDraw.AMBER, _lit))
	HudDraw.text(self, Vector2(x, size.y * 0.5 + 11), text, 30, HudDraw.BONE.lerp(HudDraw.AMBER, _lit))
