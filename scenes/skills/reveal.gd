## Marks over the dead within reach of a spot, seen through walls. A closed eye is asleep or has no idea.
class_name Reveal
extends CanvasLayer

var at := Vector3.ZERO
var reach := 40.0
var time_left := 10.0
var tone := HudDraw.AMBER

var _view := Control.new()
var _manager: ZombieManager
var _wave := 0.0                      # how far it has spread


func _ready() -> void:
	layer = 1
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_paint)
	add_child(_view)


func _process(delta: float) -> void:
	time_left -= delta
	_wave = minf(_wave + delta * 45.0, reach)
	if time_left <= 0.0:
		queue_free()
	_view.queue_redraw()


func _paint() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var fade := clampf(time_left, 0.0, 1.0)
	for z in _manager.alive_zombies():
		if z.global_position.distance_to(at) > _wave or camera.is_position_behind(z.global_position):
			continue
		var p := camera.unproject_position(z.eye_position() + Vector3.UP * 0.45)
		var near := clampf(1.3 - z.global_position.distance_to(camera.global_position) / 60.0, 0.35, 1.0)
		var color := Color(tone if z.is_unaware() else HudDraw.RED, 0.85 * fade * near)
		var r := 9.0 * near
		_view.draw_polyline(PackedVector2Array([p + Vector2(-r, -r), p, p + Vector2(r, -r)]), color, 2.0, true)
		if not z.is_unaware():
			_view.draw_circle(p + Vector2(0, -r * 1.3), 2.6 * near, color)
