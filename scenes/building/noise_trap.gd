## A line of cans across a gap. Whoever is dead and walks through it rattles it, and everybody alive hears where.
class_name NoiseTrap
extends Structure

const SOUND := preload("res://assets/audio/generated/item_drop.wav")
const PAUSE := 4.0

var _area := Area3D.new()
var _wait := 0.0


func _ready() -> void:
	super()
	collision_layer = Layers.TRAP
	_area.collision_layer = 0
	_area.collision_mask = Layers.ZOMBIE
	_area.monitorable = false
	var cs := CollisionShape3D.new()
	cs.shape = _shape.shape
	cs.position = _shape.position
	_area.add_child(cs)
	add_child(_area)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _area.has_overlapping_bodies():
		return
	_wait = PAUSE
	model.shake()
	for i in 4:
		get_tree().create_timer(i * 0.13).timeout.connect(func() -> void:
			if is_inside_tree():
				AudioManager.play_3d(SOUND, global_position, 2.0, 0.25, 14.0, 70.0))
	Events.notice.emit("Something walked into your can line", Events.NOTICE_WARN)
	Pointer.show_mark(Party.me(get_tree()), Net.my_id(), global_position + Vector3.UP * 0.6, "movement")
	if not Net.guest:
		health.take_damage(DamageInfo.create(4.0, DamageInfo.Type.ENVIRONMENT, global_position, Vector3.DOWN, null))


func _on_damaged(_info: DamageInfo) -> void:
	pass
