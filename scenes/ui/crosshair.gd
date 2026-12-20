## Minimal dynamic crosshair: a dot plus four ticks whose gap widens with movement.
## Weapons (M2) will drive `spread` directly; for now it reacts to player speed/aim.
class_name Crosshair
extends Control

@export var color := Color(1, 1, 1, 0.85)
@export var outline := Color(0, 0, 0, 0.5)
@export var tick_length := 7.0
@export var base_gap := 6.0

## Extra gap in pixels (0 = tight).
var spread := 0.0
var _shown_spread := 0.0


func _process(delta: float) -> void:
	_shown_spread = lerpf(_shown_spread, spread, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var gap := base_gap + _shown_spread
	draw_circle(c, 2.4, outline)
	draw_circle(c, 1.4, color)
	for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var a: Vector2 = c + dir * gap
		var b: Vector2 = c + dir * (gap + tick_length)
		draw_line(a, b, outline, 4.0)
		draw_line(a, b, color, 2.0)
