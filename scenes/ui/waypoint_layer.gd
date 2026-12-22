## Markers in the view for everything worth going to: a diamond with name and distance, sliding
## along the screen edge while the place is out of sight.
extends Control

const EDGE := Vector2(90, 150)

var _player: Player


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if _player == null or cam == null:
		return
	var aiming := Input.is_action_pressed("aim")
	for w in Waypoint.all(get_tree()):
		var distance := w.global_position.distance_to(_player.global_position)
		if distance < 3.0:
			continue
		var local := cam.global_transform.affine_inverse() * w.global_position
		var at := cam.unproject_position(w.global_position) if local.z < -0.1 else Vector2.INF
		var inside := at.is_finite() and Rect2(EDGE, size - EDGE * 2.0).has_point(at)
		if not inside:       # push it to the edge in the direction to turn
			var dir := Vector2(local.x, -local.y * 0.4).normalized() if local.z < 0.0 else Vector2(signf(local.x), 0.15)
			at = size * 0.5 + dir * minf((size.x * 0.5 - EDGE.x) / maxf(absf(dir.x), 0.001), (size.y * 0.5 - EDGE.y) / maxf(absf(dir.y), 0.001))
		var a := 0.35 if aiming else (0.95 if inside else 0.6)
		var s := 8.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s - 2.5), at + Vector2(s + 2.5, 0), at + Vector2(0, s + 2.5), at + Vector2(-s - 2.5, 0)]), Color(0, 0, 0, a * 0.6))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)]), Color(w.color, a))
		if inside:
			HudDraw.text(self, at + Vector2(0, -17), w.label, 14, Color(w.color, a), 0)
		HudDraw.text(self, at + Vector2(0, 26), "%d m" % roundi(distance), 14, Color(HudDraw.BONE, a * 0.9), 0)
