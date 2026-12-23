## Everything in town that moves, rings, plays or watches without being a zombie. The map says where
## (markers set by tools/town/places.gd); each thing looks after itself.
class_name Haunts
extends Node3D

const BELL := preload("res://assets/audio/generated/bell.wav")
const MUSIC_BOX := preload("res://assets/audio/loops/music_box.ogg")
const PROJECTOR := preload("res://assets/audio/loops/projector.ogg")
const STATIONS := {"radio_taco": preload("res://assets/audio/loops/radio_taco.ogg"), "radio_bunny": preload("res://assets/audio/loops/radio_bunny.ogg"), "radio_bbq": preload("res://assets/audio/loops/radio_bbq.ogg")}

var phones: Array[PhoneBooth] = []


func _ready() -> void:
	add_to_group("haunts")
	for m in _marks("ferris_wheel"):
		_put(FerrisWheel.new(), m)
	for m in _marks("drive_in_screen"):
		_put(MovieScreen.new(), m)
	for m in _marks("crows"):
		_put(CrowFlock.create(m.get_meta("count")), m)
	var seats := _marks("swing")
	for i in seats.size():
		_put(Swing.create(i == 0), seats[i])
	for m in _marks("bus_stop"):
		_put(WaitingPeople.new(), m)
	for m in _marks("phone"):
		var booth := PhoneBooth.new()
		_put(booth, m)
		phones.append(booth)
	for m in _marks("crossing_lamps"):
		_put(CrossingLamps.create(m.get_meta("lamps", [Vector3(-0.42, 0, 0), Vector3(0.42, 0, 0)]), m.get_meta("color", Color(0.9, 0.05, 0.02))), m)
	for m in _marks("music_box"):
		var box := speaker(MUSIC_BOX, AudioManager.AMBIENCE, 9.0, 95.0, -4.0)
		box.add_to_group(Jukebox.TUNES)
		_put(box, m)
	for m in _marks("projector"):
		_put(speaker(PROJECTOR, AudioManager.AMBIENCE, 4.0, 45.0, -6.0), m)
	for m in _marks("radio"):
		var radio := speaker(STATIONS[m.get_meta("station")], AudioManager.EFFECTS, 3.2, 26.0, -7.0)
		radio.add_to_group(Jukebox.TUNES)
		_put(radio, m)
	add_child(Stranger.new())
	Events.night_started.connect(_toll)


## One stroke for every night so far. Nobody is up there.
func _toll(night: int) -> void:
	for m in _marks("bell"):
		for i in clampi(night, 1, 10):
			AudioManager.play_3d(BELL, m.global_position, 2.0, 0.0, 40.0, 420.0)
			await get_tree().create_timer(2.6, false).timeout
			if not is_inside_tree():
				return


static func speaker(stream: AudioStream, bus: StringName, unit: float, far: float, volume: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = bus
	p.unit_size = unit
	p.max_distance = far
	p.volume_db = volume
	p.autoplay = true
	p.add_to_group(&"long_sound")
	return p


func _marks(group: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(get_tree().get_nodes_in_group(group))
	return out


func _put(what: Node3D, at: Node3D) -> void:
	what.transform = at.global_transform
	add_child(what)
