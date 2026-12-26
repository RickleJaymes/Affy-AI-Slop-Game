## Duct Tape It: whatever is in the hand lasts a while longer.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/craft_done.wav")


func start(player: Player, skill: SkillData) -> bool:
	if player is Teammate:
		return true
	if not player.weapons.mend(player.role.power(skill)):
		Events.notice.emit("Hold something that is falling apart", Events.NOTICE_WARN)
		return false
	AudioManager.play_2d(SOUND, -8.0, 0.1)
	return true
