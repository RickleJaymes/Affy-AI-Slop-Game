## Base class for zombie behaviour states. Instances are shared by every zombie, so states keep
## no data of their own: everything per-zombie lives on the Zombie passed in.
class_name ZombieState
extends RefCounted


func enter(_z: Zombie) -> void:
	pass


func exit(_z: Zombie) -> void:
	pass


## Decisions, called a few times per second (less often far from the player).
func think(_z: Zombie, _delta: float) -> void:
	pass


## Movement/animation, called every physics frame.
func tick(z: Zombie, delta: float) -> void:
	z.model.animate(delta, z.flat_speed(), 0.0)


## Shared by the calm states: goes for them once it is certain, comes to look as soon as it is suspicious.
func notice_player(z: Zombie) -> bool:
	if z.alarm < ZombieAwareness.CERTAIN and not (z.hunting and not z.is_fooled() and not z.player().health.is_dead()):
		if z.can_see_player and z.alarm > ZombieAwareness.SUSPICIOUS and z.state_id != &"investigate":
			z.last_known = z.player().global_position
			z.change_state(&"investigate")
			return true
		return false
	z.searches = ZombieAwareness.LOOKS
	z.play_voice(Zombie.ALERT_SOUND)
	z.change_state(&"chase")
	z.manager.tell_others(z)
	return true
