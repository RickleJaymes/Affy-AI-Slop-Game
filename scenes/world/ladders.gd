## The few ladders that lead up to a flat roof, the only places in town where none of the dead can get at anybody.
## Whoever climbs has no hands free, and the first two metres are low enough for theirs. Markers say where they stand:
## at the foot, looking at the wall, with the height of the roof's edge (see Kit.roof_ladder).
class_name Ladders
extends Node3D

const IN := 1.1                       ## metres from the edge to where one stands on top
const OFF := 0.42                     ## and from the wall while on it


func _ready() -> void:
	name = "Ladders"
	add_to_group("ladders")
	for m: Node3D in get_tree().get_nodes_in_group("roof_ladder"):
		var up: float = m.get_meta(&"height")
		var wall := -m.global_basis.z
		var foot := m.global_position
		var on := foot + wall * (0.62 - OFF)
		var edge := on + Vector3.UP * (up + 0.1)
		var top := foot + wall * (0.62 + IN) + Vector3.UP * (up + 0.1)
		_offer("Climb up", foot + Vector3.UP * 1.0 + wall * 0.35, [on, edge, top], wall)
		_offer("Climb down", top + Vector3.UP * 0.4 - wall * 0.4, [edge, on, foot], wall)


func _offer(prompt: String, at: Vector3, way: Array[Vector3], wall: Vector3) -> void:
	var it := Interactable.create(Vector3(1.1, 1.8, 1.1), at, prompt)
	it.around_solid = true
	it.interacted.connect(func(p: Player) -> void: p.climb(way, atan2(-wall.x, -wall.z)))
	add_child(it)
