## The big wheel of the fair. It has no power, no brake and no operator, and it hasn't stopped yet.
class_name FerrisWheel
extends Node3D

const SOUND := preload("res://assets/audio/loops/wheel.ogg")
const RADIUS := 16.0
const CARS := 12
const SPEED := 0.045          ## radians per second
const FAR := 420.0
const TINTS: Array[Color] = [Color(0.42, 0.1, 0.08), Color(0.1, 0.25, 0.32), Color(0.45, 0.33, 0.1)]
const BULBS: Array[Color] = [Color(1.0, 0.55, 0.2), Color(0.95, 0.16, 0.1), Color(0.25, 0.7, 0.62), Color(1.0, 0.8, 0.5)]

var _rim := Node3D.new()
var _cars: Array[Node3D] = []
var _turn := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_rim)
	var iron := _iron()
	iron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rim.add_child(_bulbs())
	for i in CARS:
		var car := Node3D.new()
		add_child(car)
		_cars.append(car)
		_car(car, TINTS[i % TINTS.size()], i == 7)
	add_child(Haunts.speaker(SOUND, AudioManager.AMBIENCE, 12.0, 130.0, -2.0))
	_process(0.0)


func _process(delta: float) -> void:
	_turn = fposmod(_turn + delta * SPEED, TAU)
	_rim.rotation.z = _turn
	for i in CARS:
		var a := _turn + TAU * i / CARS
		_cars[i].position = Vector3(cos(a), sin(a), 0) * RADIUS
		_cars[i].rotation.z = sin(_turn * 9.0 + i * 1.9) * 0.05


func _iron() -> MeshInstance3D:
	var k := MeshKit.new()
	var paint := Color(0.46, 0.44, 0.4)
	for z: float in [-1.25, 1.25]:
		for i in CARS * 2:
			var a := TAU * i / (CARS * 2)
			var b := TAU * (i + 1) / (CARS * 2)
			var p := Vector3(cos(a), sin(a), 0)
			var q := Vector3(cos(b), sin(b), 0)
			var off := Vector3(0, 0, z)
			k.rod(p * RADIUS + off, q * RADIUS + off, 0.08, paint, 0.6, 0.7, 5)
			k.rod(p * RADIUS * 0.6 + off, q * RADIUS * 0.6 + off, 0.05, paint, 0.6, 0.7, 4)
			if i % 2 == 0:
				k.rod(off, p * RADIUS + off, 0.075, paint, 0.6, 0.7, 5)
			else:
				k.rod(p * RADIUS * 0.6 + off, q * RADIUS + off, 0.035, paint, 0.6, 0.7, 4)
				k.rod(p * RADIUS * 0.6 + off, Vector3(cos(a - (b - a)), sin(a - (b - a)), 0) * RADIUS + off, 0.035, paint, 0.6, 0.7, 4)
	for i in CARS:
		var p := Vector3(cos(TAU * i / CARS), sin(TAU * i / CARS), 0) * RADIUS
		k.rod(p - Vector3(0, 0, 1.3), p + Vector3(0, 0, 1.3), 0.06, paint * 0.7, 0.6, 0.7, 5)
	return k.instance(_rim, Vector3.ZERO, FAR)


func _bulbs() -> MultiMeshInstance3D:
	var spots: Array[Vector3] = []
	for z: float in [-1.42, 1.42]:
		for i in 60:
			spots.append(Vector3(cos(TAU * i / 60.0) * RADIUS, sin(TAU * i / 60.0) * RADIUS, z))
		for i in 12:
			for j in 6:
				spots.append(Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * (2.4 + j * 2.0) + Vector3(0, 0, z))
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 6
	ball.rings = 3
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/bulb.gdshader")
	ball.material = look
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ball
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
		mm.set_instance_color(i, BULBS[i % 4] if i % 120 < 60 else BULBS[3])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A tub with a roof. One of them is taken.
func _car(parent: Node3D, tint: Color, taken: bool) -> void:
	var k := MeshKit.new()
	k.lathe([Vector2(0.3, -2.0), Vector2(0.78, -1.75), Vector2(0.86, -1.2)], Transform3D.IDENTITY, tint, 0.3, 0.6, 10)
	k.lathe([Vector2(0.8, -1.2), Vector2(0.7, -1.7), Vector2(0.1, -1.72)], Transform3D.IDENTITY, tint * 0.4, 0.2, 0.8, 10)
	k.lathe([Vector2(0.98, -0.2), Vector2(0.5, 0.05), Vector2(0.04, 0.16)], Transform3D.IDENTITY, tint * 1.3, 0.2, 0.7, 10)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.rod(Vector3(cos(a) * 0.82, -1.2, sin(a) * 0.82), Vector3(cos(a) * 0.82, -0.18, sin(a) * 0.82), 0.025, Color(0.5, 0.48, 0.44), 0.6, 0.6, 5)
	if taken:
		k.lathe([Vector2(0.2, -1.7), Vector2(0.22, -1.1), Vector2(0.1, -0.92), Vector2(0.06, -0.86)], Transform3D.IDENTITY, Color(0.05, 0.05, 0.055), 0.0, 0.9, 9)
		k.lathe([Vector2(0.05, -0.88), Vector2(0.11, -0.76), Vector2(0.1, -0.64), Vector2(0.02, -0.58)], Transform3D.IDENTITY, Color(0.3, 0.27, 0.24), 0.0, 0.8, 9)
	k.instance(parent, Vector3.ZERO, FAR * 0.6).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
