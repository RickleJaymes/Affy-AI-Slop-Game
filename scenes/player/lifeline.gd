## What becomes of the player when friends are around: down first, and a friend can help them up. If
## nobody does in time they are out until the morning and look over somebody's shoulder.
class_name Lifeline
extends Node

signal changed

const BLEED := 45.0                  ## seconds friends have
const HELP := 3.0                    ## seconds it takes them
const HELPED := 0.4                  ## share of the health to go on with
const MORNING := 0.6
const SHARED := 30.0                 ## food and water to go on with after a night out
const HELP_XP := 30
const SAFE := 2.5                    ## seconds after getting up in which nothing hurts

var player: Player
var left := 0.0                      ## seconds until it is too late

var _down := false
var _safe := 0.0


func _ready() -> void:
	name = "Lifeline"
	Events.day_started.connect(func(_day: int) -> void: _back_by_morning())
	Events.wave_cleared.connect(func(_wave: int) -> void: _back_by_morning())


func is_down() -> bool:
	return _down


## Too late for a bandage.
func is_out() -> bool:
	return _down and left <= 0.0


func fall() -> void:
	_down = true
	left = BLEED
	player.model.die()
	player.menu_open = false
	Events.notice.emit("You are down. A friend can help you up", Events.NOTICE_WARN)
	changed.emit()


func rise(share: float) -> void:
	if not _down or not GameState.running:
		return
	_down = false
	left = 0.0
	player.model.stand_up()
	player.camera_rig.watch(null)
	player.health.health = player.health.max_health * share
	player.health.health_changed.emit(player.health.health, player.health.max_health)
	player.health.invulnerable = true
	_safe = SAFE
	changed.emit()


## Whoever was out comes back next to somebody who made it.
func _back_by_morning() -> void:
	if not _down:
		return
	var friend: Player = null
	for p in Party.all(get_tree()):
		if p != player and not p.health.is_dead():
			friend = p
	if friend == null:
		return
	player.global_position = NetCrew.beside(friend)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.wounds.bandage()              # the others have seen to that, and shared what they had
	player.needs.add_food(maxf(SHARED - player.needs.food, 0.0))
	player.needs.add_water(maxf(SHARED - player.needs.water, 0.0))
	rise(MORNING)
	Events.notice.emit("You made it back to the others", Events.NOTICE_ITEM)


func _physics_process(delta: float) -> void:
	if _safe > 0.0:
		_safe -= delta
		if _safe <= 0.0:
			player.health.invulnerable = false
	if not _down:
		return
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			Events.notice.emit("Out until the night is over", Events.NOTICE_WARN)
			changed.emit()
	if left <= 0.0:
		var friend := Party.nearest(get_tree(), player.global_position)
		player.camera_rig.watch(friend if friend != player else null)
