## Player damage reactions: health events, hurt feedback, slow regeneration and death.
class_name PlayerVitals
extends Node

const HURT_SOUND := preload("res://assets/audio/generated/player_hurt.wav")

## Recovers health after a while without being hit. Meds take over most of this in M4.
@export var regen_delay := 7.0
@export var regen_rate := 5.0

var _since_hit := 100.0

@onready var _player := get_parent() as Player
@onready var _health: HealthComponent = $"../Health"


func _ready() -> void:
	_health.damaged.connect(_on_damaged)
	_health.died.connect(_on_died)
	_health.health_changed.connect(func(c: float, m: float) -> void: Events.player_health_changed.emit(c, m))


func _physics_process(delta: float) -> void:
	_since_hit += delta
	if _since_hit > regen_delay and _health.health < _health.max_health:
		_health.heal(regen_rate * delta)


func _on_damaged(info: DamageInfo) -> void:
	_since_hit = 0.0
	AudioManager.play_2d(HURT_SOUND, -2.0, 0.1)
	_player.camera_rig.add_recoil(deg_to_rad(randf_range(-1.6, 1.6)), deg_to_rad(randf_range(-1.6, 1.6)), 1.0)
	Events.player_damaged.emit(info)


func _on_died(_info: DamageInfo) -> void:
	_player.model.die()
	Events.player_died.emit()
