## Stands around for a few seconds, then wanders.
class_name ZombieIdleState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.state_duration = randf_range(2.0, 7.0)


func think(z: Zombie, _delta: float) -> void:
	if not notice_player(z) and z.state_time > z.state_duration and not z.still:
		z.change_state(&"wander")


func tick(z: Zombie, delta: float) -> void:
	if z.can_see_player and z.alarm > 0.12:          # the head comes round first
		z.face(z.player().global_position, delta * 0.35)
	z.model.animate(delta, z.flat_speed(), 0.0)
