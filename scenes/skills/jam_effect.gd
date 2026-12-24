## Get Out the Jam: runs flat out, through everybody. Whoever is brushed aside stumbles.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/slam_swing.wav")
const ELBOW := 1.25          ## metres
const PUFF_EVERY := 0.16

var _brushed := {}
var _puff := 0.0


func start(player: Player, _skill: SkillData) -> bool:
	_brushed.clear()
	if player is Teammate:
		SkillFx.dust(player.get_parent(), player.global_position, 1.0)
		return true
	AudioManager.play_2d(SOUND, -2.0, 0.0)
	player.stats.restore(1000.0)
	SkillFx.ring(player.get_parent(), player.global_position + Vector3.UP * 0.12, 4.0, player.role.data.color, 0.4)
	return true


func tick(player: Player, skill: SkillData, delta: float) -> void:
	player.collision_mask &= ~Layers.ZOMBIE
	_puff -= delta
	if player.get_horizontal_speed() < 5.0:
		return
	if _puff <= 0.0:
		_puff = PUFF_EVERY
		SkillFx.dust(player.get_parent(), player.global_position, 0.6)
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if _brushed.has(z) or z.global_position.distance_to(player.global_position) > ELBOW:
			continue
		_brushed[z] = true
		Blast.strike(z, player.role.power(skill), (z.global_position - player.global_position).normalized() + player.velocity.normalized() * 0.5, 7.0)


func stop(player: Player) -> void:
	player.collision_mask |= Layers.ZOMBIE
