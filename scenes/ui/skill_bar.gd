## Next to the quick bar: the two skills with their keys and cooldowns, and above the bar
## the level with progress towards the next one, with the rage meter over it for those who have one.
extends Control

const SLOT := 62.0

var _player: Player
var _ready_glow: Array[float] = [0.0, 0.0]
var _was_ready: Array[bool] = [true, true]
var _shown_xp := 0.0


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var role := _player.role
	visible = role.data != null
	if not visible:
		return
	_shown_xp = lerpf(_shown_xp, _xp_ratio(role), 1.0 - exp(-6.0 * delta))
	for i in PlayerRole.SLOTS:
		var is_ready := role.cooldown_left(i) <= 0.0
		if is_ready and not _was_ready[i]:
			_ready_glow[i] = 1.0
		_was_ready[i] = is_ready
		_ready_glow[i] = move_toward(_ready_glow[i], 0.0, delta * 1.2)
	queue_redraw()


func _xp_ratio(role: PlayerRole) -> float:
	return 1.0 if role.level >= PlayerRole.MAX_LEVEL else float(role.xp) / role.xp_needed()


func _draw() -> void:
	if _player == null or _player.role.data == null:
		return
	var role := _player.role
	_draw_level(role)
	if role.habit:
		_draw_habit(role)
	for i in PlayerRole.SLOTS:
		_draw_skill(role, i, Rect2(500.0 + i * (SLOT + 12.0), 20, SLOT, SLOT))


func _draw_level(role: PlayerRole) -> void:
	var color := role.data.color
	var w := HudDraw.text(self, Vector2(4, 10), "%s  %d" % [role.data.display_name.to_upper(), role.level], 15, color)
	var bar := Rect2(16 + w, 3, 456 - w, 5)
	if role.points > 0:
		# Unspent perk: the bar makes room for a hint that keeps pulsing.
		var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.006)
		var hint := "PICK A PERK"
		var hint_w := HudDraw.HEAD.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 32
		bar.size.x -= hint_w + 8
		HudDraw.key_cap(self, Vector2(bar.end.x + 10, -6), Controls.key_name(&"skills"), 20, Color(color, pulse))
		HudDraw.text(self, Vector2(bar.end.x + 38, 10), hint, 15, Color(color, pulse))
	draw_rect(bar, Color(0, 0, 0, 0.55))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown_xp, bar.size.y)), Color(color, 0.9))


## Rage fills up quietly, then shakes and burns down; other habits use the same bar.
func _draw_habit(role: PlayerRole) -> void:
	var habit := role.habit
	var hot := habit.active()
	var red := habit.color()
	var shake := Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)) if habit.shakes() else Vector2.ZERO
	var at := Vector2(4, -26) + shake
	HudDraw.glyph(self, Rect2(at, Vector2(24, 24)), habit.icon(), red if hot else HudDraw.BONE.lerp(red, habit.ratio()))
	HudDraw.bar(self, Rect2(at + Vector2(32, 9), Vector2(200, 9)), habit.ratio(), red.lightened(0.15) if hot else HudDraw.AMBER.lerp(red, habit.ratio()), 0.0, 10, 4.0)
	if habit.shows_title():
		HudDraw.text(self, at + Vector2(246, 19), habit.title(), 18, red)


func _draw_skill(role: PlayerRole, i: int, r: Rect2) -> void:
	var skill := role.skill_in(i)
	var color := role.data.color
	var left := role.cooldown_left(i)
	var active := role.active_ratio(i)
	var usable := left <= 0.0
	HudDraw.plate(self, r, Color(color, 0.22) if usable or active > 0.0 else HudDraw.PLATE, 9)
	if not usable and active <= 0.0:
		# Fills up from below while recovering
		var done := 1.0 - left / role.rest(skill)
		draw_rect(Rect2(r.position.x + 1, r.end.y - r.size.y * done, r.size.x - 2, r.size.y * done - 1), Color(color, 0.1))
	HudDraw.glyph(self, r.grow(-13), skill.icon, color if usable or active > 0.0 else Color(HudDraw.BONE, 0.3))
	if active > 0.0:
		var c := r.get_center()
		HudDraw.ring(self, c, SLOT * 0.5 - 4, active, color, 3.5)
	elif not usable:
		HudDraw.text(self, r.get_center() + Vector2(0, 9), str(ceili(left)), 26, HudDraw.BONE, 0)
	if _ready_glow[i] > 0.0:
		draw_rect(r.grow(5.0 * (1.0 - _ready_glow[i])), Color(color, _ready_glow[i]), false, 2.0)
	HudDraw.key_cap(self, Vector2(r.position.x - 5, r.position.y - 7), Controls.key_name("skill_%d" % (i + 1)), 21, HudDraw.BONE if usable else HudDraw.MUTED)
