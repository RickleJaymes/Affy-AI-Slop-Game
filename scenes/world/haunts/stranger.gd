## At night somebody tall may stand under a street lamp down the road. Then the lamp goes out for a
## moment. Lamps also fail now and then just as the player walks below them.
class_name Stranger
extends Node3D

const OUT := preload("res://assets/audio/generated/lamp_out.wav")
const PATIENCE := 3.4           ## seconds of being looked at
const PERSONAL := 15.0          ## metres

var lamp: Node3D                ## the one they stand under, or null

var _body: MeshInstance3D
var _lights: StreetLights
var _clock: DayNight
var _player: Player
var _wait := 50.0
var _watched := 0.0
var _dark_wait := 30.0
var _tick := 0.0


func _ready() -> void:
	var k := MeshKit.new()
	var black := Color(0.012, 0.012, 0.014)
	for s: float in [-0.09, 0.09]:
		k.lathe([Vector2(0.05, 0.0), Vector2(0.05, 0.5), Vector2(0.075, 1.15)], MeshKit.place(Vector3(s, 0, 0)), black, 0.0, 0.95, 7)
		k.rod(Vector3(s * 2.2, 1.86, 0), Vector3(s * 2.7, 1.3, 0.02), 0.04, black, 0.0, 0.95, 6)
		k.rod(Vector3(s * 2.7, 1.3, 0.02), Vector3(s * 2.5, 0.72, -0.05), 0.03, black, 0.0, 0.95, 6)
	k.lathe([Vector2(0.17, 0.95), Vector2(0.13, 1.35), Vector2(0.2, 1.84), Vector2(0.05, 1.95)], Transform3D.IDENTITY, black, 0.0, 0.95, 10)
	k.lathe([Vector2(0.045, 1.93), Vector2(0.09, 2.04), Vector2(0.095, 2.14), Vector2(0.03, 2.26)], MeshKit.place(Vector3(0.02, 0, 0), Vector3(0, 0, 0.08)), Color(0.2, 0.19, 0.18), 0.0, 0.9, 10)
	_body = k.instance(self, Vector3.ZERO, 90.0)
	_body.visible = false


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_lights = get_tree().get_first_node_in_group("street_lights") as StreetLights
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
		return
	if lamp:
		_be_seen()
		return
	if _clock == null or _clock.darkness < 0.6 or not GameState.running:
		return
	_wait -= 0.2
	_dark_wait -= 0.2
	if _wait <= 0.0:
		_wait = 6.0
		var spot := _find_lamp()
		if spot:
			appear(spot)
	elif _dark_wait <= 0.0:
		var over := _lights.lamp_over(_player.global_position)
		if over:
			_dark_wait = randf_range(50.0, 130.0)
			_lights.black_out(over, randf_range(3.0, 7.0))
			AudioManager.play_3d(OUT, over.global_position, 0.0, 0.05, 8.0, 40.0)


func appear(at: Node3D) -> void:
	lamp = at
	_watched = 0.0
	global_position = Vector3(at.global_position.x, 0.02, at.global_position.z)
	var to := _player.global_position - global_position
	rotation.y = atan2(-to.x, -to.z)
	reset_physics_interpolation()
	_body.visible = true


func _be_seen() -> void:
	var distance := _player.global_position.distance_to(global_position)
	if _in_view(global_position, 0.75):
		_watched += 0.2
	if _watched < PATIENCE and distance > PERSONAL and distance < 90.0:
		return
	var here := lamp
	lamp = null
	_wait = randf_range(110.0, 240.0)
	_lights.black_out(here, 1.3)
	AudioManager.play_3d(OUT, here.global_position, 2.0, 0.05, 14.0, 90.0)
	await get_tree().create_timer(0.15, false).timeout
	if lamp == null:
		_body.visible = false


## A lamp that is on, down the road and in plain sight.
func _find_lamp() -> Node3D:
	var space := get_world_3d().direct_space_state
	for l in _lights.lit_lamps():
		var foot := Vector3(l.global_position.x, 1.5, l.global_position.z)
		var distance := foot.distance_to(_player.global_position)
		if distance < 26.0 or distance > 48.0 or not _in_view(foot, 0.8):
			continue
		var eyes := get_viewport().get_camera_3d().global_position
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, foot, Layers.WORLD)).is_empty():
			return l
	return null


func _in_view(at: Vector3, how_central: float) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and (at - cam.global_position).normalized().dot(-cam.global_basis.z) > how_central
