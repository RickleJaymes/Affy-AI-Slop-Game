## What the dead know: an eye that opens as one of them grows suspicious, arcs around the crosshair that
## show from where, the noise the player just made, and the fight with one that has got hold of them.
extends Control

const RADIUS := 118.0
const FAR := 45.0

var _player: Player
var _manager: ZombieManager
var _danger := 0.0
var _noise := 0.0
var _seen_for := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Events.noise_emitted.connect(func(_at: Vector3, radius: float, source: Node) -> void:
		if source == _player and not Net.ghost:
			_noise = maxf(_noise, clampf(radius / 45.0, 0.06, 1.0)))


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return
	_noise = move_toward(_noise, 0.0, delta * 0.7)
	var now := _manager.danger_to(_player)
	_danger = lerpf(_danger, now, 1.0 - exp(-10.0 * delta))
	_seen_for = 0.0 if _danger > 0.04 or _player.crouching or _noise > 0.0 else _seen_for + delta
	queue_redraw()


func _draw() -> void:
	if _player == null or _player.health.is_dead():
		return
	var c := size * 0.5
	if _player.struggle.active():
		_draw_struggle(c)
		return
	_draw_arcs(c)
	if _seen_for < 2.0:
		_draw_eye(Vector2(c.x, size.y - 128.0), clampf(2.0 - _seen_for, 0.0, 1.0))


func _draw_arcs(c: Vector2) -> void:
	var yaw := _player.camera_rig.yaw
	for z in _manager.alive_zombies():
		if z.alarm < 0.06 or z.is_hacked():
			continue
		var to := z.global_position - _player.global_position
		if to.length() > FAR or (Net.active and Party.nearest(get_tree(), z.global_position) != _player):
			continue
		var hunts := not z.is_unaware()
		var turn := atan2(to.x, -to.z) + yaw - PI * 0.5
		var tone := HudDraw.RED if hunts else HudDraw.BONE.lerp(HudDraw.AMBER, clampf(z.alarm * 1.6, 0.0, 1.0))
		var wide := lerpf(0.05, 0.2, z.alarm)
		draw_arc(c, RADIUS, turn - 0.2, turn + 0.2, 14, Color(0, 0, 0, 0.35), 5.0, true)
		draw_arc(c, RADIUS, turn - wide, turn + wide, 14, Color(tone, 0.9), 4.0 if hunts else 3.0, true)


func _draw_eye(c: Vector2, alpha: float) -> void:
	var hunted := _danger > 0.97
	var tone := HudDraw.RED if hunted else HudDraw.BONE.lerp(HudDraw.AMBER, clampf(_danger * 1.5, 0.0, 1.0))
	tone.a = alpha * (0.95 if _danger > 0.04 or _player.crouching else 0.5)
	var open := lerpf(2.5, 11.0, _danger)
	var lid := PackedVector2Array()
	for i in 17:
		var x := lerpf(-19.0, 19.0, i / 16.0)
		lid.append(c + Vector2(x, -open * (1.0 - pow(x / 19.0, 2.0))))
	for i in range(15, 0, -1):
		var x := lerpf(-19.0, 19.0, i / 16.0)
		lid.append(c + Vector2(x, open * (1.0 - pow(x / 19.0, 2.0))))
	lid.append(lid[0])
	draw_polyline(lid, Color(0, 0, 0, 0.6 * tone.a), 5.0, true)
	draw_polyline(lid, tone, 2.0, true)
	if _danger > 0.1:
		draw_circle(c, open * 0.55, tone)
	var word := "HUNTED" if hunted else ("SUSPICIOUS" if _danger > ZombieAwareness.SUSPICIOUS else (("IN THE SHADE" if _manager.shade.get(_player, 0.0) > 0.5 and not _player.flashlight.on else "IN THE SUN") if _player.crouching else ""))
	if word != "":
		HudDraw.text(self, c + Vector2(0, 30), word, 14, tone, 0)
	if _noise > 0.0:
		for side in [-1.0, 1.0]:
			for i in 5:
				var on := _noise > i / 5.0
				var h := 5.0 + i * 3.0
				draw_line(c + Vector2(side * (30.0 + i * 6.0), -h * 0.5), c + Vector2(side * (30.0 + i * 6.0), h * 0.5),
						Color(HudDraw.AMBER if i > 2 else HudDraw.BONE, (0.85 if on else 0.15) * alpha), 2.5, true)


func _draw_struggle(c: Vector2) -> void:
	var s := _player.struggle
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
	draw_arc(c, 74.0, 0, TAU, 60, Color(0, 0, 0, 0.6), 12.0, true)
	draw_arc(c, 74.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(s.left / (Struggle.TIME * _player.role.mult(&"grab_time")), 0.0, 1.0), 60, HudDraw.RED, 4.0, true)
	draw_arc(c, 67.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(s.progress, 0.0, 1.0), 60, HudDraw.GREEN, 7.0, true)
	var key := Controls.key_name(&"shove")
	HudDraw.key_cap(self, c + Vector2(-18.0 - 3.0 * beat, -20.0 - 3.0 * beat), key, 36.0 + 6.0 * beat, HudDraw.BONE)
	HudDraw.text(self, c + Vector2(0, 112), "PUSH IT OFF", 24, HudDraw.RED.lerp(HudDraw.BONE, beat), 0)
	if Takedown.blade_of(_player):
		HudDraw.text(self, c + Vector2(0, 138), "or %s to stab it" % Controls.key_name(&"fire"), 17, HudDraw.BONE, 0, HudDraw.BODY)
