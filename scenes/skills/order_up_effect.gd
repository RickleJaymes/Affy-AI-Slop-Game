## Order Up: a full plate, eaten standing. Heals, feeds and puts hair on the chest.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/use_eat.wav")
const FILLING := 35.0


func start(player: Player, skill: SkillData) -> bool:
	player.health.heal(player.role.power(skill))
	player.stats.restore(1000.0)
	player.needs.add_food(FILLING)
	player.needs.add_water(FILLING * 0.6)
	AudioManager.play_2d(SOUND, 0.0, 0.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, 3.0, player.role.data.color, 0.5)
	return true
