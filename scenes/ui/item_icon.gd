## Paints the picture of an item. Pictures are photographed from the 3D models by
## tools/make_icons.sh into assets/ui/icons/ (run it after adding an item).
class_name ItemIcon

const DIR := "res://assets/ui/icons/"

static var _cache := {}


## Fits the picture into `rect`. Weapons have a second, side-on picture for wide spaces.
static func paint(ci: CanvasItem, item: ItemData, rect: Rect2, alpha := 1.0) -> void:
	var tex := _picture(item, rect.size.x > rect.size.y * 1.5)
	if tex == null:
		ci.draw_rect(rect.grow(-rect.size.x * 0.2), Color(item.color, alpha))
		return
	var ts := tex.get_size()
	var fit := minf(rect.size.x / ts.x, rect.size.y / ts.y)
	ci.draw_texture_rect(tex, Rect2(rect.get_center() - ts * fit * 0.5, ts * fit), false, Color(1, 1, 1, alpha))


static func _picture(item: ItemData, wide: bool) -> Texture2D:
	var key := "%s%s" % [item.id, "_wide" if wide and item.is_weapon() else ""]
	if not _cache.has(key):
		var path := DIR + key + ".png"
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]
