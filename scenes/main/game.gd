## Gameplay root: places the player at the map's spawn point and hosts optional debug tools.
## Later milestones wire spawners, day/night and saving here.
extends Node3D

@onready var world: Node3D = $World
@onready var player: Player = $Player


func _ready() -> void:
	var spawn := world.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn:
		player.global_position = spawn.global_position
		player.reset_physics_interpolation()
	# `-- --smoke-test` runs an automated input script and quits (see tools/smoke_test.gd).
	if "--smoke-test" in OS.get_cmdline_user_args():
		var test: Node = load("res://tools/smoke_test.gd").new()
		add_child(test)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			var tour: Node = load("res://tools/screenshot_tour.gd").new()
			tour.out_dir = arg.get_slice("=", 1)
			add_child(tour)
