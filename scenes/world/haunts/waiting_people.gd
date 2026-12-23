## Shop-window dummies at the bus stop. Somebody must have put them there. They only ever move when
## nobody is watching, and every night one of them goes somewhere.
class_name WaitingPeople
extends Node3D

const COUNT := 5
## Where they turn up, one a night: at the birthday table, by the swing, behind the phone...
const ERRANDS: Array[Vector3] = [Vector3(-12.3, 0.02, -52.2), Vector3(-9.6, 0.02, 57.4), Vector3(26.7, 0.09, -7.0), Vector3(-1.4, 0.02, 100.6), Vector3(95.2, 0.36, 100.2)]

var people: Array[Node3D] = []

var _player: Player


func _ready() -> void:
	for i in COUNT:
		var p := Node3D.new()
		p.top_level = true
		add_child(p)
		p.global_position = global_position + Vector3(-1.5 + i * 0.75, -0.03, [0.1, -0.15, 0.2, 0.0, -0.1][i])
		p.rotation.y = 0.0
		people.append(p)
		_dress(p, i)
	Events.night_started.connect(_on_night)


func _on_night(night: int) -> void:
	if night <= ERRANDS.size() and night >= 1:
		_leave(people[night - 1], ERRANDS[night - 1])


## Not before the player looks the other way.
func _leave(who: Node3D, where: Vector3) -> void:
	while _player == null or seen(who.global_position) or seen(where):
		await get_tree().create_timer(1.0, false).timeout
		if not is_inside_tree():
			return
	who.global_position = where


func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if Engine.get_physics_frames() % 15 != 0:
		return
	for p in people:
		var to := _player.global_position - p.global_position
		if to.length() < 45.0 and not seen(p.global_position):
			p.rotation.y = atan2(-to.x, -to.z)


func seen(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(at) > 70.0:
		return false
	return (at + Vector3.UP - cam.global_position).normalized().dot(-cam.global_basis.z) > 0.45


func _dress(parent: Node3D, i: int) -> void:
	var k := MeshKit.new()
	var skin := Color(0.62, 0.55, 0.49)
	var coat: Color = [Color(0.3, 0.08, 0.08), Color(0.12, 0.17, 0.28), Color(0.34, 0.3, 0.2), Color(0.1, 0.1, 0.11), Color(0.36, 0.22, 0.3)][i]
	var tall: float = 1.0 + [0.0, 0.05, -0.04, 0.08, -0.34][i]
	k.at = Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3.ZERO)
	for s: float in [-0.1, 0.1]:
		k.lathe([Vector2(0.05, 0.0), Vector2(0.055, 0.1), Vector2(0.07, 0.42), Vector2(0.09, 0.85)], MeshKit.place(Vector3(s, 0, 0)), Color(0.09, 0.09, 0.1), 0.0, 0.7, 9)
		k.block(Vector3(0.09, 0.06, 0.24), MeshKit.place(Vector3(s, 0.03, -0.05)), Color(0.05, 0.04, 0.04))
		var side := signf(s)
		k.rod(Vector3(side * 0.2, 1.42, 0), Vector3(side * 0.26, 1.12, 0.03), 0.05, coat, 0.0, 0.8, 8)
		k.rod(Vector3(side * 0.26, 1.12, 0.03), Vector3(side * 0.27, 0.84, -0.03), 0.042, coat, 0.0, 0.8, 8)
		k.rod(Vector3(side * 0.27, 0.84, -0.03), Vector3(side * 0.27, 0.7, -0.05), 0.03, skin, 0.0, 0.25, 7)
	k.lathe([Vector2(0.2, 0.66), Vector2(0.17, 0.95), Vector2(0.18, 1.25), Vector2(0.21, 1.42), Vector2(0.07, 1.5)], Transform3D.IDENTITY, coat, 0.0, 0.8, 12)
	k.lathe([Vector2(0.055, 1.48), Vector2(0.05, 1.56), Vector2(0.088, 1.62), Vector2(0.1, 1.7), Vector2(0.09, 1.8), Vector2(0.02, 1.85)], Transform3D.IDENTITY, skin, 0.0, 0.22, 14)
	if i in [1, 3]:
		k.lathe([Vector2(0.18, 1.76), Vector2(0.18, 1.775), Vector2(0.105, 1.78), Vector2(0.1, 1.9), Vector2(0.02, 1.91)], Transform3D.IDENTITY, coat * 0.6, 0.0, 0.9, 14)
	elif i == 2:
		k.lathe([Vector2(0.1, 1.55), Vector2(0.125, 1.7), Vector2(0.11, 1.84), Vector2(0.02, 1.89)], MeshKit.place(Vector3(0, 0, 0.03)), Color(0.35, 0.2, 0.08), 0.0, 0.8, 12)
	k.instance(parent, Vector3.ZERO, 70.0)
