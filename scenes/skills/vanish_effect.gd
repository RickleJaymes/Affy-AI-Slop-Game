## Vanish: every zombie loses the player until it ends.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/vanish.wav")


func start(player: Player, _skill: SkillData) -> bool:
	player.role.hidden = true
	player.model.set_faded(true)
	AudioManager.play_2d(SOUND, -4.0)
	SkillFx.dust(player.get_parent(), player.global_position, 1.6)
	return true


func stop(player: Player) -> void:
	player.role.hidden = false
	player.model.set_faded(false)
	AudioManager.play_2d(SOUND, -9.0, 0.1)
