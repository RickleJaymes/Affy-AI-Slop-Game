## A chair on a porch. It rocks until you come up the steps, and once more after you have left.
class_name RockingChair
extends Node3D

const SHY := 4.5
const PERIOD := 2.1

var swing := 0.2

var _time := 0.0
var _player: Player


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var wood := Color(0.33, 0.22, 0.14)
	var k := MeshKit.new()
	for s: float in [-0.26, 0.26]:
		for i in 6:                    # the runners, bent
			var a := -0.55 + i * 0.22
			k.rod(Vector3(s, 0.72 - cos(a) * 0.7, sin(a) * 0.7), Vector3(s, 0.72 - cos(a + 0.22) * 0.7, sin(a + 0.22) * 0.7), 0.018, wood, 0.0, 0.7, 6)
		k.rod(Vector3(s, 0.06, -0.24), Vector3(s, 0.66, -0.26), 0.018, wood, 0.0, 0.7, 6)
		k.rod(Vector3(s, 0.06, 0.24), Vector3(s, 1.22, 0.36), 0.02, wood, 0.0, 0.7, 6)
		k.board(Vector3(0.07, 0.025, 0.6), MeshKit.place(Vector3(s, 0.67, 0.0)), wood * 1.4)
	k.board(Vector3(0.54, 0.035, 0.52), MeshKit.place(Vector3(0, 0.42, 0.0), Vector3(-0.08, 0, 0)), wood * 1.4)
	for i in 5:
		k.rod(Vector3(-0.2 + i * 0.1, 0.44, 0.25), Vector3(-0.2 + i * 0.1, 1.16, 0.35), 0.01, wood, 0.0, 0.7, 5)
	k.board(Vector3(0.58, 0.12, 0.03), MeshKit.place(Vector3(0, 1.18, 0.355), Vector3(0.12, 0, 0)), wood * 1.4)
	k.instance(self, Vector3.ZERO, 45.0)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var away := _player.global_position.distance_to(global_position)
	if away > 50.0:
		return
	swing = move_toward(swing, 0.0 if away < SHY else 0.2, delta * (0.3 if away < SHY else 0.02))
	var before := _time
	_time += delta
	rotation.x = sin(_time * TAU / PERIOD) * swing
	if floori(before / PERIOD) != floori(_time / PERIOD) and swing > 0.06:
		AudioManager.play_3d(Swing.CREAK, global_position, -16.0, 0.05, 2.5, 18.0)
