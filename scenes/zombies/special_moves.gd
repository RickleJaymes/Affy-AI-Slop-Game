## What the special infected do. Stateless like the zombie states: everything lives on the Zombie.
class_name SpecialMoves

const WAIL_SOUND := preload("res://assets/audio/generated/wail.wav")
const SPIT_SOUND := preload("res://assets/audio/generated/acid_spit.wav")
const BURST_SOUND := preload("res://assets/audio/generated/gas_burst.wav")
const SLAM_SOUND := preload("res://assets/audio/generated/slam.wav")
const ACID := Color(0.55, 0.85, 0.12)


static func can_start(z: Zombie) -> bool:
	var s := z.data.special
	if z.special_wait > 0.0 or z.tier > 1 or not z.can_see_player:
		return false
	var d := z.distance_to_player()
	if d > s.max_range or (d < s.min_range):
		return false
	# Leaps and charges need level ground and can't reach up onto things.
	if s.kind in [SpecialData.Kind.POUNCE, SpecialData.Kind.CHARGE]:
		return not z.player().on_vehicle and absf(z.player().global_position.y - z.global_position.y) < 1.4 and z.has_clear_line()
	return z.has_clear_line()


## The warning.
static func announce(z: Zombie) -> void:
	match z.data.special.kind:
		SpecialData.Kind.WAIL:
			AudioManager.play_3d(WAIL_SOUND, z.eye_position(), 6.0, 0.04, 25.0, 140.0)
		SpecialData.Kind.SLAM, SpecialData.Kind.CHARGE:
			z.play_voice(Zombie.ALERT_SOUND, 4.0)
		_:
			z.play_voice(Zombie.ALERT_SOUND, 0.0)


## Returns how long the move takes once it has begun.
static func perform(z: Zombie) -> float:
	var s := z.data.special
	var player := z.player()
	z.hit_someone = false
	z.model.charging = false
	Net.horde.trick(z, player.global_position + player.velocity * 0.45)
	match s.kind:
		SpecialData.Kind.SPIT:
			var mouth := z.eye_position() - z.global_basis.z * 0.3
			AcidGlob.spit(z.manager, mouth, player.global_position + player.velocity * 0.45, s)
			AudioManager.play_3d(SPIT_SOUND, mouth, 2.0, 0.08, 10.0, 60.0)
			return 0.2
		SpecialData.Kind.POUNCE:
			var to := player.global_position + player.velocity * 0.25 - z.global_position
			var time := clampf(Vector2(to.x, to.z).length() / 11.0, 0.4, 0.85)
			z.leap = Vector3(to.x / time, 14.0 * time * 0.5 + to.y / time, to.z / time)
			return time + 0.1
		SpecialData.Kind.WAIL:
			for other in z.manager.alive_zombies():
				if other.global_position.distance_to(z.global_position) < s.radius:
					other.frenzy(9.0)
					other.hear(player.global_position)
			var spawner := z.get_tree().get_first_node_in_group("wave_spawner") as WaveSpawner
			if spawner:
				spawner.call_reinforcements(s.reinforcements)
			_show_wail(z)
			return 0.8
		SpecialData.Kind.BURST:
			z.health.take_damage(DamageInfo.create(99999.0, DamageInfo.Type.EXPLOSION, z.eye_position(), Vector3.UP, z))
			return 0.0
		SpecialData.Kind.SLAM:
			if z.distance_to_player() < s.radius + 1.5:
				_slam(z)
				return 0.3
	# Charge: straight ahead until it hits something.
	z.model.charging = true
	var ahead := -z.global_basis.z
	z.leap = Vector3(ahead.x, 0.0, ahead.z).normalized() * 10.5
	return 1.3


## While it is in the air or thundering along.
static func follow_through(z: Zombie, since: float) -> void:
	var s := z.data.special
	var player := z.player()
	var reach := 1.3 * z.data.width_scale
	if player.gap_to(z.global_position) < reach and absf(player.global_position.y - z.global_position.y) < 1.5 and not player.on_vehicle and not z.hit_someone:
		z.hit_someone = true
		var dir := z.leap.normalized()
		player.health.take_damage(DamageInfo.create(s.power * ZombieManager.fury, DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), dir, z))
		player.shove(Vector3(dir.x, 0.25, dir.z) * 7.0)
		z.leap *= 0.2
	if since > 0.15 and (z.is_on_wall() or (s.kind == SpecialData.Kind.POUNCE and z.is_on_floor())) or since > z.state_duration:
		if z.is_on_wall():
			_ram(z, s.power * 3.0)
		z.leap = Vector3.ZERO


