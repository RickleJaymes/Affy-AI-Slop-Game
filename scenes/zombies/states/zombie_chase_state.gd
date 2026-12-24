## Runs the player down; loses interest if it can't see them for `memory` seconds.
class_name ZombieChaseState
extends ZombieState

const DIRECT_RANGE := 4.0


func enter(z: Zombie) -> void:
	z.lost_time = 0.0
	z.last_known = z.player().global_position


func think(z: Zombie, delta: float) -> void:
	var player := z.player()
	if player.health.is_dead():
		z.hunting = false
		z.change_state(&"wander")
		return
	if z.is_fooled():
		z.change_state(&"investigate")   # to where it last saw them
		return
	z.lost_time = 0.0 if z.can_see_player else z.lost_time + delta
	# It keeps track of the player for a moment after losing sight, then heads for the last spot.
	if z.hunting or z.lost_time < 1.5:
		z.last_known = player.global_position
	elif z.lost_time > z.data.memory:
		z.change_state(&"investigate")
		return
	if z.data.special and SpecialMoves.can_start(z):
		z.change_state(&"special")
	elif z.in_attack_range() and z.has_clear_line():
		if z.nerve <= 0.0:
			z.change_state(&"brace")
		elif z.manager.may_strike(z):
			z.nerve = ZombieBraceState.NERVE
			z.change_state(&"attack")
		else:
			z.stop()
	elif ZombieClimb.go_up(z):
		pass
	elif z.can_see_player and z.distance_to_player() < DIRECT_RANGE \
			and absf(player.global_position.y - z.global_position.y) < 0.6:
		z.move_directly_to(player.global_position, z.data.chase_speed)
	else:
		z.move_to(z.last_known, z.data.chase_speed)


func tick(z: Zombie, delta: float) -> void:
	z.model.animate(delta, z.flat_speed(), 1.0)
	if z.scaling != 0.0:
		z.model.pose_attack(fposmod(z.state_time * 1.3, 1.0), 0.45)
