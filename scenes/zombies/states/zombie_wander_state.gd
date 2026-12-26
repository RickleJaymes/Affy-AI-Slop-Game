## Shambles to a random nearby point on the navmesh.
class_name ZombieWanderState
extends ZombieState


func enter(z: Zombie) -> void:
	if not z.beat.is_empty():
		z.beat_at = (z.beat_at + 1) % z.beat.size()
		z.move_to(z.beat[z.beat_at], z.data.wander_speed)
		z.state_duration = 60.0
		return
	var offset := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, 12.0)
	var goal := Ground.nearest(z.manager.nav_map, z.global_position + offset)
	z.move_to(goal, z.data.wander_speed)
	z.state_duration = 20.0


func think(z: Zombie, _delta: float) -> void:
	if not notice_player(z) and (z.nav.arrived or z.state_time > z.state_duration):
		z.change_state(&"idle")
