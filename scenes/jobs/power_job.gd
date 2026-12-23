## Mend the substation and every street lamp in town works again.
extends Job

const SCRAP := 8


func _init() -> void:
	id = &"power"
	title = "Lights on"
	hint = "Repair the substation  ·  %d scrap" % SCRAP
	xp = 200
	reward = {&"rifle_ammo": 90}
	once = true


func _begin() -> bool:
	var place := get_tree().get_first_node_in_group("job_power") as Node3D
	if place == null:
		return false
	var it := Interactable.create(Vector3(1.4, 1.8, 1.2), place.global_position + Vector3.UP * 0.9, "Repair the switchboard  ·  %d Scrap" % SCRAP)
	it.hold_time = 3.0
	it.interacted.connect(_repair)
	add_child(it)
	_post_guards(6 + GameState.wave / 2, place.global_position, 10.0)
	_point("SUBSTATION", place.global_position + Vector3.UP * 1.8)
	return true


func progress() -> String:
	return "%d / %d scrap" % [mini(player.inventory.count(&"scrap"), SCRAP), SCRAP]


func _repair(by: Player) -> void:
	if by.inventory.count(&"scrap") < SCRAP:
		Events.notice.emit("That takes %d scrap" % SCRAP, Events.NOTICE_WARN)
		return
	by.inventory.take(&"scrap", SCRAP)
	AudioManager.play_3d(preload("res://assets/audio/generated/skill_surge.wav"), way.position, 0.0, 0.0, 12.0, 80.0)
	for lights: StreetLights in get_tree().get_nodes_in_group("street_lights"):
		lights.restore_power(way.position)
	Events.notice.emit("Every street lamp in town is back on", Events.NOTICE_INFO)
	finish()
