## The first seconds of a new run: black, one sentence, and then the top of the wall, and down it to the street. Doesn't stop the game; any
## shot or a press of Interact ends it early.
class_name IntroCard
extends CanvasLayer

const LENGTH := 11.0
const BLACK := 5.0
const UP := 0.46                  ## how far they look up when they come round

## The HUD stays out of the way meanwhile.
static var showing := false

var rig: CameraRig
var _looked := UP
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
	if rig:                          # until they move their head themselves
		if _time < BLACK:
			rig.pitch = UP
		elif absf(rig.pitch - _looked) < 0.02:
			_looked = lerpf(UP, 0.0, smoothstep(BLACK + 1.5, LENGTH - 0.5, _time))
			rig.pitch = _looked
		else:
			rig = null
	_view.queue_redraw()


func _draw_card() -> void:
	var s := _view.size
	var out := clampf(LENGTH - _time, 0.0, 1.0)
	_view.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 1.0 - smoothstep(BLACK, BLACK + 2.5, _time) if out >= 1.0 else 0.0))
	HudDraw.text(_view, s * 0.5, "YOU DON'T REMEMBER GETTING HERE.", 38, Color(HudDraw.BONE, _fade(0.8) * clampf((BLACK - _time) / 0.7, 0.0, 1.0)), 0)
	HudDraw.text(_view, Vector2(s.x * 0.5, s.y * 0.32), "4:00 PM", 74, Color(HudDraw.BONE, _fade(BLACK + 1.2) * out), 0)


func _fade(from: float) -> float:
	return clampf((_time - from) / 0.9, 0.0, 1.0)
