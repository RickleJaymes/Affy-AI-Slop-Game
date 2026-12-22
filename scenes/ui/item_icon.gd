## Draws item icons as flat vector shapes, tinted with the item's color. No textures needed.
class_name ItemIcon


static func paint(ci: CanvasItem, item: ItemData, rect: Rect2, alpha := 1.0) -> void:
	var c := item.color
	c.a = alpha
	var dark := c.darkened(0.45)
	var light := c.lightened(0.35)
	match item.icon:
		ItemData.Icon.RIFLE:
			_poly(ci, rect, [0.02, 0.44, 0.24, 0.42, 0.24, 0.56, 0.05, 0.66], dark)   # stock
			_box(ci, rect, 0.22, 0.4, 0.42, 0.15, c)
			_box(ci, rect, 0.64, 0.44, 0.34, 0.05, dark)
			_box(ci, rect, 0.36, 0.33, 0.18, 0.05, light)
			_poly(ci, rect, [0.42, 0.55, 0.53, 0.55, 0.6, 0.78, 0.49, 0.8], dark)     # magazine
			_poly(ci, rect, [0.27, 0.55, 0.35, 0.55, 0.32, 0.72, 0.24, 0.72], dark)
		ItemData.Icon.PISTOL:
			_box(ci, rect, 0.16, 0.32, 0.68, 0.16, c)
			_box(ci, rect, 0.16, 0.32, 0.68, 0.05, light)
			_poly(ci, rect, [0.18, 0.48, 0.4, 0.48, 0.34, 0.8, 0.12, 0.8], dark)
			_poly(ci, rect, [0.42, 0.48, 0.56, 0.48, 0.52, 0.6, 0.41, 0.6], dark)
		ItemData.Icon.BLADE:
			_poly(ci, rect, [0.3, 0.62, 0.78, 0.1, 0.92, 0.12, 0.9, 0.28, 0.4, 0.74], c)
			_poly(ci, rect, [0.36, 0.7, 0.9, 0.28, 0.4, 0.74], light)
			_poly(ci, rect, [0.1, 0.84, 0.3, 0.62, 0.4, 0.74, 0.18, 0.92], Color(0.25, 0.18, 0.12, alpha))
		ItemData.Icon.BAT:
			_poly(ci, rect, [0.12, 0.84, 0.68, 0.18, 0.86, 0.12, 0.9, 0.3, 0.8, 0.38, 0.18, 0.9], c)
			_poly(ci, rect, [0.12, 0.84, 0.3, 0.63, 0.36, 0.72, 0.18, 0.9], dark)
		ItemData.Icon.BULLETS:
			for i in 3:
				var x := 0.2 + i * 0.22
				_box(ci, rect, x, 0.44, 0.15, 0.36, c)
				_poly(ci, rect, [x, 0.44, x + 0.03, 0.26, x + 0.075, 0.2, x + 0.12, 0.26, x + 0.15, 0.44], light)
				_box(ci, rect, x - 0.01, 0.76, 0.17, 0.05, dark)
		ItemData.Icon.BANDAGE:
			_ellipse(ci, rect, 0.46, 0.5, 0.3, 0.3, c)
			_ellipse(ci, rect, 0.46, 0.5, 0.17, 0.17, dark)
			_ellipse(ci, rect, 0.46, 0.5, 0.08, 0.08, light)
			_poly(ci, rect, [0.46, 0.7, 0.9, 0.7, 0.9, 0.8, 0.46, 0.8], c)
		ItemData.Icon.MEDKIT:
			_box(ci, rect, 0.36, 0.2, 0.28, 0.08, dark)
			_box(ci, rect, 0.12, 0.28, 0.76, 0.52, c)
			_box(ci, rect, 0.44, 0.36, 0.12, 0.36, Color(1, 1, 1, alpha))
			_box(ci, rect, 0.32, 0.48, 0.36, 0.12, Color(1, 1, 1, alpha))
		ItemData.Icon.CAN:
			_box(ci, rect, 0.28, 0.24, 0.44, 0.56, c)
			_box(ci, rect, 0.28, 0.4, 0.44, 0.22, light)
			_ellipse(ci, rect, 0.5, 0.8, 0.22, 0.07, dark)
			_ellipse(ci, rect, 0.5, 0.24, 0.22, 0.07, Color(0.75, 0.76, 0.78, alpha))
		ItemData.Icon.BAR:
			_poly(ci, rect, [0.1, 0.56, 0.16, 0.36, 0.84, 0.36, 0.9, 0.56, 0.84, 0.64, 0.16, 0.64], c)
			_box(ci, rect, 0.24, 0.43, 0.52, 0.1, light)
		ItemData.Icon.BOTTLE:
			_box(ci, rect, 0.42, 0.1, 0.16, 0.1, Color(0.9, 0.9, 0.92, alpha))
			_poly(ci, rect, [0.42, 0.2, 0.58, 0.2, 0.68, 0.36, 0.68, 0.88, 0.32, 0.88, 0.32, 0.36], c)
			_box(ci, rect, 0.32, 0.48, 0.36, 0.2, light)
		ItemData.Icon.SCRAP:
			_poly(ci, rect, [0.12, 0.7, 0.24, 0.4, 0.5, 0.52, 0.46, 0.82], dark)
			_poly(ci, rect, [0.34, 0.52, 0.52, 0.2, 0.84, 0.34, 0.66, 0.62], c)
			_poly(ci, rect, [0.5, 0.8, 0.6, 0.56, 0.9, 0.62, 0.84, 0.84], light)
		ItemData.Icon.WOOD:
			for i in 3:
				var y := 0.24 + i * 0.2
				_poly(ci, rect, [0.1, y + 0.05, 0.86, y - 0.03, 0.9, y + 0.1, 0.14, y + 0.18], [dark, c, light][i])
		ItemData.Icon.WALL:
			for i in 5:
				_box(ci, rect, 0.12, 0.14 + i * 0.15, 0.76, 0.13, [c, light, dark][i % 3])
		ItemData.Icon.METAL_WALL:
			for i in 7:
				_box(ci, rect, 0.12 + i * 0.109, 0.14, 0.109, 0.74, light if i % 2 else c)
			_box(ci, rect, 0.12, 0.24, 0.76, 0.06, dark)
			_box(ci, rect, 0.12, 0.72, 0.76, 0.06, dark)
		ItemData.Icon.BARRICADE:
			_box(ci, rect, 0.2, 0.3, 0.08, 0.55, dark)
			_box(ci, rect, 0.72, 0.3, 0.08, 0.55, dark)
			_poly(ci, rect, [0.08, 0.36, 0.92, 0.3, 0.92, 0.43, 0.08, 0.49], c)
			_poly(ci, rect, [0.08, 0.56, 0.92, 0.62, 0.92, 0.75, 0.08, 0.69], light)
		ItemData.Icon.DOOR:
			_box(ci, rect, 0.24, 0.1, 0.52, 0.8, dark)
			_box(ci, rect, 0.3, 0.16, 0.4, 0.74, c)
			_box(ci, rect, 0.3, 0.3, 0.4, 0.06, dark)
			_box(ci, rect, 0.3, 0.68, 0.4, 0.06, dark)
			_ellipse(ci, rect, 0.63, 0.53, 0.035, 0.035, light)
		ItemData.Icon.SPIKES:
			_box(ci, rect, 0.08, 0.74, 0.84, 0.09, dark)
			for i in 4:
				var x := 0.1 + i * 0.21
				_poly(ci, rect, [x, 0.74, x + 0.13, 0.22, x + 0.17, 0.74], light if i % 2 else c)


static func _at(rect: Rect2, x: float, y: float) -> Vector2:
	return rect.position + rect.size * Vector2(x, y)


static func _box(ci: CanvasItem, r: Rect2, x: float, y: float, w: float, h: float, color: Color) -> void:
	ci.draw_rect(Rect2(_at(r, x, y), r.size * Vector2(w, h)), color)


## `flat` is x0, y0, x1, y1... in 0..1 space.
static func _poly(ci: CanvasItem, r: Rect2, flat: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		pts.append(_at(r, flat[i], flat[i + 1]))
	ci.draw_colored_polygon(pts, color)


static func _ellipse(ci: CanvasItem, r: Rect2, x: float, y: float, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(_at(r, x + cos(a) * rx, y + sin(a) * ry))
	ci.draw_colored_polygon(pts, color)
