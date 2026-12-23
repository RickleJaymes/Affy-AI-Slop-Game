## It Ain't Got No Gas In It: now it does. A full can that bursts into flames where it lands.
extends SkillEffect

const SPLASH := preload("res://assets/audio/generated/gas_burst.wav")

static var _mesh: Mesh


func start(player: Player, skill: SkillData) -> bool:
	var from := throw_from(player, 14.0)
	for i in 1 + player.role.extra(skill):
		_throw(player, skill, from[0], from[1].rotated(Vector3.UP, 0.3 * i * (1 if i % 2 else -1)) * (1.0 - i * 0.1))
	return true


func _throw(player: Player, skill: SkillData, at: Vector3, speed: Vector3) -> void:
	var fire := blaze(player, skill)
	var damage := fire.damage * 2.0
	var parent := player.get_parent()
	var can := Throwable.launch(parent, can_mesh(), at, speed, 6.0)
	can.landed.connect(func(spot: Vector3, _normal: Vector3) -> void:
		AudioManager.play_3d(SPLASH, spot, 3.0, 0.08, 14.0, 80.0)
		SkillFx.explosion(parent, spot, fire.radius * 0.7)
		Blast.hurt(can, spot + Vector3.UP * 0.3, fire.radius, damage, 6.0, 0.4)
		FirePool.light(parent, spot, fire)
		can.queue_free(), CONNECT_ONE_SHOT)


## The fire such a skill leaves behind.
static func blaze(player: Player, skill: SkillData) -> ThrownData:
	var fire := ThrownData.new()
	fire.kind = ThrownData.Kind.FIRE
	fire.damage = player.role.power(skill)
	fire.radius = player.role.reach(skill)
	fire.burn_time = 9.0
	return fire


static func can_mesh() -> Mesh:
	if _mesh == null:
		var k := MeshKit.new()
		var red := Color(0.42, 0.045, 0.03)
		k.block(Vector3(0.26, 0.32, 0.12), MeshKit.place(Vector3.ZERO), red, 0.25, 0.5, 0.025)
		k.block(Vector3(0.14, 0.03, 0.035), MeshKit.place(Vector3(-0.02, 0.195, 0)), red * 0.8, 0.25, 0.5, 0.008)
		k.rod(Vector3(0.09, 0.15, 0), Vector3(0.15, 0.25, 0), 0.02, Color(0.08, 0.08, 0.08), 0.1, 0.6, 10)
		for s: float in [-1.0, 1.0]:
			k.block(Vector3(0.18, 0.018, 0.006), MeshKit.place(Vector3(0, 0, s * 0.061), Vector3(0, 0, 0.75)), red * 0.7, 0.25, 0.5, 0.002)
			k.block(Vector3(0.18, 0.018, 0.006), MeshKit.place(Vector3(0, 0, s * 0.061), Vector3(0, 0, -0.75)), red * 0.7, 0.25, 0.5, 0.002)
		_mesh = k.commit()
	return _mesh
