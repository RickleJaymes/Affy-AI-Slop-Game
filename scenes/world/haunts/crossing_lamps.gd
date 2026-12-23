## Warning lamps that go on blinking for a train, or for traffic, that will never come. Two take turns,
## one alone goes on and off.
class_name CrossingLamps
extends Node3D

const BEAT := 0.62

var _lamps: Array[MeshInstance3D] = []
var _time := 0.0


static func create(at: Array, color: Color) -> CrossingLamps:
	var me := CrossingLamps.new()
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = color
	var disc := SphereMesh.new()
	disc.radius = 0.12
	disc.height = 0.1
	disc.radial_segments = 14
	disc.rings = 5
	disc.material = look
	for p: Vector3 in at:
		var lamp := MeshInstance3D.new()
		lamp.mesh = disc
		lamp.position = p
		lamp.basis = Basis(Vector3.RIGHT, PI * 0.5)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.visibility_range_end = 150.0
		me.add_child(lamp)
		me._lamps.append(lamp)
	me._time = randf() * BEAT
	return me


func _process(delta: float) -> void:
	_time += delta
	var beat := int(_time / BEAT) % 2
	for i in _lamps.size():
		_lamps[i].visible = beat == i % 2
