## One inventory slot. Draws its stack and handles clicking and drag and drop.
## Set `interactive` to false to use it as a plain display (HUD hotbar).
class_name ItemSlot
extends Control

signal pressed(slot: ItemSlot, button: MouseButton, double: bool)

const BG := Color(0.13, 0.14, 0.155, 0.92)
const BG_HOVER := Color(0.2, 0.2, 0.21, 0.95)
const BORDER := Color(1, 1, 1, 0.08)
const ACCENT := Color(0.92, 0.56, 0.22)

var inventory: Inventory
var index := 0
var key_label := ""
var interactive := true
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			queue_redraw()

var _hover := false


func setup(p_inventory: Inventory, p_index: int, side: float, p_key := "") -> ItemSlot:
	inventory = p_inventory
	index = p_index
	key_label = p_key
	custom_minimum_size = Vector2(side, side)
	inventory.changed.connect(queue_redraw)
	return self


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP if interactive else MOUSE_FILTER_IGNORE
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


func stack() -> ItemStack:
	return inventory.slots[index] if inventory and index < inventory.slots.size() else null


func _set_hover(on: bool) -> void:
	_hover = on
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, BG_HOVER if _hover else BG)
	draw_rect(box.grow(-1), ACCENT if highlighted else BORDER, false, 2.0)
	var font := get_theme_default_font()
	if key_label != "":
		draw_string(font, Vector2(5, 15), key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.45))
	var s := stack()
	if s == null:
		return
	ItemIcon.paint(self, s.item, box.grow(-size.x * 0.13))
	if s.count > 1:
		_draw_corner_text(font, str(s.count))
	elif s.item.is_weapon() and not s.item.weapon.is_melee():
		_draw_corner_text(font, str(s.rounds))


func _draw_corner_text(font: Font, text: String) -> void:
	var pos := Vector2(4, size.y - 6)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 9, 14, 5, Color(0, 0, 0, 0.8))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 9, 14, Color(1, 1, 1, 0.95))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed:
		pressed.emit(self, click.button_index, click.double_click)


# ---------------------------------------------------------------- drag and drop

func _get_drag_data(_pos: Vector2) -> Variant:
	var s := stack()
	if s == null:
		return null
	var half := Input.is_key_pressed(KEY_CTRL) and s.count > 1
	var ghost := Control.new()
	ghost.draw.connect(func() -> void:
		ItemIcon.paint(ghost, s.item, Rect2(-size * 0.4, size * 0.8), 0.85))
	set_drag_preview(ghost)
	return {"slot": self, "amount": s.count / 2 if half else -1}


func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("slot")


func _drop_data(_pos: Vector2, data: Variant) -> void:
	var from: ItemSlot = data.slot
	if from == self or from.stack() == null:
		return
	if not from.inventory.move_to(from.index, inventory, index, data.amount):
		Events.notice.emit("That doesn't fit", Events.NOTICE_WARN)
