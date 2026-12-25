## Help Desk: up goes the drone.
extends SkillEffect


func start(player: Player, skill: SkillData) -> bool:
	for old in player.get_tree().get_nodes_in_group("drone"):      # nobody gets a swarm by waiting
		if old.follow == player:
			old.recall()
	var count := 1 + player.role.extra(skill)
	for i in count:
		var d := Drone.new()
		d.follow = player
		d.place = i
		d.damage = player.role.power(skill) * player.role.mult(&"turret_damage")
		d.reach = player.role.reach(skill)
		d.time_left = player.role.duration(skill)
		d.position = player.global_position + Vector3.UP * 1.2
		player.get_parent().add_child(d)
	player.model.kick(0.8)
	return true
