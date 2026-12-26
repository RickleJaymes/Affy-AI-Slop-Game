## War Cry: heals, stops everyone close in their tracks, and the shout calls the rest over (see SkillData.noise).
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/skill_surge.wav")


func start(player: Player, skill: SkillData) -> bool:
	var reach := player.role.reach(skill)
	player.health.heal(player.role.power(skill))
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if z.global_position.distance_to(player.global_position) < reach and not z.data.boss:
			z.stagger()
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, reach, player.role.data.color, 0.5)
	AudioManager.play_2d(SOUND, -1.0, 0.0)
	player.model.kick(1.2)
	return true
