## Ctrl+Z: Lapper takes back the last five seconds. He is where he was, as well as he was, with the
## rounds he had, and what stood around him when he left gets the error message.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/undo.wav")
const SECONDS := 5.0
const EVERY := 0.1
const TEAM_REACH := 9.0
const TEAM_HEAL := 40.0          ## friends near either end get something out of it

var _past: Array[Dictionary] = []
var _wait := 0.0


func watch(player: Player, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	if player.vehicle or player.health.is_dead():
		_past.clear()
		return
	if not _past.is_empty() and player.global_position.distance_to(_past[-1].at) > 6.0:
		_past.clear()                       # loaded, or carried somewhere
	_past.append({"at": player.global_position, "health": player.health.health, "stamina": player.stats.stamina,
			"gun": player.weapons.current, "rounds": player.weapons.get_mag() if player.weapons.current else 0, "wounds": player.wounds.save_state(), "floor": player.is_on_floor()})
	if _past.size() > roundi(SECONDS / EVERY):
		_past.pop_front()


func start(player: Player, skill: SkillData) -> bool:
	var left := player.global_position
	if Net.ghost:
		_team(player, left)
		_show(player, skill, left)
		return true
	if player.vehicle or _past.size() < 5:
		Events.notice.emit("Nothing to undo", Events.NOTICE_WARN)
		return false
	var first := 0
	while first < _past.size() - 1 and not _past[first].floor:
		first += 1
	var then := _past[first]
	Blast.hurt(player, left + Vector3.UP * 0.4, player.role.reach(skill), player.role.power(skill), 8.0, 0.5)
	_show(player, skill, left)
	for i in range(first, _past.size() - 1, 2):
		Fx.streak(_past[i].at + Vector3.UP, _past[mini(i + 2, _past.size() - 1)].at + Vector3.UP, player.role.data.color, 0.5)
	var best := 0.0
	for p in _past:
		best = maxf(best, p.health)
	player.health.heal(maxf(best - player.health.health, 0.0))
	player.stats.restore(maxf(then.stamina - player.stats.stamina, 0.0))
	if then.gun and then.gun == player.weapons.current:
		player.weapons.refund(maxi(then.rounds - player.weapons.get_mag(), 0))
	player.wounds.load_state(then.wounds)
	player.velocity = Vector3.ZERO
	player.global_position = then.at
	player.reset_physics_interpolation()
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, 1.6, player.role.data.color * 0.4, 0.5)
	_past.clear()
	return true


func _show(player: Player, skill: SkillData, at: Vector3) -> void:
	SkillFx.ring(player.get_parent(), at + Vector3.UP * 0.12, player.role.reach(skill), player.role.data.color * 0.35, 0.5)
	SkillFx.flash(player.get_parent(), at + Vector3.UP, player.role.data.color, 0.8, 5.0, 0.3)
	AudioManager.play_3d(SOUND, at, 0.0, 0.02, 10.0, 60.0)


## A leader takes everybody back with him, more or less.
func _team(lead: Player, at: Vector3) -> void:
	var me := Party.me(lead.get_tree())
	if me and me.global_position.distance_to(at) < TEAM_REACH and not me.health.is_dead():
		var before := Net.ghost
		Net.ghost = false
		me.health.heal(TEAM_HEAL)
		Net.ghost = before
