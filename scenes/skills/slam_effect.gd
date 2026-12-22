## Ground Slam: a shockwave around the player.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/slam.wav")


func start(player: Player, skill: SkillData) -> bool:
	if not player.is_on_floor():
		return false
	var at := player.global_position
	Blast.hurt(player, at + Vector3.UP * 0.8, player.role.reach(skill), player.role.power(skill), 9.0, 0.6)
	SkillFx.ring(player.get_parent(), at + Vector3.UP * 0.12, player.role.reach(skill), Color(1.0, 0.8, 0.6), 0.4)
	SkillFx.dust(player.get_parent(), at, player.role.reach(skill))
	AudioManager.play_3d(SOUND, at, 2.0, 0.05, 12.0, 60.0)
	Events.noise_emitted.emit(at, 18.0, player)
	player.camera_rig.add_recoil(deg_to_rad(-2.4), 0.0, 1.0)
	player.model.kick(1.6)
	return true
