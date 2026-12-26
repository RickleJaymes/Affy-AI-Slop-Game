## Close enough: it stops, raises its arms and snarls. That is the moment to shove it, stab it or get away,
## because next it lunges. When there are several, they take turns (see ZombieManager.may_strike).
class_name ZombieBraceState
extends ZombieState

const LUNGE := 1.0                    ## metres past its reach from which it dares to jump
const LEASH := 2.0                    ## and to which it follows with raised arms


func enter(z: Zombie) -> void:
	z.stop()
	z.state_duration = z.data.arrival * randf_range(0.9, 1.25)
	if z.manager.take_voice():
		z.play_voice(Zombie.ALERT_SOUND, -7.0)


func think(z: Zombie, _delta: float) -> void:
	var player := z.player()
	if player.health.is_dead() or z.is_fooled() or not z.in_attack_range(LEASH) or not z.has_clear_line():
		z.change_state(&"chase")
	elif not z.in_attack_range(LUNGE):
		z.move_directly_to(player.global_position, z.data.chase_speed)
	else:
		z.stop()
		if z.state_time >= z.state_duration and z.manager.may_strike(z):
			z.change_state(&"attack")


func tick(z: Zombie, delta: float) -> void:
	z.face(z.player().global_position, delta)
	z.model.animate(delta, z.flat_speed(), 1.0)
	z.model.pose_brace(z.state_time)
