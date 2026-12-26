## Finds the interactable the player is looking at and handles press / hold to use it.
class_name Interactor
extends Node

@export var reach := 2.3
@export var min_facing := 0.72       ## how close to the view direction a target must be (dot product)

const EXACT := 0.95

var focused: Interactable
var _hold := 0.0
var _hold_needed := 0.0
var _pressed: StringName = &""      # action being held
var _wait_release := false    # a key press that closed a menu must not also interact
var _query := PhysicsShapeQueryParameters3D.new()

@onready var _player := get_parent() as Player


func _ready() -> void:
	var sphere := SphereShape3D.new()
	sphere.radius = reach
	_query.shape = sphere
	_query.collision_mask = Layers.INTERACTABLE
	_query.collide_with_areas = true
	_query.collide_with_bodies = false


func _physics_process(delta: float) -> void:
	var target := _find_target() if _player.has_control() and _player.takedown.target == null and not _player.item_use.is_active() \
			and not _player.builder.is_active() else null
	if target != focused:
		if is_instance_valid(focused):
			focused.focus_changed.emit(false)
		focused = target
		_pressed = &""
		if focused:
			focused.focus_changed.emit(true)
	if not _player.has_control():
		_wait_release = true
	elif not Input.is_action_pressed("interact"):
		_wait_release = false
	_update_press(delta)


## 0..1 while holding a key, -1 otherwise.
func hold_progress() -> float:
	return clampf(_hold / _hold_needed, 0.0, 1.0) if _pressed != &"" and _hold_needed > 0.0 else -1.0


## True if what the player looks at can be used that way.
func offers(action: StringName) -> bool:
	return is_instance_valid(focused) and focused.options().any(func(o: Variant) -> bool: return o.action == action)


## Options are looked up by key every frame because prompts change while a key is held.
func _update_press(delta: float) -> void:
	if focused == null:
		_pressed = &""
		return
	var options := focused.options()
	if _pressed != &"" and not Input.is_action_pressed(_pressed):
		_pressed = &""
	if _pressed == &"":
		for o in options:
			if o.action == &"dismantle" and _player.is_aiming:
				continue             # the same key swaps shoulders then
			if Input.is_action_just_pressed(o.action) and not (o.action == &"interact" and _wait_release):
				_pressed = o.action
				_hold = 0.0
	for o in options:
		if o.action != _pressed:
			continue
		_hold += delta
		_hold_needed = o.hold / _player.role.mult(&"interact_speed")
		if _hold >= _hold_needed:
			_hold = 0.0
			if not o.repeat:
				_pressed = &""   # one press, one use
			o.run.call(_player)
		return
	_pressed = &""   # the option went away


func _find_target() -> Interactable:
	var space := _player.get_world_3d().direct_space_state
	var eye := _player.get_shoulder_position()
	_query.transform = Transform3D(Basis.IDENTITY, _player.global_position + Vector3.UP * 0.9)
	var aim := _player.camera_rig.get_aim_ray()
	var best: Interactable = null
	var best_score := -INF
	for hit in space.intersect_shape(_query, 24):
		var it := hit.collider as Interactable
		if it == null:
			continue
		var facing: float = (it.global_position - aim.origin).normalized().dot(aim.direction)
		if facing < EXACT if it.exact else maxf(facing, _body_facing(it, eye, aim.direction)) < min_facing:
			continue
		var score := facing - it.global_position.distance_to(_player.global_position) * 0.05 + (1.0 if it.first else 0.0)
		if score > best_score and not _is_blocked(space, eye, it):
			best = it
			best_score = score
	return best


## The camera hangs to the side, so the crosshair can hardly be put on things right in front of the player.
## Standing face to face with them is enough, however low they are.
func _body_facing(it: Interactable, eye: Vector3, view: Vector3) -> float:
	const FLAT := Vector3(1, 0, 1)
	return ((it.global_position - eye) * FLAT).normalized().dot((view * FLAT).normalized())


func _is_blocked(space: PhysicsDirectSpaceState3D, eye: Vector3, it: Interactable) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eye, it.global_position, Layers.WORLD | Layers.STRUCTURE)
	if it.body:
		ray.exclude = [it.body.get_rid()]
	var hit := space.intersect_ray(ray)
	return not hit.is_empty() and not (it.around_solid and it.contains(hit.position))
