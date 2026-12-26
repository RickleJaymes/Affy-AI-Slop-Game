## Somebody has it from behind, a hand over its mouth and an arm around its neck (see Takedown).
class_name ZombieHeldState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.velocity = Vector3.ZERO


func tick(z: Zombie, delta: float) -> void:
	z.stop()
	z.model.pose_held(z.state_time, z.state_duration, delta)
	if z.state_time > z.state_duration:           # whoever held it is gone
		z.let_go(true)
