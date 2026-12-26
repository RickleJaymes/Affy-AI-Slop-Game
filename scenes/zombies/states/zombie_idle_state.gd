## Stands there. Most of them face the wall, whichever way that is from here, and nobody knows why. Those that
## don't belong anywhere shuffle on after a while.
class_name ZombieIdleState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.state_duration = randf_range(4.0, 11.0)


func think(z: Zombie, _delta: float) -> void:
	if not notice_player(z) and z.state_time > z.state_duration and not z.still:
		z.change_state(&"wander")


func tick(z: Zombie, delta: float) -> void:
	if z.alarm > ZombieAwareness.NOTICES and z.seen_ago < 1.0:          # the head comes round first
		z.face(z.player().global_position, delta * 0.3)
	elif z.still and z.post.is_finite():
		z.face(z.global_position + Vector3.FORWARD.rotated(Vector3.UP, z.post_facing), delta * 0.3)
	z.model.stare = 1.0 - clampf(z.alarm * 3.0, 0.0, 1.0)
	z.model.animate(delta, z.flat_speed(), 0.0)
