## Mine Field: a handful of mines thrown ahead; each goes off when a zombie comes close.
extends SkillEffect

const TRIGGER := 1.9
const LIFE := 90.0
const ARMED := preload("res://assets/audio/generated/decoy_beep.wav")


func start(player: Player, skill: SkillData) -> bool:
	var count := 3 + int(player.role.bonus(&"mines_count"))
	var from := throw_from(player, 9.0)
	for i in count:
		var side := (i - (count - 1) * 0.5) * 0.34
		_lay(player, from[0], from[1].rotated(Vector3.UP, -side) * (1.0 if i % 2 else 0.8), skill)
	return true


func _lay(player: Player, at: Vector3, speed: Vector3, skill: SkillData) -> void:
	var radius := player.role.reach(skill)
	var damage := player.role.power(skill)
	var mine := Throwable.launch(player.get_parent(), Throwable.mine_mesh(), at, speed, LIFE)
	mine.add_to_group("mine")
	mine.pulse_every = 0.15
	mine.landed.connect(func(_at: Vector3, _n: Vector3) -> void: AudioManager.play_3d(ARMED, mine.global_position, -10.0, 0.1, 5.0, 25.0), CONNECT_ONE_SHOT)
	mine.pulsed.connect(func() -> void:
		for z in (mine.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
			if z.global_position.distance_to(mine.global_position) < TRIGGER:
				Blast.explode(mine, mine.global_position, radius, damage)
				mine.queue_free()
				return)