## Something breakable in the way takes the hit.
static func _ram(z: Zombie, damage: float) -> void:
	for i in z.get_slide_collision_count():
		var hit := z.get_slide_collision(i)
		var wall := hit.get_collider() as Structure
		if wall:
			wall.health.take_damage(DamageInfo.create(damage * ZombieManager.fury, DamageInfo.Type.ZOMBIE, hit.get_position(), -hit.get_normal(), z))
			return


## Shockwave along the ground: jump, or stand on something, to escape it.
static func _slam(z: Zombie) -> void:
	var s := z.data.special
	var at := z.global_position - z.global_basis.z * 1.2
	_show_slam(z)
	for player in Party.standing(z.get_tree()):
		var off := player.global_position - at
		if off.length() < s.radius and (player.grounded() or player.vehicle) and not player.on_vehicle and absf(off.y) < 1.2:
			player.health.take_damage(DamageInfo.create(s.power * ZombieManager.fury, DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), off.normalized(), z))
			player.shove(Vector3(off.x, 0, off.z).normalized() * 6.0 + Vector3.UP * 2.5)
	var away := z.player().global_position - at
	for wall: Node in z.get_tree().get_nodes_in_group("structure"):
		if wall is Structure and (wall as Structure).global_position.distance_to(at) < s.radius:
			(wall as Structure).health.take_damage(DamageInfo.create(z.data.structure_damage * ZombieManager.fury, DamageInfo.Type.ZOMBIE, wall.global_position, away.normalized(), z))


## A gasbag comes apart: bad for everything close, mostly for other zombies.
static func burst(z: Zombie) -> void:
	var s := z.data.special
	var at := z.global_position + Vector3.UP
	show_burst(z)
	for player in Party.standing(z.get_tree()):
		var away := player.get_shoulder_position() - at
		if away.length() < s.radius:
			player.health.take_damage(DamageInfo.create(s.power * ZombieManager.fury * lerpf(1.0, 0.4, away.length() / s.radius), DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), away.normalized(), z))
			player.shove(Vector3(away.x, 0, away.z).normalized() * 5.0)
	Blast.hurt.call_deferred(z.manager.player, at, s.radius, s.power * 5.0, 9.0, 0.4)


# ---------------------------------------------------------------- what it looks like, also to guests

static func show_burst(z: Zombie) -> void:
	var s := z.data.special
	var at := z.global_position + Vector3.UP
	SkillFx.acid_burst(z.manager, at, s.radius)
	AudioManager.play_3d(BURST_SOUND, at, 8.0, 0.06, 18.0, 90.0)
	AcidPool.create(z.manager, z.global_position, s.radius * 0.6, 7.0, 5.0)


static func _show_wail(z: Zombie) -> void:
	SkillFx.ring(z.manager, z.global_position + Vector3.UP * 0.1, 14.0, Color(0.7, 0.75, 1.0), 0.6)


static func _show_slam(z: Zombie) -> void:
	var at := z.global_position - z.global_basis.z * 1.2
	var radius := z.data.special.radius
	SkillFx.dust(z.manager, at, radius)
	SkillFx.ring(z.manager, at + Vector3.UP * 0.1, radius, Color(1.0, 0.6, 0.35), 0.35)
	AudioManager.play_3d(SLAM_SOUND, at, 8.0, 0.05, 20.0, 90.0)
	var me := z.manager.player
	me.camera_rig.add_recoil(deg_to_rad(2.5) * clampf(1.0 - me.global_position.distance_to(at) / 20.0, 0.0, 1.0), 0.0, 1.0)


## Guest: the host's zombie does its trick now.
static func show(z: Zombie, target: Vector3) -> void:
	var s := z.data.special
	if s == null:
		return
	z.attack_landed = true
	z.state_time = maxf(z.state_time, s.windup)
	z.model.charging = s.kind == SpecialData.Kind.CHARGE
	match s.kind:
		SpecialData.Kind.SPIT:
			var mouth := z.eye_position() - z.global_basis.z * 0.3
			AcidGlob.spit(z.manager, mouth, target, s)
			AudioManager.play_3d(SPIT_SOUND, mouth, 2.0, 0.08, 10.0, 60.0)
		SpecialData.Kind.WAIL:
			_show_wail(z)
		SpecialData.Kind.SLAM:
			if z.global_position.distance_to(target) < s.radius + 1.5:
				_show_slam(z)
			else:
				z.model.charging = true
