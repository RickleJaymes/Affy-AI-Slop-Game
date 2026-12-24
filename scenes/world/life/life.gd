## The part of town that isn't out to get you: a dog, deer, rats, washing on the line, leaves in the
## wind. The map says where (markers set by tools/town/lived_in.gd); each thing looks after itself.
class_name Life
extends Node3D

const CHIMES := preload("res://assets/audio/loops/chimes.ogg")
const FLIES := preload("res://assets/audio/loops/flies.ogg")

var dog: Dog
var herds: Array[DeerHerd] = []


func _ready() -> void:
	add_to_group("life")
	for m in _marks("dog_home"):
		dog = Dog.new()
		_put(dog, m)
	for m in _marks("deer"):
		if herds.size() < DeerHerd.HERDS:
			var h := DeerHerd.new()
			_put(h, m)
			herds.append(h)
	for m in _marks("rats"):
		_put(RatPack.new(), m)
	for m in _marks("flies"):
		_put(Swarm.create(Swarm.FLIES), m)
		var hum := Haunts.speaker(FLIES, AudioManager.AMBIENCE, 1.2, 9.0, -8.0)
		_put(hum, m)
	for m in _marks("fireflies"):
		_put(Swarm.create(Swarm.FIREFLIES), m)
	for m in _marks("leaves"):
		_put(Swarm.create(Swarm.LEAVES), m)
	for m in _marks("cloth"):
		_put(Cloth.create(m.get_meta("kind"), m.get_meta("length", 5.0)), m)
	for m in _marks("chimes"):
		_put(Chimes.new(), m)
		_put(Haunts.speaker(CHIMES, AudioManager.AMBIENCE, 1.8, 20.0, -9.0), m)
	for m in _marks("rocking_chair"):
		_put(RockingChair.new(), m)
	for m in _marks("car_alarm"):
		_put(CarAlarm.new(), m)
	for m in _marks("circling_birds"):
		_put(CirclingBirds.new(), m)
	for m in _marks("steam"):
		var p := Fx.make_cloud([Color(0.5, 0.5, 0.5, 0.1), 10, 1.1, m.get_meta("speed", 0.9)], 3.4, 9.0)
		p.one_shot = false
		p.emitting = true
		p.visibility_range_end = 55.0
		p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 9, 6))
		_put(p, m)


func _marks(group: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(get_tree().get_nodes_in_group(group))
	return out


func _put(what: Node3D, at: Node3D) -> void:
	what.transform = at.global_transform
	add_child(what)
