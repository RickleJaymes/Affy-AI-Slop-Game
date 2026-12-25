## Dead Eye: a shot through the head for everyone in the picture, one after the other.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/skill_surge.wav")
const TARGETS := 6
const PACE := 0.11
const CONE := 0.34                     ## 70 degrees to either side


func start(player: Player, skill: SkillData) -> bool:
	var seen := in_view(player, player.role.reach(skill))
	if seen.is_empty():
		Events.notice.emit("Nobody in sight", Events.NOTICE_WARN)
		return false
	AudioManager.play_2d(SOUND, -5.0)
	player.weapons.combat_timer = 1.5
	var chain := player.create_tween()
	for i in mini(seen.size(), TARGETS + player.role.extra(skill)):
		chain.tween_callback(func() -> void:
			while not seen.is_empty():           # somebody else got that one? The next in line
				var z: Zombie = seen.pop_front()
				if z.is_alive():
					Net.as_ghost(player is Teammate, player.get_shoulder_position(), _shoot.bind(player, z, player.role.power(skill)))
					return)
		chain.tween_interval(PACE)
	return true


## Whoever is anywhere in the picture, right to its edges, and a bit beyond them. The nearest first.
static func in_view(player: Player, reach: float) -> Array[Zombie]:
	var camera := player.camera_rig.camera
	var ahead: Vector3 = player.camera_rig.get_aim_ray().direction
	var from := player.get_shoulder_position()
	var space := player.get_world_3d().direct_space_state
	var clear := func(a: Vector3, b: Vector3) -> bool: return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, Layers.WORLD)).is_empty()
	var seen: Array[Zombie] = []
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		var head := z.eye_position()
		var chest := z.global_position.lerp(head, 0.6)
		var to := head - from
		if to.length() > reach:
			continue
		var on_screen := not player is Teammate and (camera.is_position_in_frustum(head) or camera.is_position_in_frustum(chest))
		if not on_screen and to.normalized().dot(ahead) < CONE:
			continue
		if clear.call(from, head) or clear.call(from, chest) or (on_screen and clear.call(camera.global_position, head)):
			seen.append(z)
	seen.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	return seen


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
