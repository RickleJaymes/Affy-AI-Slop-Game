## Everybody who plays: the player at this computer and the friends' bodies.
class_name Party


static func me(tree: SceneTree) -> Player:
	return tree.get_first_node_in_group("player") as Player


## The own player first. In a game alone that is the only one.
static func all(tree: SceneTree) -> Array[Player]:
	var list: Array[Player] = []
	var own := me(tree)
	if own:
		list.append(own)
	if Net.active:
		for t: Teammate in tree.get_nodes_in_group("teammate"):
			if not t.is_queued_for_deletion():
				list.append(t)
	return list


## Those still on their feet, and whoever is there if nobody is.
static func standing(tree: SceneTree) -> Array[Player]:
	var everybody := all(tree)
	var up := everybody.filter(func(p: Player) -> bool: return not p.health.is_dead())
	return up if not up.is_empty() else everybody


static func nearest(tree: SceneTree, at: Vector3) -> Player:
	var best: Player = null
	var distance := INF
	for p in standing(tree):
		var d := p.global_position.distance_squared_to(at)
		if d < distance:
			best = p
			distance = d
	return best


## Whether somebody on their feet is within `reach` of a place.
static func anybody_near(tree: SceneTree, at: Vector3, reach: float) -> bool:
	return standing(tree).any(func(p: Player) -> bool: return p.global_position.distance_to(at) < reach)


static func random(tree: SceneTree) -> Player:
	return standing(tree).pick_random()
