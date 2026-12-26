## Somebody has it from behind, a hand over its mouth and an arm around its neck (see Takedown).
class_name ZombieHeldState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.velocity = Vector3.ZERO
	z.holder = null


func exit(z: Zombie) -> void:
	z.holder = null
	z.leap = Vector3.ZERO


func tick(z: Zombie, delta: float) -> void:
	z.stop()
	if z.holder:
		_go_along(z, delta)
	else:
		z.model.pose_held(z.state_time, z.state_duration, delta)
	if z.state_time > z.state_duration:           # whoever held it is gone
		z.let_go(true)


## Its back to the one who has it, heels over the ground.
func _go_along(z: Zombie, delta: float) -> void:
	if not is_instance_valid(z.holder) or z.holder.health.is_dead():
		z.let_go(true)
		return
	var facing := z.holder.model.global_rotation.y
	z.rotation.y = lerp_angle(z.rotation.y, facing, 1.0 - exp(-12.0 * delta))
	var goal := z.holder.global_position + Vector3.FORWARD.rotated(Vector3.UP, facing) * Takedown.ARMS
	var way := (goal - z.global_position) * Vector3(1, 0, 1)
	z.leap = (way * 9.0).limit_length(4.0) if way.length() > 0.02 else Vector3.ZERO
	z.model.pose_dragged(z.state_time, z.holder.get_horizontal_speed(), delta)
