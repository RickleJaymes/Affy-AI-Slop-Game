## The lunge. Slow as they are, the last two metres are quick: it throws itself forward, and whoever is still
## there is held (see Struggle). It can't turn while it flies, so a step to the side or a shove beats it, and then
## it stands there with its arms in the air for a moment.
class_name ZombieAttackState
extends ZombieState

const SPEED := 4.4                    ## metres per second of the lunge
const MISSED := 0.5                   ## seconds it stands there longer if there was nobody


func enter(z: Zombie) -> void:
	z.stop()
	z.attack_landed = false
	z.play_voice(Zombie.ATTACK_SOUND, -4.0)


func exit(z: Zombie) -> void:
	z.leap = Vector3.ZERO


func tick(z: Zombie, delta: float) -> void:
	var d := z.data
	z.model.animate(delta, 0.0, 1.0)
	z.model.pose_attack(clampf(z.state_time / d.attack_duration, 0.0, 1.0), d.attack_windup / d.attack_duration, z.braced)
	if not z.attack_landed:
		var way := (z.player().global_position - z.global_position) * Vector3(1, 0, 1)
		if z.state_time < d.attack_windup * 0.35:
			z.face(z.player().global_position, delta * 1.5)
		z.leap = -z.global_basis.z * SPEED if way.length() > d.attack_range * 0.6 else Vector3.ZERO
		if z.state_time >= d.attack_windup or z.in_attack_range(-0.35) and z.state_time > d.attack_windup * 0.5:
			z.leap = Vector3.ZERO
			z.attack_landed = true
			z.hit_someone = _strike(z)
	elif z.state_time >= d.attack_duration + (0.0 if z.hit_someone else MISSED):
		z.change_state(&"chase")


func _strike(z: Zombie) -> bool:
	if z.is_fooled() or not z.in_attack_range(0.15) or not z.has_clear_line():
		return false
	var player := z.player()
	var dir := (player.global_position - z.global_position).normalized()
	if (-z.global_basis.z).dot(Vector3(dir.x, 0, dir.z).normalized()) < 0.35 and player.gap_to(z.global_position) > 0.5:
		return false
	player.health.take_damage(DamageInfo.create(z.data.damage * ZombieManager.fury, DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), dir, z))
	return true
