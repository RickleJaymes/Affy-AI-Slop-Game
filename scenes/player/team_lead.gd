## Team Lead: the more of his people are at work around him, the better he is. Friends count, and so
## do turrets, drones and zombies he has talked into it.
extends RoleHabit

const REACH := 20.0
const MOST := 5
const EACH := 0.06
const EVERY := 0.4

var crew := 0

var _wait := 0.0
var _player: Player


func start(player: Player) -> void:
	_player = player


func tick(player: Player, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	var now := mini(_count(player), most())
	if now != crew:
		crew = now
		modifiers = {&"gun_damage": EACH * crew, &"reload_speed": EACH * crew, &"damage_taken": -0.03 * crew}
		player.role.refresh()


func _count(player: Player) -> int:
	var here := player.global_position
	var n := Party.standing(player.get_tree()).filter(func(p: Player) -> bool: return p != player and p.global_position.distance_to(here) < REACH).size()
	for s: Node3D in player.get_tree().get_nodes_in_group("sentry"):
		n += int(s.global_position.distance_to(here) < REACH)
	for z in (player.get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		n += int(z.is_hacked() and z.global_position.distance_to(here) < REACH)
	return n


func most() -> int:
	return MOST + int(_player.role.bonus(&"crew_size"))


func active() -> bool:
	return crew > 0


func ratio() -> float:
	return crew / float(most())


func title() -> String:
	return "TEAM OF %d" % (crew + 1)


func icon() -> StringName:
	return &"headset"


func color() -> Color:
	return _player.role.data.color


func shakes() -> bool:
	return false
