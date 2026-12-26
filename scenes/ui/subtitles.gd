## Text boxes: everything that is said, with the face of whoever says it. BD writes on cardboard. One of them has no face.
extends Control

const W := 860.0
const FACE := 92.0
const CARDBOARD := Color(0.55, 0.42, 0.28)
const NAMES := {"Big Moist": &"moist"}

var _who := ""
var _line := ""
var _left := 0.0
var _shown := 0.0
var _faces := {}                 # name -> CharacterData or null


func _ready() -> void:
	CharacterData.all()             # their faces, now and not in the middle of a fight
	mouse_filter = MOUSE_FILTER_IGNORE
	Events.spoken.connect(func(who: String, line: String, seconds: float) -> void:
		_who = who
		_line = line.trim_prefix("(sign: ").trim_suffix(")") if line.begins_with("(sign: ") else line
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


func _face_of(who: String) -> CharacterData:
	if not _faces.has(who):
		_faces[who] = null
		for c in CharacterData.all():
			if c.display_name == who or c.id == NAMES.get(who, &""):
				_faces[who] = c
	return _faces[who]


func _draw() -> void:
	var a := clampf(minf(_shown * 7.0, _left * 2.5 + 1.0), 0.0, 1.0)
	var blank := _who == Radio.WHO
	var data := _face_of(_who)
	var sign_board := data != null and data.id == &"bd"
	var tone := Color(0.72, 0.73, 0.76) if blank else data.color if data else HudDraw.AMBER
	var words := W - FACE - 46.0
	var tall := HudDraw.BODY.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, words, 23).y
	var h := maxf(FACE + 16.0, tall + 58.0)
	var box := Rect2((size.x - W) * 0.5, size.y - h, W, h)
	if sign_board:
		HudDraw.plate(self, box, Color(CARDBOARD, 0.95 * a), 6)
		for i in 5:
			draw_line(box.position + Vector2(8, 14 + i * (h - 26) / 4.0), box.position + Vector2(W - 8, 15 + i * (h - 26) / 4.0), Color(0.42, 0.31, 0.2, 0.35 * a), 1.0)
	else:
		HudDraw.plate(self, box, Color(0.014, 0.015, 0.018, (0.93 if blank else 0.84) * a), 10, Color(tone, a))
	var face := Rect2(box.position + Vector2(12, 8), Vector2(FACE, FACE))
	draw_rect(face.grow(2.0), Color(tone, 0.8 * a), false, 2.0)
	if blank:
		_draw_nobody(face, a)
	elif data and data.portrait:
		var pic := data.portrait.get_size()
		draw_texture_rect_region(data.portrait, face, Rect2((pic.x - minf(pic.x, pic.y)) * 0.5, 0, minf(pic.x, pic.y), minf(pic.x, pic.y)), Color(1, 1, 1, a))
	var x := face.end.x + 20.0
	HudDraw.text(self, Vector2(x, box.position.y + 28), _who.to_upper(), 17, Color(Color(0.16, 0.1, 0.05) if sign_board else tone, a))
	# The words appear as if somebody was typing them.
	var text := _line.substr(0, int(_shown * (24.0 if blank else 42.0)) + 1)
	draw_multiline_string(HudDraw.BODY, Vector2(x, box.position.y + 57), text, HORIZONTAL_ALIGNMENT_LEFT, words, 23, -1, Color(Color(0.08, 0.05, 0.03) if sign_board else HudDraw.BONE, a))


## A head, a neck, shoulders. Where the face should be, it is perfectly smooth.
func _draw_nobody(r: Rect2, a: float) -> void:
	draw_rect(r, Color(0.075, 0.078, 0.085, a))
	var c := r.get_center()
	var drift := sin(Time.get_ticks_msec() * 0.0009) * 1.2
	var skin := Color(0.62, 0.6, 0.57)
	var shoulders := PackedVector2Array()
	for i in 13:
		var t := PI + PI * i / 12.0
		shoulders.append(Vector2(c.x + cos(t) * r.size.x * 0.42, r.end.y + sin(t) * r.size.y * 0.22))
	draw_colored_polygon(shoulders, Color(0.13, 0.135, 0.15, a))
	draw_rect(Rect2(c.x - 8 + drift * 0.5, c.y + 12, 16, 20), Color(skin * 0.55, a))
	for i in 9:                       # soft shading, darker towards the edge
		var u := i / 8.0
		var head := PackedVector2Array()
		for k in 28:
			var t := TAU * k / 28.0
			var narrow := 1.0 - 0.16 * maxf(sin(t), 0.0)
			head.append(c + Vector2(drift - 3.0 * u, -8.0 - 3.0 * u) + Vector2(cos(t) * 23.0 * narrow, sin(t) * 29.0) * (1.0 - u * 0.55))
		draw_colored_polygon(head, Color(skin * lerpf(0.5, 1.02, u), a))
