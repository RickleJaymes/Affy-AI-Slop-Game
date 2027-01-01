## What is kept between games (every computer its own), what a game with friends agrees on, and going from place to place.
## The maze game's saves are user://run_N.save; nothing here reads or writes them.
extends Node

signal run_changed
signal level_changed
signal profile_changed

const SAVE := "user://campaign_profile.save"
const PRESETS := 3

var profile := {}                    ## scrap, experience, loadouts: this computer's own
var run := {}                        ## {"hard", "friendly", "bots"}: the host's, sent to everybody
var character: StringName = &"rick"
var world: World
var main: Node                       ## src/main.gd
var testing := false                 ## no saves, no menu
var _serial := 0
var _level := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var last := StringName(Settings.get_value("last_character"))
	if Data.CAST.has(last):
		character = last
	load_profile()

# --- Saves ----------------------------------------------------------------------------------------------------------------------------

static func fresh() -> Dictionary:
	return {"v": 1, "scrap": 0, "earned": 0, "xp": {}, "loadouts": {}, "pick": {}, "done": {}, "notes": {}, "secrets": {}, "hats": [], "wear": {}, "last_boss": -1, "hard": 1, "bots": 3, "friendly": false, "played": 0, "told": {}}


func load_profile() -> void:
	profile = fresh()
	for p: String in [SAVE, SAVE + ".bak"]:
		var d := _read(p)
		if not d.is_empty():
			profile.merge(d, true)
			return


static func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() < 8:
		return {}
	var d: Variant = bytes_to_var(f.get_buffer(f.get_length()))
	return d if d is Dictionary and d.get("v", 0) == 1 else {}


## First a new file, then the old one aside, then the new one in its place: no crash in between loses both.
func save() -> void:
	if testing and not profile.get("test", false):
		return
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null:
		push_error("Can't write the save")
		return
	f.store_buffer(var_to_bytes(profile))
	f.close()
	if FileAccess.file_exists(SAVE) and not _read(SAVE).is_empty():
		DirAccess.rename_absolute(SAVE, SAVE + ".bak")
	DirAccess.rename_absolute(SAVE + ".tmp", SAVE)


func changed() -> void:
	profile_changed.emit()
	save()

# --- What one has -------------------------------------------------------------------------------------------------------------------------

func loadouts(who: StringName) -> Array:
	if not profile.loadouts.has(who):
		profile.loadouts[who] = Bot.PRESETS.get(who, Bot.PRESETS[&"rick"]).duplicate(true)
	return profile.loadouts[who]


func picked(who: StringName) -> int:
	return clampi(int(profile.pick.get(who, 0)), 0, PRESETS - 1)


func loadout(who: StringName) -> Dictionary:
	return Arsenal.fix(loadouts(who)[picked(who)])


func bank(n: int) -> void:
	profile.scrap += n
	profile.earned += n
	changed()


func earn(who: StringName, xp: int, won: bool, map: StringName, hard: int) -> void:
	profile.xp[who] = int(profile.xp.get(who, 0)) + xp
	profile.played += 1
	if won:
		profile.done[map] = maxi(int(profile.done.get(map, -1)), hard)
	changed()


## 100 for the second level, 20 more for each one after that.
static func level_of(xp: int) -> Array:
	var n := 1
	var need := 100
	while xp >= need and n < 50:
		xp -= need
		n += 1
		need += 20
	return [n, xp, need]


func hat_of(who: StringName) -> String:
	return String(profile.wear.get(who, ""))


func set_character(id: StringName) -> void:
	character = id
	Settings.set_value("last_character", String(id))
	Net.set_character(id)

# --- Going places ------------------------------------------------------------------------------------------------------------------------------

func level() -> Dictionary:
	return _level


## From the title to the Yard.
func start() -> void:
	run = {"hard": clampi(int(profile.hard), 0, 3), "friendly": bool(profile.friendly), "bots": []}
	travel(&"base")


## Who the computer plays: whoever nobody else is.
func _fill_up() -> Array:
	var taken := [character]
	var humans := 1
	if Net.active:
		taken = Net.roster.values().map(func(r: Dictionary) -> StringName: return r.character)
		humans = Net.roster.size()
	var out := []
	for id: StringName in Data.ORDER:
		if id not in taken and out.size() < mini(int(profile.bots), World.TEAM - humans):
			out.append(id)
	return out


## Host: everybody goes there.
func travel(map: StringName) -> void:
	if Net.guest:
		return
	_serial += 1
	if map != &"base":
		run.bots = _fill_up()
	_level = {"map": map, "seed": randi(), "hard": int(run.hard), "serial": _serial}
	Net.move_all(_level)
	visit(run, _level)


## Everybody: builds the level.
func visit(p_run: Dictionary, p_level: Dictionary) -> void:
	if p_level.is_empty():                # the host hasn't started yet; it will say so
		return
	run = p_run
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


## Host: something about the game has changed; everybody gets it.
func update() -> void:
	if Net.guest:
		return
	Net.share_run()
	run_changed.emit()


func take_run(p: Dictionary) -> void:
	run = p
	if world:
		world._match_roster()
	run_changed.emit()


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
