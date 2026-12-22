## What people say, at the bottom of the screen: name in amber, the line below it.
extends Control

var _who := ""
var _line := ""
var _left := 0.0
var _shown := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Events.spoken.connect(func(who: String, line: String, seconds: float) -> void:
		_who = who
		_line = line
		_left = seconds
		_shown = 0.0)


func _process(delta: float) -> void:
	if _left <= -0.4:
		visible = false
		return
	visible = true
	_left -= delta
	_shown += delta
	queue_redraw()


func _draw() -> void:
	var a := clampf(minf(_shown * 6.0, _left * 2.5 + 1.0), 0.0, 1.0)
	# The words appear as they are spoken.
	var text := _line.substr(0, int(_shown * 34.0) + 1)
	var full := HudDraw.BODY.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var w := maxf(full, 160.0) + 56.0
	HudDraw.plate(self, Rect2((size.x - w) * 0.5, 0, w, 74), Color(0.02, 0.022, 0.026, 0.8 * a), 10)
	HudDraw.text(self, Vector2(size.x * 0.5, 25), _who.to_upper(), 17, Color(HudDraw.AMBER, a), 0)
	HudDraw.text(self, Vector2((size.x - full) * 0.5, 56), text, 24, Color(HudDraw.BONE, a), -1, HudDraw.BODY)
