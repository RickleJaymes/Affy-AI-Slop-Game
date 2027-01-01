## User preferences. Persisted to user://settings.cfg; emits `changed` whenever a value is set.
extends Node

signal changed(key: String, value: Variant)

const PATH := "user://settings.cfg"
const SECTION := "game"

## Default values. Adding a key here is all that is needed to persist a new setting.
const DEFAULTS := {
	"mouse_sensitivity": 0.25,   # radians per 100 pixels of mouse movement
	"aim_sensitivity": 0.6,      # multiplier while aiming
	"invert_y": false,
	"camera_fov": 88.0,          # degrees from left to right on a 16:9 screen
	"camera_shake": 1.0,
	"fullscreen": true,
	"resolution": 0.0,           # picture height, 0 = automatic
	"wait_for_screen": false,    # vertical sync; off = as many frames as the computer can draw
	"fps_limit": 0.0,            # 0 = none
	"brightness": 1.0,           # of the picture; for dark maps on dark screens
	"quality": 2.0,              # Display.LEVELS
	"render_scale": 1.0,
	"show_fps": false,
	"show_hints": true,          # a line about what can be done, the first time it is of use
	"toggle_sprint": false,
	"toggle_crouch": true,
	"pad_sensitivity": 1.0,
	"crosshair": true,
	"hit_sound": true,
	"text_size": 1.0,            # everything written while playing
	"colors": 0.0,               # Ui.PALETTES: for those who can't tell red from green
	"outlines": true,            # friends through walls
	"text_speed": 1.0,
	"relay_address": "",         # where playit.gg lets friends in, see RELAY HOST
	"player_name": "",           # how friends see the player
	"guest_token": "",           # lets a host recognise somebody who was there before
	"last_character": "rick",
	"volume_master": 0.9,
	"volume_effects": 1.0,
	"volume_ambience": 0.8,
	"volume_music": 0.6,
	"volume_zombies": 0.3,
}
## Before 5.0 the game went by another name and kept its files elsewhere: who has set up a relay there keeps it.
const OLD_FOLDER := "AFFY AI SLOP"

var temporary := false           ## while `changed` goes out: the new value is not going to be kept
var _values := {}
var _kept := {}                  # what the file goes on saying about values that were only set for the moment


func _ready() -> void:
	_values = DEFAULTS.duplicate()
	load_settings()


func get_value(key: String) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


## The same as the engine wants it: from top to bottom.
func vertical_fov() -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(float(get_value("camera_fov"))) * 0.5) * 9.0 / 16.0))


func set_value(key: String, value: Variant, save := true) -> void:
	if _values.get(key) == value:
		if save and _kept.has(key):          # was only meant for the moment, now it stays
			_kept.erase(key)
			save_settings()
		return
	if not save and not _kept.has(key):
		_kept[key] = _values.get(key)
	elif save:
		_kept.erase(key)
	_values[key] = value
	temporary = not save
	changed.emit(key, value)
	temporary = false
	if save:
		save_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		var old := ConfigFile.new()
		if old.load(OS.get_user_data_dir().get_base_dir().path_join(OLD_FOLDER).path_join("settings.cfg")) == OK:
			for key: String in ["relay_address", "player_name", "guest_token", "mouse_sensitivity", "invert_y"]:
				_values[key] = old.get_value(SECTION, key, DEFAULTS[key])
		return
	for key in DEFAULTS:
		_values[key] = cfg.get_value(SECTION, key, DEFAULTS[key])


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in _values:
		cfg.set_value(SECTION, key, _kept.get(key, _values[key]))
	cfg.save(PATH)
