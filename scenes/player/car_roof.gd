## Standing on a car is no way out. The tin gives with every step, which can be heard, and when enough of them push
## against it the whole thing rocks until whoever is up there comes off. Every computer works that out for its own
## player; for friends it only shows the car.
class_name CarRoof
extends Node

const ENOUGH := 3                     ## so many rock it
const NEAR := 2.7                     ## metres from the feet of whoever is up there
const BUILDS := 0.14                  ## per second for the first who is enough, and half as much again for each other
const SETTLES := 0.35
const TILT := 0.085                   ## radians
const SWAYS := 5.2                    ## radians per second
const STEP_HEARD := 15.0              ## metres
const STILL_HEARD := 11.0
const LAND_HEARD := 19.0
const WALKING := 1.3                  ## seconds between two sounds
const STILL := 3.4
const CREAK := preload("res://assets/audio/generated/structure_hit_metal.wav")

static var _cars: Array[Node] = []   # everything that is drawn as a car, looked up once per town

var rocking := 0.0                    ## 0..1; at 1 the player falls off

var _car: MeshInstance3D
var _rest := Transform3D.IDENTITY
var _time := 0.0
var _heard := 0.0
var _was_on := false

@onready var _player := get_parent() as Player


func _physics_process(delta: float) -> void:
	if _player.on_vehicle != _was_on:
		_was_on = _player.on_vehicle
		_heard = WALKING
		if _was_on:
			_find_car()
			_sound(LAND_HEARD, -5.0)
	if not _was_on and rocking <= 0.0:
		return
	var pushing := _pushing() if _was_on and not _player.health.is_dead() else 0
	if pushing >= ENOUGH:
		rocking += BUILDS * (1.0 + 0.5 * (pushing - ENOUGH)) * delta
	else:
		rocking = maxf(rocking - SETTLES * delta, 0.0)
	_tilt(delta)
	if _player is Teammate:
		rocking = minf(rocking, 1.0)
		return
	if not _was_on:
		return
	_heard -= delta * (1.0 if _player.get_horizontal_speed() > 0.5 else WALKING / STILL)
	if _heard <= 0.0:
		_heard = WALKING
		_sound(STEP_HEARD if _player.get_horizontal_speed() > 0.5 else STILL_HEARD, -13.0 + 6.0 * rocking)
	if rocking > 0.05 and Engine.get_physics_frames() % 24 == 0:
		_player.camera_rig.jolt(0.35 * rocking)
	if rocking >= 1.0:
		rocking = 0.3
		_player.pull_down(_closest().global_position)
		_sound(LAND_HEARD, -2.0)


func _zombies() -> Array[Zombie]:
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	return manager.alive_zombies().filter(func(z: Zombie) -> bool:
		return not z.is_unaware() and _player.gap_to(z.global_position) < NEAR and _player.global_position.y - z.global_position.y > ZombiePerch.LOW) if manager else ([] as Array[Zombie])


func _pushing() -> int:
	return _zombies().size()


func _closest() -> Zombie:
	return _zombies().reduce(func(a: Zombie, b: Zombie) -> Zombie: return a if _player.gap_to(a.global_position) < _player.gap_to(b.global_position) else b)


func _sound(radius: float, volume_db: float) -> void:
	if _player is Teammate:
		return
	AudioManager.play_3d(CREAK, _player.global_position, volume_db, 0.25, 5.0, 40.0, 0.7)
	Events.noise_emitted.emit(_player.global_position, radius * _player.role.mult(&"noise"), _player)


# ---------------------------------------------------------------- what it looks like

func _find_car() -> void:
	_put_back()
	_car = null
	if _cars.is_empty() or not is_instance_valid(_cars[0]):
		_cars = get_tree().get_nodes_in_group("car_body")
	var best := 3.2
	for c: Variant in _cars:
		if is_instance_valid(c) and _player.gap_to(c.global_position) < best and absf(c.global_position.y - _player.global_position.y) < 2.6:
			best = _player.gap_to(c.global_position)
			_car = c
	if _car:
		_rest = _car.transform


func _tilt(delta: float) -> void:
	if not is_instance_valid(_car):
		return
	if rocking <= 0.0:
		_put_back()
		return
	_time += delta * SWAYS
	_car.transform = _rest * Transform3D(Basis(Vector3.BACK, sin(_time) * TILT * rocking), Vector3.ZERO)


func _put_back() -> void:
	if is_instance_valid(_car):
		_car.transform = _rest
	rocking = 0.0
	_time = 0.0


func _exit_tree() -> void:
	if is_instance_valid(_car):
		_car.transform = _rest
