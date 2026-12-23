## Frag Out: a grenade that bounces and goes off after a short fuse.
extends SkillEffect

const FUSE := 1.7


func start(player: Player, skill: SkillData) -> bool:
	var from := throw_from(player, 15.0)
	for i in 1 + player.role.extra(skill):
		_toss(player, skill, from[0], from[1].rotated(Vector3.UP, i * 0.22) * (1.0 - i * 0.12))
	return true


func _toss(player: Player, skill: SkillData, at: Vector3, speed: Vector3) -> void:
	var damage := player.role.power(skill)
	var radius := player.role.reach(skill)
	var grenade := Throwable.launch(player.get_parent(), _shape(), at, speed, FUSE)
	grenade.expired.connect(func() -> void: Blast.explode(grenade, grenade.global_position, radius, damage))


func _shape() -> Mesh:
	return Throwable.grenade_mesh()
