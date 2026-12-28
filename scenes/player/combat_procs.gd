## Things that happen on top of the player's hits: fire, lightning, bursting corpses, healing.
## Chances and amounts come from perks and boons through PlayerRole.
class_name CombatProcs

const ZAP := preload("res://assets/audio/generated/zap.wav")
const CHAIN_REACH := 7.0
const CHAIN_DAMAGE := 45.0
const BURST_RADIUS := 3.6
const BURST_DAMAGE := 110.0


## Damage factor for one hit.
static func strength(player: Player, target: Zombie) -> float:
	var role := player.role
	var m := role.ambush_mult(target)
	if randf() < role.bonus(&"crit"):
		m *= 2.0
	if player.health.health < player.health.max_health * 0.35:
		m *= role.mult(&"last_stand")
	return m


static func on_hit(player: Player, z: Zombie, type: DamageInfo.Type, killed: bool, at: Vector3) -> void:
	var role := player.role
	if killed:
		player.stats.restore(role.bonus(&"kill_stamina"))
		role.hurry_skills(role.bonus(&"kill_cooldown"))
		if type == DamageInfo.Type.BULLET:
			player.health.heal(role.bonus(&"gun_kill_heal"))
		if randf() < role.bonus(&"kill_blast"):
			Blast.explode.call_deferred(z.manager.player, z.global_position + Vector3.UP * 0.4, BURST_RADIUS, BURST_DAMAGE)
	else:
		if randf() < role.bonus(&"burn_chance"):
			z.ignite(4.0)
		if not z.data.boss and z.health.health < z.health.max_health * role.bonus(&"execute"):
			z.health.take_damage(DamageInfo.create(99999.0, type, at, -player.global_basis.z, player))
	if randf() < role.bonus(&"chain"):
		_chain(player, z, at)


## Jumps to the three closest zombies.
static func _chain(player: Player, from: Zombie, at: Vector3) -> void:
	var near := from.manager.alive_zombies().filter(func(o: Zombie) -> bool: return o != from and o.global_position.distance_to(from.global_position) < CHAIN_REACH)
	near.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.global_position.distance_squared_to(from.global_position) < b.global_position.distance_squared_to(from.global_position))
	var last := at
	for o: Zombie in near.slice(0, 3):
		SkillFx.spark(player.get_parent(), last, o.eye_position())
		last = o.eye_position()
		Blast.strike(o, CHAIN_DAMAGE, o.global_position - from.global_position, 2.0)
	if not near.is_empty():
		AudioManager.play_3d(ZAP, at, -6.0, 0.1, 9.0, 50.0)


## What an attack on the player is worth after dodging; also hits back.
static func defend(player: Player, info: DamageInfo) -> float:
	var role := player.role
	if info.type == DamageInfo.Type.STARVATION:       # nobody dodges hunger or their own blood
		return 1.0
	if info.amount < Struggle.DEADLY and randf() < role.bonus(&"dodge"):
		Events.notice.emit("Dodged", Events.NOTICE_INFO)
		return 0.0
	var z := info.source as Zombie
	if z and z.is_alive() and role.bonus(&"thorns") > 0.0 and z.distance_to_player() < 3.5:
		Blast.strike.call_deferred(z, role.bonus(&"thorns"), z.global_position - player.global_position, 4.0)
	return 1.0
