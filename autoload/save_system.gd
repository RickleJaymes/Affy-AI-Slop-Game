## Save files of the run. There are two: "run" is the latest state (written every morning and when
## leaving the game, and every few minutes in between), "morning" is kept as a second chance after dying. What goes into them is
## decided by RunState. Files carry a checksum and are swapped in whole, so a crash while saving
## can't ruin the previous one.
extends Node

const VERSION := 1
const MAGIC := "AFFY"
const RUN := "run"
const MORNING := "morning"
const EVERY := 120.0                  ## seconds between two saves along the way

## Off while a test tool drives the game.
var enabled := true
var folder := "user://saves"
## State the next Game scene should continue from; empty = a new run.
var pending := {}

var _next := EVERY


func _ready() -> void:
	Events.day_started.connect(func(_day: int) -> void: _save_morning.call_deferred())
	Events.extracted.connect(clear)
	Events.night_started.connect(func(_day: int) -> void: save_run.call_deferred())
	process_mode = PROCESS_MODE_PAUSABLE


## A crash or a power cut costs a minute or two, not the whole day.
func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = EVERY
		save_run()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_run()


## Saves the current run if there is one going on. Returns whether it did.
func save_run() -> bool:
	var game := get_tree().current_scene as Game
	if not enabled or game == null or not RunState.can_capture(game):
		return false
	Records.flush()
	_next = EVERY
	return write(RUN, RunState.capture(game))


func has_run() -> bool:
	return not latest().is_empty()


## The state "Continue" goes on from.
func latest() -> Dictionary:
	var state := read(RUN)
	return state if not state.is_empty() else read(MORNING)


## Forgets the run, e.g. when a new one starts or the player got out.
func clear() -> void:
	if enabled:
		erase(RUN)
		erase(MORNING)


## Death costs everything since the last morning.
func lose_run() -> void:
	if enabled:
		erase(RUN)


func _save_morning() -> void:
	if save_run():
		DirAccess.copy_absolute(_path(RUN), _path(MORNING))
		Events.notice.emit("Game saved", Events.NOTICE_INFO)


# ---------------------------------------------------------------- files

func write(slot: String, state: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var body := var_to_bytes({"version": VERSION, "state": state})
	var temp := _path(slot) + ".tmp"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not write %s" % temp)
		return false
	f.store_buffer(MAGIC.to_ascii_buffer())
	f.store_buffer(_checksum(body))
	f.store_buffer(body)
	var ok := f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(temp, _path(slot)) == OK


## Empty if there is no such save, or it is damaged or from an incompatible version.
func read(slot: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(_path(slot)) if FileAccess.file_exists(_path(slot)) else PackedByteArray()
	if bytes.size() < 40 or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {}
	var body := bytes.slice(36)
	if _checksum(body) != bytes.slice(4, 36):
		return {}
	var data: Variant = bytes_to_var(body)
	if data is Dictionary and data.get("version") == VERSION and data.get("state") is Dictionary:
		return data.state
	return {}


func erase(slot: String) -> void:
	if FileAccess.file_exists(_path(slot)):
		DirAccess.remove_absolute(_path(slot))


func _path(slot: String) -> String:
	return folder.path_join(slot + ".save")


static func _checksum(body: PackedByteArray) -> PackedByteArray:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(body)
	return c.finish()
