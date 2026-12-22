## Text under the crosshair: what Interact would do, or the item being used.
extends Label

var _player: Player


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var target := _player.interactor.focused
	if _player.item_use.is_active():
		text = _player.item_use.current_item().use_verb + "..."
	elif is_instance_valid(target):
		text = "[%s]  %s" % ["Hold E" if target.hold_time > 0.0 else "E", target.prompt]
	else:
		text = ""
