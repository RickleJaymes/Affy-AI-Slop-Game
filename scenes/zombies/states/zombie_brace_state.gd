## Within reach for the first time: it raises its arms, snarls and shuffles along for a moment before it
## dares to strike. That is the moment to shove it, shoot it or step away. When a crowd has gathered,
## they take turns (see ZombieManager.may_strike).
class_name ZombieBraceState
extends ZombieState

const LEASH := 0.9                    ## metres past its reach where it still follows with raised arms
const NERVE := 1.6                    ## seconds it stays ready to strike without bracing again


func enter(z: Zombie) -> void:
	z.stop()
	z.state_duration = z.data.arrival * randf_range(0.85, 1.25)
	if z.manager.take_voice():
		z.play_voice(Zombie.ALERT_SOUND, -7.0)


func think(z: Zombie, _delta: float) -> void:
	var player := z.player()
	var ready := z.state_time >= z.state_duration
	if player.health.is_dead() or z.is_fooled() or not z.in_attack_range(LEASH) or not z.has_clear_line():
		if ready:
			z.nerve = NERVE
		z.change_state(&"chase")
	elif not z.in_attack_range():
		z.move_directly_to(player.global_position, z.data.chase_speed * 0.6)
	else:
		z.stop()
		if ready and z.manager.may_strike(z):
			z.nerve = NERVE
			z.change_state(&"attack")


func tick(z: Zombie, delta: float) -> void:
	z.face(z.player().global_position, delta)
	z.model.animate(delta, z.flat_speed(), 1.0)
	z.model.pose_brace(z.state_time)
