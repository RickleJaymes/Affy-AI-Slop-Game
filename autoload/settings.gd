## User preferences. Persisted to user://settings.cfg; emits `changed` whenever a value is set.
extends Node

signal changed(key: String, value: Variant)

const PATH := "user://settings.cfg"
const SECTION := "game"

## Default values. Adding a key here is all that is needed to persist a new setting.
const DEFAULTS := {
	"mouse_sensitivity": 0.25,   # radians per 100 pixels of mouse movement
	"ads_sensitivity": 0.6,      # multiplier while aiming down sights
	"invert_y": false,
	"camera_fov": 85.0,          # degrees from left to right on a 16:9 screen, as other shooters count it
	"camera_side": 1.0,          # over the right shoulder 1, the left one -1, centred 0; the key for it changes this as well
	"head_bob": true,
	"damage_numbers": true,
	"fullscreen": false,
	"resolution": 0.0,           # picture height, 0 = automatic
	"wait_for_screen": false,      # vertical sync; off = as many frames as the computer can draw
	"fps_limit": 0.0,            # 0 = none
	"quality": -1.0,             # Graphics preset 0..3, -1 = pick one for this graphics card
	"render_scale": 1.0,
	"show_fps": false,
	"show_hints": true,          # a line about what can be done, the first time it is of use
	"full_hud": false,           # compass, minimap, quick bar and so on all the time
	"toggle_aim": false,         # press once to aim, again to stop, instead of holding the key
	"toggle_sprint": false,
	"walk_over_ammo": true,      # ammunition for a carried gun is picked up without a key
	"voices": false,             # what is said is also heard; off = only read
	"comments": true,            # the character has something to say while you play
	"last_character": "",            # preselected on the choice screen
	"relay_address": "",             # where playit.gg lets friends in, see RELAY HOST
	"player_name": "",               # how friends see the player
	"guest_token": "",               # lets a host recognise somebody who was there before
	"volume_master": 0.9,
	"volume_effects": 1.0,
	"volume_ambience": 0.8,
	"volume_music": 0.7,
}

var _values := {}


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
		return
	_values[key] = value
	changed.emit(key, value)
	if save:
		save_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for key in DEFAULTS:
		_values[key] = cfg.get_value(SECTION, key, DEFAULTS[key])


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in _values:
		cfg.set_value(SECTION, key, _values[key])
	cfg.save(PATH)
