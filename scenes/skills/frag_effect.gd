## Frag Out: a grenade that bounces and goes off after a short fuse.
extends SkillEffect

const FUSE := 1.7


func start(player: Player, skill: SkillData) -> bool:
	var from := throw_from(player, 15.0)
	var damage := player.role.power(skill)
	var radius := player.role.reach(skill)
	var grenade := Throwable.launch(player.get_parent(), Throwable.grenade_mesh(), from[0], from[1], FUSE)
	grenade.expired.connect(func() -> void: Blast.explode(grenade, grenade.global_position, radius, damage))
	return true
