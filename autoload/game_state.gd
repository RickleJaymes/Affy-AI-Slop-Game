## Statistics for the current run. Reset by the Game scene when a run starts.
extends Node

var wave := 0
var kills := 0
var headshots := 0
var time_survived := 0.0
var running := false
var cause := ""                       ## what killed the player at this computer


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
	cause = ""
	running = true


func _on_zombie_killed(_data: ZombieData, headshot: bool, _position: Vector3) -> void:
	if Net.others_kill:
		return
	kills += 1
	if headshot:
		headshots += 1


func save_state() -> Dictionary:
	return {"kills": kills, "headshots": headshots, "time": time_survived}


func load_state(s: Dictionary) -> void:
	kills = s.kills
	headshots = s.headshots
	time_survived = s.time
