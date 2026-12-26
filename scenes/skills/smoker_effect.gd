## The Smoker: sets his barrel smoker down. Everything dead smells it.
extends SkillEffect


func start(player: Player, skill: SkillData) -> bool:
	var ahead := Basis(Vector3.UP, player.camera_rig.yaw) * Vector3.FORWARD
	var space := player.get_world_3d().direct_space_state
	var chest := player.global_position + Vector3.UP * 0.9
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + ahead * 3.0, Layers.WORLD | Layers.STRUCTURE))
	var spot: Vector3 = wall.position - ahead * 0.6 if wall else chest + ahead * 2.6
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 3.0, Layers.WORLD | Layers.STRUCTURE))
	if ground.is_empty() or ground.normal.y < 0.8:
		Events.notice.emit("No room for the smoker here", Events.NOTICE_WARN)
		return false
	var smoker := Smoker.new()
	smoker.fire = preload("res://scenes/skills/gas_can_effect.gd").blaze(player, skill)
	smoker.fire.burn_time = player.role.duration(skill)
	smoker.blast = Smoker.BLAST * player.role.bonus(&"smoker_blast")
	smoker.position = ground.position
	smoker.rotation.y = player.camera_rig.yaw
	player.get_parent().add_child(smoker)
	return true
