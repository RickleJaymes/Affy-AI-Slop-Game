## Statistics for the current run. Reset by the Game scene when a run starts.
extends Node

var wave := 0
var kills := 0
var headshots := 0
var time_survived := 0.0
var running := false


func _ready() -> void:
	Events.zombie_killed.connect(_on_zombie_killed)
	Events.player_died.connect(func() -> void: running = false)


func _process(delta: float) -> void:
	if running and not get_tree().paused:
		time_survived += delta


func start_run() -> void:
	wave = 0
	kills = 0
	headshots = 0
	time_survived = 0.0
	running = true


func _on_zombie_killed(_data: ZombieData, headshot: bool, _position: Vector3) -> void:
	kills += 1
	if headshot:
		headshots += 1
