## One very big one with several lives' worth of health and something worth having on it.
extends Job

const TANK := preload("res://resources/zombies/tank.tres")

var _target: Zombie


func _init() -> void:
	id = &"hunt"
	title = "Big game"
	hint = "Bring down the giant"
	xp = 200
	reward = {&"medkit": 2, &"rifle_ammo": 140}


func _begin() -> bool:
	var place := _pick_place("job_nest", true)
	if place == null:
		return false
	_target = manager.spawn(TANK, place.global_position, false, 1.8 + 0.15 * GameState.wave)
	if _target == null:
		return false
	_target.pinned = true
	_target.died.connect(func(_z: Zombie) -> void: finish(), CONNECT_ONE_SHOT)
	_spawn_zombies(4, place.global_position, 6.0)
	_point("GIANT", place.global_position)
	return true


func _physics_process(_delta: float) -> void:
	if not is_done and not remote:
		way.position = _target.global_position + Vector3.UP * 2.6


func progress() -> String:
	return "%d%%" % ceili(fraction() * 100.0)


func fraction() -> float:
	return clampf(_target.health.health / _target.health.max_health, 0.0, 1.0) if _target else 0.0
