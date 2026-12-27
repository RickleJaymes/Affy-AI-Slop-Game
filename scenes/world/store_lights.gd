## Lamps left on inside shops: one colour and mood per place. Each fades out with distance, so only
## the shops close by cost anything.
class_name StoreLights
extends Node3D

const FAR := 30.0
const BULB := Color(1.0, 0.87, 0.72)         ## what a warm lamp looks like next to daylight

var _flicker: Array[OmniLight3D] = []
var _strength: Array[float] = []
var _time := 0.0


func _ready() -> void:
	for m: Node3D in get_tree().get_nodes_in_group("store_light"):
		var info: Array = m.get_meta("light")
		var l := OmniLight3D.new()
		l.light_color = info[0].lerp(BULB, 0.6) if info[0].r >= info[0].b else info[0]      # neon stays neon
		l.light_energy = info[1]
		l.omni_range = info[2]
		l.omni_attenuation = 1.1
		l.light_specular = 0.08          # no bright blobs on tiles
		l.distance_fade_enabled = true
		l.distance_fade_begin = FAR
		l.distance_fade_length = 10.0
		l.position = m.global_position
		l.add_to_group(Exposure.LAMPS)
		add_child(l)
		if info[3]:
			_flicker.append(l)
			_strength.append(info[1])


func _process(delta: float) -> void:
	_time += delta
	for i in _flicker.size():
		var phase := _time + i * 7.3
		var dip := sin(phase * 1.3) * sin(phase * 2.7) > 0.6 and sin(phase * 43.0) > -0.2
		_flicker[i].light_energy = _strength[i] * (0.15 if dip else 1.0)
