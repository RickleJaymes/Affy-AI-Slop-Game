## Bottom-right: the held weapon's picture, rounds loaded / carried, and a pip for every round.
extends Control

var _player: Player
var _pop := 0.0
var _last_mag := -1


func _ready() -> void:
	Events.weapon_equipped.connect(func(_w: WeaponData) -> void: _pop = 1.0)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	_pop = move_toward(_pop, 0.0, delta * 5.0)
	queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	var w := _player.weapons
	var data := w.current
	if data == null:
		return
	draw_set_transform(Vector2(_pop * _pop * 40.0, 0), 0.0, Vector2.ONE)
	var r := Rect2(0, 0, size.x, 96)
	HudDraw.plate(self, r, Color(HudDraw.PLATE, HudDraw.PLATE.a * (1.0 - _pop * 0.5)), 10)
	ItemIcon.paint(self, w.held_item(), Rect2(14, 14, 150, 70))
	HudDraw.text(self, Vector2(size.x - 16, 22), data.display_name.to_upper(), 15, HudDraw.AMBER, 1)
	if data.is_melee():
		HudDraw.text(self, Vector2(size.x - 16, 62), "MELEE", 26, HudDraw.BONE, 1)
		return
	var mag := w.get_mag()
	var low := mag <= int(data.mag_size * 0.25)
	var tone := HudDraw.RED.lerp(Color(1, 0.6, 0.5), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01)) if low else HudDraw.BONE
	var used := HudDraw.text(self, Vector2(size.x - 16, 62), str(w.get_reserve()), 20, HudDraw.MUTED, 1)
	used += HudDraw.text(self, Vector2(size.x - 22 - used, 62), "/", 20, Color(HudDraw.BONE, 0.3), 1) + 6
	HudDraw.text(self, Vector2(size.x - 24 - used, 62), str(mag), 42, tone, 1)
	# Magazine pips, or a fill bar while reloading
	var strip := Rect2(176, 74, size.x - 192, 9)
	var reload := w.reload_progress()
	if reload >= 0.0:
		HudDraw.bar(self, strip, reload, HudDraw.AMBER, 0.0, 1, 3.0)
	else:
		var step := strip.size.x / data.mag_size
		for i in data.mag_size:
			var on := i < mag
			draw_rect(Rect2(strip.position.x + i * step, strip.position.y, maxf(step - 1.6, 1.2), strip.size.y), tone if on else Color(0, 0, 0, 0.5))
