## A security camera that can't take its eye off the player.
class_name WatchCamera
extends Node3D

const RANGE := 16.0
const REST := Vector3(-0.35, 0, 0)

static var _bracket: ArrayMesh
static var _head_mesh: ArrayMesh

var player: Player

var _head := Node3D.new()
var _time := randf() * 20.0


func _ready() -> void:
	if _bracket == null:
		_make_meshes()
	_show(_bracket, self)
	_head.position = Vector3(0, -0.12, -0.14)
	_head.rotation = REST
	add_child(_head)
	_show(_head_mesh, _head)


func _show(mesh: ArrayMesh, parent: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 40.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var distance := global_position.distance_to(player.global_position)
	if distance > 45.0:
		return
	_time += delta
	var goal := REST + Vector3(0, sin(_time * 0.5) * 0.8, 0)
	if distance < RANGE:
		var to := to_local(player.global_position + Vector3.UP * 1.5) - _head.position
		goal = Vector3(clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 0.5), clampf(atan2(-to.x, -to.z), -1.5, 1.5), 0)
	_head.rotation = _head.rotation.lerp(goal, 1.0 - exp(-5.0 * delta))


static func _make_meshes() -> void:
	var white := Color(0.8, 0.8, 0.78)
	var black := Color(0.02, 0.02, 0.022)
	var k := MeshKit.new()
	k.block(Vector3(0.1, 0.12, 0.03), MeshKit.place(Vector3(0, 0, -0.015)), white, 0.0, 0.5)
	k.rod(Vector3(0, 0, -0.02), Vector3(0, -0.02, -0.14), 0.014, white, 0.0, 0.5)
	k.rod(Vector3(0, -0.02, -0.14), Vector3(0, -0.12, -0.14), 0.014, white, 0.0, 0.5)
	_bracket = k.commit()
	k = MeshKit.new()
	k.block(Vector3(0.095, 0.085, 0.26), MeshKit.place(Vector3(0, 0, -0.03)), white, 0.0, 0.45, 0.018)
	k.block(Vector3(0.115, 0.014, 0.3), MeshKit.place(Vector3(0, 0.05, -0.05)), white, 0.0, 0.5, 0.004)
	k.rod(Vector3(0, 0, -0.15), Vector3(0, 0, -0.178), 0.036, black, 0.0, 0.25, 14)
	k.rod(Vector3(0, 0, -0.17), Vector3(0, 0, -0.182), 0.022, Color(0.03, 0.04, 0.07), 0.0, 0.08, 12)
	_head_mesh = k.commit()
	var lamp := BoxMesh.new()          # recording
	lamp.size = Vector3(0.018, 0.018, 0.006)
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color(2.2, 0.1, 0.06)
	_head_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _moved(lamp.get_mesh_arrays(), Vector3(0.034, 0.03, -0.162)))
	_head_mesh.surface_set_material(_head_mesh.get_surface_count() - 1, red)


static func _moved(arrays: Array, by: Vector3) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += by
	arrays[Mesh.ARRAY_VERTEX] = verts
	return arrays
