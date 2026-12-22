## Gameplay root: places the player at the map's spawn point, starts the run and hosts the
## optional command-line test tools. Later milestones wire day/night and saving here.
extends Node3D

## `-- <flag>[=value]` command-line tools. They script the session, so normal waves are held back.
const TOOLS := {
	"--smoke-test": "res://tools/smoke_test.gd",
	"--zombie-test": "res://tools/zombie_test.gd",
	"--loot-test": "res://tools/loot_test.gd",
	"--build-test": "res://tools/build_test.gd",
	"--screenshots": "res://tools/screenshot_tour.gd",
	"--zombie-bench": "res://tools/zombie_bench.gd",
}

@onready var world: Node3D = $World
@onready var player: Player = $Player
@onready var spawner: WaveSpawner = $WaveSpawner


func _enter_tree() -> void:
	# Must happen before the spawner's own _ready, which runs before ours.
	for arg in OS.get_cmdline_user_args():
		if TOOLS.has(arg.get_slice("=", 0)):
			$WaveSpawner.autostart = false


func _ready() -> void:
	GameState.start_run()
	var spawn := world.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn:
		player.global_position = spawn.global_position
		player.reset_physics_interpolation()
	for arg in OS.get_cmdline_user_args():
		var flag := arg.get_slice("=", 0)
		if TOOLS.has(flag):
			var script := load(TOOLS[flag]) as GDScript
			if script == null or not script.can_instantiate():
				push_error("Could not load " + TOOLS[flag])
				get_tree().quit(2)   # instead of idling until someone kills it
				return
			var tool_node: Node = script.new()
			if "=" in arg:
				tool_node.argument = arg.get_slice("=", 1)
			add_child(tool_node)
