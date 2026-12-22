## Reels from heavy damage, interrupting whatever it was doing.
class_name ZombieStaggerState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()


func exit(z: Zombie) -> void:
	z.model.rotation = Vector3.ZERO


func tick(z: Zombie, _delta: float) -> void:
	var u := z.state_time / z.data.stagger_time
	z.model.pose_stagger(minf(u, 1.0), z.hit_dir_local)
	if u >= 1.0:
		z.change_state(&"chase")
