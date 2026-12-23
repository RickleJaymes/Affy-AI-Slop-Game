## The work in hand, at the foot of the crafting menu. A click on a picture takes it off the list.
class_name CraftQueue
extends Control

const SIDE := 52.0
const GAP := 6.0

var _crafter: Crafter
var _hover := -1


func _init() -> void:
	custom_minimum_size = Vector2(0, SIDE + 6)
	mouse_exited.connect(func() -> void: _hover = -1)


func setup(crafter: Crafter) -> void:
	_crafter = crafter


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at := int(event.position.x / (SIDE + GAP))
		_hover = at if _crafter and at < _crafter.batches().size() else -1
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _hover >= 0 else CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_RIGHT:
		if _hover >= 0:
			_crafter.cancel_batch(_hover)
		accept_event()


func _draw() -> void:
	if _crafter == null:
		return
	var batches := _crafter.batches()
	if batches.is_empty():
		HudDraw.plate(self, Rect2(0, 0, size.x, SIDE), Color(HudDraw.PLATE, 0.3), 8)
		HudDraw.paragraph(self, Vector2(16, 16), "Nothing in the works. Crafting goes on after you close this.", size.x - 30, 14, Color(HudDraw.BONE, 0.4))
		return
	for i in batches.size():
		var box := Rect2(i * (SIDE + GAP), 0, SIDE, SIDE)
		if box.end.x > size.x:
			break
		HudDraw.plate(self, box, Color(HudDraw.PLATE, 0.7), 8)
		ItemIcon.paint(self, batches[i].recipe.result, box.grow(-6), 0.35 if i == _hover else 1.0)
		if i == _hover:
			var c := box.get_center()
			for d: Vector2 in [Vector2(11, 11), Vector2(11, -11)]:
				draw_line(c - d, c + d, HudDraw.RED, 4.0, true)
		if batches[i].count > 1:
			HudDraw.text(self, box.end - Vector2(6, 7), str(batches[i].count), 16, HudDraw.BONE, 1)
		if i == 0:
			draw_rect(Rect2(box.position.x, SIDE + 2, SIDE, 4), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(box.position.x, SIDE + 2, SIDE * _crafter.progress(), 4), HudDraw.AMBER)
