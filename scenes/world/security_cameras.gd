## Every security camera in town (map markers `cctv`). One node turns them all, and only those near the player.
class_name SecurityCameras
extends Node3D

const NEAR := 30.0

var cameras: Array[WatchCamera] = []
var _player: Player


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	for m: Node3D in get_tree().get_nodes_in_group("cctv"):
		var cam := WatchCamera.new()
		add_child(cam)
		cam.global_transform = m.global_transform
		cam.scale = Vector3.ONE * 1.5
		cameras.append(cam)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var eyes := _player.global_position + Vector3.UP * 1.5
	for cam in cameras:
		if cam.global_position.distance_squared_to(eyes) < NEAR * NEAR:
			cam.watch(eyes, delta)
