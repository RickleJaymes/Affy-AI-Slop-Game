## Sentry Gun: sets up an automatic gun in front of the player.
extends SkillEffect


func start(player: Player, skill: SkillData) -> bool:
	# A little to the right, so the character doesn't hide it.
	var ahead := Basis(Vector3.UP, player.camera_rig.yaw - 0.55) * Vector3.FORWARD
	var space := player.get_world_3d().direct_space_state
	var chest := player.global_position + Vector3.UP * 0.9
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + ahead * 1.75, Layers.WORLD | Layers.STRUCTURE))
	var spot := chest + ahead * 1.35
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 2.2, Layers.WORLD | Layers.STRUCTURE))
	if wall or ground.is_empty() or ground.normal.y < 0.85:
		Events.notice.emit("No room for the sentry gun here", Events.NOTICE_WARN)
		return false
	var gun := SentryGun.new()
	gun.damage = player.role.power(skill) * player.role.mult(&"turret_damage")
	gun.reach = player.role.reach(skill)
	gun.time_left = player.role.duration(skill)
	gun.position = ground.position
	gun.rotation.y = player.camera_rig.yaw
	player.get_parent().add_child(gun)
	return true
