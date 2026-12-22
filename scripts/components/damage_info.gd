## Everything a damage receiver might want to know about a hit.
class_name DamageInfo
extends RefCounted

enum Type { BULLET, MELEE, EXPLOSION, ZOMBIE, ENVIRONMENT, STARVATION, FIRE }

var amount := 0.0
var type := Type.BULLET
var position := Vector3.ZERO
var direction := Vector3.FORWARD
var impulse := 0.0
var is_headshot := false
var source: Node = null


static func create(p_amount: float, p_type: Type, p_position: Vector3, p_direction: Vector3, p_source: Node) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = p_amount
	info.type = p_type
	info.position = p_position
	info.direction = p_direction
	info.source = p_source
	return info
