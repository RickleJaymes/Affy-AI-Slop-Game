## A few deer at the edge of the woods. They graze, listen, and are gone in three jumps; later they
## stand somewhere else. After dark they don't run any more. They only look.
class_name DeerHerd
extends Node3D

const HERDS := 2
const COUNT := 3
const SHY := 21.0
const SHY_AT_NIGHT := 6.0
const FAR := 95.0
const SPEED := 10.5
const FLIGHT := 5.0

var fleeing := false

var _deer: Array[Critter] = []
var _spots: Array[Vector3] = []
var _way := Vector3.FORWARD
var _time := 0.0
var _gone := 0.0
var _graze: Array[float] = []
var _player: Player
var _clock: DayNight


func _ready() -> void:
	for i in COUNT:
		var d := Critter.new()
		d.stride = 0.75
		d.cadence = 2.1
		d.assemble(["deer_body", "deer_head", "deer_leg", ""], [Vector3(0, 1.42, -0.68), Vector3(0.085, 0.92, -0.36), Vector3(0.09, 0.92, 0.44), Vector3.ZERO], Color.WHITE.darkened(i * 0.12), FAR)
		d.scale = Vector3.ONE * [1.0, 0.86, 0.9][i]
		d.position = Vector3([0.0, 2.6, -2.2][i], 0, [0.0, 1.6, 2.9][i])
		d.rotation.y = i * 2.1 + position.x
		add_child(d)
		_deer.append(d)
		_spots.append(d.position)
		_graze.append(randf() * 6.0)
	Events.noise_emitted.connect(func(at: Vector3, radius: float, _source: Node) -> void:
		if at.distance_to(global_position) < minf(radius, 60.0) and _clock and _clock.darkness < 0.7:
			flee(at))


func flee(from: Vector3) -> void:
	if fleeing or _gone > 0.0:
		return
	fleeing = true
	_time = 0.0
	_way = global_position - from
	_way.y = 0.0
	_way = _way.normalized() if _way.length() > 0.1 else Vector3.FORWARD
	if global_position.length() > 120.0 and _way.dot(global_position.normalized()) < -0.2:
		_way = _way.rotated(Vector3.UP, PI * 0.5)        # not through the middle of town


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
		return
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			_return()
		return
	var away := _player.global_position.distance_to(global_position)
	if away > FAR and not fleeing:
		return
	_time += delta
	if fleeing:
		_run(delta)
		return
	var dark := _clock.darkness > 0.7
	for i in COUNT:
		var d := _deer[i]
		if dark:                          # all of them, all the time
			var to := _player.global_position - d.global_position
			d.rotation.y = rotate_toward(d.rotation.y, atan2(-to.x, -to.z) - rotation.y, delta * 0.8)
			d.head_turn = Vector2(-0.05, 0.0)
		else:
			_graze[i] -= delta
			if _graze[i] < -4.0:
				_graze[i] = randf_range(4.0, 9.0)
			d.head_turn = Vector2(-0.95 + sin(_time * 3.0 + i) * 0.06, 0.0) if _graze[i] > 0.0 else Vector2(0.1, sin(_time * 0.7 + i * 2.0) * 0.7)
		d.carry(delta, 0.0)
	if away < (SHY_AT_NIGHT if dark else SHY * (0.55 if _player.crouching else 1.0)):
		flee(_player.global_position)


func _run(delta: float) -> void:
	for i in COUNT:
		var d := _deer[i]
		var late := maxf(_time - i * 0.18, 0.0)
		var speed := minf(late * 9.0, SPEED + i * 0.4)
		var way := _way.rotated(Vector3.UP, (i - 1) * 0.16)
		d.rotation.y = rotate_toward(d.rotation.y, atan2(-way.x, -way.z) - rotation.y, delta * 7.0)
		d.global_position += way * speed * delta
		d.position.y = absf(sin(late * 6.4)) * 0.42 * clampf(late * 2.0, 0.0, 1.0)
		d.head_turn = Vector2(0.15, 0.0)
		d.carry(delta, speed)
	if _time > FLIGHT:
		fleeing = false
		visible = false
		_gone = randf_range(50.0, 100.0)


## Another clearing, where nobody sees them arrive and no other herd stands.
func _return() -> void:
	var places := get_tree().get_nodes_in_group("deer").filter(func(m: Node3D) -> bool:
		return m.global_position.distance_to(_player.global_position) > FAR \
				and not get_tree().get_nodes_in_group("herd").any(func(h: Node3D) -> bool: return h != self and h.global_position.distance_to(m.global_position) < 20.0))
	if places.is_empty():
		_gone = 15.0
		return
	global_position = (places.pick_random() as Node3D).global_position
	visible = true
	for i in COUNT:
		_deer[i].position = _spots[i]


func _enter_tree() -> void:
	add_to_group("herd")
