## One of the three finds offered after a night.
class_name BoonCard
extends Control

signal picked

const SIZE := Vector2(320, 400)

var boon: BoonData
var number := 1
var have := 0
var _hover := 0.0
var _age := 0.0


func _init(p_boon: BoonData, p_number: int, p_have: int) -> void:
	boon = p_boon
	number = p_number
	have = p_have
	custom_minimum_size = SIZE
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(grab_focus)


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
		picked.emit()
		accept_event()


func _process(delta: float) -> void:
	_age += delta
	_hover = move_toward(_hover, 1.0 if has_focus() else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	var color := boon.color()
	var show := smoothstep(0.0, 0.3, _age - number * 0.09)
	modulate.a = show
	var r := Rect2(Vector2(0, (1.0 - show) * 30.0 - 10.0 * _hover), SIZE)
	var mid := r.get_center().x
	HudDraw.plate(self, r, Color(0.035, 0.04, 0.045, 0.92).lerp(Color(color * 0.2, 0.95), _hover), 18)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), Color(color, 0.35 + 0.65 * _hover))
	HudDraw.text(self, r.position + Vector2(mid, 42), BoonData.NAMES[boon.rarity], 15, color, 0)
	draw_circle(r.position + Vector2(mid, 136), 62.0, Color(color, 0.1 + 0.08 * _hover))
	HudDraw.glyph(self, Rect2(r.position + Vector2(mid - 40, 96), Vector2(80, 80)), boon.icon, color)
	HudDraw.text(self, r.position + Vector2(mid, 240), boon.display_name.to_upper(), 26, HudDraw.BONE, 0)
	draw_multiline_string(HudDraw.BODY, r.position + Vector2(28, 276), boon.description, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 56, 17, -1, Color(HudDraw.BONE, 0.82))
	if boon.stacks > 1 and boon.gifts.is_empty():
		for i in boon.stacks:
			var at := r.position + Vector2(mid + (i - (boon.stacks - 1) * 0.5) * 18.0, 358)
			draw_circle(at, 5.0, color if i < have else (Color(color, 0.45 + 0.3 * sin(_age * 5.0)) if i == have else Color(1, 1, 1, 0.12)))
	HudDraw.key_cap(self, r.position + Vector2(16, 18), str(number), 24, HudDraw.BONE)
