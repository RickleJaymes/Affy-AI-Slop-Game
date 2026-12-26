## Who is about to find the player: thin marks around the middle of the view that point at them and close as they
## grow certain. And the fight with one that has got hold of them.
extends Control

const RADIUS := 118.0
const FAR := 45.0

var _player: Player
var _manager: ZombieManager


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return
	queue_redraw()


func _draw() -> void:
	if _player == null or _player.health.is_dead():
		return
	var c := size * 0.5
	if _player.struggle.active():
		_draw_struggle(c)
		return
	if _player.takedown.active() and not _player.takedown.dragging:
		_draw_kill(c)
		return
	_draw_arcs(c)


func _draw_arcs(c: Vector2) -> void:
	var yaw := _player.camera_rig.yaw
	for z in _manager.alive_zombies():
		if z.alarm < 0.06 or z.is_hacked():
			continue
		var to := z.global_position - _player.global_position
		if to.length() > FAR or (Net.active and _whom(z) != _player):
			continue
		var hunts := not z.is_unaware()
		var turn := atan2(to.x, -to.z) + yaw - PI * 0.5
		var tone := HudDraw.RED if hunts else HudDraw.BONE.lerp(HudDraw.AMBER, clampf(z.alarm * 1.6, 0.0, 1.0))
		var wide := lerpf(0.05, 0.2, z.alarm)
		draw_arc(c, RADIUS, turn - 0.2, turn + 0.2, 14, Color(0, 0, 0, 0.35), 5.0, true)
		draw_arc(c, RADIUS, turn - wide, turn + wide, 14, Color(tone, 0.9), 4.0 if hunts else 3.0, true)


## Which of the friends it is about: the host knows, the others work it out the same way.
func _whom(z: Zombie) -> Player:
	if not Net.guest:
		return z.player()
	if not z.is_unaware():
		return Party.nearest(get_tree(), z.global_position)
	var best := _player
	for p in _manager.people:
		if is_instance_valid(p) and ZombieAwareness.distance_for(z, p) < ZombieAwareness.distance_for(z, best):
			best = p
	return best


## A hand goes once around. The second press has to come while it is on the marked part.
func _draw_kill(c: Vector2) -> void:
	var t := _player.takedown
	var whole := t.beats[-1].y + 0.12
	draw_arc(c, 58.0, 0, TAU, 60, Color(0, 0, 0, 0.55), 11.0, true)
	draw_arc(c, 58.0, 0, TAU, 60, Color(HudDraw.BONE, 0.18), 3.0, true)
	for i in t.beats.size():
		var b := t.beats[i]
		var on := i == t.beat and t.time >= b.x
		var tone := Color(HudDraw.GREEN, 0.5) if i < t.beat else HudDraw.GREEN if on else HudDraw.AMBER
		draw_arc(c, 58.0, TAU * b.x / whole - PI * 0.5, TAU * b.y / whole - PI * 0.5, 20, tone, 9.0 if on else 6.0, true)
	if t.beat < t.beats.size():
		var hand := Vector2.from_angle(TAU * minf(t.time / whole, 1.0) - PI * 0.5)
		draw_line(c + hand * 48.0, c + hand * 69.0, HudDraw.BONE, 3.0, true)
		var now := t.time >= t.beats[t.beat].x
		HudDraw.key_cap(self, c - Vector2.ONE * (19.0 if now else 16.0), Controls.key_name(&"shove"), 38.0 if now else 32.0, HudDraw.BONE)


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
		HudDraw.text(self, c + Vector2(0, 138), "or %s to stab it" % Controls.key_name(&"fire"), 17, Color(HudDraw.BONE, 1.0 if s.can_stab() else 0.3), 0, HudDraw.BODY)
