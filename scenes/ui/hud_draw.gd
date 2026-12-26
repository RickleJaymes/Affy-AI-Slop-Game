## Shared look of the HUD: colours, fonts and small drawing helpers used by every panel.
class_name HudDraw

const BONE := Color(0.93, 0.9, 0.83)
const MUTED := Color(0.93, 0.9, 0.83, 0.55)
const AMBER := Color(0.96, 0.67, 0.27)
const RED := Color(0.87, 0.2, 0.14)
const FOOD := Color(0.93, 0.62, 0.28)
const WATER := Color(0.38, 0.69, 0.9)
const GOLD := Color(1.0, 0.78, 0.22)
const GREEN := Color(0.62, 0.78, 0.42)
const PLATE := Color(0.035, 0.04, 0.045, 0.62)
const LINE := Color(1, 1, 1, 0.1)

const HEAD := preload("res://assets/ui/font_head.tres")   ## condensed bold: numbers, titles
const BODY := preload("res://assets/ui/font_body.tres")


## Dark plate with cut corners: the shape every HUD panel sits on.
static func plate(ci: CanvasItem, r: Rect2, color := PLATE, cut := 9.0, accent := Color.TRANSPARENT) -> void:
	var pts := PackedVector2Array([r.position + Vector2(cut, 0), r.position + Vector2(r.size.x, 0), r.position + Vector2(r.size.x, r.size.y - cut),
			r.position + Vector2(r.size.x - cut, r.size.y), r.position + Vector2(0, r.size.y), r.position + Vector2(0, cut)])
	ci.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	ci.draw_polyline(pts, LINE, 1.0, true)
	if accent.a > 0.0:
		ci.draw_line(r.position + Vector2(0.5, cut), r.position + Vector2(0.5, r.size.y), accent, 2.5)


## Text at a baseline position. align: -1 left of x, 0 centred, 1 right-aligned to x.
static func text(ci: CanvasItem, pos: Vector2, what: String, size: int, color := BONE, align := -1, font: Font = HEAD) -> float:
	var w := font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := pos - Vector2(w * (0.5 if align == 0 else (1.0 if align > 0 else 0.0)), 0)
	ci.draw_string(font, at + Vector2(1, 1.5), what, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.75 * color.a))
	ci.draw_string(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return w


## The same, in smaller letters if it would be wider than that.
static func text_fit(ci: CanvasItem, pos: Vector2, what: String, size: int, room: float, color := BONE, font: Font = HEAD) -> void:
	var w := font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	text(ci, pos, what, maxi(int(size * minf(room / w, 1.0)), 10), color, -1, font)


## Slanted bar split into segments, with the recently lost part shown behind it.
static func bar(ci: CanvasItem, r: Rect2, value: float, color: Color, trail := 0.0, segments := 1, slant := 6.0) -> void:
	var gap := 2.0 if segments > 1 else 0.0
	var w := (r.size.x - gap * (segments - 1)) / segments
	for i in segments:
		var x := r.position.x + i * (w + gap)
		_slab(ci, x, x + w, r, Color(0, 0, 0, 0.5), slant)
		for part: Array in [[trail, Color(1, 0.86, 0.7, 0.75)], [value, color]]:
			var fill := clampf(part[0] * segments - i, 0.0, 1.0)
			if fill > 0.01:
				_slab(ci, x, x + w * fill, r, part[1], slant)


static func _slab(ci: CanvasItem, x0: float, x1: float, r: Rect2, color: Color, slant: float) -> void:
	var y0 := r.position.y
	var y1 := r.end.y
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x0 + slant, y0), Vector2(x1 + slant, y0), Vector2(x1, y1), Vector2(x0, y1)]), color)


static func ring(ci: CanvasItem, c: Vector2, radius: float, value: float, color: Color, width := 4.0) -> void:
	ci.draw_arc(c, radius, 0, TAU, 40, Color(0, 0, 0, 0.55), width + 1.5, true)
	if value > 0.005:
		ci.draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * clampf(value, 0.0, 1.0), maxi(4, int(40 * value)), color, width, true)


## A key as it looks on the keyboard. Returns its width.
static func key_cap(ci: CanvasItem, pos: Vector2, key: String, height := 26.0, color := BONE) -> float:
	var size := int(height * 0.6)
	var w := maxf(HEAD.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + height * 0.55, height)
	var r := Rect2(pos, Vector2(w, height))
	ci.draw_style_box(_cap_box(), r)
	text(ci, pos + Vector2(w * 0.5, height * 0.71), key, size, color, 0)
	return w


static var _cap: StyleBoxFlat


static func _cap_box() -> StyleBoxFlat:
	if _cap == null:
		_cap = StyleBoxFlat.new()
		_cap.bg_color = Color(0.1, 0.105, 0.11, 0.9)
		_cap.border_color = Color(0.9, 0.87, 0.8, 0.55)
		_cap.set_border_width_all(1)
		_cap.border_width_bottom = 3
		_cap.set_corner_radius_all(4)
	return _cap


