## The player's footsteps: one sound each time a foot of the model lands, picked by what is underfoot.
class_name Footsteps
extends Node

const VARIANTS := 4
const KINDS: Array[StringName] = [&"concrete", &"grass", &"dirt", &"wood", &"metal", &"glass"]

## Last surface stepped on; read by tests.
var surface: StringName = &"concrete"
var steps := 0

var _sounds := {}
var _last := -1

@onready var _player := get_parent() as Player


func _ready() -> void:
	for kind in KINDS:
		_sounds[kind] = []
		for i in VARIANTS:
			_sounds[kind].append(load("res://assets/audio/generated/step_%s_%d.wav" % [kind, i + 1]))
	(_player.get_node("Model") as SurvivorModel).footfall.connect(_on_footfall)
	if _player is Teammate:
		return
	Events.player_landed.connect(func(fall: float) -> void:
		if fall > 2.5:
			_step(clampf(fall * 0.6 - 2.0, -2.0, 4.0)))


func _on_footfall() -> void:
	var soft := -10.0 if _player.role.mult(&"step_noise") < 0.5 and not _player.is_sprinting else 0.0
	_step((-20.0 if _player.crouching else (-5.0 if _player.is_sprinting else -11.0)) + soft)


func _step(volume_db: float) -> void:
	surface = Town.surface_below(_player)
	steps += 1
	_last = (_last + randi_range(1, VARIANTS - 1)) % VARIANTS      # never the same one twice
	AudioManager.play_3d(_sounds[surface][_last], _player.global_position, volume_db, 0.07, 6.0, 40.0)
