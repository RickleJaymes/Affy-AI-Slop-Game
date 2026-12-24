## Round minimap in the top-right corner. Up is where the camera looks; red dots are zombies that
## are hunting or close enough to notice.
class_name Minimap
extends Control

const MAP := preload("res://assets/town/map.png")
const WORLD := Town.GROUND
const SPAN := 84.0            ## metres across

var _player: Player
var _manager: ZombieManager
var _picture: ColorRect
var _overlay: Control


func _ready() -> void:
	_picture = ColorRect.new()
	_picture.set_anchors_preset(PRESET_FULL_RECT)
	_picture.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/minimap.gdshader")
	m.set_shader_parameter("map", MAP)
	m.set_shader_parameter("span", SPAN / WORLD)
	_picture.material = m
	add_child(_picture)
	_overlay = Control.new()
	_overlay.set_anchors_preset(PRESET_FULL_RECT)
	_overlay.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		visible = get_tree().get_first_node_in_group("day_night") != null   # the test range has no map
		return
	if not visible:
		return
	var pos := _player.global_position
	var m := _picture.material as ShaderMaterial
	m.set_shader_parameter("center", Vector2(pos.x, pos.z) / WORLD + Vector2(0.5, 0.5))
	m.set_shader_parameter("turn", _player.camera_rig.yaw)
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	if _player == null:
		return
	var c := size * 0.5
	var radius := size.x * 0.5
	var scale_px := size.x / SPAN
	var yaw := _player.camera_rig.yaw
	_overlay.draw_arc(c, radius - 1.0, 0, TAU, 64, Color(HudDraw.BONE, 0.35), 2.0, true)
	for z in _manager.alive_zombies():
		var to := z.global_position - _player.global_position
		var hunting := z.state_id in [&"chase", &"attack", &"break", &"special"]
		if to.length() > SPAN * 0.5 or not (hunting or to.length() < 16.0):
			continue
		var p := Vector2(to.x, to.z).rotated(yaw) * scale_px
		if p.length() < radius - 5.0:
			_overlay.draw_circle(c + p, 6.0 if z.data.boss else (4.0 if z.data.elite else 2.6), Color((Color(1.0, 0.6, 0.15) if z.data.elite else HudDraw.RED) if hunting else Color(0.9, 0.6, 0.4), 0.95))
	for box: LootContainer in get_tree().get_nodes_in_group("marked_loot"):
		var to := box.global_position - _player.global_position
		if not box.searched and to.length() < SPAN * 0.47:
			HudDraw.gun_mark(_overlay, c + Vector2(to.x, to.z).rotated(yaw) * scale_px, 8.0)
	for car: Vehicle in get_tree().get_nodes_in_group("vehicle"):
		var to := car.global_position - _player.global_position
		if not car.wrecked and car != _player.vehicle and to.length() < SPAN * 0.46:
			HudDraw.car_mark(_overlay, c + Vector2(to.x, to.z).rotated(yaw) * scale_px, yaw - car.global_rotation.y, 13.0, HudDraw.WATER)
	for w in Waypoint.all(get_tree()):
		var to := w.global_position - _player.global_position
		var p := (Vector2(to.x, to.z).rotated(yaw) * scale_px).limit_length(radius - 8.0)
		_overlay.draw_colored_polygon(PackedVector2Array([c + p + Vector2(0, -8), c + p + Vector2(7, 0), c + p + Vector2(0, 8), c + p + Vector2(-7, 0)]), Color(0, 0, 0, 0.6))
		_overlay.draw_colored_polygon(PackedVector2Array([c + p + Vector2(0, -6), c + p + Vector2(5, 0), c + p + Vector2(0, 6), c + p + Vector2(-5, 0)]), w.color)
	for mate: Teammate in get_tree().get_nodes_in_group("teammate"):
		var to := mate.global_position - _player.global_position
		var p := (Vector2(to.x, to.z).rotated(yaw) * scale_px).limit_length(radius - 7.0)
		_overlay.draw_circle(c + p, 6.5, Color(0, 0, 0, 0.75))
		_overlay.draw_circle(c + p, 5.0, HudDraw.RED if mate.downed else Net.color_of(mate.peer))
	var north := Vector2(0, -radius + 1).rotated(yaw)
	_overlay.draw_circle(c + north, 9.0, Color(0.05, 0.05, 0.055, 0.9))
	HudDraw.text(_overlay, c + north + Vector2(0, 5), "N", 14, HudDraw.AMBER, 0)
	# Player arrow
	var turn := yaw - (_player.vehicle.global_rotation.y if _player.vehicle else _player.model.rotation.y)
	var arrow := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -8), Vector2(5.5, 6), Vector2(0, 3), Vector2(-5.5, 6)]:
		arrow.append(c + v.rotated(turn))
	_overlay.draw_colored_polygon(arrow, HudDraw.BONE)
