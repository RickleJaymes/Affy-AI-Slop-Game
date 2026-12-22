## Winds up, does its trick (see SpecialMoves), recovers. A stagger during the windup prevents it.
class_name ZombieSpecialState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.attack_landed = false
	z.special_wait = z.data.special.cooldown * randf_range(0.8, 1.3)
	SpecialMoves.announce(z)


func exit(z: Zombie) -> void:
	z.leap = Vector3.ZERO


func tick(z: Zombie, delta: float) -> void:
	var s := z.data.special
	if not z.attack_landed:
		z.face(z.player().global_position, delta)
		z.model.pose_special(s.kind, z.state_time / s.windup, 0.0, delta)
		if z.state_time >= s.windup:
			z.attack_landed = true
			z.state_duration = SpecialMoves.perform(z)     # how long it lasts
		return
	var since := z.state_time - s.windup
	if z.leap != Vector3.ZERO:
		SpecialMoves.follow_through(z, since)
	z.model.pose_special(s.kind, 1.0, since, delta)
	if since >= z.state_duration + s.recovery:
		z.change_state(&"chase")
