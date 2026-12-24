## Second Plate: killing makes TDOG hungry, and there is always another plate. Every so many kills
## he eats on his feet: health, breath and a full magazine.
extends RoleHabit

const SOUND := preload("res://assets/audio/generated/use_eat.wav")
const KILLS := 10.0
const HEAL := 25.0
const SHOWN := 1.6

var _kills := 0.0
var _served := 0.0
var _player: Player


func start(player: Player) -> void:
	_player = player
	Events.zombie_killed.connect(_on_kill)


func stop(_p: Player) -> void:
	Events.zombie_killed.disconnect(_on_kill)


func tick(_p: Player, delta: float) -> void:
	_served = maxf(_served - delta, 0.0)


func ratio() -> float:
	return 1.0 if _served > 0.0 else _kills / _needed()


func title() -> String:
	return "SECOND PLATE!"


func icon() -> StringName:
	return &"plate"


func shows_title() -> bool:
	return _served > 0.0


func _needed() -> float:
	return KILLS - _player.role.bonus(&"plate_count")


func _on_kill(_z: ZombieData, _headshot: bool, _pos: Vector3) -> void:
	if _player.health.is_dead() or Net.others_kill:
		return
	_kills += 1.0
	if _kills < _needed():
		return
	_kills = 0.0
	_served = SHOWN
	_player.health.heal(HEAL)
	_player.stats.restore(1000.0)
	_player.needs.add_food(5.0)
	_player.weapons.refund(999)
	AudioManager.play_2d(SOUND, -5.0, 0.05)
