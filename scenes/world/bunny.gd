## A cafe rabbit. Sits, looks about, hops to a free spot, and gives way when somebody gets close.
## It never leaves the room it was put in.
class_name Bunny
extends Node3D

const MODELS: Array[ArrayMesh] = [preload("res://assets/models/bunny.res"), preload("res://assets/models/bunny_lop.res")]
const MATERIAL := preload("res://assets/materials/prop.tres")
const FURS: Array[Color] = [Color(0.95, 0.93, 0.9), Color(0.42, 0.27, 0.17), Color(0.3, 0.29, 0.28), Color(0.78, 0.58, 0.38), Color(0.1, 0.095, 0.09), Color(0.6, 0.58, 0.56)]
const HOP := 0.38              ## metres
const HOP_TIME := 0.34
const SHY := 1.3               ## moves aside when the player is this close
const FAR := 45.0              ## beyond this nobody sees them move

## The room, in the parent's space. Hops never end outside.
var room := Rect2()
var player: Player

var _mesh := MeshInstance3D.new()
var _rest := 0.0
var _hop := -1.0                 # seconds into the current hop, below 0 = sitting
var _hops_left := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _time := randf() * 20.0


static func create(index: int, p_room: Rect2) -> Bunny:
	var b := Bunny.new()
	b.room = p_room
	b._mesh.mesh = MODELS[index % MODELS.size()]
	b._mesh.material_override = MATERIAL
	b._mesh.set_instance_shader_parameter("tint", FURS[(index * 5 + 1) % FURS.size()])
	b._mesh.visibility_range_end = FAR
	b.add_child(b._mesh)
	b.scale = Vector3.ONE * randf_range(0.95, 1.3)
	b._rest = randf() * 4.0
	return b


func _physics_process(delta: float) -> void:
	if player == null or global_position.distance_to(player.global_position) > FAR:
		return
	_time += delta
	if _hop >= 0.0:
		_move(delta)
		return
	# Sitting: breathing, and a twitch now and then.
	_mesh.rotation.x = lerpf(_mesh.rotation.x, maxf(0.0, sin(_time * 0.7) - 0.8) * 0.9, 0.1)
	_mesh.scale.y = 1.0 + sin(_time * 5.0) * 0.012
	_rest -= delta
	var away := global_position - player.global_position
	away.y = 0.0
	if away.length() < SHY and _rest < 5.0:
		_rest = 9.0                   # looks for a way out once, then puts up with it
		_hops_left = 3
		_turn_to(away)
	elif _rest <= 0.0:
		_hops_left = randi_range(1, 4)
		_rest = randf_range(1.5, 7.0)
		_turn_to(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
	if _hops_left > 0:
		_hops_left -= 1
		_start_hop()


func _turn_to(dir: Vector3) -> void:
	if dir.length() > 0.01:
		global_rotation.y = atan2(-dir.x, -dir.z)


## Tries straight ahead first, then further and further to the sides.
func _start_hop() -> void:
	for turn: float in [0.0, 0.6, -0.6, 1.3, -1.3, 2.4]:
		var to := position + (Basis(Vector3.UP, rotation.y + turn) * Vector3.FORWARD) * HOP
		if room.has_point(Vector2(to.x, to.z)) and _is_free(to):
			rotation.y += turn
			_from = position
			_to = to
			_hop = 0.0
			return
	_hops_left = 0


func _move(delta: float) -> void:
	_hop += delta
	var u := minf(_hop / HOP_TIME, 1.0)
	position = _from.lerp(_to, u) + Vector3.UP * sin(u * PI) * 0.12
	_mesh.rotation.x = cos(u * PI) * 0.35
	_mesh.scale.y = 1.0 + sin(u * PI) * 0.08
	if u >= 1.0:
		position = _to
		_hop = -1.0 if _hops_left == 0 else _hop
		if _hops_left > 0:
			_hops_left -= 1
			_start_hop()
			if _hops_left == 0 and position == _to:
				_hop = -1.0


## No table leg, counter or wall on the way.
func _is_free(to: Vector3) -> bool:
	var up := Vector3.UP * 0.14
	var a := global_position + up
	var b: Vector3 = (get_parent() as Node3D).global_transform * to + up
	var ray := PhysicsRayQueryParameters3D.create(a, b + (b - a).normalized() * 0.2, Layers.WORLD | Layers.STRUCTURE)
	ray.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
