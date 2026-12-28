## All there is on the screen, bottom-left: health. Food, water, being seen and heard, and breath join it only with
## "Everything on the screen" in the settings; without it they are in the backpack (Health) and tell by themselves:
## a notice when it gets urgent, footsteps, marks that point at whoever is about to find the player.
extends Control

const SENSE := 23.0                   ## radius of the two rings that tell about eyes and ears
const STREAK_SHOWN := 2.6
const EAR := 45.0                     ## metres that fill the noise ring

var _health := 1.0
var _trail := 1.0
var _trail_wait := 0.0
var _stamina := 1.0
var _food := 1.0
var _water := 1.0
var _shake := 0.0
var _noise := 0.0
var _noise_wait := 0.0                ## so that it stays put between two steps
var _seen := 0.0
var _manager: ZombieManager
var _tired := 0.0
var _player: Player
var _streak := 0.0                    # seconds it is still shown
var _streak_gained := true
var _streak_was := 0


func _ready() -> void:
	Events.player_health_changed.connect(func(current: float, maximum: float) -> void:
		if current / maximum < _health:
			_trail_wait = 0.6
			_shake = 1.0
		_health = current / maximum)
	Events.player_stamina_changed.connect(func(current: float, maximum: float) -> void: _stamina = current / maximum)
	Events.player_needs_changed.connect(func(food: float, water: float) -> void:
		_food = food / 100.0
		_water = water / 100.0)
	Events.noise_emitted.connect(func(_at: Vector3, radius: float, source: Node) -> void:
		if source == _player and not Net.ghost:
			_noise = maxf(_noise, clampf(sqrt(radius / EAR), 0.12, 1.0))
			_noise_wait = 0.45)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		if _player:
			_player.unseen.changed.connect(func(gained: bool) -> void:
				_streak = STREAK_SHOWN
				_streak_gained = gained
				_streak_was = maxi(_player.unseen.count, _streak_was if _player.unseen.count == 0 else 0))
	_streak = maxf(_streak - delta, 0.0)
	_trail_wait -= delta
	_trail = maxf(_trail, _health) if _trail_wait > 0.0 else move_toward(_trail, _health, delta * 0.6)
	_shake = move_toward(_shake, 0.0, delta * 4.0)
	_noise_wait -= delta
	if _noise_wait < 0.0:
		_noise = move_toward(_noise, 0.0, delta * 1.1)
	if _player and _manager:
		_seen = lerpf(_seen, clampf(_manager.conspicuous(_player) / Exposure.FULL, 0.0, 1.0), 1.0 - exp(-7.0 * delta))
	_tired = move_toward(_tired, 1.0 if _stamina < 0.98 else 0.0, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(sin(_shake * 26.0) * 4.0 * _shake, 0))
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var y := size.y - 26.0
	_draw_heart(Vector2(26, y), beat)
	_draw_streak()
	if not Settings.get_value("full_hud"):
		return
	_need(Vector2(80, y), _food, true, beat)
	_need(Vector2(122, y), _water, false, beat)
	_draw_eye(Vector2(178, y - 4))
	_draw_noise(Vector2(236, y - 4))
	if _tired > 0.0:
		var line := Rect2(4, y - 38, 176, 2.5)
		draw_rect(line.grow(1.0), Color(0, 0, 0, 0.4 * _tired))
		draw_rect(Rect2(line.position, Vector2(line.size.x * _stamina, line.size.y)), Color(HudDraw.RED if _stamina < 0.25 else HudDraw.BONE, 0.8 * _tired))


## For a moment, over the health: how long nobody has noticed them, that it is at risk, or that it is over.
func _draw_streak() -> void:
	if _streak <= 0.0 or _player == null:
		return
	var a := clampf(_streak * 2.0, 0.0, 1.0)
	var pop := clampf((_streak - STREAK_SHOWN) / 0.18 + 1.0, 0.0, 1.0)
	var at := Vector2(6, size.y - 64.0)
	var lost := _player.unseen.count == 0
	var tone := HudDraw.RED if lost else HudDraw.BONE if _streak_gained else HudDraw.AMBER
	var number := str(_streak_was if lost else _player.unseen.count)
	var big := roundi(30 + 8 * pop)
	HudDraw.text(self, at, number, big, Color(tone, a))
	var x := at.x + HudDraw.HEAD.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 9.0
	HudDraw.text(self, Vector2(x, at.y), "LOST" if lost else "UNSEEN" if _streak_gained else "SEEN  ·  GET AWAY", 15, Color(tone, 0.85 * a))


func _backing(c: Vector2, r: float) -> void:
	draw_circle(c, r + 4.0, Color(0, 0, 0, 0.36), true, -1.0, true)


