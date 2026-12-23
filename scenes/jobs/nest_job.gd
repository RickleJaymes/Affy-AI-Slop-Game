## A crowd has gathered somewhere. Break it up before it finds you.
extends Job

var _total := 0
var _left := {}              # Zombie -> true


func _init() -> void:
	id = &"nest"
	title = "Clear the nest"
	hint = "Kill every one of them"
	xp = 160
	reward = {&"rifle_ammo": 150, &"scrap": 16}


func _begin() -> bool:
	var place := _pick_place("job_nest", true)
	if place == null:
		return false
	for z in _spawn_zombies(12 + mini(GameState.wave * 2, 14), place.global_position, 9.0):
		_left[z] = true
		z.died.connect(_on_gone, CONNECT_ONE_SHOT)
	_total = _left.size()
	_point("NEST", place.global_position + Vector3.UP * 1.6)
	return _total > 0


func _on_gone(z: Zombie) -> void:
	_left.erase(z)
	if _left.is_empty():
		finish()


## Points at the survivors, who may have wandered off.
func _physics_process(_delta: float) -> void:
	if not _left.is_empty() and Engine.get_physics_frames() % 20 == 0:
		var z: Zombie = _left.keys()[0]
		way.position = z.global_position + Vector3.UP * 1.8


func progress() -> String:
	return "%d / %d" % [_total - _left.size(), _total]


func fraction() -> float:
	return 1.0 - float(_left.size()) / maxi(_total, 1)


func _exit_tree() -> void:
	for z: Zombie in _left:
		if is_instance_valid(z) and z.died.is_connected(_on_gone):
			z.died.disconnect(_on_gone)
