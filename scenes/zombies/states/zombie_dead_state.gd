## Falls (see ZombieModel.begin_death), lies there for a while, sinks away, then returns to the pool.
class_name ZombieDeadState
extends ZombieState

const FALL_TIME := 0.75
const LIE_TIME := 9.0
const SINK_TIME := 2.0


func enter(z: Zombie) -> void:
	z.stop()
	var momentum := z.velocity
	z.velocity = Vector3.ZERO
	z.collision_layer = 0
	z.collision.disabled = true
	z.model.set_hitboxes_active(false)
	z.model.begin_death(z.last_blow, momentum)
	z.fell_freely = z.model.has_ragdoll()
	z.play_voice(Zombie.DEATH_SOUND, -3.0)


func tick(z: Zombie, delta: float) -> void:
	var t := z.state_time
	if z.model.fall(delta) or z.fell_freely:
		pass
	elif t < FALL_TIME + 0.1:
		z.model.pose_death(minf(t / FALL_TIME, 1.0))
	if t > FALL_TIME + LIE_TIME:
		z.model.position.y -= 0.35 * delta
		if t > FALL_TIME + LIE_TIME + SINK_TIME:
			z.release()
