## Second Look: goes through a container somebody has already searched and finds what they missed. Once for each.
extends SkillEffect

const REACH := 2.6


func start(player: Player, _skill: SkillData) -> bool:
	if player is Teammate:                 # the host has given it to them
		return true
	var box := nearest(player)
	if box == null:
		Events.notice.emit("Nothing here to go through again", Events.NOTICE_WARN)
		return false
	box.make_noise(player)
	if Net.guest:
		Net.loot.look_again(box)
	else:
		box.look_again(player)
		box.look_inside()
	return true


static func nearest(player: Player) -> LootContainer:
	var best: LootContainer = null
	for box: LootContainer in player.get_tree().get_nodes_in_group("loot_container"):
		var far := box.global_position.distance_to(player.global_position)
		if far < REACH and box.searched and not box.picked_over \
				and (best == null or far < best.global_position.distance_to(player.global_position)):
			best = box
	return best
