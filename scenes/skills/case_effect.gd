## Cases the Joint: for a while everybody sees what hasn't been searched yet, walls or not.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/decoy_beep.wav")


func start(player: Player, skill: SkillData) -> bool:
	var sight := LootSight.new()
	sight.at = player.global_position
	sight.reach = player.role.reach(skill)
	sight.time_left = player.role.duration(skill)
	player.get_parent().add_child(sight)
	AudioManager.play_2d(SOUND, -18.0, 0.0)
	return true
