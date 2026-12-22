## Shambles to a random nearby point on the navmesh.
class_name ZombieWanderState
extends ZombieState


func enter(z: Zombie) -> void:
	var offset := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(4.0, 12.0)
	var goal := NavigationServer3D.map_get_closest_point(z.manager.nav_map, z.global_position + offset)
	z.move_to(goal, z.data.wander_speed)
	z.state_duration = 20.0


func think(z: Zombie, _delta: float) -> void:
	if not notice_player(z) and (z.nav.arrived or z.state_time > z.state_duration):
		z.change_state(&"idle")
