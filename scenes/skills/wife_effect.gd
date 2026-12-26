## Have You Met My Wife?: he hums what she used to hum, and for a while there is nobody there to be found.
extends "res://scenes/skills/vanish_effect.gd"

const TEND := preload("res://scenes/skills/tend_effect.gd")


func start(player: Player, skill: SkillData) -> bool:
	if not player is Teammate:
		TEND.treat(player, player, skill)
	return super(player, skill)
