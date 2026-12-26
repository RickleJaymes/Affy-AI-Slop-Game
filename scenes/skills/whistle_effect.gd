## Moist's Whistle: it comes from over there. The dead go and look, and stay a while.
extends SkillEffect

const SOUND := preload("res://assets/audio/generated/decoy_beep.wav")
const EVERY := 0.6


func start(player: Player, skill: SkillData) -> bool:
	var aim := player.camera_rig.get_aim_ray()
	var far: Vector3 = aim.origin + aim.direction * 32.0
	var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(player.get_shoulder_position(), far, Layers.WORLD | Layers.STRUCTURE))
	var spot: Vector3 = hit.position if hit else far
	var manager := player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	spot = Ground.nearest(manager.nav_map, spot)
	var reach := player.role.reach(skill)
	var call := manager.create_tween()
	for i in roundi(player.role.power(skill) / EVERY):
		call.tween_callback(func() -> void:
			if i % 5 == 0:
				AudioManager.play_3d(SOUND, spot + Vector3.UP, 4.0, 0.0, 14.0, 60.0)
			if Net.guest:
				return
			for z in manager.alive_zombies():
				if z.global_position.distance_to(spot) <= reach:
					z.lure(spot, EVERY * 2.5))
		call.tween_interval(EVERY)
	return true
