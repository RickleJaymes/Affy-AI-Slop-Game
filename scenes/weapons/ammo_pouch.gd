## Ammo reserves by type. Milestone 4 replaces this with inventory-backed ammo
## behind the same three methods (count / add / take).
class_name AmmoPouch
extends RefCounted

signal changed(ammo_type: StringName, amount: int)

var _counts := {}


func count(ammo_type: StringName) -> int:
	return _counts.get(ammo_type, 0)


func add(ammo_type: StringName, amount: int) -> void:
	_counts[ammo_type] = count(ammo_type) + amount
	changed.emit(ammo_type, _counts[ammo_type])


## Removes up to `amount` rounds and returns how many were actually taken.
func take(ammo_type: StringName, amount: int) -> int:
	var taken := mini(amount, count(ammo_type))
	if taken > 0:
		_counts[ammo_type] = count(ammo_type) - taken
		changed.emit(ammo_type, _counts[ammo_type])
	return taken
