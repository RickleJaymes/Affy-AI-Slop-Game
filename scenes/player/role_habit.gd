## A passive ability that does something by itself, instead of only changing numbers.
class_name RoleHabit
extends RefCounted

var modifiers := {}          ## like PerkData, while it is active


func start(_player: Player) -> void:
	pass


func stop(_player: Player) -> void:
	pass


func tick(_player: Player, _delta: float) -> void:
	pass


func active() -> bool:
	return false


## Shown as a bar over the level, 0..1.
func ratio() -> float:
	return 0.0


func title() -> String:
	return ""


func icon() -> StringName:
	return &"rage"


func color() -> Color:
	return Color(1.0, 0.2, 0.1)


func shakes() -> bool:
	return active()


## Whether the title is written beside the bar.
func shows_title() -> bool:
	return active()
