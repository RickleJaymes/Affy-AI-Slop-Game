## Dynamic crosshair: dot plus four ticks whose gap matches the weapon's real spread cone.
## Also draws hit markers (white / yellow headshot / red kill) and a reload progress ring.
class_name Crosshair
extends Control

@export var color := Color(1, 1, 1, 0.85)
@export var outline := Color(0, 0, 0, 0.5)
@export var tick_length := 7.0
@export var base_gap := 4.0

## Gap in pixels from the center (driven by the HUD from weapon spread).
var spread := 0.0
## Melee weapons show only the dot.
var dot_only := false
## The scope has its own cross hairs.
var scoped := false
## Not aiming: only just there, to know what a key press would be meant for.
var quiet := false
## 0..1 while reloading, < 0 hides the ring.
var reload_progress := -1.0

var _shown_spread := 0.0
var _hit_timer := 0.0
var _hit_color := Color.WHITE
var _hit_size := 1.0

const HIT_DURATION := 0.22


func _process(delta: float) -> void:
	_shown_spread = lerpf(_shown_spread, spread, 1.0 - exp(-18.0 * delta))
	_hit_timer = maxf(_hit_timer - delta, 0.0)
	queue_redraw()


func show_hit(headshot: bool, killed: bool) -> void:
	_hit_timer = HIT_DURATION
	_hit_color = Color(1, 0.25, 0.2) if killed else (Color(1, 0.85, 0.25) if headshot else Color.WHITE)
	_hit_size = 1.35 if killed or headshot else 1.0


func _draw() -> void:
	var c := size * 0.5
	if not scoped:
		draw_circle(c, 1.9 if quiet else 2.4, Color(outline, 0.25 if quiet else outline.a))
		draw_circle(c, 1.1 if quiet else 1.4, Color(color, 0.4 if quiet else color.a))
	if not dot_only and not scoped and not quiet:
		var gap := base_gap + _shown_spread
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a: Vector2 = c + dir * gap
			var b: Vector2 = c + dir * (gap + tick_length)
			draw_line(a, b, outline, 4.0)
			draw_line(a, b, color, 2.0)
	if reload_progress >= 0.0:
		draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(0, 0, 0, 0.4), 4.0, true)
		draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * reload_progress, 40, Color(1, 0.8, 0.4, 0.9), 2.5, true)
	if _hit_timer > 0.0:
		var t := _hit_timer / HIT_DURATION
		var col := _hit_color
		col.a = t
		var inner := 7.0 * _hit_size
		var outer := inner + 7.0 * _hit_size * (0.6 + 0.4 * t)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var n: Vector2 = d.normalized()
			draw_line(c + n * inner, c + n * outer, Color(0, 0, 0, 0.5 * t), 4.5)
			draw_line(c + n * inner, c + n * outer, col, 2.5)
