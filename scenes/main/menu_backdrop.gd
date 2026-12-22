## What goes on behind the main menu: the town at dusk, a slow camera and a few of its residents.
class_name MenuBackdrop
extends Node3D

const HOUR := 19.05
const WALKERS := 7
const SHOT_TIME := 26.0
## Camera flights: from, to, looking at.
const SHOTS := [
	[Vector3(5.5, 2.1, 16.0), Vector3(2.8, 1.7, 9.0), Vector3(0, 2.4, -40)],
	[Vector3(-27.0, 2.6, 5.0), Vector3(-20.0, 2.0, 4.6), Vector3(20, 2.6, -3)],
	[Vector3(43.0, 1.5, 6.0), Vector3(37.0, 2.4, 7.0), Vector3(-10, 3.0, -4)],
]

var clock := DayNight.new()

var _camera := Camera3D.new()
var _shot := 0
var _time := 0.0
var _walkers: Array[ZombieModel] = []
var _speeds: Array[float] = []
var _black: ColorRect


func _enter_tree() -> void:
	clock.environment = Game.ENVIRONMENT
	clock.running = false
	add_child(clock)
	var town := (load(Game.TOWN) as PackedScene).instantiate()
	add_child(town)


func _ready() -> void:
	clock.set_time(1, HOUR)
	var weather := Weather.new()
	weather.clock = clock
	add_child(weather)
	_camera.fov = 58.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	_camera.make_current()
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0.012, 0.014, 0.017)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)
	if DisplayServer.get_name() != "headless":
		_add_walkers()
	_process(0.0)


func _add_walkers() -> void:
	var kinds: Array[ZombieData] = [preload("res://resources/zombies/walker.tres"), preload("res://resources/zombies/walker.tres"), preload("res://resources/zombies/runner.tres")]
	for i in WALKERS:
		var health := HealthComponent.new()
		var z := ZombieModel.new()
		add_child(z)
		z.add_child(health)
		z.build(health)
		z.setup(kinds[i % kinds.size()])
		z.set_hitboxes_active(false)
		z.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_walkers.append(z)
		_speeds.append(randf_range(0.35, 0.7))
	_scatter()


## Puts them on the street ahead of the camera, each heading its own way.
func _scatter() -> void:
	var from: Vector3 = SHOTS[_shot][1]
	var ahead: Vector3 = ((SHOTS[_shot][2] - from) * Vector3(1, 0, 1)).normalized()
	var side := ahead.cross(Vector3.UP)
	for z in _walkers:
		z.position = (from + ahead * randf_range(9.0, 30.0) + side * randf_range(0.0, 5.0)) * Vector3(1, 0, 1)
		z.rotation.y = atan2(ahead.x, ahead.z) + randf_range(-0.7, 0.7)


func _process(delta: float) -> void:
	_time += delta
	if _time >= SHOT_TIME:
		_time = 0.0
		_shot = (_shot + 1) % SHOTS.size()
		_scatter()
	var shot: Array = SHOTS[_shot]
	var u := _time / SHOT_TIME
	_camera.position = (shot[0] as Vector3).lerp(shot[1], u)
	_camera.look_at(shot[2] + Vector3(sin(_time * 0.21) * 1.2, sin(_time * 0.33) * 0.4, 0))
	_black.color.a = maxf(1.0 - _time / 1.6, 1.0 - (SHOT_TIME - _time) / 1.6)
	for i in _walkers.size():
		var z := _walkers[i]
		z.animate(delta, _speeds[i], 0.0)
		z.position -= z.basis.z * _speeds[i] * delta
