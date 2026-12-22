## A place worth going to. Shown on the compass, both maps and in the view (see WaypointLayer).
class_name Waypoint
extends Marker3D

var label := ""
var color := HudDraw.AMBER
var active := true


static func create(parent: Node, p_label: String, p_color: Color, at: Vector3) -> Waypoint:
	var w := Waypoint.new()
	w.label = p_label
	w.color = p_color
	w.position = at
	w.add_to_group("waypoint")
	parent.add_child(w)
	return w


static func all(tree: SceneTree) -> Array[Waypoint]:
	var list: Array[Waypoint] = []
	for w: Waypoint in tree.get_nodes_in_group("waypoint"):
		if w.active and not w.is_queued_for_deletion():
			list.append(w)
	return list
