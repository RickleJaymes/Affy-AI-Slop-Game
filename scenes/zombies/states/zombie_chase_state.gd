## After somebody, step by step and without a pause. It doesn't run, it doesn't think, and it doesn't stop until
## it has not seen them for `memory` seconds. Whoever is up on something is gone for by the legs.
class_name ZombieChaseState
extends ZombieState

const DIRECT_RANGE := 4.0
const FEELS := 0.7                    ## seconds after losing sight in which it still walks the right way


func enter(z: Zombie) -> void:
	z.lost_time = 0.0
	z.last_known = z.player().global_position


func think(z: Zombie, delta: float) -> void:
	var player := z.player()
	if player.health.is_dead():
		z.hunting = false
		z.alarm = 0.0
		z.go_home()
		return
	if z.is_fooled():
		z.alarm = 0.6
		z.searches = ZombieAwareness.LOOKS
		z.change_state(&"investigate")   # to where it last saw them
		return
	z.lost_time = 0.0 if z.can_see_player else z.lost_time + delta
	if z.hunting or z.lost_time < FEELS:
		z.last_known = player.global_position
	elif z.lost_time > z.data.memory:
		z.alarm = 0.6
		z.searches = ZombieAwareness.LOOKS
		z.change_state(&"investigate")
		return
	if z.data.special and SpecialMoves.can_start(z):
		z.change_state(&"special")
	elif ZombiePerch.in_reach(z) and z.has_clear_line():
		z.change_state(&"reach")
	elif z.in_attack_range(ZombieBraceState.LUNGE) and z.has_clear_line():
		z.change_state(&"brace")
	elif ZombiePerch.go_after(z) or z.can_see_player and ZombiePerch.shuffle_up(z, delta):
		pass
	elif z.can_see_player and z.distance_to_player() < DIRECT_RANGE \
			and absf(player.global_position.y - z.global_position.y) < 0.6:
		z.move_directly_to(player.global_position, z.data.chase_speed)
	else:
		z.move_to(z.last_known, z.data.chase_speed)


func tick(z: Zombie, delta: float) -> void:
	z.model.animate(delta, z.flat_speed(), 0.75)
