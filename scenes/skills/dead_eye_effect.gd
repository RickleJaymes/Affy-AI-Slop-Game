## Dead Eye: a shot through the head for everyone in view, one after the other.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/skill_surge.wav")
const TARGETS := 6
const PACE := 0.11


func start(player: Player, skill: SkillData) -> bool:
	var view := player.camera_rig.get_aim_ray()
	var space := player.get_world_3d().direct_space_state
	var seen: Array[Zombie] = []
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		var to := z.eye_position() - player.get_shoulder_position()
		if to.length() > player.role.reach(skill) or to.normalized().dot(view.direction) < 0.72:
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(player.get_shoulder_position(), z.eye_position(), Layers.WORLD)).is_empty():
			seen.append(z)
	if seen.is_empty():
		Events.notice.emit("Nobody in sight", Events.NOTICE_WARN)
		return false
	seen.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.distance_to_player() < b.distance_to_player())
	AudioManager.play_2d(SOUND, -5.0)
	player.weapons.combat_timer = 1.5
	var chain := player.create_tween()
	for z in seen.slice(0, TARGETS + player.role.extra(skill)):
		chain.tween_callback(func() -> void: Net.as_ghost(player is Teammate, player.get_shoulder_position(), _shoot.bind(player, z, player.role.power(skill))))
		chain.tween_interval(PACE)
	return true


func _shoot(player: Player, z: Zombie, damage: float) -> void:
	if not z.is_alive():
		return
	var from := player.get_shoulder_position()
	var head := z.eye_position()
	var info := DamageInfo.create(damage, DamageInfo.Type.BULLET, head, (head - from).normalized(), player)
	info.is_headshot = true
	info.impulse = 5.0
	Fx.tracer(from + (head - from).normalized() * 0.8, head)
	Fx.impact(head, (from - head).normalized(), &"flesh", false)
	AudioManager.play_2d(player.weapons.current.fire_sound if player.weapons.current and player.weapons.current.ammo_type else preload("res://assets/audio/generated/pistol_shot.wav"), -3.0, 0.08)
	player.model.kick(0.8)
	var dealt := z.health.take_damage(info)
	Events.hit_confirmed.emit(head, dealt, true, not z.is_alive())
	player.role.on_hit(DamageInfo.Type.BULLET, true, not z.is_alive(), z, head)
