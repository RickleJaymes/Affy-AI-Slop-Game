## Last Call: she tells them all to go home. Everybody close by freezes on the spot while she gets
## her second wind.
extends "res://scenes/skills/war_cry_effect.gd"

const FROZEN := 3.5


func start(player: Player, skill: SkillData) -> bool:
	super(player, skill)
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if z.global_position.distance_to(player.global_position) < player.role.reach(skill):
			z.freeze(FROZEN * (0.4 if z.data.boss else 1.0))
	return true
