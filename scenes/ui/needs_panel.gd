## Two small bars under the health bar: food and water. They pulse when low.
extends Control

const FOOD := Color(0.86, 0.56, 0.26)
const WATER := Color(0.35, 0.64, 0.86)

var _food := 100.0
var _water := 100.0


func _ready() -> void:
	Events.player_needs_changed.connect(func(food: float, water: float) -> void:
		_food = food
		_water = water
		queue_redraw())


func _process(_delta: float) -> void:
	if minf(_food, _water) < PlayerNeeds.LOW:
		queue_redraw()


func _draw() -> void:
	var w := (size.x - 10.0) * 0.5
	_bar(Rect2(0, 0, w, size.y), "FOOD", _food, FOOD)
	_bar(Rect2(w + 10.0, 0, w, size.y), "WATER", _water, WATER)


func _bar(r: Rect2, label: String, value: float, color: Color) -> void:
	if value < PlayerNeeds.LOW:
		color = color.lerp(Color(1, 0.25, 0.2), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006))
	draw_rect(r, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(r.position, Vector2(r.size.x * value / 100.0, r.size.y)), color)
	var font := get_theme_default_font()
	var pos := r.position + Vector2(5, r.size.y - 3)
	draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color(0, 0, 0, 0.7))
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.9))
