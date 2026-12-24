## Rats at the bins. They scatter when somebody comes and drift back when it gets quiet.
class_name RatPack
extends Node3D

const MODEL := preload("res://assets/models/rat.res")
const LOOK := preload("res://assets/materials/prop.tres")
const SQUEAK := preload("res://assets/audio/generated/squeak.wav")
const COUNT := 4
const SHY := 4.2
const FAR := 26.0
const RUN := 4.2

var out := true                      ## at the food, not in hiding

var _rats := MultiMeshInstance3D.new()
var _at: Array[Vector3] = []
var _to: Array[Vector3] = []
var _wait: Array[float] = []
var _player: Player


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MODEL
	mm.instance_count = COUNT
	_rats.multimesh = mm
	_rats.material_override = LOOK
	_rats.visibility_range_end = FAR
	_rats.custom_aabb = AABB(Vector3(-4, -0.2, -4), Vector3(8, 1, 8))
	_rats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rats)
	for i in COUNT:
		_at.append(_place(i, true))
		_to.append(_at[i])
		_wait.append(randf() * 3.0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU), _at[i]))


## Food lies in front (+Z), the hole is behind.
func _place(i: int, at_food: bool) -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(0.1, 1.3)) if at_food else Vector3((i - 1.5) * 0.3, 0.0, -0.9)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var away := _player.global_position.distance_to(global_position)
	if away > FAR:
		return
	if out and away < SHY * (0.6 if _player.crouching else 1.0):
		out = false
		AudioManager.play_3d(SQUEAK, global_position, -8.0, 0.12, 2.5, 16.0)
		for i in COUNT:
			_to[i] = _place(i, false)
			_wait[i] = i * 0.07
	elif not out and away > SHY * 2.4:
		out = true
		for i in COUNT:
			_wait[i] = randf_range(0.5, 5.0)
	for i in COUNT:
		if _wait[i] > 0.0:
			_wait[i] -= delta
			continue
		var way := _to[i] - _at[i]
		if way.length() < 0.03:
			if out:
				_wait[i] = randf_range(0.3, 2.6)
				_to[i] = _place(i, true)
			continue
		_at[i] = _at[i].move_toward(_to[i], delta * (RUN if not out else 1.3))
		var heading := Basis.looking_at(way.normalized(), Vector3.UP)
		_rats.multimesh.set_instance_transform(i, Transform3D(heading, _at[i] + Vector3.UP * absf(sin(Time.get_ticks_msec() * 0.03 + i)) * 0.008))
