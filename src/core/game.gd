## The run (what is kept between zones), its saves, and going from place to place.
extends Node

signal run_changed
signal level_changed

const YARD := 5
const SLOTS := 3

var run := {}
var slot := 0
var character: StringName = &"rick"
var world: World
var main: Node                       ## src/main.gd
var mine := false                    ## the run is this computer's own, not a host's
var testing := false                 ## no saves, no menu
var _serial := 0
var _level := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var last := StringName(Settings.get_value("last_character"))
	if Data.CAST.has(last):
		character = last


static func fresh() -> Dictionary:
	return {"v": 1, "seed": randi(), "scrap": 0, "nerve": 0, "hours": [false, false, false, false, false], "clears": [0, 0, 0, 0, 0], "best": [0, 0, 0, 0, 0], "medals": [0, 0, 0, 0, 0],
		"yard": {"bench": 0, "locker": 0, "kitchen": 0, "tower": 0, "bunks": 0}, "traits": {}, "marks": [], "told": {}, "visit": {}, "time": 0.0, "deaths": 0, "kills": 0, "ending": "", "tries": 0, "lore": [], "gear": [], "wear": {}, "falls": {}}

# --- Saves -----------------------------------------------------------------------------------------------------------------------

static func path_of(i: int) -> String:
	return "user://run_%d.save" % i


func saved(i: int) -> Dictionary:
	for p: String in [path_of(i), path_of(i) + ".bak"]:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			var d: Variant = bytes_to_var(f.get_buffer(f.get_length())) if f else null
			if d is Dictionary and d.get("v", 0) == 1:
				var all := fresh()
				all.merge(d, true)
				return all
	return {}


func save() -> void:
	if not mine or testing or world == null or run.is_empty():
		return
	if world.zone != YARD and not world.over:
		run.visit[world.zone] = world.snapshot()
	var p := path_of(slot)
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		push_error("Can't write the save")
		return
	f.store_buffer(var_to_bytes(run))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.rename_absolute(p, p + ".bak")
	DirAccess.rename_absolute(p + ".tmp", p)


func erase(i: int) -> void:
	for p: String in [path_of(i), path_of(i) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func start(i: int, what := {}) -> void:
	slot = i
	mine = true
	run = what if not what.is_empty() else fresh()
	travel(YARD)

# --- Going places ------------------------------------------------------------------------------------------------------------------

func level() -> Dictionary:
	return _level


## Host: everybody to the Yard or into a zone.
func travel(zone: int) -> void:
	if Net.guest:
		return
	_serial += 1
	var seed_ := 0
	if zone != YARD:
		var v: Dictionary = run.visit.get(zone, {})
		seed_ = v.get("seed", hash([run.seed, zone, run.clears[zone], run.tries]))
	_level = {"zone": zone, "seed": seed_, "heat": run.clears[zone] if zone != YARD else 0, "serial": _serial}
	Net.move_all(_level)
	visit(run, _level)


## Everybody: builds the level.
func visit(p_run: Dictionary, p_level: Dictionary) -> void:
	if p_level.is_empty():                # the host hasn't started yet; it will say so
		return
	run = p_run
	mine = not Net.guest
	_level = p_level
	get_tree().paused = false
	if main:
		main.call("show_level", p_level)


func to_menu() -> void:
	save()
	Net.leave()
	world = null
	if main:
		main.call("show_menu")

# --- What has been earned -------------------------------------------------------------------------------------------------------------

## Host: the run changed; everybody gets it, and it is kept.
func update() -> void:
	if Net.guest:
		return
	Net.share_run()
	run_changed.emit()
	save()


func take_run(p: Dictionary) -> void:
	run = p
	run_changed.emit()


func traits(who: StringName) -> Array:
	# What somebody can't learn any more doesn't count, and doesn't cost anything either: saves from before the cast was complete.
	return run.get("traits", {}).get(who, []).filter(func(t: String) -> bool: return t in Data.COMMON or t in Data.OWN.get(who, []))


func has_trait(t: String) -> bool:
	return traits(character).has(t)


## Nerve is earned together; everybody spends the whole of it on their own character.
func nerve_left(who: StringName) -> int:
	var spent := 0
	for t: String in traits(who):
		spent += Data.TRAITS[t][2]
	return int(run.nerve) - spent


func yard(what: String) -> int:
	return run.get("yard", {}).get(what, 0)


## The farthest zone one may enter.
func reached() -> int:
	for z in 5:
		if not run.hours[z]:
			return z
	return 4


func told(what: String) -> bool:
	return run.told.has(what)


func set_character(id: StringName) -> void:
	character = id
	Settings.set_value("last_character", String(id))
	Net.set_character(id)


## What stands behind -- on the command line, without --test=.
func args() -> Array:
	return Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--test="))


func quit() -> void:
	save()
	Net.leave()
	Sound.stop_all()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not testing:
		quit()
