## The two steel doors of a quarantine gate. Shut until the story opens them, and then for good.
class_name SectorGate
extends Node3D

const SOUND := preload("res://assets/audio/generated/gate_open.wav")
const TALL := 4.3
const TIME := 6.0

var is_open := false
var _doors: Array[Node3D] = []
var _body: StaticBody3D
var _lamp: StandardMaterial3D


func _ready() -> void:
	var width := SectorMap.GATE_WIDTH * 0.5
	for s: float in [-1.0, 1.0]:
		var k := MeshKit.new()
		var paint := Color(0.2, 0.215, 0.18)
		k.sheet(Vector3(width, TALL, 0.06), MeshKit.place(Vector3(s * width * 0.5, TALL * 0.5, 0)), paint)
		for y: float in [0.12, TALL * 0.5, TALL - 0.12]:
			for side: float in [-0.07, 0.07]:
				k.block(Vector3(width - 0.04, 0.16, 0.07), MeshKit.place(Vector3(s * width * 0.5, y, side)), paint * 0.7, 0.6, 0.6)
		for x: float in [0.08, width - 0.1]:
			for side: float in [-0.07, 0.07]:
				k.block(Vector3(0.14, TALL, 0.07), MeshKit.place(Vector3(s * x, TALL * 0.5, side)), paint * 0.75, 0.6, 0.6)
		for i in 7:              # hazard stripes at eye height
			for side: float in [-0.045, 0.045]:
				k.block(Vector3(0.26, 0.34, 0.02), MeshKit.place(Vector3(s * (0.45 + i * 0.5), 1.3, side), Vector3(0, 0, 0.6)), Color(0.5, 0.36, 0.04), 0.2, 0.8, 0.001)
		var door := Node3D.new()
		k.instance(door, Vector3.ZERO, 140.0)
		add_child(door)
		_doors.append(door)
	_body = StaticBody3D.new()
	_body.collision_layer = Layers.WORLD
	_body.collision_mask = 0
	_body.set_meta(&"surface", &"metal")
	var shape := BoxShape3D.new()
	shape.size = Vector3(SectorMap.GATE_WIDTH, 5.0, 0.35)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 2.5
	_body.add_child(cs)
	add_child(_body)
	var bulb := SphereMesh.new()
	bulb.radius = 0.12
	bulb.height = 0.24
	_lamp = StandardMaterial3D.new()
	_lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp.albedo_color = Color(0.8, 0.06, 0.03)
	bulb.material = _lamp
	for side: float in [-0.45, 0.45]:
		var mi := MeshInstance3D.new()
		mi.mesh = bulb
		mi.position = Vector3(0, 5.3, side * 0.95)
		mi.visibility_range_end = 90.0
		add_child(mi)


func open(live: bool) -> void:
	if is_open:
		return
	is_open = true
	_lamp.albedo_color = Color(0.1, 0.5, 0.12)
	var away := SectorMap.GATE_WIDTH * 0.5 - 0.25
	if not live:
		_body.queue_free()
		for i in 2:
			_doors[i].position.x = (-away if i == 0 else away)
			_doors[i].position.z = 0.55
		return
	AudioManager.play_3d(SOUND, global_position + Vector3.UP * 2.0, 4.0, 0.02, 14.0, 130.0)
	var tw := create_tween().set_parallel()
	for i in 2:
		tw.tween_property(_doors[i], "position:z", 0.55, 0.6)
		tw.tween_property(_doors[i], "position:x", -away if i == 0 else away, TIME).set_delay(0.6).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(_body.queue_free)
	SkillFx.dust(self, global_position, 5.0)
