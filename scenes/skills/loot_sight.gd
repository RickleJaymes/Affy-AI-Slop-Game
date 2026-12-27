## Marks over every container nobody has been through and everything that lies around, within reach of a spot, seen
## through walls. A full square is one that may hold a gun or parts of one.
class_name LootSight
extends CanvasLayer

const LOOK_EVERY := 0.4               ## seconds

var at := Vector3.ZERO
var reach := 35.0
var time_left := 10.0

var _view := Control.new()
var _wave := 0.0                      # how far it has spread
var _look_in := 0.0
var _found := []                      # [where, how far from the middle, a container, promising]


func _ready() -> void:
	layer = 1
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_paint)
	add_child(_view)


func _process(delta: float) -> void:
	time_left -= delta
	_wave = minf(_wave + delta * 45.0, reach)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_found = marks(get_tree(), at, reach)
	if time_left <= 0.0:
		queue_free()
	_view.queue_redraw()


## Everything worth a walk: [where, how far, a container, promising].
static func marks(tree: SceneTree, from: Vector3, within: float) -> Array:
	var out := []
	for box: LootContainer in tree.get_nodes_in_group("loot_container"):
		var far := box.global_position.distance_to(from)
		if far <= within and not box.searched:
			out.append([box.global_position + Vector3.UP * box.data.size.y * 0.75, far, true, box.is_promising()])
	for p: Pickup in tree.get_nodes_in_group("pickup"):
		var far := p.global_position.distance_to(from)
		if far <= within and not p.put_down and not p.is_queued_for_deletion():
			out.append([p.global_position + Vector3.UP * 0.12, far, false, false])
	return out


func _paint() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var fade := clampf(time_left, 0.0, 1.0)
	for m: Array in _found:
		if m[1] > _wave or camera.is_position_behind(m[0]):
			continue
		var p := camera.unproject_position(m[0])
		var near := clampf(1.25 - camera.global_position.distance_to(m[0]) / 50.0, 0.4, 1.0)
		var color := Color(HudDraw.GOLD if m[3] else HudDraw.BONE, 0.9 * fade * near)
		if m[2]:
			var r := 8.0 * near
			_view.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), color, m[3], -1.0 if m[3] else 2.0)
		else:
			_view.draw_circle(p, 2.2 * near, color)
