## Name and health of a boss across the top of the screen, while one is alive.
extends Control

var _boss: Zombie
var _shown := 0.0        # health bar that trails behind
var _alpha := 0.0


func _ready() -> void:
	Events.boss_appeared.connect(func(z: Zombie) -> void:
		_boss = z
		_shown = 0.0)


func _process(delta: float) -> void:
	var alive := is_instance_valid(_boss) and _boss.is_alive() and _boss.data.boss
	_alpha = move_toward(_alpha, 1.0 if alive else 0.0, delta * 1.5)
	if _boss and not alive and _alpha <= 0.0:
		_boss = null
	visible = _alpha > 0.0
	if visible:
		if alive:
			_shown = lerpf(_shown, _boss.health.health / _boss.health.max_health, 1.0 - exp(-5.0 * delta))
		else:
			_shown = move_toward(_shown, 0.0, delta)
		queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var tone := Color(HudDraw.RED, _alpha)
	HudDraw.text(self, Vector2(size.x * 0.5, 16), _boss.data.display_name.to_upper(), 20, Color(HudDraw.BONE, _alpha), 0)
	var bar := Rect2(0, 24, size.x, 12)
	draw_rect(bar.grow(3), Color(0, 0, 0, 0.55 * _alpha))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown, bar.size.y)), tone)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown, 4)), Color(1, 0.6, 0.5, 0.25 * _alpha))
	for i in range(1, 4):
		draw_rect(Rect2(bar.size.x * i / 4.0 - 1, 24, 2, 12), Color(0, 0, 0, 0.6 * _alpha))
