## The looks of a sentry gun: tripod and a head that turns. Used by the gun itself, the shop
## window and the placement ghost.
class_name SentryModel

const HEAD_HEIGHT := 0.78

static var _stand_mesh: Mesh
static var _head_mesh: Mesh


## Adds the model to `into`, or to a new node. The part that turns is called "Head".
static func create(into: Node3D = null) -> Node3D:
	if _stand_mesh == null:
		_make_meshes()
	var base := into if into else Node3D.new()
	_add_mesh(base, _stand_mesh)
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = HEAD_HEIGHT
	base.add_child(head)
	_add_mesh(head, _head_mesh)
	return base


static func _add_mesh(parent: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 70.0
	parent.add_child(mi)


static func _make_meshes() -> void:
	var steel := Color(0.3, 0.31, 0.33)
	var dark := Color(0.06, 0.065, 0.07)
	var paint := Color(0.5, 0.3, 0.05)
	var stand := MeshKit.new()
	for i in 3:
		var out := Vector3(sin(i * TAU / 3.0), 0, -cos(i * TAU / 3.0))
		stand.rod(out * 0.4 + Vector3.UP * 0.02, Vector3.UP * 0.58, 0.018, steel, 0.8, 0.45)
		stand.block(Vector3(0.08, 0.025, 0.08), MeshKit.place(out * 0.4 + Vector3.UP * 0.012), dark, 0.0, 0.9, 0.006)
	stand.rod(Vector3(0, 0.42, 0), Vector3(0, HEAD_HEIGHT - 0.06, 0), 0.035, dark, 0.6, 0.5, 12)
	_stand_mesh = stand.commit()
	var head := MeshKit.new()
	head.block(Vector3(0.2, 0.17, 0.32), MeshKit.place(Vector3(0, 0.02, 0.02)), paint, 0.2, 0.55, 0.02)
	head.block(Vector3(0.11, 0.15, 0.2), MeshKit.place(Vector3(-0.16, 0.0, 0.05)), Color(0.12, 0.15, 0.09), 0.1, 0.6, 0.01)   # ammo box
	head.block(Vector3(0.05, 0.05, 0.09), MeshKit.place(Vector3(0.06, 0.13, -0.06)), dark, 0.2, 0.3, 0.008)       # camera
	head.rod(Vector3(0.06, 0.13, -0.104), Vector3(0.06, 0.13, -0.112), 0.016, Color(0.7, 0.05, 0.03), 0.0, 0.15, 12)
	for x: float in [-0.032, 0.032]:
		head.rod(Vector3(x, 0.02, -0.12), Vector3(x, 0.02, -0.52), 0.015, dark, 0.8, 0.35, 10)
	head.block(Vector3(0.11, 0.06, 0.05), MeshKit.place(Vector3(0, 0.02, -0.3)), steel, 0.8, 0.4, 0.008)
	_head_mesh = head.commit()
