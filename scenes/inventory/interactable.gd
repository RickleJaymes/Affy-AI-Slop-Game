## Something the player can focus and use with the Interact key. Add as a child of a container,
## pickup, door... and listen to `interacted`. Needs a CollisionShape3D child.
class_name Interactable
extends Area3D

signal interacted(player: Player)
signal focus_changed(focused: bool)

@export var prompt := "Use"
@export var hold_time := 0.0        ## 0 = instant
## Solid body this belongs to, ignored when checking for walls in between.
var body: CollisionObject3D


func _init() -> void:
	collision_layer = Layers.INTERACTABLE
	collision_mask = 0
	monitoring = false


## Convenience for objects built in code.
static func create(size: Vector3, center: Vector3, p_prompt: String, p_body: CollisionObject3D = null) -> Interactable:
	var it := Interactable.new()
	it.prompt = p_prompt
	it.body = p_body
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	it.position = center
	it.add_child(cs)
	return it
