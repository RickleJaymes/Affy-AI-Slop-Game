## Ping, Flock Cameras: for a while everybody sees where the dead stand, walls or not.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/decoy_beep.wav")


func start(player: Player, skill: SkillData) -> bool:
	var sight := Reveal.new()
	sight.at = player.global_position
	sight.reach = player.role.reach(skill)
	sight.time_left = player.role.duration(skill)
	sight.tone = player.role.data.color
	player.get_parent().add_child(sight)
	AudioManager.play_2d(SOUND, -14.0, 0.0)
	return true
