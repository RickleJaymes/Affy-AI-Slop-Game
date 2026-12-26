## Bottom-left: health with a trail for recent damage, stamina, and rings for food and water.
extends Control

var _health := 1.0
var _points := 100.0
var _trail := 1.0
var _trail_wait := 0.0
var _stamina := 1.0
var _food := 1.0
var _water := 1.0
var _shake := 0.0
var _player: Player


func _ready() -> void:
	Events.player_health_changed.connect(func(current: float, maximum: float) -> void:
		if current / maximum < _health:
			_trail_wait = 0.6
			_shake = 1.0
		_health = current / maximum
		_points = current)
	Events.player_stamina_changed.connect(func(current: float, maximum: float) -> void: _stamina = current / maximum)
	Events.player_needs_changed.connect(func(food: float, water: float) -> void:
		_food = food / 100.0
		_water = water / 100.0)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	_trail_wait -= delta
	_trail = maxf(_trail, _health) if _trail_wait > 0.0 else move_toward(_trail, _health, delta * 0.6)
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(sin(_shake * 26.0) * 5.0 * _shake, 0))
	HudDraw.plate(self, Rect2(0, 0, 372, 78), HudDraw.PLATE, 10, HudDraw.RED if _health < 0.35 else HudDraw.AMBER)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var low := _health < 0.35
	var tone := HudDraw.RED.lerp(Color(1, 0.55, 0.45), pulse) if low else HudDraw.BONE
	# Medical cross and the number
	draw_rect(Rect2(20, 21, 6, 18), tone)
	draw_rect(Rect2(14, 27, 18, 6), tone)
	HudDraw.text(self, Vector2(40, 42), str(ceili(_points)), 32, tone)
	HudDraw.bar(self, Rect2(104, 18, 178, 20), _health, HudDraw.RED if low else Color(0.79, 0.24, 0.17), _trail, 10)
	var tired := _stamina < 0.3
	HudDraw.bar(self, Rect2(16, 55, 262, 7), _stamina, Color(1, 0.45, 0.3) if tired else Color(0.88, 0.85, 0.74, 0.9), 0.0, 1, 3.0)
	_need(Vector2(312, 31), _food, HudDraw.FOOD, true)
	_need(Vector2(350 - 4, 31), _water, HudDraw.WATER, false)
	HudDraw.text(self, Vector2(312, 65), "%d" % roundi(_food * 100), 13, HudDraw.MUTED, 0)
	HudDraw.text(self, Vector2(346, 65), "%d" % roundi(_water * 100), 13, HudDraw.MUTED, 0)


	_draw_wounds()


## Over the plate, only when there is something to worry about.
func _draw_wounds() -> void:
	if _player == null:
		return
	var w := _player.wounds
	var x := 0.0
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
	if w.infection > 0.0:
		var tone := Color(0.66, 0.74, 0.3).lerp(HudDraw.RED, clampf(w.infection / 90.0, 0.0, 1.0))
		HudDraw.plate(self, Rect2(0, -36, 232, 30), HudDraw.PLATE, 7, tone)
		HudDraw.text(self, Vector2(12, -15), w.stage_name(), 15, tone)
		HudDraw.bar(self, Rect2(100, -26, 90, 9), w.infection / 100.0, tone, 0.0, 5, 3.0)
		HudDraw.text(self, Vector2(222, -15), str(ceili(w.infection)), 15, tone, 1)
		x = 240.0
	if w.bleeding:
		HudDraw.plate(self, Rect2(x, -36, 126, 30), HudDraw.PLATE, 7, HudDraw.RED)
		HudDraw.text(self, Vector2(x + 12, -15), "BLEEDING", 15, HudDraw.RED.lerp(HudDraw.BONE, beat * 0.6))


func _need(c: Vector2, value: float, color: Color, food: bool) -> void:
	if value < PlayerNeeds.LOW / 100.0:
		color = color.lerp(HudDraw.RED, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	HudDraw.ring(self, c, 14.0, value, color, 3.5)
	if food:      # fork
		draw_line(c + Vector2(0, -7), c + Vector2(0, 7), color, 1.8, true)
		for x in [-3.0, 3.0]:
			draw_line(c + Vector2(x, -7), c + Vector2(x, -2), color, 1.4, true)
		draw_line(c + Vector2(-3, -2), c + Vector2(3, -2), color, 1.4, true)
	else:         # drop
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(4.6, 0.5), c + Vector2(4.2, 4), c + Vector2(0, 6.6), c + Vector2(-4.2, 4), c + Vector2(-4.6, 0.5)]), color)
