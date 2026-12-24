## A four-legged animal put together from its sculpted pieces, and how it carries itself.
class_name Critter
extends Node3D

const LOOK := preload("res://assets/materials/prop.tres")

## Swing of the legs, radians, and steps per metre. Set by the kind of animal.
var stride := 0.7
var cadence := 5.0
## Where the head is held: x = up and down, y = to the sides.
var head_turn := Vector2.ZERO
var wag := 0.0

var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _stand := 0.0                    # height of the hips above the ground
var _phase := randf() * TAU
var _time := randf() * 20.0
var _gait := 0.0
var _laid := 0.0


## `parts`: body, head, leg and tail mesh names (tail may be ""), `joints`: head, front leg, hind leg, tail.
func assemble(parts: Array[String], joints: Array[Vector3], tint: Color, far: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stand = joints[1].y
	_body = Node3D.new()
	add_child(_body)
	_piece(parts[0], _body, Vector3.ZERO, tint, far)
	_head = _piece(parts[1], _body, joints[0], tint, far)
	for i in 4:
		var at := joints[1] if i < 2 else joints[2]
		_legs.append(_piece(parts[2], _body, Vector3(at.x * (1.0 if i % 2 else -1.0), at.y, at.z), tint, far))
	if parts[3] != "":
		_tail = _piece(parts[3], _body, joints[3], tint, far)


func _piece(id: String, parent: Node3D, at: Vector3, tint: Color, far: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/models/%s.res" % id)
	mi.material_override = LOOK
	mi.set_instance_shader_parameter("tint", tint)
	mi.visibility_range_end = far
	mi.position = at
	parent.add_child(mi)
	return mi


## `speed` in metres per second; `lying` 0..1 folds the legs under the body.
func carry(delta: float, speed: float, lying := 0.0) -> void:
	_time += delta
	_phase += speed * cadence * delta
	_gait = lerpf(_gait, clampf(speed / 3.0, 0.0, 1.0), minf(delta * 8.0, 1.0))
	_laid = lerpf(_laid, lying, minf(delta * 3.0, 1.0))
	var gallop := smoothstep(0.55, 1.0, _gait)
	for i in 4:
		# Walking moves the diagonal pairs together; running moves front and hind pairs.
		var walk := PI * float((i % 2) ^ (i / 2))
		var run := (PI * 0.8 if i > 1 else 0.0) + (i % 2) * 0.5
		var swing := sin(_phase + lerpf(walk, run, gallop)) * stride * _gait
		_legs[i].rotation.x = lerpf(swing, 1.45 if i < 2 else -1.45, _laid)
	var breath := sin(_time * 2.4) * 0.006
	_body.position.y = -_stand * 0.62 * _laid + breath + absf(sin(_phase)) * 0.05 * _gait * _stand * 1.8
	_body.rotation.x = sin(_phase + 0.7) * 0.09 * gallop
	_head.rotation = Vector3(lerpf(_head.rotation.x, head_turn.x - _body.rotation.x, minf(delta * 5.0, 1.0)), lerpf(_head.rotation.y, head_turn.y, minf(delta * 4.0, 1.0)), 0)
	if _tail:
		_tail.rotation = Vector3(-0.35 + 0.5 * _laid, sin(_time * 14.0) * 0.55 * wag, 0)
