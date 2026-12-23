## Thousand-Yard Stare: whoever BD can see stops moving. Nobody knows why, nobody asks.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/vanish.wav")


func start(player: Player, skill: SkillData) -> bool:
	var view := player.camera_rig.get_aim_ray()
	var eyes := player.get_shoulder_position()
	var space := player.get_world_3d().direct_space_state
	var seconds := player.role.duration(skill)
	var caught := 0
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		var to := z.eye_position() - eyes
		if to.length() > player.role.reach(skill) or to.normalized().dot(view.direction) < 0.55:
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, z.eye_position(), Layers.WORLD)).is_empty():
			z.freeze(seconds * (0.4 if z.data.boss else 1.0))
			if player.role.power(skill) > 0.0:
				Blast.strike(z, player.role.power(skill), to, 0.0)
			caught += 1
	if caught == 0:
		Events.notice.emit("Nobody to stare at", Events.NOTICE_WARN)
		return false
	AudioManager.play_2d(SOUND, -3.0, 0.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, 7.0, player.role.data.color, 0.7)
	return true
