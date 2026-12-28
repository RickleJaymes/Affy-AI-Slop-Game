## Gameplay root: loads the map, places the player, starts the run and hosts the optional
## command-line test tools.
class_name Game
extends Node3D

const TOWN := "res://scenes/world/town.scn"
const TEST_RANGE := "res://scenes/world/test_range.tscn"
const NIGHT_WAVES := preload("res://resources/waves/night_waves.tres")
const ENVIRONMENT := preload("res://assets/environment/town_environment.tres")

## `-- <flag>[=value]` command-line tools: flag -> [script, map]. They script the session, so the
## horde is held back.
const TOOLS := {
	"--smoke-test": ["res://tools/smoke_test.gd", TEST_RANGE],
	"--zombie-test": ["res://tools/zombie_test.gd", TEST_RANGE],
	"--fight-test": ["res://tools/fight_test.gd", TEST_RANGE],
	"--stealth-test": ["res://tools/stealth_test.gd", TEST_RANGE],
	"--loot-test": ["res://tools/loot_test.gd", TEST_RANGE],
	"--build-test": ["res://tools/build_test.gd", TEST_RANGE],
	"--stairs-test": ["res://tools/stairs_test.gd", TEST_RANGE],
	"--character-test": ["res://tools/character_test.gd", TEST_RANGE],
	"--weapon-test": ["res://tools/weapon_test.gd", TEST_RANGE],
	"--power-test": ["res://tools/power_test.gd", TEST_RANGE],
	"--loop-test": ["res://tools/loop_test.gd", TEST_RANGE],
	"--camera-test": ["res://tools/camera_test.gd", TEST_RANGE],
	"--town-test": ["res://tools/town_test.gd", TOWN],
	"--story-test": ["res://tools/story_test.gd", TOWN],
	"--play-test": ["res://tools/play_test.gd", TOWN],
	"--roam-test": ["res://tools/roam_test.gd", TOWN],
	"--screenshots": ["res://tools/screenshot_tour.gd", TOWN],
	"--fixed-views": ["res://tools/fixed_views.gd", TOWN],
	"--benchmark": ["res://scenes/main/benchmark.gd", TOWN],
	"--zombie-bench": ["res://tools/zombie_bench.gd", TOWN],
}

## This tool plays the real thing: horde and story run as they do for a player.
const UNSCRIPTED := "res://tools/play_test.gd"

var world: Node3D
var clock: DayNight          ## null on the test range, which has fixed light
var story: StoryLine         ## null on the test range

@onready var player: Player = $Player
@onready var spawner: WaveSpawner = $WaveSpawner

var _tool := ""
var _character := ""             # --character=<id> skips the choice
var _tool_argument := ""


## True if the command line asks for the game itself: a tool, or a character to play.
static func is_requested() -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(arg: String) -> bool:
		return TOOLS.has(arg.get_slice("=", 0)) or arg.begins_with("--character="))


func _enter_tree() -> void:
	# The map must be there before the player and spawner get ready.
	var map := TOWN
	for arg in OS.get_cmdline_user_args():
		var flag := arg.get_slice("=", 0)
		if flag == "--character":
			_character = arg.get_slice("=", 1)
		if TOOLS.has(flag):
			_tool = TOOLS[flag][0]
			_tool_argument = arg.get_slice("=", 1) if "=" in arg else ""
			map = TOOLS[flag][1]
			$WaveSpawner.autostart = _tool == UNSCRIPTED
	if Benchmark.wanted:                    # asked for in the menu
		_tool = TOOLS["--benchmark"][0]
		$WaveSpawner.autostart = false
	if map == TOWN:
		clock = DayNight.new()
		clock.name = "DayNight"
		clock.environment = ENVIRONMENT
		add_child(clock)
		move_child(clock, 0)
		$WaveSpawner.config = NIGHT_WAVES
		$WaveSpawner.clock = clock
	world = (load(map) as PackedScene).instantiate()
	world.name = "World"
	add_child(world)
	move_child(world, 0)


func _ready() -> void:
	Net.town.clear()
	Net.plot.clear()
	Net.loot.clear()
	Net.start_over()
	GameState.start_run()
	var sound := Soundscape.new()
	sound.name = "Soundscape"
	add_child(sound)
	if clock:
		var weather := Weather.new()
		weather.name = "Weather"
		weather.clock = clock
		add_child(weather)
	var spawn := world.get_node_or_null("PlayerSpawn") as Marker3D
	if spawn:
		player.global_position = spawn.global_position
		player.camera_rig.yaw = spawn.global_rotation.y
		player.reset_physics_interpolation()
	if _character != "":
		player.role.choose(CharacterData.find(_character))
	$BoonScreen.automatic = _tool != "" or _character != ""
	if clock:
		story = StoryLine.new()
		story.name = "Story"
		story.automatic = _tool in ["", UNSCRIPTED]
		add_child(story)
		if story.automatic:
			add_child(Banter.create(story.radio))
		var journal := Journal.new()
		journal.name = "Journal"
		journal.story = story
		add_child(journal)
		if _tool == "" and _character == "":
			Events.run_started.connect(func() -> void:
				var card := IntroCard.new()
				card.rig = player.camera_rig
				add_child(card))
			story.chapter_done.connect(func(c: ChapterData) -> void:
				if c.id == &"crate":
					_tell_about_the_crate(journal))
		story.unattended = _character != "" or _tool == UNSCRIPTED
	SaveSystem.enabled = _tool == "" and _character == "" and not Net.guest
	Records.enabled = _tool == "" and _character == ""
	var saved := SaveSystem.pending
	SaveSystem.pending = {}
	if not saved.is_empty() and clock:
		RunState.apply(self, saved)
	elif not Net.guest:
		Net.guests = {}
	if _tool == "" and player.role.data == null:
		$CharacterSelect.picked.connect(_meet_friends)
		$CharacterSelect.open(player)
	else:
		_meet_friends.call_deferred()
	if _tool == "":
		return
	var script := load(_tool) as GDScript
	if script == null or not script.can_instantiate():
		push_error("Could not load " + _tool)
		get_tree().quit(2)   # instead of idling until someone kills it
		return
	var tool_node: Node = script.new()
	if _tool_argument != "":
		tool_node.argument = _tool_argument
	add_child(tool_node)


## The player is somebody now: whoever else is there may know.
func _meet_friends() -> void:
	Net.crew.start(player)
	if player.role.data:
		Net.enter(player.role.data.id)
	Net.crew.match_roster()


## Once the page out of the crate has been read.
func _tell_about_the_crate(journal: Journal) -> void:
	await get_tree().process_frame
	while journal.is_open() or player.menu_open:
		await get_tree().process_frame
	if not GameState.running:
		return
	var card := IntroCard.new()
	card.pages = IntroCard.CRATE
	card.strip = Net.active
	add_child(card)
