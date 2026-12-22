## Compass strip at the top of the screen. North is -Z. Red ticks are zombies hunting nearby.
extends Control

const VIEW_DEGREES := 150.0
const NAMES := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
const THREAT_RANGE := 28.0
const THREAT_REFRESH := 0.25

var _player: Player
var _manager: ZombieManager
var _threats: Array[float] = []     # bearings in degrees
var _timer := 0.0


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return
	_timer -= delta
	if _timer <= 0.0 and _manager:
		_timer = THREAT_REFRESH
		_find_threats()
	queue_redraw()


## Compass bearing (0 = north, clockwise) of a flat direction.
static func bearing(dir: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(dir.x, -dir.z)), 360.0)


func _find_threats() -> void:
	_threats.clear()
	for z in _manager.alive_zombies():
		var to := z.global_position - _player.global_position
		if z.state_id in [&"chase", &"attack"] and to.length() < THREAT_RANGE:
			_threats.append(bearing(to))


func _draw() -> void:
	if _player == null:
		return
	var heading := fposmod(-rad_to_deg(_player.camera_rig.yaw), 360.0)
	var font := get_theme_default_font()
	var mid := size.x * 0.5
	for deg in range(0, 360, 15):
		var offset := wrapf(deg - heading, -180.0, 180.0)
		var fade := 1.0 - absf(offset) / (VIEW_DEGREES * 0.5)
		if fade <= 0.0:
			continue
		var x := mid + offset / VIEW_DEGREES * size.x
		var color := Color(1, 1, 1, minf(fade * 1.6, 0.9))
		if NAMES.has(deg):
			var big: bool = deg % 90 == 0
			var font_size := 19 if big else 13
			var w := font.get_string_size(NAMES[deg], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var pos := Vector2(x - w * 0.5, 18)
			draw_string_outline(font, pos, NAMES[deg], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, color.a * 0.6))
			draw_string(font, pos, NAMES[deg], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		else:
			draw_line(Vector2(x, 8), Vector2(x, 16), Color(1, 1, 1, color.a * 0.5), 1.5)
	for t in _threats:
		var offset := clampf(wrapf(t - heading, -180.0, 180.0), -VIEW_DEGREES * 0.5, VIEW_DEGREES * 0.5)
		var x := mid + offset / VIEW_DEGREES * size.x
		draw_line(Vector2(x, 24), Vector2(x, 31), Color(0.95, 0.25, 0.18, 0.9), 3.0)
	draw_line(Vector2(mid, 23), Vector2(mid, 32), Color(0.95, 0.7, 0.35, 0.9), 2.0)
