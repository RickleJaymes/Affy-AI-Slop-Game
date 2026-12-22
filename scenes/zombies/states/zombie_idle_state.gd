## Stands around for a few seconds, then wanders.
class_name ZombieIdleState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.state_duration = randf_range(2.0, 7.0)


func think(z: Zombie, _delta: float) -> void:
	if not notice_player(z) and z.state_time > z.state_duration:
		z.change_state(&"wander")
