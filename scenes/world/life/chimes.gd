## Wind chimes made of whatever was in the drawer.
class_name Chimes
extends Node3D

var _mesh: MeshInstance3D
var _time := randf() * 9.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var k := MeshKit.new()
	k.rod(Vector3(0, 0, 0), Vector3(0, -0.14, 0), 0.003, Color(0.2, 0.2, 0.2), 0.0, 0.9, 4)
	k.rod(Vector3(0, -0.14, 0), Vector3(0, -0.16, 0), 0.07, Color(0.36, 0.24, 0.15), 0.0, 0.8, 10)
	for i in 5:
		var at := Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 0.055
		k.rod(at + Vector3.DOWN * 0.16, at + Vector3.DOWN * 0.24, 0.002, Color(0.2, 0.2, 0.2), 0.0, 0.9, 3)
		k.rod(at + Vector3.DOWN * 0.24, at + Vector3.DOWN * (0.46 + i * 0.045), 0.009, Color(0.62, 0.6, 0.55), 0.9, 0.35, 7)
	k.rod(Vector3(0, -0.16, 0), Vector3(0, -0.62, 0), 0.002, Color(0.2, 0.2, 0.2), 0.0, 0.9, 3)
	k.block(Vector3(0.07, 0.09, 0.004), MeshKit.place(Vector3(0, -0.66, 0)), Color(0.5, 0.42, 0.3), 0.0, 0.8, 0.001)
	_mesh = k.instance(self, Vector3.ZERO, 26.0)


func _process(delta: float) -> void:
	_time += delta
	_mesh.rotation = Vector3(sin(_time * 1.7) * 0.07, sin(_time * 0.6) * 0.4, sin(_time * 1.3 + 1.0) * 0.08)
