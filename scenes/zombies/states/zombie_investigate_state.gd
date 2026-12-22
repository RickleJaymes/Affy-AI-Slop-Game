## Walks to a noise or the last place it saw the player, looks around, then gives up.
class_name ZombieInvestigateState
extends ZombieState


func enter(z: Zombie) -> void:
	z.move_to(z.last_known, lerpf(z.data.wander_speed, z.data.chase_speed, 0.55))
	z.state_duration = 45.0


func think(z: Zombie, _delta: float) -> void:
	if not notice_player(z) and (z.nav.arrived or z.state_time > z.state_duration):
		z.change_state(&"idle")


func tick(z: Zombie, delta: float) -> void:
	z.model.animate(delta, z.flat_speed(), 0.35)
