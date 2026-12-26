## Foot Snares: spring traps with teeth. Whoever steps into one stays there for a while, and doesn't
## know what holds them. No bang, no fire.
extends SkillEffect

const TRIGGER := 0.95
const LIFE := 240.0
const SNAP := preload("res://assets/audio/generated/dry_fire.wav")

static var _mesh: Mesh


func start(player: Player, skill: SkillData) -> bool:
	var from := throw_from(player, 6.0)
	var count := skill.count + player.role.extra(skill)
	for i in count:
		_lay(player, from[0], from[1].rotated(Vector3.UP, -(i - (count - 1) * 0.5) * 0.42), player.role.power(skill))
	return true


func _lay(player: Player, at: Vector3, speed: Vector3, seconds: float) -> void:
	var trap := Throwable.launch(player.get_parent(), _shape(), at, speed, LIFE)
	trap.pulse_every = 0.12
	trap.pulsed.connect(func() -> void:
		for z in (trap.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
			if z.global_position.distance_to(trap.global_position) < TRIGGER:
				z.freeze(seconds * (0.4 if z.data.boss else 1.0))
				Blast.strike(z, 30.0, Vector3.UP, 0.0)
				AudioManager.play_3d(SNAP, trap.global_position, 2.0, 0.05, 6.0, 20.0)
				trap.queue_free()
				return)


static func _shape() -> Mesh:
	if _mesh == null:
		var k := MeshKit.new()
		var iron := Color(0.16, 0.14, 0.13)
		k.rod(Vector3(0, -0.045, 0), Vector3(0, -0.025, 0), 0.07, iron, 0.7, 0.6, 12)
		k.rod(Vector3(-0.24, -0.04, 0), Vector3(0.24, -0.04, 0), 0.012, iron, 0.7, 0.6, 6)
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			var p := Vector3(cos(a), 0, sin(a)) * 0.19
			k.rod(p, Vector3(cos(b), 0, sin(b)) * 0.19, 0.011, iron, 0.7, 0.55, 6)
			k.rod(p, p * 0.9 + Vector3.UP * 0.05, 0.007, iron * 1.4, 0.7, 0.5, 4)
		_mesh = k.commit()
	return _mesh
