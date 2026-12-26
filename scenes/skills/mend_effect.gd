## Shore It Up: repairs the buildings nearby.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/craft_done.wav")
const REPAIR := 0.4          ## of full health


func start(player: Player, skill: SkillData) -> bool:
	var near: Array[Structure] = []
	for s: Structure in player.get_tree().get_nodes_in_group("structure"):
		if s.global_position.distance_to(player.global_position) <= player.role.reach(skill):
			near.append(s)
	if near.is_empty() and not Net.ghost:
		Events.notice.emit("Nothing you built is close enough", Events.NOTICE_WARN)
		return false
	for s in near:
		s.health.heal(s.health.max_health * REPAIR)
		var middle := s.global_position + Vector3.UP * s.data.size.y * 0.6
		Fx.impact(middle, Vector3.UP, &"metal", false)
	AudioManager.play_3d(SOUND, player.global_position, 0.0, 0.05, 12.0, 60.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, player.role.reach(skill), player.role.data.color, 0.6)
	return true
