## The dark around the gap that somebody looks out of while they hide.
class_name Hideaway
extends Control

var _player: Player
var _dark := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var was := _dark
	_dark = move_toward(_dark, 1.0 if _player.hidden_in else 0.0, delta * 5.0)
	visible = _dark > 0.0
	if visible or was != _dark:
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	var breath := sin(Time.get_ticks_msec() * 0.0016) * size.y * 0.006
	var gap := size.y * lerpf(0.62, 0.3 if _player.hidden_in and _player.hidden_in.eyes < 0.5 else 0.36, _dark)
	var top := size.y * 0.47 - gap * 0.5 + breath
	var low := top + gap
	var black := Color(0.012, 0.01, 0.009, _dark)
	var none := Color(black, 0.0)
	draw_rect(Rect2(0, 0, size.x, top), black)
	draw_rect(Rect2(0, low, size.x, size.y - low), black)
	var soft := size.y * 0.05
	_fade(Vector2(0, top), Vector2(size.x, top), Vector2(0, soft), black, none)
	_fade(Vector2(0, low), Vector2(size.x, low), Vector2(0, -soft), black, none)
	var side := size.x * 0.16
	_fade(Vector2.ZERO, Vector2(0, size.y), Vector2(side, 0), black, none)
	_fade(Vector2(size.x, 0), size, Vector2(-side, 0), black, none)


func _fade(a: Vector2, b: Vector2, way: Vector2, from: Color, to: Color) -> void:
	draw_polygon([a, b, b + way, a + way], [from, from, to, to])
