## June's Last Dose: whole again at once; the rest is in the skill's modifiers.
extends "res://scenes/skills/surge_effect.gd"


func start(player: Player, skill: SkillData) -> bool:
	player.health.heal(player.health.max_health)
	player.stats.restore(1000.0)
	return super(player, skill)
