## Overdrive, Blood Rage: the change is all in the skill's modifiers, this only announces it.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/skill_surge.wav")


func start(player: Player, _skill: SkillData) -> bool:
	AudioManager.play_2d(SOUND, -3.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.1, 2.2, player.role.data.color, 0.45)
	return true
