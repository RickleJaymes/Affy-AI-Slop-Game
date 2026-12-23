## Hot Potato: straight out of the coals, with something extra in it.
extends "res://scenes/skills/frag_effect.gd"

const FIRE_SHARE := 0.22         ## of the blast, every second in the embers

static var _spud: Mesh


## Three from one hand, and the ground keeps burning where they went off.
func start(player: Player, skill: SkillData) -> bool:
	var from := throw_from(player, 15.0)
	var count := 3 + player.role.extra(skill)
	for i in count:
		_toss(player, skill, from[0], from[1].rotated(Vector3.UP, (i - (count - 1) * 0.5) * -0.26) * (1.0 if i % 2 else 0.86))
	return true


func _toss(player: Player, skill: SkillData, at: Vector3, speed: Vector3) -> void:
	var potato := Throwable.launch(player.get_parent(), _shape(), at, speed, FUSE)
	var damage := player.role.power(skill)
	var radius := player.role.reach(skill)
	var embers := ThrownData.new()
	embers.damage = damage * FIRE_SHARE
	embers.radius = radius * 0.5
	embers.burn_time = 5.0
	potato.expired.connect(func() -> void:
		Blast.explode(potato, potato.global_position, radius, damage)
		FirePool.light(potato.get_parent(), potato.global_position, embers))


func _shape() -> Mesh:
	if _spud == null:
		var k := MeshKit.new()
		var foil := Color(0.5, 0.5, 0.52)
		k.lathe([Vector2(0, -0.08), Vector2(0.034, -0.068), Vector2(0.052, -0.03), Vector2(0.056, 0.01), Vector2(0.046, 0.05), Vector2(0.026, 0.074), Vector2(0, 0.08)], MeshKit.place(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)), foil, 0.85, 0.35, 12)
		k.block(Vector3(0.05, 0.03, 0.1), MeshKit.place(Vector3(0, 0.038, 0)), Color(0.75, 0.55, 0.2), 0.0, 0.8, 0.012)
		k.rod(Vector3(0, 0.05, 0), Vector3(0.015, 0.11, 0.01), 0.005, Color(0.7, 0.12, 0.05), 0.0, 0.8, 6)
		_spud = k.commit()
	return _spud
