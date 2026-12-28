## Lifetime statistics over all runs, kept in user://records.cfg.
extends Node

const DEFAULTS := {"runs": 0, "escapes": 0, "deaths": 0, "best_night": 0, "best_character": "", "kills": 0, "headshots": 0,
		"quiet": 0, "goals": 0, "best_unseen": 0, "built": 0, "seconds": 0.0, "fastest_escape": 0.0,
		"met_moist": 0}         ## Big Moist can be played once somebody has been over the wall

## Off while a test tool drives the game.
var enabled := true
var path := "user://records.cfg"
var values := DEFAULTS.duplicate()


func _ready() -> void:
	load_file()
	Events.zombie_killed.connect(func(_z: ZombieData, headshot: bool, _pos: Vector3) -> void:
		if Net.others_kill:
			return
		add("kills")
		if headshot:
			add("headshots"))
	Events.quiet_kill.connect(func() -> void: add("quiet"))
	Events.structure_built.connect(func(_s: Structure) -> void: add("built"))
	Events.run_started.connect(add.bind("runs"))
	Events.wave_cleared.connect(_on_night_survived)
	Events.player_died.connect(func() -> void:
		add("deaths")
		flush())
	Events.extracted.connect(_on_escaped)


func _process(delta: float) -> void:
	if GameState.running and not get_tree().paused:
		add("seconds", delta)


func add(key: String, amount: Variant = 1) -> void:
	if enabled:
		values[key] += amount


## The best there has been.
func raise(key: String, to: Variant) -> void:
	if enabled and to > values[key]:
		values[key] = to


func set_flag(key: String) -> void:
	if enabled and not values[key]:
		values[key] = 1
		flush()


func _on_night_survived(wave: int) -> void:
	if not enabled or wave <= values.best_night:
		return
	values.best_night = wave
	var player := get_tree().get_first_node_in_group("player") as Player
	values.best_character = player.role.data.display_name if player and player.role.data else ""


func _on_escaped() -> void:
	add("escapes")
	var time := GameState.time_survived
	if enabled and (values.fastest_escape <= 0.0 or time < values.fastest_escape):
		values.fastest_escape = time
	flush()


func load_file() -> void:
	values = DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for key: String in DEFAULTS:
			var v: Variant = cfg.get_value("lifetime", key, DEFAULTS[key])
			if typeof(v) == typeof(DEFAULTS[key]):
				values[key] = v
		if values.best_character == "":        # called something else before 1.1
			values.best_character = str(cfg.get_value("lifetime", "best_class", ""))


func flush() -> void:
	if not enabled:
		return
	var cfg := ConfigFile.new()
	for key: String in values:
		cfg.set_value("lifetime", key, values[key])
	cfg.save(path)


static func duration(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	return "%d h %02d min" % [minutes / 60, minutes % 60] if minutes >= 60 else "%d min" % minutes
