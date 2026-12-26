## The first seconds of a new run: where this is and how you got here. Doesn't stop the game; any shot
## or a press of Interact ends it early.
class_name IntroCard
extends CanvasLayer

const LINES: Array[String] = ["The town has been shut in for eleven days. Nobody is coming.", "Somewhere in the north a train is waiting, and it is leaving once.",
		"You remember a ditch. You remember somebody dragging you."]
const LENGTH := 13.0

## The HUD stays out of the way meanwhile.
static var showing := false

var _time := 0.0
var _view := Control.new()


func _exit_tree() -> void:
	showing = false


func _ready() -> void:
	showing = true
	layer = 4
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_card)
	add_child(_view)


func _process(delta: float) -> void:
	_time += delta
	if _time > 1.5 and (Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("interact")):
		_time = maxf(_time, LENGTH - 1.0)
	if _time >= LENGTH:
		queue_free()
	_view.queue_redraw()


func _draw_card() -> void:
	var s := _view.size
	var out := clampf(LENGTH - _time, 0.0, 1.0)
	var bar := 92.0 * smoothstep(0.0, 1.0, out)
	_view.draw_rect(Rect2(0, 0, s.x, bar), Color(0, 0, 0, 0.92))
	_view.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color(0, 0, 0, 0.92))
	_view.draw_rect(Rect2(0, 0, s.x, s.y), Color(0, 0, 0, clampf(1.0 - _time / 2.0, 0.0, 1.0)))
	var y := s.y * 0.3
	HudDraw.text(_view, Vector2(s.x * 0.5, y), "BRANNOCK", 74, Color(HudDraw.BONE, _fade(0.6) * out), 0)
	HudDraw.text(_view, Vector2(s.x * 0.5, y + 34), "population 2,140, once", 20, Color(HudDraw.AMBER, _fade(1.6) * out), 0, HudDraw.BODY)
	for i in LINES.size():
		HudDraw.text(_view, Vector2(s.x * 0.5, y + 92 + i * 32), LINES[i], 22, Color(HudDraw.BONE, _fade(3.0 + i * 2.2) * out), 0, HudDraw.BODY)


func _fade(from: float) -> float:
	return clampf((_time - from) / 0.9, 0.0, 1.0)
