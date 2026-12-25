## A chest somebody built. What is put in stays in: it is no part of the town's loot, so nothing is ever
## added, taken or rolled again. Shared with friends like any other container (see NetLoot).
class_name ChestStructure
extends Structure

const DATA := preload("res://resources/containers/chest.tres")

var box := LootContainer.new()


func _ready() -> void:
	box.data = DATA
	box.home = self
	super()
	for part in model.get_children():
		part.queue_free()                  # the box brings its own body, with a lid that opens
	model.add_child(box)
	box.inventory.changed.connect(_update_options)
	_update_options()


func _update_options() -> void:
	super()
	if box.inventory == null:
		return
	_interactable.prompt = "Open the chest%s" % ("  ·  empty" if box.inventory.is_empty() else "")
	if not _interactable.interacted.is_connected(box.open_for):
		_interactable.interacted.connect(box.open_for)


## Only once nothing is in it any more.
func dismantle(player: Player) -> void:
	if not box.inventory.is_empty():
		Events.notice.emit("Empty the chest first", Events.NOTICE_WARN)
		return
	super(player)


## Broken open: everything in it lies on the ground, and stays there until somebody takes it.
func take_away() -> void:
	if not Net.guest:
		var i := 0
		for stack in box.inventory.slots:
			if stack:
				var at := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * (0.25 + 0.14 * sqrt(i))
				Net.loot.drop(stack, global_position + at + Vector3.UP * 0.2)
				i += 1
		box.inventory.clear()
	super()


func save_state() -> Dictionary:
	return super().merged({"items": box.inventory.save_state()})


func load_state(s: Dictionary, role: PlayerRole) -> void:
	super(s, role)
	box.inventory.load_state(s.items)
