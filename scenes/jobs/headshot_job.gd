## Target practice, anywhere in town.
extends Job

const GOAL := 15

var _hits := 0


func _init() -> void:
	id = &"headshots"
	title = "Aim for the head"
	hint = "Kill %d with headshots" % GOAL
	xp = 110
	reward = {&"rifle_ammo": 40, &"pistol_ammo": 40}


func _begin() -> bool:
	Events.zombie_killed.connect(func(_data: ZombieData, headshot: bool, _at: Vector3) -> void:
		if headshot and not is_done:
			_hits += 1
			if _hits >= GOAL:
				finish())
	return true


func progress() -> String:
	return "%d / %d" % [_hits, GOAL]


func fraction() -> float:
	return float(_hits) / GOAL
