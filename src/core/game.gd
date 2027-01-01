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
	return {"v": 1, "scrap": 0, "earned": 0, "xp": {}, "loadouts": {}, "pick": {}, "done": {}, "notes": {}, "secrets": {}, "hats": [], "wear": {}, "last_boss": -1, "hard": 1, "bots": 3, "friendly": false, "played": 0, "told": {}, "perks": {}, "parts": [], "gear": [], "tally": {}, "won": []}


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
	var l := Arsenal.fix(loadouts(who)[picked(who)])
	for s: String in Growth.SLOTS:
		if l[s] not in profile.parts:
			l[s] = &""
	return l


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


## What was done in a run, added up over all of them, and what that wins. Returns the challenges just finished.
func count(what: Dictionary) -> Array:
	for k: String in what:
		profile.tally[k] = profile.tally.get(k, 0) + what[k]
	var out := []
	for c: Array in Growth.CHALLENGES:
		if c[0] not in profile.won and profile.tally.get(c[2], 0) >= c[3]:
			profile.won.append(c[0])
			profile.scrap += c[4]
			profile.earned += c[4]
			if c[5] != "" and c[5] not in profile.hats:
				profile.hats.append(c[5])
			out.append(c)
	changed()
	return out


## How many steps towards the cure: this computer's own, or the host's if they are further.
func steps() -> int:
	return maxi(1 if profile.done.has(Data.CAMPAIGNS[0].maps[-1]) else 0, int(run.get("steps", 0)))


func level_now(who: StringName) -> int:
	return level_of(int(profile.xp.get(who, 0)))[0]


func perk(who: StringName, level_: int) -> StringName:
	var id := StringName((profile.perks.get(who, {}) as Dictionary).get(level_, ""))
	return id if level_ <= level_now(who) and id in Growth.choices(who, level_) else &""


func pick_perk(who: StringName, level_: int, id: StringName) -> void:
	if not profile.perks.has(who):
		profile.perks[who] = {}
	profile.perks[who][level_] = id
	changed()


## Levels with nothing picked yet.
func unpicked(who: StringName) -> int:
	var n := 0
	for i in range(1, level_now(who) + 1):
		n += 1 if perk(who, i) == &"" else 0
	return n


## Everything that is always on: perks and gear.
func traits(who: StringName) -> Dictionary:
	var out := {}
	for i in range(1, Growth.MOST + 1):
		if perk(who, i) != &"":
			out[perk(who, i)] = true
	for id: StringName in profile.gear:
		out[id] = true
	return out


func buy(what: StringName, price: int, list: String) -> bool:
	if what in profile[list] or profile.scrap < price:
		return false
	profile.scrap -= price
	profile[list].append(what)
	changed()
	return true

## 100 for the second level, 20 more for each one after that.
static func level_of(xp: int) -> Array:
	var n := 1
	var need := 100
	while xp >= need and n < Growth.MOST:
		xp -= need
		n += 1
		need += 20
	return [n, mini(xp, need), need]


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
	run = {"hard": clampi(int(profile.hard), 0, 3), "friendly": bool(profile.friendly), "bots": [], "steps": steps()}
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


var packs := {}                      ## what everybody this computer plays had on them at the end of the last map: who -> see Player.packed_up()


static func next_map(map: StringName) -> StringName:
	for c: Dictionary in Data.CAMPAIGNS:
		var i: int = c.maps.find(map)
		if i >= 0 and i + 1 < c.maps.size():
			return c.maps[i + 1]
	return &""


## How far into a campaign one may start: the first map, and every one that comes after one that has been finished.
func may_start(map: StringName) -> bool:
	for c: Dictionary in Data.CAMPAIGNS:
		var i: int = c.maps.find(map)
		if i >= 0:
			return i == 0 or profile.done.has(c.maps[i - 1]) or profile.done.has(map)
	return false


## Host: everybody goes there. `carry`: with what they had at the end of the map before.
func travel(map: StringName, carry := false) -> void:
	if Net.guest:
		return
	_serial += 1
	run.steps = maxi(steps(), int(run.get("steps", 0)))
	if map != &"base":
		run.bots = _fill_up()
	_level = {"map": map, "seed": randi(), "hard": int(run.hard), "serial": _serial, "carry": carry}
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
