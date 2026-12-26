## It has got somebody by the arms and tries to get its teeth to them (see Struggle).
class_name ZombieGrappleState
extends ZombieState

const ARMS := 0.72                    ## metres between the two


func enter(z: Zombie) -> void:
	z.stop()


func tick(z: Zombie, delta: float) -> void:
	var p := z.player()
	var from := (z.global_position - p.global_position) * Vector3(1, 0, 1)
	z.face(p.global_position, delta * 3.0)
	if from.length() > ARMS and from.length() < 2.5:
		z.global_position -= from.normalized() * minf((from.length() - ARMS) * 9.0 * delta, 0.2)
	z.model.pose_grapple(z.state_time, delta)
	if z.state_time > z.state_duration:
		z.let_go(true)
