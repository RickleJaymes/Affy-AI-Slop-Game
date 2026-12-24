## Area damage against zombies: grenades, shockwaves. Never hurts the player or their buildings.
class_name Blast

const SOUND := preload("res://assets/audio/generated/explosion.wav")


## Full explosion with light, smoke and noise.
static func explode(from: Node3D, center: Vector3, radius: float, damage: float) -> int:
	SkillFx.explosion(from.get_parent(), center, radius)
	AudioManager.play_3d(SOUND, center, 6.0, 0.05, 22.0, 160.0)
	Events.noise_emitted.emit(center, 55.0, from)
	var player := Party.me(from.get_tree())
	var shake := clampf(1.0 - player.global_position.distance_to(center) / 24.0, 0.0, 1.0)
	player.camera_rig.add_recoil(deg_to_rad(2.2) * shake, deg_to_rad(randf_range(-1.2, 1.2)) * shake, 1.0)
	return hurt(from, center + Vector3.UP * 0.25, radius, damage, 10.0, 0.35)


## Damages every zombie in reach that isn't behind a wall. `edge` is the share left at the rim.
static func hurt(from: Node3D, center: Vector3, radius: float, damage: float, shove: float, edge: float) -> int:
	var space := from.get_world_3d().direct_space_state
	var hits := 0
	var own: Array[RID] = []               # a car that blows up is no cover from itself
	if from is Vehicle:
		own.append((from as Vehicle).get_rid())
	for z in (from.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		var chest := z.global_position + Vector3.UP * 1.1 * z.data.height_scale
		var distance := minf(center.distance_to(chest), center.distance_to(z.global_position))
		if distance > radius or not space.intersect_ray(PhysicsRayQueryParameters3D.create(center, chest, Layers.WORLD, own)).is_empty():
			continue
		strike(z, damage * lerpf(1.0, edge, distance / radius), chest - center, shove)
		hits += 1
	return hits


## One hit that throws a zombie back and interrupts it.
static func strike(z: Zombie, damage: float, direction: Vector3, shove: float) -> void:
	var push := Vector3(direction.x, 0, direction.z)
	push = push.normalized() if push.length() > 0.05 else Vector3.BACK
	var at := z.global_position + Vector3.UP * 1.2
	var dealt := z.health.take_damage(DamageInfo.create(damage, DamageInfo.Type.EXPLOSION, at, push, _whose(z)))
	Fx.damage_number(at, dealt, false, not z.is_alive())
	if z.is_alive():
		z.add_knockback(push * shove * z.data.knockback)
		z.stagger()


## Nobody else throws things about, so it was the player at this computer.
static func _whose(z: Zombie) -> Player:
	return z.manager.player if Net.active else null
