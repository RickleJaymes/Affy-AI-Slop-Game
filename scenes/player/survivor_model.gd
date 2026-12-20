## Procedural low-poly survivor built from primitive meshes, with a procedural walk cycle.
## Placeholder until a CC0 rigged character is swapped in; faces -Z like every Godot node.
class_name SurvivorModel
extends Node3D

@export var skin_color := Color(0.85, 0.66, 0.52)
@export var jacket_color := Color(0.27, 0.33, 0.24)
@export var pants_color := Color(0.18, 0.2, 0.26)
@export var boots_color := Color(0.12, 0.1, 0.09)
@export var pack_color := Color(0.42, 0.3, 0.18)

@export var stride_frequency := 4.2   ## walk-cycle radians per meter travelled
@export var hip_height := 0.95

var _hips: Node3D
var _spine: Node3D
var _head: Node3D
var _shoulders: Array[Node3D] = []   # [left, right]
var _elbows: Array[Node3D] = []
var _thighs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _phase := 0.0
var _move_weight := 0.0
var _aim_weight := 0.0
var _air_weight := 0.0
var _time := 0.0


func _ready() -> void:
	_build()


## Called by the player every physics tick.
func animate(delta: float, speed: float, crouch: float, on_floor: bool, aiming: bool, sprinting: bool) -> void:
	_time += delta
	_phase = fmod(_phase + speed * stride_frequency * delta, TAU)
	var smooth := 1.0 - exp(-10.0 * delta)
	_move_weight = lerpf(_move_weight, clampf(speed / 6.0, 0.0, 1.0), smooth)
	_aim_weight = lerpf(_aim_weight, 1.0 if aiming else 0.0, smooth)
	_air_weight = lerpf(_air_weight, 0.0 if on_floor else 1.0, smooth)

	var swing := sin(_phase) * lerpf(0.25, 0.85, _move_weight) * minf(speed * 0.6, 1.0)
	var lift := absf(sin(_phase))
	var breathe := sin(_time * 1.8) * 0.01

	# Hips drop when crouching and bounce with each step.
	_hips.position.y = hip_height - crouch * 0.38 + lift * 0.05 * _move_weight + breathe
	_spine.rotation.x = -(0.08 + crouch * 0.35 + (0.22 if sprinting else 0.0) * _move_weight)
	_head.rotation.x = -_spine.rotation.x * 0.6

	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var leg_swing := swing * s
		# Crouch bends thighs forward and knees back; air tucks the legs.
		_thighs[i].rotation.x = leg_swing + crouch * 0.9 + _air_weight * 0.5
		_knees[i].rotation.x = -maxf(0.0, -sin(_phase + (0.0 if i == 0 else PI))) * 0.9 * _move_weight \
				- crouch * 1.5 - _air_weight * 0.8
		# Arms swing opposite to legs; aiming raises both arms forward.
		var arm_swing := -leg_swing * 0.8
		_shoulders[i].rotation.x = lerpf(arm_swing, 1.45, _aim_weight)
		_shoulders[i].rotation.z = lerpf(s * 0.08, s * -0.35, _aim_weight)
		_elbows[i].rotation.x = lerpf(0.25 + _move_weight * 0.6, 0.15, _aim_weight)


func _build() -> void:
	var jacket := _mat(jacket_color)
	var skin := _mat(skin_color)
	var pants := _mat(pants_color)
	var boots := _mat(boots_color)

	_hips = _pivot(self, Vector3(0, hip_height, 0))
	_part(_hips, _box(Vector3(0.36, 0.18, 0.22)), pants, Vector3(0, 0, 0))

	_spine = _pivot(_hips, Vector3(0, 0.08, 0))
	_part(_spine, _capsule(0.2, 0.62), jacket, Vector3(0, 0.3, 0), Vector3(1.0, 1.0, 0.7))
	_part(_spine, _box(Vector3(0.32, 0.4, 0.16)), _mat(pack_color), Vector3(0, 0.34, 0.17))  # backpack

	_head = _pivot(_spine, Vector3(0, 0.62, 0))
	_part(_head, _sphere(0.13), skin, Vector3(0, 0.13, 0))
	_part(_head, _sphere(0.135), _mat(Color(0.2, 0.17, 0.14)), Vector3(0, 0.17, 0.02), Vector3(1, 0.7, 1))  # hair/cap

	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var shoulder := _pivot(_spine, Vector3(0.26 * s, 0.52, 0))
		_part(shoulder, _capsule(0.065, 0.32), jacket, Vector3(0, -0.15, 0))
		var elbow := _pivot(shoulder, Vector3(0, -0.3, 0))
		_part(elbow, _capsule(0.055, 0.3), jacket, Vector3(0, -0.14, 0))
		_part(elbow, _sphere(0.055), skin, Vector3(0, -0.31, 0))
		_shoulders.append(shoulder)
		_elbows.append(elbow)

		var thigh := _pivot(_hips, Vector3(0.11 * s, -0.05, 0))
		_part(thigh, _capsule(0.085, 0.46), pants, Vector3(0, -0.22, 0))
		var knee := _pivot(thigh, Vector3(0, -0.44, 0))
		_part(knee, _capsule(0.07, 0.44), pants, Vector3(0, -0.2, 0))
		_part(knee, _box(Vector3(0.12, 0.08, 0.24)), boots, Vector3(0, -0.42, -0.05))
		_thighs.append(thigh)
		_knees.append(knee)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 4
	return m


func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	return m
