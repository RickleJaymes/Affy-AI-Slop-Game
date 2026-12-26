## Shuffles along: its round, back to where it stood, or just a few steps for no reason.
class_name ZombieWanderState
extends ZombieState


func enter(z: Zombie) -> void:
	z.state_duration = 60.0
	if not z.beat.is_empty():
		z.beat_at = (z.beat_at + 1) % z.beat.size()
		z.move_to(z.beat[z.beat_at], z.data.wander_speed)
		return
	if z.post.is_finite():
		z.move_to(z.post, z.data.wander_speed * 1.3)
		z.state_duration = 180.0
		return
	var offset := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, 12.0)
	var goal := Ground.nearest(z.manager.nav_map, z.global_position + offset)
	z.move_to(goal, z.data.wander_speed)
	z.state_duration = 30.0


func think(z: Zombie, _delta: float) -> void:
	if notice_player(z) or not (z.nav.arrived or z.state_time > z.state_duration):
		return
	z.change_state(z.habit)

