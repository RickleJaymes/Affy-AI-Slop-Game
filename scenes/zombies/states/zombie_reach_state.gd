## Somebody stands on something it can't get on to: a car, a crate, a counter. It doesn't climb. It stands below with its
## hands up, and what they get hold of is a leg.
class_name ZombieReachState
extends ZombieState

const WAIT := 0.9                     ## seconds it gropes about before it has a leg
const RUNGS := 0.3                     ## that much of it for somebody who comes down a ladder right into their hands
const HURTS := 8.0                    ## the way down


func enter(z: Zombie) -> void:
	z.stop()
	z.state_duration = WAIT * randf_range(0.8, 1.5) * (RUNGS if z.player().is_climbing() else 1.0)
	if z.manager.take_voice():
		z.play_voice(Zombie.ALERT_SOUND, -4.0)


func think(z: Zombie, _delta: float) -> void:
	var p := z.player()
	if p.health.is_dead() or z.is_fooled() or not ZombiePerch.in_reach(z, ZombiePerch.SLACK):
		z.change_state(&"chase")
	elif not ZombiePerch.in_reach(z):
		z.move_directly_to(p.global_position, z.data.chase_speed)
	else:
		z.stop()
		if z.state_time >= z.state_duration and p.grounded() and z.manager.may_strike(z):
			z.state_time = -0.6                    # both hands were busy
			z.play_voice(Zombie.ATTACK_SOUND, -2.0)
			p.health.take_damage(DamageInfo.create(HURTS, DamageInfo.Type.ENVIRONMENT, p.global_position, Vector3.DOWN, z))
			p.pull_down(z.global_position)
			z.add_knockback((z.global_position - p.global_position).normalized() * 4.0)


func tick(z: Zombie, delta: float) -> void:
	z.face(z.player().global_position, delta)
	z.model.pose_reach(maxf(z.state_time, 0.0), delta)
