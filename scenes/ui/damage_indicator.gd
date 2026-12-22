## Red arcs around the crosshair that point at whatever just hurt the player.
extends Control

const HOLD := 1.3

var _player: Player
var _hits: Array[Dictionary] = []


func _ready() -> void:
	Events.player_damaged.connect(func(info: DamageInfo) -> void:
		if info.direction.length() > 0.1 and info.type == DamageInfo.Type.ZOMBIE:
			_hits.append({"from": -info.direction, "time": HOLD, "power": clampf(info.amount / 30.0, 0.4, 1.0)}))


func _process(delta: float) -> void:
	if _hits.is_empty():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
	for h in _hits:
		h.time -= delta
	_hits = _hits.filter(func(h: Dictionary) -> bool: return h.time > 0.0)
	queue_redraw()


func _draw() -> void:
	for h in _hits:
		var to := Vector2(h.from.x, h.from.z).rotated(_player.camera_rig.yaw)
		var a := to.angle()
		var fade: float = clampf(h.time / HOLD, 0.0, 1.0)
		var width: float = 0.26 + 0.2 * h.power
		for i in 3:
			draw_arc(size * 0.5, 150.0 + i * 5.0, a - width * (1.0 - i * 0.22), a + width * (1.0 - i * 0.22), 20, Color(HudDraw.RED, fade * (0.95 - i * 0.28)), 6.0, true)