static func clock(seconds: float) -> String:
	var s := maxi(ceili(seconds), 0)
	return "%d:%02d" % [s / 60, s % 60]


## A car that runs, seen from above.
static func car_mark(ci: CanvasItem, c: Vector2, turn: float, length: float, color: Color) -> void:
	var body := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.2, -0.5), Vector2(0.2, -0.5), Vector2(0.25, -0.36), Vector2(0.25, 0.46), Vector2(0.2, 0.5), Vector2(-0.2, 0.5), Vector2(-0.25, 0.46), Vector2(-0.25, -0.36)]:
		body.append(c + (v * length).rotated(turn))
	var glass := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.17, -0.2), Vector2(0.17, -0.2), Vector2(0.17, 0.26), Vector2(-0.17, 0.26)]:
		glass.append(c + (v * length).rotated(turn))
	ci.draw_colored_polygon(body, color)
	body.append(body[0])
	ci.draw_polyline(body, Color(0, 0, 0, 0.8), 1.5, true)
	ci.draw_colored_polygon(glass, Color(0.04, 0.05, 0.06, 0.9))


## A friend: an arrow in their colour that points where they look, with the first letter of the name.
static func mate_mark(ci: CanvasItem, c: Vector2, turn: float, radius: float, mate: Teammate, letter := true) -> void:
	var color := RED if mate.downed else Net.color_of(mate.peer)
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.012 if mate.downed else 0.004))
	ci.draw_circle(c, radius * (1.35 + 0.3 * beat), Color(color, 0.28))
	var tip := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -1.75), Vector2(0.8, -0.7), Vector2(-0.8, -0.7)]:
		tip.append(c + (v * radius).rotated(turn))
	ci.draw_colored_polygon(tip, color)
	ci.draw_circle(c, radius + 2.0, Color(0, 0, 0, 0.85))
	ci.draw_circle(c, radius, color)
	if letter:
		var size := roundi(radius * 1.7)
		text(ci, c + Vector2(0, size * 0.36), "+" if mate.downed else Net.name_of(mate.peer).left(1).to_upper(), size, Color(0.04, 0.04, 0.05), 0)


## Small gun on a dark spot: somewhere with a weapon in it that nobody has opened yet.
static func gun_mark(ci: CanvasItem, c: Vector2, radius: float) -> void:
	ci.draw_circle(c, radius, Color(0.02, 0.025, 0.02, 0.8))
	ci.draw_arc(c, radius, 0, TAU, 24, Color(GREEN, 0.8), 1.5, true)
	var u := radius / 9.0
	var gun := PackedVector2Array()
	for v: Vector2 in [Vector2(-6, -2.5), Vector2(6, -2.5), Vector2(6, -0.5), Vector2(1.5, -0.5), Vector2(1, 1), Vector2(-1.8, 1), Vector2(-3, 4.5), Vector2(-5.6, 4.5), Vector2(-4.6, 0)]:
		gun.append(c + v * u)
	ci.draw_colored_polygon(gun, GREEN)


## Symbol of a skill or perk from assets/ui/glyphs/.
static func glyph(ci: CanvasItem, r: Rect2, id: StringName, color: Color) -> void:
	if not _glyphs.has(id):
		_glyphs[id] = load("res://assets/ui/glyphs/%s.png" % id)
	ci.draw_texture_rect(_glyphs[id], r, false, color)


static var _glyphs := {}     # drawing doesn't keep a texture alive, this does


## Wrapped text; `pos` is the top left corner. Returns its height.
static func paragraph(ci: CanvasItem, pos: Vector2, what: String, width: float, size: int, color := BONE) -> float:
	ci.draw_multiline_string(BODY, pos + Vector2(0, BODY.get_ascent(size)), what, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, color)
	return BODY.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, width, size).y


## Symbol on a small plate with a title and a description next to it. Returns the height used.
static func ability(ci: CanvasItem, pos: Vector2, width: float, icon: StringName, title: String, what: String, color: Color, key := "") -> float:
	plate(ci, Rect2(pos, Vector2(44, 44)), Color(color, 0.16), 7)
	glyph(ci, Rect2(pos + Vector2(8, 8), Vector2(28, 28)), icon, color)
	var w := text(ci, pos + Vector2(56, 16), title, 18, BONE)
	if key != "":
		key_cap(ci, pos + Vector2(66 + w, 0), key, 20, color)
	return maxf(20.0 + paragraph(ci, pos + Vector2(56, 21), what, width - 56, 14, MUTED.lerp(BONE, 0.35)), 44.0)


## Seven, forty-seven: the way it is written on the wall.
static func number_word(n: int) -> String:
	const SMALL: Array[String] = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
	const TENS: Array[String] = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
	if n < 20:
		return SMALL[maxi(n, 0)]
	return str(n) if n > 99 else TENS[n / 10] + ("-" + SMALL[n % 10] if n % 10 else "")
