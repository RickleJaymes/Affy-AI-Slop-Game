## The way out: scaffolding, doors and stairs against the wall at the end of Main Street, twelve metres to a
## stage. The town is saved with all of it standing; here it is hidden again and put up piece by piece.
class_name Tower
extends Node3D

const GROUP := "the_tower"
const PARTS := SectorMap.STAGES * 2
const HAMMER := preload("res://assets/audio/generated/build_place.wav")
const CREAK := preload("res://assets/audio/generated/structure_hit_wood.wav")

## Halves of a stage that stand, 0 to PARTS.
var built := -1


static func current(tree: SceneTree) -> Tower:
	return tree.get_first_node_in_group(GROUP) as Tower


func _init() -> void:
	name = "Tower"
	add_to_group(GROUP)


func _ready() -> void:
	set_built(0, false)


## How high somebody can stand on it.
func height() -> float:
	return built * SectorMap.STAGE_HEIGHT * 0.5


## `live` = it goes up right now, with noise and dust.
func set_built(count: int, live: bool) -> void:
	count = clampi(count, 0, PARTS)
	if count == built:
		return
	var from := built
	built = count
	for n: Node in get_tree().get_nodes_in_group("tower"):
		var stands: bool = n.get_meta("number") <= built
		if n is VisualInstance3D:
			n.visible = stands
		elif n is CollisionObject3D:
			n.collision_layer = Layers.WORLD if stands else 0
	if live and count > from:
		var at := SectorMap.TOWER + Vector3(-2.2, (count - 0.5) * 6.0, 0)
		AudioManager.play_3d(CREAK, at, 2.0)
		AudioManager.play_3d(HAMMER, at, 4.0)
		_dust(at)


func knock() -> void:
	AudioManager.play_3d(HAMMER, SectorMap.TOWER + Vector3(-2.2, minf((built + 0.5) * 6.0, 30.0), randf_range(-4.0, 4.0)), 3.0, 0.2)


func _dust(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 40
	p.lifetime = 2.6
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.0, 3.0, 5.0)
	p.direction = Vector3.DOWN
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, -0.8, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.16
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.42, 0.32)
	mesh.material = m
	p.mesh = mesh
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
