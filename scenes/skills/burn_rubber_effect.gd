## Burn Rubber: a dash that leaves the road on fire behind it.
extends "res://scenes/skills/dash_effect.gd"

const GAS := preload("res://scenes/skills/gas_can_effect.gd")
const EVERY := 2.6           ## metres between two fires
const FIRE_DAMAGE := 34.0


func start(player: Player, skill: SkillData) -> bool:
	var from := player.global_position
	super(player, skill)
	var fire := GAS.blaze(player, skill)
	fire.damage = FIRE_DAMAGE
	fire.radius = 1.7
	fire.burn_time = 6.0
	var trail := player.create_tween()
	for i in int(player.role.reach(skill) / EVERY):
		trail.tween_interval(EVERY / SPEED)
		trail.tween_callback(func() -> void:
			if player.global_position.distance_to(from) > 1.0:
				Net.as_ghost(player is Teammate, player.global_position, func() -> void: FirePool.light(player.get_parent(), player.global_position + Vector3.UP * 0.3, fire)))
	return true
