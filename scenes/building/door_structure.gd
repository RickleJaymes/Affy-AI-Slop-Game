## A door. Open doors let everyone through, zombies included.
class_name DoorStructure
extends Structure

const DOOR_SOUND := preload("res://assets/audio/generated/door.wav")

var is_open := false


func _ready() -> void:
	super()
	_interactable.interacted.connect(func(_p: Player) -> void: toggle())


func toggle() -> void:
	if is_open and _is_doorway_occupied():
		Events.notice.emit("Something is in the way", Events.NOTICE_WARN)
		return
	_set_open(not is_open)
	create_tween().tween_property(model.hinge, "rotation:y", -1.75 if is_open else 0.0, 0.3) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(DOOR_SOUND, global_position, -4.0, 0.06, 5.0, 30.0)
	Events.noise_emitted.emit(global_position, 6.0, self)
	_update_options()


func _set_open(open: bool) -> void:
	is_open = open
	# Open doors stay detectable (so nothing gets built inside them) but don't block.
	collision_layer = Layers.TRAP if is_open else Layers.STRUCTURE


func save_state() -> Dictionary:
	return super().merged({"open": is_open})


func load_state(s: Dictionary, role: PlayerClass) -> void:
	_set_open(s.open)
	model.hinge.rotation.y = -1.75 if is_open else 0.0
	super(s, role)


func _update_options() -> void:
	super()
	_interactable.prompt = "Close Door" if is_open else "Open Door"


func _is_doorway_occupied() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = _shape.global_transform
	q.collision_mask = Layers.PLAYER | Layers.ZOMBIE
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
