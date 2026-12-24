## Live Wire: repairs the player's buildings nearby and shocks zombies touching them.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/zap.wav")
const REPAIR := 0.4          ## of full health
const TOUCH := 2.6           ## metres around a structure


func start(player: Player, skill: SkillData) -> bool:
	var near: Array[Structure] = []
	for s: Structure in player.get_tree().get_nodes_in_group("structure"):
		if s.global_position.distance_to(player.global_position) <= player.role.reach(skill):
			near.append(s)
	if near.is_empty() and not Net.ghost:
		Events.notice.emit("Nothing you built is close enough", Events.NOTICE_WARN)
		return false
	var shocked := {}
	var manager := player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	for s in near:
		s.health.heal(s.health.max_health * REPAIR)
		var middle := s.global_position + Vector3.UP * s.data.size.y * 0.6
		Fx.impact(middle, Vector3.UP, &"metal", false)
		for z in manager.alive_zombies():
			if not shocked.has(z) and z.global_position.distance_to(s.global_position) <= TOUCH:
				shocked[z] = true
				SkillFx.spark(player.get_parent(), middle, z.eye_position())
				Blast.strike(z, player.role.power(skill), z.global_position - s.global_position, 5.0)
	AudioManager.play_3d(SOUND, player.global_position, 0.0, 0.05, 12.0, 60.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, player.role.reach(skill), player.role.data.color, 0.6)
	return true
