## A swing on the playground. One of the two is in use, until somebody comes to see by whom.
class_name Swing
extends Node3D

const CREAK := preload("res://assets/audio/generated/swing.wav")
const PERIOD := 2.7
const SHY := 7.5              ## stops when the player is this close
const BOLD := 15.0            ## starts again from here

var in_use := false
var swing := 0.0              ## radians

var _time := 0.0
var _player: Player


static func create(p_in_use: bool) -> Swing:
	var s := Swing.new()
	s.in_use = p_in_use
	return s


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var k := MeshKit.new()
	for x: float in [-0.2, 0.2]:
		k.rod(Vector3(x, 0, 0), Vector3(x, -1.9, 0), 0.01, Color(0.3, 0.3, 0.3), 0.8, 0.5, 4)
	k.board(Vector3(0.46, 0.04, 0.2), MeshKit.place(Vector3(0, -1.9, 0)), Color(0.5, 0.42, 0.34))
	k.instance(self, Vector3.ZERO, 70.0)
	swing = 0.36 if in_use else 0.0


func _process(delta: float) -> void:
	if not in_use:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var away := _player.global_position.distance_to(global_position)
	if away > 80.0:
		return
	if away < SHY:
		swing = move_toward(swing, 0.0, delta * 0.5)
	elif away > BOLD:
		swing = move_toward(swing, 0.36, delta * 0.03)
	var before := _time
	_time += delta
	rotation.x = sin(_time * TAU / PERIOD) * swing
	if floori(before / PERIOD) != floori(_time / PERIOD) and swing > 0.08:
		AudioManager.play_3d(CREAK, global_position, -9.0, 0.03, 5.0, 45.0)
