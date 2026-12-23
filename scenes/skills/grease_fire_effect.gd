## Grease Fire: a ring of burning fat that goes wherever the cook goes. It knows better than to burn him.
extends SkillEffect

const GAS := preload("res://scenes/skills/gas_can_effect.gd")
const SOUND := preload("res://assets/audio/generated/gas_burst.wav")


func start(player: Player, skill: SkillData) -> bool:
	AudioManager.play_2d(SOUND, 0.0, 0.05)
	var fire := GAS.blaze(player, skill)
	fire.burn_time = player.role.duration(skill)
	FirePool.light(player.get_parent(), player.global_position + Vector3.UP * 0.3, fire, player)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, player.role.reach(skill) * 1.4, player.role.data.color, 0.4)
	player.model.kick(1.0)
	return true
