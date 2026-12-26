## A face on the choice screen. Who that is and what they can do is told next to the big picture.
class_name CharacterCard
extends Control

signal picked                   ## selected
signal confirmed                ## double click or Enter: play as them

const SIZE := Vector2(174, 150)

var data: CharacterData
var selected := false
var locked := false               ## not met yet
var _hover := 0.0


func _init(p_data: CharacterData) -> void:
	data = p_data
	custom_minimum_size = SIZE
	focus_mode = FOCUS_ALL
	focus_entered.connect(func() -> void: picked.emit())
	mouse_entered.connect(func() -> void: picked.emit())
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
	var to := 1.0 if selected else 0.0
	if not is_equal_approx(_hover, to):
		_hover = move_toward(_hover, to, delta * 6.0)
		queue_redraw()


func _draw() -> void:
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), Color(data.color * 0.12, 0.92), 12)
	var tex := data.portrait
	if tex:
		var pic := Rect2(1, 1, size.x - 2, size.y - 2)
		var src_w := tex.get_height() * pic.size.x / pic.size.y
		draw_texture_rect_region(tex, pic, Rect2((tex.get_width() - src_w) * 0.5, 0, src_w, tex.get_height()), Color(0.02, 0.02, 0.025) if locked else Color.WHITE.darkened(0.5 * (1.0 - _hover)))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(13, 0), Vector2(0, 13)]), Color(0.02, 0.02, 0.025))
	for i in 12:
		draw_rect(Rect2(1, size.y - 49 + i * 4, size.x - 2, 4), Color(0.03, 0.035, 0.04, i / 11.0 * 0.9))
	HudDraw.text(self, Vector2(size.x * 0.5, size.y - 12), "???" if locked else data.display_name.to_upper(), 18, HudDraw.BONE.lerp(data.color, _hover), 0)
	if _hover > 0.0:
		var w := size.x * _hover
		draw_rect(Rect2((size.x - w) * 0.5, size.y - 4, w, 4), data.color)
