## Knife Fan: a spread of throwing knives, each through as many bodies as it meets.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/slam_swing.wav")
const SPREAD := 0.62          ## radians, edge to edge
const FLIGHT := 0.28

static var _mesh: Mesh


func start(player: Player, skill: SkillData) -> bool:
	var count := 7 + int(player.role.bonus(&"knives_count"))
	var aim := player.camera_rig.get_aim_ray()
	var from := player.get_shoulder_position() - Vector3(0, 0.2, 0)
	var hit := {}
	for i in count:
		var dir: Vector3 = aim.direction.rotated(Vector3.UP, (float(i) / (count - 1) - 0.5) * SPREAD)
		_throw(player, from, dir, player.role.reach(skill), player.role.power(skill), hit)
	AudioManager.play_2d(SOUND, -3.0, 0.1)
	player.model.kick(1.0)
	player.weapons.combat_timer = 0.8
	player.role.on_attack()
	return true


func _throw(player: Player, from: Vector3, dir: Vector3, reach: float, damage: float, hit: Dictionary) -> void:
	var space := player.get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * reach, Layers.WORLD | Layers.STRUCTURE))
	var length: float = from.distance_to(wall.position) if wall else reach
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		var chest := z.global_position + Vector3.UP * 1.15 * z.data.height_scale
		var along := clampf((chest - from).dot(dir), 0.0, length)
		var gap := chest - (from + dir * along)
		if along > 0.3 and Vector2(gap.x, gap.z).length() < 0.5 and absf(gap.y) < 0.95 and hit.get(z, 0) < 2:
			hit[z] = hit.get(z, 0) + 1       # at most two of them per body
			var info := DamageInfo.create(damage * CombatProcs.strength(player, z), DamageInfo.Type.MELEE, chest, dir, player)
			var dealt := z.health.take_damage(info)
			Fx.impact(chest, -dir, &"flesh", false)
			Events.hit_confirmed.emit(chest, dealt, false, not z.is_alive())
			player.role.on_hit(DamageInfo.Type.MELEE, false, not z.is_alive(), z, chest)
	_show(player, from, from + dir * length)


func _show(player: Player, from: Vector3, to: Vector3) -> void:
	if _mesh == null:
		var kit := MeshKit.new()
		kit.block(Vector3(0.028, 0.006, 0.17), MeshKit.place(Vector3(0, 0, -0.08)), Color(0.75, 0.76, 0.78), 0.9, 0.25, 0.002)
		kit.block(Vector3(0.02, 0.014, 0.09), MeshKit.place(Vector3(0, 0, 0.05)), Color(0.08, 0.07, 0.06), 0.0, 0.8, 0.003)
		_mesh = kit.commit()
	var knife := MeshInstance3D.new()
	knife.mesh = _mesh
	player.get_parent().add_child(knife)
	knife.look_at_from_position(from, to + Vector3(0, 0.001, 0))
	var fly := knife.create_tween()
	fly.tween_property(knife, "global_position", to, FLIGHT * from.distance_to(to) / 14.0)
	fly.tween_interval(0.6)
	fly.tween_callback(knife.queue_free)
