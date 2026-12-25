## Tears at a structure that blocks the way until it's gone or no longer in the way.
class_name ZombieBreakState
extends ZombieState


func enter(z: Zombie) -> void:
	z.stop()
	z.attack_landed = false


func exit(z: Zombie) -> void:
	z.target_structure = null


func think(z: Zombie, _delta: float) -> void:
	# The player is a better target when within reach (for example over a barricade).
	if not z.player().health.is_dead() and not z.is_fooled() and z.in_attack_range() and z.has_clear_line():
		z.change_state(&"chase")


func tick(z: Zombie, delta: float) -> void:
	var d := z.data
	var s := z.target_structure
	if not is_instance_valid(s) or s.is_queued_for_deletion() or s.collision_layer != Layers.STRUCTURE:
		z.change_state(&"chase")   # destroyed, dismantled, or a door that was opened
		return
	z.model.animate(delta, z.flat_speed(), 1.0)
	z.model.pose_attack(clampf(z.state_time / d.attack_duration, 0.0, 1.0), d.attack_windup / d.attack_duration)
	z.face(z.target_point, delta)
	if not z.attack_landed and z.state_time >= d.attack_windup:
		z.attack_landed = true
		var at := z.target_point + Vector3.UP * minf(1.1, s.data.size.y * 0.7)
		var dir := (z.target_point - z.global_position).normalized()
		s.health.take_damage(DamageInfo.create(d.structure_damage * ZombieManager.fury, DamageInfo.Type.ZOMBIE, at, dir, z))
	elif z.state_time >= d.attack_duration:
		z.state_time = 0.0
		z.attack_landed = false
		if randf() < 0.25 and z.manager.take_voice():
			z.play_voice(Zombie.ATTACK_SOUND, -6.0)