## The colour says how it goes: bone, red when low, a sick green with the infection in it.
func _draw_heart(c: Vector2, beat: float) -> void:
	var w := _player.wounds if _player else null
	var tone := HudDraw.BONE
	if w and w.infection > 0.0:
		tone = tone.lerp(Color(0.6, 0.72, 0.22), clampf(0.35 + w.infection / 70.0, 0.0, 1.0))
	if _health < 0.4:
		tone = tone.lerp(HudDraw.RED, 0.55 + 0.45 * beat)
	_backing(c, 21.0)
	draw_arc(c, 21.0, -PI * 0.5, -PI * 0.5 + TAU * _trail, 48, Color(HudDraw.RED, 0.55), 3.5, true)
	HudDraw.ring(self, c, 21.0, _health, tone, 3.5)
	var s := 1.0 + (0.07 * beat if _health < 0.4 else 0.0)
	draw_circle(c + Vector2(-4.0, -3.0) * s, 5.0 * s, tone, true, -1.0, true)
	draw_circle(c + Vector2(4.0, -3.0) * s, 5.0 * s, tone, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8.4, -0.6) * s, c + Vector2(0, -3.4) * s, c + Vector2(8.4, -0.6) * s, c + Vector2(0, 9.6) * s]), tone)
	if w and w.bleeding:
		var fall := fposmod(Time.get_ticks_msec() * 0.0011, 1.0)
		var at := c + Vector2(0, 11.0 + fall * 16.0)
		draw_circle(at, 2.8, Color(HudDraw.RED, 1.0 - fall * fall), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-2.4, -1), at + Vector2(0, -7), at + Vector2(2.4, -1)]), Color(HudDraw.RED, 1.0 - fall * fall))


func _need(c: Vector2, value: float, food: bool, beat: float) -> void:
	var tone := HudDraw.BONE if value > 0.35 else HudDraw.AMBER
	if value < PlayerNeeds.LOW / 100.0:
		tone = tone.lerp(HudDraw.RED, 0.5 + 0.5 * beat)
	_backing(c, 14.0)
	HudDraw.ring(self, c, 14.0, value, tone, 2.5)
	if food:      # a tin
		draw_rect(Rect2(c + Vector2(-4.5, -4), Vector2(9, 9.5)), tone)
		draw_line(c + Vector2(-5.5, -5.6), c + Vector2(5.5, -5.6), tone, 1.6)
		draw_line(c + Vector2(-4.5, 0.8), c + Vector2(4.5, 0.8), Color(0, 0, 0, 0.55), 2.2)
	else:         # a drop
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7.6), c + Vector2(4.4, 0.5), c + Vector2(4.0, 3.8), c + Vector2(0, 6.4), c + Vector2(-4.0, 3.8), c + Vector2(-4.4, 0.5)]), tone)


## An eye that opens the better one can be seen. Shut: nobody sees them, unless they walk into them.
func _draw_eye(c: Vector2) -> void:
	_backing(c, SENSE)
	var tone := _alarm(_seen)
	HudDraw.ring(self, c, SENSE, _seen, tone, 3.5)
	var open := lerpf(0.6, 9.0, smoothstep(0.12, 0.85, _seen))
	var lid := PackedVector2Array()
	for i in 13:
		var x := -1.0 + i / 6.0
		lid.append(c + Vector2(x * 13.0, -open * (1.0 - x * x)))
	draw_polyline(lid, tone, 2.0, true)
	for i in lid.size():
		lid[i].y = 2.0 * c.y - lid[i].y
	draw_polyline(lid, tone, 2.0, true)
	if open > 2.0:
		draw_circle(c, minf(open * 0.55, 4.6), tone, true, -1.0, true)


## Quiet is pale, risky is amber, and red is an invitation.
func _alarm(value: float) -> Color:
	return HudDraw.BONE.lerp(HudDraw.AMBER, smoothstep(0.35, 0.55, value)).lerp(HudDraw.RED, smoothstep(0.65, 0.85, value))


## A dot with waves going out from it: the more of them, the further it carries.
func _draw_noise(c: Vector2) -> void:
	_backing(c, SENSE)
	var tone := _alarm(_noise * 1.1)
	HudDraw.ring(self, c, SENSE, _noise, tone, 3.5)
	draw_circle(c + Vector2(-9, 0), 3.0, Color(tone, 0.95 if _noise > 0.0 else 0.45), true, -1.0, true)
	for i in 4:
		var on := clampf(_noise * 4.0 - i, 0.0, 1.0)
		draw_arc(c + Vector2(-9, 0), 7.0 + i * 5.0, -0.75, 0.75, 10, Color(tone, 0.22 + 0.76 * on), 2.4, true)
