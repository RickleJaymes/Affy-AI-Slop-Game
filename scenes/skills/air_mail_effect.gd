## Air Mail: Fort Maybe has a mortar and no patience. Shells rain down where the player looks.
extends SkillEffect

const WHISTLE := preload("res://assets/audio/generated/incoming.wav")
const SHELLS := 10
const FIRST := 0.9
const PACE := 0.24
const SCATTER := 6.5
const FARTHEST := 55.0


func start(player: Player, skill: SkillData) -> bool:
	var aim := player.camera_rig.get_aim_ray()
	var space := player.get_world_3d().direct_space_state
	var end: Vector3 = aim.origin + aim.direction * FARTHEST
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(aim.origin, end, Layers.WORLD | Layers.STRUCTURE))
	var target: Vector3 = hit.position if hit else end
	if not hit or hit.normal.y < 0.6:                       # into the sky or at a wall: the ground below
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(target - aim.direction * 0.6 + Vector3.UP, target + Vector3.DOWN * 60.0, Layers.WORLD))
		if ground:
			target = ground.position
	AudioManager.play_3d(WHISTLE, target + Vector3.UP * 4.0, 4.0, 0.0, 30.0, 160.0)
	SkillFx.ring(player.get_parent(), target + Vector3.UP * 0.15, SCATTER, player.role.data.color, 1.0)
	var salvo := player.create_tween()
	salvo.tween_interval(FIRST)
	for i in SHELLS:
		var spot := target + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * SCATTER * sqrt(i / float(SHELLS))
		salvo.tween_callback(func() -> void: Net.as_ghost(player is Teammate, spot, _land.bind(player, skill, spot)))
		salvo.tween_interval(PACE)
	return true


func _land(player: Player, skill: SkillData, spot: Vector3) -> void:
	Fx.tracer(spot + Vector3(3, 30, 2), spot)
	Blast.explode(player, spot, player.role.reach(skill), player.role.power(skill))
