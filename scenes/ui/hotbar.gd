## Quick-use bar at the bottom of the HUD. Shows the first slots of the player's inventory.
extends HBoxContainer

var _player: Player


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
		for i in _player.inventory.hotbar_size:
			var slot := ItemSlot.new()
			slot.interactive = false
			add_child(slot.setup(_player.inventory, i, 54.0, StringName("hotbar_%d" % (i + 1))))
	for slot: ItemSlot in get_children():
		slot.highlighted = slot.index == _player.weapons.active_slot


func _ready() -> void:
	# Loaded rounds change without the inventory changing.
	Events.ammo_changed.connect(func(_mag: int, _reserve: int) -> void:
		for slot: ItemSlot in get_children():
			slot.queue_redraw())
