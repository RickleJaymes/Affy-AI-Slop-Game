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


## Shared by the calm states: start chasing if the player is visible. Horde zombies pick up the
## trail again by themselves once nothing distracts them.
func notice_player(z: Zombie) -> bool:
	if not z.can_see_player and not (z.hunting and not z.is_fooled() and not z.player().health.is_dead()):
		return false
	z.play_voice(Zombie.ALERT_SOUND)
	z.change_state(&"chase")
	# The growl makes nearby zombies come and look.
	Events.noise_emitted.emit(z.global_position, 9.0, z)
	return true
