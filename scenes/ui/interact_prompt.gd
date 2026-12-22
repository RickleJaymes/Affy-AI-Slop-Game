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
	elif _player.builder.is_active():
		var b := _player.builder
		text = "%s\n[%s] Place   [%s] Rotate   [%s] Cancel" % [b.structure_name() if b.problem == "" else b.problem,
				Controls.key_name(&"fire"), Controls.key_name(&"rotate_build"), Controls.key_name(&"aim")]
	elif is_instance_valid(target):
		var lines: Array[String] = []
		for o in target.options():
			lines.append("[%s%s]  %s" % ["Hold " if o.hold > 0.0 else "", Controls.key_name(o.action), o.prompt])
		text = "\n".join(lines)
	else:
		text = ""
