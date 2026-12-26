## AFK: doesn't move a finger, and to the dead he is furniture. The first step ends it.
extends "res://scenes/skills/vanish_effect.gd"

const TOLERANCE := 0.4


func start(player: Player, skill: SkillData) -> bool:
	if player.get_horizontal_speed() > TOLERANCE and not player is Teammate:
		Events.notice.emit("Stand still first", Events.NOTICE_WARN)
		return false
	return super(player, skill)


func tick(player: Player, skill: SkillData, _delta: float) -> void:
	if player.get_horizontal_speed() > TOLERANCE:
		player.role.cut_short(skill)
