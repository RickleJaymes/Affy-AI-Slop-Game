## "Look there": puts a marker where the player looks. Friends get it too, in the colour of whoever
## pointed; everybody has one at a time, and it fades by itself.
class_name Pointer
extends Node

signal pointed(at: Vector3, what: String)

const REACH := 160.0
const LASTS := 14.0
const REST := 0.6
const SOUND := preload("res://assets/audio/generated/marker.wav")

static var _marks := {}                # who -> Waypoint

var _rest := 0.0

@onready var _player := get_parent() as Player


func _process(delta: float) -> void:
	_rest -= delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("point") and _player.can_look() and _rest <= 0.0:
		_rest = REST
		point()


func point() -> void:
	var aim := _player.camera_rig.get_aim_ray()
	var q := PhysicsRayQueryParameters3D.create(aim.origin, aim.origin + aim.direction * REACH, Layers.WORLD | Layers.STRUCTURE | Layers.ZOMBIE, [_player.get_rid()])
	if _player.vehicle:
		q.exclude = [_player.get_rid(), _player.vehicle.get_rid()]
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var at: Vector3 = hit.position
	var what := _name_of(hit.collider, at)
	show_mark(_player, 0, at, what)
	pointed.emit(at, what)


func _name_of(thing: Object, at: Vector3) -> String:
	if thing is Zombie:
		return thing.data.display_name if thing.data.elite or thing.data.boss else "Zombies"
	if thing is LootContainer:
		return thing.data.display_name
	if thing is Vehicle:
		return thing.data.display_name
	for p: Pickup in get_tree().get_nodes_in_group("pickup"):
		if p.global_position.distance_to(at) < 0.8:
			return p.stack.item.display_name
	return ""


## `who`: the friend's number, 0 = the player at this computer.
static func show_mark(near: Player, who: int, at: Vector3, what: String) -> void:
	if is_instance_valid(_marks.get(who)):
		_marks[who].queue_free()
	var label := what if who == 0 else Net.name_of(who) + (": " + what if what != "" else "")
	var mark := Waypoint.create(near.get_parent(), label if label != "" else "Marker", HudDraw.BONE if who == 0 else Net.color_of(who), at + Vector3.UP * 0.4)
	_marks[who] = mark
	mark.get_tree().create_timer(LASTS, false).timeout.connect(mark.queue_free)
	AudioManager.play_2d(SOUND, -8.0, 0.05)
