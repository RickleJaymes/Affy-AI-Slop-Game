## The player's footsteps: one sound per stride, picked by what is underfoot.
class_name Footsteps
extends Node

const VARIANTS := 4
const STRIDE_WALK := 1.45      ## metres per step
const STRIDE_RUN := 2.05
const STRIDE_CROUCH := 1.1
const KINDS: Array[StringName] = [&"concrete", &"grass", &"dirt", &"wood", &"metal"]

## Last surface stepped on; read by tests.
var surface: StringName = &"concrete"
var steps := 0

var _sounds := {}
var _travelled := 0.0
var _last := -1

@onready var _player := get_parent() as Player


func _ready() -> void:
	for kind in KINDS:
		_sounds[kind] = []
		for i in VARIANTS:
			_sounds[kind].append(load("res://assets/audio/generated/step_%s_%d.wav" % [kind, i + 1]))
	Events.player_landed.connect(func(fall: float) -> void:
		if fall > 2.5:
			_step(clampf(fall * 0.6 - 2.0, -2.0, 4.0)))


func _physics_process(delta: float) -> void:
	var speed := _player.get_horizontal_speed()
	if not _player.is_on_floor() or speed < 0.5:
		_travelled = STRIDE_CROUCH * 0.6     # the first step comes soon after setting off
		return
	_travelled += speed * delta
	var stride := STRIDE_CROUCH if _player.crouching else (STRIDE_RUN if _player.is_sprinting else STRIDE_WALK)
	if _travelled >= stride:
		_travelled = 0.0
		_step(-20.0 if _player.crouching else (-5.0 if _player.is_sprinting else -11.0))


func _step(volume_db: float) -> void:
	surface = Town.surface_below(_player)
	steps += 1
	_last = (_last + randi_range(1, VARIANTS - 1)) % VARIANTS      # never the same one twice
	AudioManager.play_3d(_sounds[surface][_last], _player.global_position, volume_db, 0.07, 6.0, 40.0)
