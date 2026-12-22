## One perk on the class screen (K): owned, ready to pick, or locked. Click to pick it.
class_name PerkCard
extends Control

signal pressed

var perk: PerkData
var role: PlayerClass
var _hover := false


func _init(p_perk: PerkData, p_role: PlayerClass) -> void:
	perk = p_perk
	role = p_role
	custom_minimum_size = Vector2(330, 128)
	focus_mode = FOCUS_ALL
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(func() -> void:
			_hover = has_focus() or get_global_rect().has_point(get_global_mouse_position())
			queue_redraw())
	role.changed.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if click or event.is_action_pressed("ui_accept"):
		pressed.emit()
		accept_event()


func _draw() -> void:
	var color := role.data.color
	var problem := role.perk_problem(perk)
	var owned := role.owned.has(perk.id)
	var open := problem == ""
	var back := Color(color * 0.26, 0.95) if owned else (Color(0.09, 0.095, 0.1, 0.95) if open else Color(0.045, 0.05, 0.055, 0.9))
	if open and _hover:
		back = back.lerp(color, 0.16)
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), back, 12, color if owned or open else Color.TRANSPARENT)
	var strength := 1.0 if owned or open else 0.5
	HudDraw.plate(self, Rect2(16, 16, 54, 54), Color(color, 0.18 * strength), 8)
	HudDraw.glyph(self, Rect2(26, 26, 34, 34), perk.icon, Color(color, strength))
	HudDraw.text(self, Vector2(84, 34), perk.display_name, 20, Color(HudDraw.BONE, strength))
	HudDraw.paragraph(self, Vector2(84, 42), perk.description, size.x - 100, 15, Color(HudDraw.BONE, 0.75 * strength))
	var status := "PICK THIS PERK" if open else problem.to_upper()
	HudDraw.text(self, Vector2(size.x - 14, size.y - 12), status, 14, color if owned or open else HudDraw.MUTED, 1)
