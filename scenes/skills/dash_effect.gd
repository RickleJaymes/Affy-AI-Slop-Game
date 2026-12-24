## Bull Rush, Shadow Step: a burst of speed in the direction of movement. With power it runs
## zombies over, without it nobody notices.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/slam_swing.wav")
const SPEED := 17.0


func start(player: Player, skill: SkillData) -> bool:
	var wish := Vector3(player.input_dir.x, 0, player.input_dir.y)
	var dir := Basis(Vector3.UP, player.camera_rig.yaw) * (wish.normalized() if wish.length() > 0.1 else Vector3.FORWARD)
	var length := player.role.reach(skill) / SPEED
	var damage := player.role.power(skill)
	player.dash(dir * SPEED, length)
	AudioManager.play_2d(SOUND, -2.0, 0.06)
	SkillFx.dust(player.get_parent(), player.global_position, 1.3)
	if player is Teammate:           # its owner tells where it goes
		return true
	if damage <= 0.0:
		player.role.hidden = true
		player.model.set_faded(true)
		return true
	var hit := {}
	var run := player.create_tween()
	run.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	run.tween_method(func(_u: float) -> void: _run_over(player, dir, damage, hit), 0.0, 1.0, length)
	run.tween_callback(func() -> void: SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, 2.6, player.role.data.color, 0.35))
	return true


func stop(player: Player) -> void:
	if player.role.hidden and not player is Teammate:
		player.role.hidden = false
		player.model.set_faded(false)


func _run_over(player: Player, dir: Vector3, damage: float, hit: Dictionary) -> void:
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if hit.has(z) or z.global_position.distance_to(player.global_position + dir * 0.6) > 1.7:
			continue
		hit[z] = true
		var aside := (z.global_position - player.global_position).slide(dir)
		Blast.strike(z, damage, dir + aside.normalized() * 0.8, 11.0)
		player.role.on_hit(DamageInfo.Type.MELEE, false, not z.is_alive(), z, z.eye_position())
		player.camera_rig.add_recoil(deg_to_rad(-0.7), deg_to_rad(randf_range(-0.8, 0.8)), 1.0)
