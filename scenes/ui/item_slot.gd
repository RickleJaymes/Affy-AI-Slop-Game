## One inventory slot. Draws its stack and handles clicking and drag and drop.
## Set `interactive` to false to use it as a plain display (HUD hotbar).
class_name ItemSlot
extends Control

signal pressed(slot: ItemSlot, button: MouseButton, double: bool)
signal hovered(slot: ItemSlot, on: bool)

const RARITY := {ItemData.Category.WEAPON: Color(0.96, 0.67, 0.27), ItemData.Category.AMMO: Color(0.8, 0.66, 0.4), ItemData.Category.MEDICAL: Color(0.87, 0.28, 0.22),
		ItemData.Category.FOOD: Color(0.93, 0.62, 0.28), ItemData.Category.DRINK: Color(0.38, 0.69, 0.9), ItemData.Category.MATERIAL: Color(0.62, 0.62, 0.6), ItemData.Category.STRUCTURE: Color(0.62, 0.78, 0.42)}

var inventory: Inventory
var index := 0
var key_action: StringName            ## its key is shown in the corner
var interactive := true
var highlighted := false:
	set(value):
		if value != highlighted:
			highlighted = value
			queue_redraw()

var _hover := false


func setup(p_inventory: Inventory, p_index: int, side: float, p_action := &"") -> ItemSlot:
	inventory = p_inventory
	index = p_index
	key_action = p_action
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
	hovered.emit(self, on)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var s := stack()
	var tone: Color = RARITY[s.item.category] if s else Color.WHITE
	HudDraw.plate(self, box, Color(0.1, 0.105, 0.11, 0.9) if _hover else Color(HudDraw.PLATE, 0.66), 8)
	if s:      # soft tint rising from the bottom, coloured by kind of item
		draw_polygon(PackedVector2Array([Vector2(1, size.y * 0.45), Vector2(size.x - 1, size.y * 0.45), Vector2(size.x - 1, size.y - 8), Vector2(size.x - 8, size.y - 1), Vector2(1, size.y - 1)]),
				PackedColorArray([Color(tone, 0), Color(tone, 0), Color(tone, 0.2), Color(tone, 0.22), Color(tone, 0.22)]))
		draw_line(Vector2(0, size.y - 1), Vector2(size.x - 8, size.y - 1), Color(tone, 0.8), 2.0)
	if s and s.item.legendary:
		HudDraw.plate(self, box.grow(-1.0), Color(HudDraw.GOLD, 0.07), 8, HudDraw.GOLD)
	if highlighted:
		var pts := PackedVector2Array([Vector2(8, 0), Vector2(size.x, 0), Vector2(size.x, size.y - 8), Vector2(size.x - 8, size.y), Vector2(0, size.y), Vector2(0, 8), Vector2(8, 0)])
		draw_polyline(pts, HudDraw.AMBER, 2.0, true)
	if s:
		ItemIcon.paint(self, s.item, box.grow(-size.x * 0.1))
		if s.count > 1:
			HudDraw.text(self, size - Vector2(7, 7), str(s.count), 16, HudDraw.BONE, 1)
		elif s.item.is_weapon() and not s.item.weapon.is_melee():
			HudDraw.text(self, size - Vector2(7, 7), str(s.rounds), 16, HudDraw.AMBER, 1)
	if key_action != &"":
		HudDraw.text(self, Vector2(6, 18), Controls.key_name(key_action), 14, HudDraw.AMBER if highlighted else HudDraw.MUTED)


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
