## Looks after a body: closes the wound, holds the infection back, for the friends next to him as well.
## Costs blood if it is done with a hot iron.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/use_bandage.wav")


func start(player: Player, skill: SkillData) -> bool:
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, maxf(player.role.reach(skill), 1.4), player.role.data.color, 0.5)
	if not player is Teammate:
		treat(player, player, skill)
	else:
		var me := Party.me(player.get_tree())
		if me and skill.reach > 0.0 and me.global_position.distance_to(player.global_position) <= player.role.reach(skill):
			Net.ghost = false                 # what a friend does for this player is real
			treat(player, me, skill)
			Net.ghost = true
	AudioManager.play_3d(SOUND, player.global_position, 0.0, 0.0, 4.0, 14.0)
	return true


static func treat(giver: Player, who: Player, skill: SkillData) -> void:
	if who.health.is_dead():
		return
	if skill.cost > 0.0 and who == giver:
		who.health.health = maxf(who.health.health - skill.cost, 1.0)
		who.health.health_changed.emit(who.health.health, who.health.max_health)
		who.camera_rig.add_recoil(deg_to_rad(-1.4), 0.0, 1.0)
	who.health.heal(giver.role.power(skill))
	who.wounds.bandage()
	who.wounds.treat(skill.cure)
