## Walks to a noise or the last place it saw the player, looks around, then gives up.
class_name ZombieInvestigateState
extends ZombieState


func enter(z: Zombie) -> void:
	z.move_to(z.last_known, lerpf(z.data.wander_speed, z.data.chase_speed, 0.55))
	z.state_duration = 45.0
	z.searches = maxi(z.searches, ZombieAwareness.LOOKS_NOISE)


func think(z: Zombie, _delta: float) -> void:
	if notice_player(z):
		return
	if z.can_see_player:                      # not sure yet: straight to the shadow over there
		z.last_known = z.player().global_position
		z.move_to(z.last_known, z.data.wander_speed * 1.4)
	elif z.nav.arrived and z.state_time > 1.2:
		z.state_time = randf_range(-2.6, 0.0)     # stands and listens before it goes on
		if not ZombieAwareness.search(z):
			z.change_state(&"idle")
	elif z.state_time > z.state_duration:
		z.change_state(&"idle")


func tick(z: Zombie, delta: float) -> void:
	if z.can_see_player:
		z.face(z.player().global_position, delta * 0.5)
	z.model.animate(delta, z.flat_speed(), 0.35)
