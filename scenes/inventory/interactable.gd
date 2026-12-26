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
## Set when the box surrounds something solid, like a truck: what lies inside the box then doesn't
## count as being in the way.
var around_solid := false
## Goes before whatever else is in reach.
var first := false
## Only when the player really looks at it, for things one stands on.
var exact := false
## More things to do here, on other keys. Each has action, prompt, hold, run and repeat.
var extras: Array[Dictionary] = []


func _init() -> void:
	collision_layer = Layers.INTERACTABLE
	collision_mask = 0
	monitoring = false


## `run` is called with the Player. With `repeat`, holding the key keeps going.
func add_option(action: StringName, text: String, hold: float, run: Callable, repeat := false) -> void:
	extras.append({"action": action, "prompt": text, "hold": hold, "run": run, "repeat": repeat})


## Everything the player can do, the Interact key first.
func options() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	if prompt != "":
		all.append({"action": &"interact", "prompt": prompt, "hold": hold_time, "run": interacted.emit, "repeat": false})
	all.append_array(extras)
	return all


## True for a world position within the box.
func contains(at: Vector3) -> bool:
	for c in get_children():
		if c is CollisionShape3D and c.shape is BoxShape3D:
			return AABB(c.shape.size * -0.5, c.shape.size).has_point(c.global_transform.affine_inverse() * at)
	return false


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
