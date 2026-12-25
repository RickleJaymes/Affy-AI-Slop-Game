## Winds up, strikes once at `attack_windup`, then recovers. Stepping back dodges it.
class_name ZombieAttackState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.attack_landed = false
	z.play_voice(Zombie.ATTACK_SOUND, -4.0)


func tick(z: Zombie, delta: float) -> void:
	var d := z.data
	z.model.animate(delta, z.flat_speed(), 1.0)
	z.model.pose_attack(clampf(z.state_time / d.attack_duration, 0.0, 1.0), d.attack_windup / d.attack_duration, z.braced)
	if not z.attack_landed:
		z.face(z.player().global_position, delta)
		if z.state_time >= d.attack_windup:
			z.attack_landed = true
			_strike(z)
	elif z.state_time >= d.attack_duration:
		z.change_state(&"chase")
		z.think(0.0)   # attack again right away if still in reach


func _strike(z: Zombie) -> void:
	if z.is_fooled() or not z.in_attack_range(0.35) or not z.has_clear_line():
		return
	var player := z.player()
	var dir := (player.global_position - z.global_position).normalized()
	var info := DamageInfo.create(z.data.damage * ZombieManager.fury, DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), dir, z)
	player.health.take_damage(info)
