## Firewall: puts one up in front of Lapper.
extends SkillEffect

const AHEAD := 2.8


func start(player: Player, skill: SkillData) -> bool:
	var ahead := Basis(Vector3.UP, player.camera_rig.yaw) * Vector3.FORWARD
	var space := player.get_world_3d().direct_space_state
	var chest := player.global_position + Vector3.UP * 0.9
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + ahead * AHEAD, Layers.WORLD | Layers.STRUCTURE))
	var spot: Vector3 = wall.position - ahead * 0.3 if wall else chest + ahead * AHEAD
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 4.0, Layers.WORLD | Layers.STRUCTURE))
	if ground.is_empty():
		Events.notice.emit("Nothing here to put a firewall on", Events.NOTICE_WARN)
		return false
	var f := Firewall.new()
	f.width = player.role.reach(skill)
	f.damage = player.role.power(skill)
	f.time_left = player.role.duration(skill)
	f.position = ground.position
	f.rotation.y = player.camera_rig.yaw
	player.get_parent().add_child(f)
	player.model.kick(1.0)
	return true
