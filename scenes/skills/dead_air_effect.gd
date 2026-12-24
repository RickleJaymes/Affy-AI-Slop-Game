## Dead Air: a scream out of every loudspeaker. Whoever has no pulse can't stand it.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/dead_air.wav")
const SECONDS := 6.0
const SPARKS := 14


func start(player: Player, skill: SkillData) -> bool:
	var reach := player.role.reach(skill)
	var caught := 0
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if z.global_position.distance_to(player.global_position) > reach:
			continue
		z.freeze(SECONDS * (0.35 if z.data.boss else 1.0))
		Blast.strike(z, player.role.power(skill), z.global_position - player.global_position, 0.0)
		if caught < SPARKS:
			SkillFx.spark(player.get_parent(), z.eye_position() + Vector3(0.6, 2.2, 0.3), z.eye_position())
		caught += 1
	AudioManager.play_3d(SOUND, player.global_position + Vector3.UP, 3.0, 0.0, 30.0, 120.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, reach, player.role.data.color, 0.9)
	return true
