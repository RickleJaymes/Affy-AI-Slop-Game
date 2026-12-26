## The nine parts that fences of sheet metal cut the walled town into. The way leads through them one after the
## other; the gate to the next opens when the story gets there. Nothing dead walks where nobody can go yet.
class_name Sectors
extends Node3D

const GROUP := "sectors"

## How many of them can be walked into.
var open := 1
var gates: Array[SectorGate] = []


static func current(tree: SceneTree) -> Sectors:
	return tree.get_first_node_in_group(GROUP) as Sectors


## 1 to 9.
static func of(at: Vector3) -> int:
	for a: Array in SectorMap.AREAS:
		if at.x >= a[1] and at.x < a[1] + a[3] and at.z >= a[2] and at.z < a[2] + a[4]:
			return a[0]
	return 9


## Can this place be reached yet? Always, where there are no sectors (the test range).
static func is_open(tree: SceneTree, at: Vector3) -> bool:
	var s := current(tree)
	return s == null or of(at) <= s.open


func _ready() -> void:
	add_to_group(GROUP)
	var marks := get_tree().get_nodes_in_group("sector_gate")
	marks.sort_custom(func(a: Node, b: Node) -> bool: return a.get_meta("index") < b.get_meta("index"))
	for m: Node3D in marks:
		var g := SectorGate.new()
		add_child(g)
		g.global_transform = m.global_transform
		gates.append(g)
	for m: Node3D in get_tree().get_nodes_in_group("hide_spot"):
		HideSpot.make(self, m.global_transform, m.get_meta("what"))
	for m: Node3D in get_tree().get_nodes_in_group("shelter"):
		var s := Shelter.new()
		s.index = m.get_meta("index")
		add_child(s)
		s.global_transform = m.global_transform


## Everything up to this sector is open. `live` = it is happening right now.
func open_up_to(number: int, live: bool) -> void:
	open = maxi(open, number)
	for i in gates.size():
		if SectorMap.gate_opens(i) <= open:
			gates[i].open(live)
