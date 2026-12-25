## What an active skill does. One instance per skill and run; numbers come from SkillData through
## PlayerRole, so perks can change them.
class_name SkillEffect
extends RefCounted


## Returns false if the skill can't be used here (nothing is spent then).
func start(_player: Player, _skill: SkillData) -> bool:
	return true


## Every physics tick, used or not, while its owner is at this computer.
func watch(_player: Player, _delta: float) -> void:
	pass


## Every physics tick while the skill lasts.
func tick(_player: Player, _skill: SkillData, _delta: float) -> void:
	pass


## The skill ran out, or was cut short.
func stop(_player: Player) -> void:
	pass


## Where thrown things leave the hand, and how fast.
static func throw_from(player: Player, speed: float) -> Array[Vector3]:
	var aim := player.camera_rig.get_aim_ray()
	var dir: Vector3 = (aim.direction + Vector3.UP * 0.28).normalized()
	player.model.kick(1.2)
	return [player.get_shoulder_position() + dir * 0.35, dir * speed + player.velocity * 0.4]
