## Messages at the right edge: things picked up (with their picture and a running total) and
## short notes. Newest at the bottom.
extends Control

const MAX_LINES := 7
const HOLD := 3.2
const ROW := 34.0

var _lines: Array[Dictionary] = []     # text, color, item, count, time, slide


func _ready() -> void:
	Events.notice.connect(func(text: String, color: Color) -> void: if not Net.ghost: _add({"text": text, "color": color, "item": null, "count": 0}))
	Events.item_gained.connect(func(item: ItemData, count: int) -> void: _add({"text": item.display_name, "color": HudDraw.BONE, "item": item, "count": count}))


func _add(line: Dictionary) -> void:
	for old in _lines:
		if old.text == line.text and old.item == line.item:
			old.count += line.count
			old.time = HOLD
			return
	line.time = HOLD
	line.slide = 1.0
	_lines.append(line)
	if _lines.size() > MAX_LINES:
		_lines.pop_front()


func _process(delta: float) -> void:
	if _lines.is_empty():
		return
	for l in _lines:
		l.time -= delta
		l.slide = lerpf(l.slide, 0.0, 1.0 - exp(-14.0 * delta))
	_lines = _lines.filter(func(l: Dictionary) -> bool: return l.time > 0.0)
	queue_redraw()


func _draw() -> void:
	var full: bool = Settings.get_value("full_hud")
	for i in _lines.size():
		var l := _lines[i]
		var a := clampf(l.time * 2.0, 0.0, 1.0)
		var y := size.y - (_lines.size() - i) * ROW
		var x: float = size.x + l.slide * 90.0
		var text: String = l.text if l.item == null else "%s  x%d" % [l.text, l.count]
		var w := HudDraw.BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var pad := 46.0 if l.item else 16.0
		HudDraw.plate(self, Rect2(x - w - pad - 14, y, w + pad + 14, 29), Color(HudDraw.PLATE, (0.55 if full else 0.28) * a), 6)
		if full:
			draw_rect(Rect2(x - 3, y, 3, 29), Color(HudDraw.GREEN if l.item else l.color, a))
		if l.item:
			ItemIcon.paint(self, l.item, Rect2(x - w - pad - 6, y + 2, 26, 26), a)
		HudDraw.text(self, Vector2(x - 14, y + 20), text, 17, Color(l.color, a), 1, HudDraw.BODY)
