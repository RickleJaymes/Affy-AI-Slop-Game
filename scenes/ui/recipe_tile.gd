## One recipe in the crafting menu: its picture and how many the materials reach for.
class_name RecipeTile
extends Control

signal picked
signal quick                    ## double click or right click: make one at once
signal scrolled(step: int)

const SIDE := 80.0
const WIDE := Vector2(166, 78)

var recipe: RecipeData
var can_make := 0:
	set(value):
		can_make = value
		queue_redraw()
var known := true:
	set(value):
		known = value
		queue_redraw()
var selected := false:
	set(value):
		selected = value
		queue_redraw()
## Wide, side on and with its name below.
var named := false:
	set(value):
		named = value
		custom_minimum_size = WIDE if named else Vector2(SIDE, SIDE)
		size_flags_horizontal = SIZE_EXPAND_FILL if named else SIZE_FILL
		queue_redraw()
var _hover := false


func _init(p_recipe: RecipeData) -> void:
	recipe = p_recipe
	custom_minimum_size = Vector2(SIDE, SIDE)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			picked.emit()
			if click.double_click:
				quick.emit()
		MOUSE_BUTTON_RIGHT:
			picked.emit()
			quick.emit()
		MOUSE_BUTTON_WHEEL_UP: scrolled.emit(1)
		MOUSE_BUTTON_WHEEL_DOWN: scrolled.emit(-1)
	accept_event()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var ready := can_make > 0
	HudDraw.plate(self, box, Color(HudDraw.AMBER, 0.2) if selected else Color(0.13, 0.135, 0.14, 0.9) if _hover else Color(HudDraw.PLATE, 0.66), 9)
	if recipe.result.legendary:
		draw_rect(box.grow(-1), Color(HudDraw.GOLD, 0.6 if ready else 0.25), false, 2.0)
	if not known:
		HudDraw.text(self, size * 0.5 + Vector2(0, 11), "?", 30, Color(HudDraw.MUTED, 0.45), 0)
		if selected:
			draw_rect(Rect2(0, size.y - 3, size.x - 9, 3), HudDraw.MUTED)
		return
	var picture := box.grow(-10)
	var clear := 1.0 if ready else 0.65 if recipe.result.legendary else 0.3
	if recipe.result.legendary:            # dark guns on a dark plate are hard to tell apart
		HudDraw.plate(self, box.grow(-4), Color(0.42, 0.4, 0.34, 0.5), 7)
		clear = 1.0 if ready else 0.85
	if named:
		picture = Rect2(12, 6, size.x - 24, size.y - 30)
		HudDraw.text(self, Vector2(size.x * 0.5, size.y - 9), recipe.result.display_name, 13, HudDraw.GOLD if recipe.result.legendary else HudDraw.BONE, 0)
	ItemIcon.paint(self, recipe.result, picture, clear)
	if recipe.amount > 1:
		HudDraw.text(self, Vector2(7, 19), "x%d" % recipe.amount, 15, HudDraw.MUTED)
	if ready:
		HudDraw.text(self, Vector2(size.x - 9, 21) if named else size - Vector2(7, 7), str(can_make), 18, HudDraw.GREEN, 1)
	if selected:
		draw_rect(Rect2(0, size.y - 3, size.x - 9, 3), HudDraw.AMBER)
