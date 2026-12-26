## The lunge. Slow as they are, the last few steps are quicker than anybody can run: it throws itself forward, and
## whoever is still there is hit or held (see Struggle). It can't turn while it flies, so a step to the side or a
## shove beats it, and then it stands there with its arms in the air for a moment.
class_name ZombieAttackState
extends ZombieState

const MISSED := 0.5                   ## seconds it stands there longer if there was nobody
const LEAD := 0.06                    ## seconds it aims ahead of somebody who moves
const WIDE := 0.5                     ## metres to either side of its way that its hands get hold of


func enter(z: Zombie) -> void:
	z.stop()
	z.attack_landed = false
	z.play_voice(Zombie.ATTACK_SOUND, -2.0)


func exit(z: Zombie) -> void:
	z.leap = Vector3.ZERO


func tick(z: Zombie, delta: float) -> void:
	var d := z.data
	z.model.animate(delta, 0.0, 1.0)
	z.model.pose_attack(clampf(z.state_time / d.attack_duration, 0.0, 1.0), d.attack_windup / d.attack_duration, z.braced)
	if not z.attack_landed:
		var p := z.player()
		var way := (p.global_position - z.global_position) * Vector3(1, 0, 1)
		if z.state_time < d.attack_windup * 0.3:
			z.face(p.global_position + p.velocity * Vector3(1, 0, 1) * LEAD, delta * 1.5)
		z.leap = -z.global_basis.z * d.lunge_speed if way.length() > d.attack_range * 0.6 else Vector3.ZERO
		if z.state_time >= d.attack_windup or z.in_attack_range(-0.35) and z.state_time > d.attack_windup * 0.25:
			z.leap = Vector3.ZERO
			z.attack_landed = true
			z.hit_someone = _strike(z)
	elif z.state_time >= d.attack_duration + (0.0 if z.hit_someone else MISSED):
		z.change_state(&"chase")


func _strike(z: Zombie) -> bool:
	if z.is_fooled() or not z.in_attack_range(0.05) or not z.has_clear_line():
		return false
	var player := z.player()
	var dir := (player.global_position - z.global_position).normalized()
	var there := z.global_basis.inverse() * (player.global_position - z.global_position)
	if (absf(there.x) > WIDE or there.z > 0.0) and player.gap_to(z.global_position) > 0.5:
		return false
	player.health.take_damage(DamageInfo.create(z.data.damage * ZombieManager.fury, DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), dir, z))
	return true
