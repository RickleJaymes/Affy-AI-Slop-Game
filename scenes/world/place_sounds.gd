## What the town does by itself: timber that settles, water that drips, a loose sheet in the wind. Every sound comes from
## where it is made (markers "place_sound", set by tools/town/tales.gd), so it also tells people where they are. Only the
## few nearest ones play, and quietly: they mustn't cover the dead.
class_name PlaceSounds
extends Node3D

const MOST := 8
## name -> [loop, how loud, metres at which it is as loud as that, metres at which it is gone]
const KINDS := {
	"creak": [preload("res://assets/audio/loops/place_creak.ogg"), -9.0, 3.0, 20.0],
	"drip": [preload("res://assets/audio/loops/place_drip.ogg"), -6.0, 2.4, 15.0],
	"sheet": [preload("res://assets/audio/loops/place_sheet.ogg"), -9.0, 4.5, 34.0],
	"hum": [preload("res://assets/audio/loops/place_hum.ogg"), -15.0, 1.8, 11.0],
	"flies": [preload("res://assets/audio/loops/place_flies.ogg"), -11.0, 1.8, 10.0],
	"rope": [preload("res://assets/audio/loops/place_rope.ogg"), -9.0, 5.0, 40.0],
	"tarp": [preload("res://assets/audio/loops/place_tarp.ogg"), -9.0, 3.5, 24.0],
}

var playing := {}                     ## marker -> its AudioStreamPlayer3D
var _places: Array[Node3D] = []
var _timer := 0.0


func _ready() -> void:
	_places.assign(get_tree().get_nodes_in_group("place_sound"))


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.4
	var camera := get_viewport().get_camera_3d()
	if camera:
		listen(camera.global_position)


## Starts what can be heard from there, and stops the rest.
func listen(from: Vector3) -> void:
	var near: Array = []
	for m in _places:
		var over: float = KINDS[m.get_meta("sound")][3] - m.global_position.distance_to(from)
		if over > 0.0:
			near.append([over, m])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	near = near.slice(0, MOST).map(func(q: Array) -> Node3D: return q[1])
	for m: Node3D in playing.keys():
		if m not in near:
			playing[m].queue_free()
			playing.erase(m)
	for m: Node3D in near:
		if not playing.has(m):
			var kind: Array = KINDS[m.get_meta("sound")]
			var p := Haunts.speaker(kind[0], AudioManager.AMBIENCE, kind[2], kind[3], kind[1])
			p.autoplay = false
			add_child(p)
			p.global_position = m.global_position
			p.play(fposmod(m.global_position.x * 3.7 + m.global_position.z, kind[0].get_length()))      # no two in step
			playing[m] = p
