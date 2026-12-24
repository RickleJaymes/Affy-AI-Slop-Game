## Top centre: compass tape with hunting zombies marked, and below it the day, the clock and what
## comes next (nightfall, or how much of the horde is left).
extends Control

const VIEW_DEGREES := 150.0
const NAMES := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
const THREAT_RANGE := 30.0
const THREAT_REFRESH := 0.25

var _player: Player
var _manager: ZombieManager
var _spawner: WaveSpawner
var _clock: DayNight
var _threats: Array[Vector2] = []     # bearing in degrees, distance
var _timer := 0.0


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		_spawner = get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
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
			_threats.append(Vector2(bearing(to), to.length()))


func _draw() -> void:
	if _player == null:
		return
	_draw_tape()
	_draw_status()


func _draw_tape() -> void:
	var heading := fposmod(-rad_to_deg(_player.camera_rig.yaw), 360.0)
	var mid := size.x * 0.5
	# Tape background fading out to both sides
	var clear := Color(HudDraw.PLATE, 0.0)
	for s in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(mid, 0), Vector2(mid + s * mid, 0), Vector2(mid + s * mid, 28), Vector2(mid, 28)]),
				PackedColorArray([HudDraw.PLATE, clear, clear, HudDraw.PLATE]))
	for deg in range(0, 360, 15):
		var offset := wrapf(deg - heading, -180.0, 180.0)
		var fade := 1.0 - absf(offset) / (VIEW_DEGREES * 0.5)
		if fade <= 0.0:
			continue
		var x := mid + offset / VIEW_DEGREES * size.x
		var a := minf(fade * 1.7, 0.95)
		if NAMES.has(deg):
			var big: bool = deg % 90 == 0
			HudDraw.text(self, Vector2(x, 21), NAMES[deg], 21 if big else 14, Color(HudDraw.AMBER if deg == 0 else HudDraw.BONE, a), 0)
		else:
			draw_line(Vector2(x, 10), Vector2(x, 18), Color(HudDraw.BONE, a * 0.45), 1.5)
	for w in Waypoint.all(get_tree()):
		var way := clampf(wrapf(bearing(w.global_position - _player.global_position) - heading, -180.0, 180.0), -VIEW_DEGREES * 0.5, VIEW_DEGREES * 0.5)
		var at := Vector2(mid + way / VIEW_DEGREES * size.x, 14)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)]), w.color)
	for mate: Teammate in get_tree().get_nodes_in_group("teammate"):
		var way := clampf(wrapf(bearing(mate.global_position - _player.global_position) - heading, -180.0, 180.0), -VIEW_DEGREES * 0.5, VIEW_DEGREES * 0.5)
		draw_circle(Vector2(mid + way / VIEW_DEGREES * size.x, 14), 6.5, Color(0, 0, 0, 0.7))
		draw_circle(Vector2(mid + way / VIEW_DEGREES * size.x, 14), 5.0, HudDraw.RED if mate.downed else Net.color_of(mate.peer))
	for t in _threats:
		var offset := clampf(wrapf(t.x - heading, -180.0, 180.0), -VIEW_DEGREES * 0.5, VIEW_DEGREES * 0.5)
		var x := mid + offset / VIEW_DEGREES * size.x
		var near := 1.0 - t.y / THREAT_RANGE
		var h := 3.0 + near * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 28), Vector2(x + h * 0.7, 28 + h), Vector2(x - h * 0.7, 28 + h)]), Color(HudDraw.RED, 0.55 + near * 0.45))
	draw_colored_polygon(PackedVector2Array([Vector2(mid - 5, 0), Vector2(mid + 5, 0), Vector2(mid, 6)]), HudDraw.AMBER)


func _draw_status() -> void:
	var mid := size.x * 0.5
	var fighting := _spawner != null and _spawner.phase in [WaveSpawner.Phase.SPAWNING, WaveSpawner.Phase.CLEARING]
	if _clock == null:
		if _spawner == null or _spawner.phase == WaveSpawner.Phase.STOPPED:
			return
		var what := "WAVE %d   %d LEFT" % [_spawner.wave, _spawner.remaining()] if fighting else "WAVE %d IN %s" % [_spawner.wave + 1, HudDraw.clock(_spawner.timer)]
		HudDraw.text(self, Vector2(mid, 58), what, 18, HudDraw.BONE, 0)
		return
	var y := 60.0
	HudDraw.plate(self, Rect2(mid - 112, y - 19, 224, 48), Color(HudDraw.PLATE, 0.42), 8)
	_draw_orb(Vector2(mid, y - 6))
	HudDraw.text(self, Vector2(mid - 20, y), "DAY %d" % _clock.day, 18, HudDraw.BONE, 1)
	HudDraw.text(self, Vector2(mid + 20, y), _clock.clock_text(), 18, HudDraw.BONE, -1)
	if fighting:
		var total := maxi(roundi(_spawner.config.count_for(_spawner.wave) * _spawner.crowd()), 1)
		var left := _spawner.remaining()
		HudDraw.bar(self, Rect2(mid - 104, y + 13, 204, 8), float(left) / total, HudDraw.RED, 0.0, 1, 4.0)
		HudDraw.text(self, Vector2(mid, y + 46), "HORDE  %d LEFT   ·   DAWN IN %s" % [left, HudDraw.clock(_clock.seconds_until_dawn())], 14, Color(1, 0.72, 0.62, 0.95), 0)
	elif _clock.is_night:
		HudDraw.text(self, Vector2(mid, y + 22), "THE NIGHT IS QUIET" if not _clock.hurrying else "DAWN IS COMING", 14, HudDraw.MUTED, 0)
	else:
		var left := _clock.seconds_until_dusk()
		var urgent := left < 60.0
		var tone := HudDraw.RED.lerp(HudDraw.AMBER, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if urgent else HudDraw.BONE
		HudDraw.text(self, Vector2(mid, y + 22), "NIGHTFALL IN %s" % HudDraw.clock(left), 17 if urgent else 15, tone, 0)
	_draw_skip(Vector2(mid, y + 36))


## "Hold N": nobody has to wait for the next wave.
func _draw_skip(at: Vector2) -> void:
	if _spawner == null or not _spawner.can_skip():
		return
	var label := "Hold to skip to dawn" if _clock.is_night else "Hold to start night %d now" % (_spawner.wave + 1)
	var w := HudDraw.BODY.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 32
	var x := at.x - w * 0.5
	HudDraw.key_cap(self, Vector2(x, at.y), Controls.key_name(&"skip_wait"), 21, HudDraw.AMBER)
	HudDraw.text(self, Vector2(x + 30, at.y + 16), label, 15, Color(HudDraw.BONE, 0.85), -1, HudDraw.BODY)
	var p := _spawner.skip_progress()
	if p > 0.0:
		draw_rect(Rect2(x, at.y + 24, w * p, 3), HudDraw.AMBER)


## A little sun or moon between day and clock.
func _draw_orb(c: Vector2) -> void:
	if _clock.is_night:
		draw_circle(c, 7.0, Color(0.72, 0.8, 0.95))
		draw_circle(c + Vector2(3.4, -2.0), 6.0, Color(0.09, 0.11, 0.16))
		return
	draw_circle(c, 5.0, HudDraw.AMBER)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0)
		draw_line(c + d * 7.0, c + d * 9.5, HudDraw.AMBER, 1.6, true)
