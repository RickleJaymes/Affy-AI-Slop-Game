## Behind the wheel, where the weapon card is otherwise: speed, gas, what is left of the car, and for
## the first rides which keys do what.
extends Control

const KEYS := [["interact", "Get out"], ["jump", "Handbrake"], ["horn", "Horn"], ["flashlight", "Lights"]]
const SHOW_KEYS := 11.0
const RIDES := 4                        ## after that many everybody knows

var _player: Player
var _car: Vehicle
var _shown := 0.0
var _time := 0.0
var _rides := 0
var _hull_trail := 1.0


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if _player.vehicle != _car:
		if _player.vehicle:
			_time = 0.0
			_rides += 1
			_hull_trail = _player.vehicle.hull / _player.vehicle.data.hull
		_car = _player.vehicle
	_time += delta
	_shown = move_toward(_shown, 1.0 if _car else 0.0, delta * 5.0)
	visible = _car != null
	if visible:
		_hull_trail = move_toward(_hull_trail, _car.hull / _car.data.hull, delta * 0.3)
		queue_redraw()


func _draw() -> void:
	if _car == null or not is_instance_valid(_car):
		return
	draw_set_transform(Vector2((1.0 - _shown) * 40.0, 0), 0.0, Vector2.ONE)
	var d := _car.data
	HudDraw.plate(self, Rect2(0, 0, size.x, 96), HudDraw.PLATE, 10)
	HudDraw.text(self, Vector2(16, 22), d.display_name.to_upper(), 15, HudDraw.AMBER)
	var mph := roundi(_car.get_speed() * 2.237)
	HudDraw.text(self, Vector2(104, 78), str(mph), 52, HudDraw.BONE, 1)
	HudDraw.text(self, Vector2(110, 78), "R" if _car.forward_speed() < -0.6 else "MPH", 16, HudDraw.MUTED)
	var blink := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)
	var gas := _car.fuel / d.tank
	var hull := _car.hull / d.hull
	_gauge(34, "GAS", gas, 0.0, Color(HudDraw.RED, blink) if gas < 0.12 else HudDraw.AMBER)
	_gauge(64, "BODY", hull, _hull_trail, Color(HudDraw.RED, blink) if hull < Vehicle.SMOKES else HudDraw.BONE)
	if _car.gun:
		HudDraw.text(self, Vector2(size.x - 16, 22), "TURRET  %d" % _car.gun.rounds, 15, HudDraw.RED if _car.gun.rounds == 0 else HudDraw.BONE, 1)
	elif _car.siren_on:
		HudDraw.text(self, Vector2(size.x - 16, 22), "SIREN", 15, HudDraw.RED.lerp(HudDraw.WATER, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.014)), 1)
	if _rides <= RIDES and _time < SHOW_KEYS:
		_draw_keys(clampf(SHOW_KEYS - _time, 0.0, 1.0))


func _gauge(y: float, label: String, value: float, trail: float, color: Color) -> void:
	HudDraw.text(self, Vector2(160, y + 10), label, 13, HudDraw.MUTED)
	HudDraw.bar(self, Rect2(200, y, size.x - 222, 11), value, color, trail, 8, 4.0)


func _draw_keys(alpha: float) -> void:
	var x := size.x
	for k: Array in KEYS:
		var text: String = "Siren" if k[0] == "horn" and _car.data.siren else k[1]
		x -= HudDraw.BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + _cap_width(k[0]) + 22.0
	var tone := Color(HudDraw.BONE, alpha)
	for k: Array in KEYS:
		var text: String = "Siren" if k[0] == "horn" and _car.data.siren else k[1]
		x += HudDraw.key_cap(self, Vector2(x, -34), Controls.key_name(k[0]), 22, tone) + 6.0
		x += HudDraw.text(self, Vector2(x, -18), text, 15, tone, -1, HudDraw.BODY) + 16.0


func _cap_width(action: String) -> float:
	return maxf(HudDraw.HEAD.get_string_size(Controls.key_name(action), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.1, 22.0)
