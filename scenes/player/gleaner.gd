## Ammunition for a gun the player carries is picked up by walking over it (can be switched off).
## What they put down themselves stays there, so it can be left for a friend.
class_name Gleaner
extends Node

const EVERY := 6                       ## physics ticks between two looks at the ground
const REACH := 1.25
const ASK_AGAIN := 60                  ## ticks: with friends the host answers first

var _asked := {}                       # pickup's id -> tick from which it may be asked for again

@onready var _player := get_parent() as Player


func _physics_process(_delta: float) -> void:
	var tick := Engine.get_physics_frames()
	if tick % EVERY != 0 or not _player.has_control() or not Settings.get_value("walk_over_ammo"):
		return
	var kinds: Array[StringName] = []
	for p: Pickup in get_tree().get_nodes_in_group("pickup"):
		if p.stack.item.category != ItemData.Category.AMMO or p.put_down or p.is_queued_for_deletion() \
				or p.global_position.distance_squared_to(_player.global_position) > REACH * REACH:
			continue
		if kinds.is_empty():
			kinds = AmmoLuck.carried(_player.inventory)
		if p.stack.item.id not in kinds or tick < int(_asked.get(p.get_instance_id(), 0)) or _player.inventory.room_for(p.stack) <= 0:
			continue
		if _asked.size() > 50:
			_asked.clear()
		_asked[p.get_instance_id()] = tick + ASK_AGAIN
		p.hand_to(_player)
