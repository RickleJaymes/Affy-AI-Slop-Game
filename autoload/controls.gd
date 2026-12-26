## Registers the input actions at startup: the defaults below, changed by what the player picked
## in the settings (kept in user://controls.cfg).
extends Node

signal changed

const PATH := "user://controls.cfg"

## action -> list of bindings. "key:<Keycode name>", "mouse:<button index>".
const DEFAULT_BINDINGS := {
	"move_forward": ["key:W", "key:Up"],
	"move_back": ["key:S", "key:Down"],
	"move_left": ["key:A", "key:Left"],
	"move_right": ["key:D", "key:Right"],
	"sprint": ["key:Shift"],
	"crouch": ["key:C", "key:Ctrl"],
	"jump": ["key:Space"],
	"aim": ["mouse:2"],
	"fire": ["mouse:1"],
	"reload": ["key:R"],
	"interact": ["key:E"],
	"shove": ["key:F", "mouse:3"],
	"repair": ["key:F"],
	"dismantle": ["key:X"],
	"rotate_build": ["key:R"],
	"throw": ["key:Q"],
	"shoulder_swap": ["key:O"],
	"aim_shoulder": ["key:X"],            # only while aiming; otherwise X takes things apart
	"skip_wait": ["key:N"],
	"hotbar_1": ["key:1"],
	"hotbar_2": ["key:2"],
	"hotbar_3": ["key:3"],
	"hotbar_4": ["key:4"],
	"hotbar_5": ["key:5"],
	"hotbar_6": ["key:6"],
	"hotbar_7": ["key:7"],
	"hotbar_8": ["key:8"],
	"weapon_next": ["mouse:5"],
	"weapon_prev": ["mouse:4"],
	"skill_1": ["key:G"],
	"skill_2": ["key:V"],
	"skills": ["key:K"],
	"flashlight": ["key:T"],
	"heal": ["key:Z"],
	"point": ["key:B"],
	"horn": ["key:H"],
	"map": ["key:M"],
	"journal": ["key:J"],
	"help": ["key:F1"],
	"fullscreen": ["key:F11"],
	"inventory": ["key:Tab", "key:I"],
	"pause": ["key:Escape"],
}

## Pairs that never apply at the same moment and may share a key.
const MAY_SHARE := [["reload", "rotate_build"], ["dismantle", "aim_shoulder"], ["repair", "shove"]]
## Keys nothing uses, see _make_room_for().
const SPARE := ["key:Y", "key:U", "key:O", "key:P", "key:L", "key:F2", "key:F3", "key:F4"]
## Always there, so nobody can lock themselves out of the menu.
const FIXED: Array[String] = ["pause"]

## What is in use: action -> list of bindings, the first one is shown and can be changed.
var bindings := {}
var path := PATH


func _ready() -> void:
	load_file()


## Puts `spec` first for an action. Whoever used that key gets the old one in return.
## Returns the action that had to swap, or "".
func rebind(action: String, spec: String) -> String:
	var old: String = bindings[action][0]
	if spec == old:
		return ""
	var rivals := bindings.keys().filter(func(other: String) -> bool:
		return other != action and bindings[other].has(spec) and not _may_share(action, other))
	for other: String in rivals:
		if other in FIXED:
			return other              # that key is taken for good
	var swapped := ""
	for other: String in rivals:
		if bindings[other][0] == spec:
			swapped = other
			_put_first(other, old)
		else:
			bindings[other].erase(spec)      # only a second key: it still has its first
		_register(other, bindings[other])
	_put_first(action, spec)
	_register(action, bindings[action])
	save_file()
	changed.emit()
	return swapped


func _put_first(action: String, spec: String) -> void:
	var others: Array = bindings[action].slice(1)
	others.erase(spec)
	bindings[action] = [spec] + others


func reset() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	for action: String in bindings:
		_register(action, bindings[action])
	save_file()
	changed.emit()


func load_file() -> void:
	bindings = DEFAULT_BINDINGS.duplicate(true)
	var cfg := ConfigFile.new()
	var own: Array[String] = []            # what the player changed
	if cfg.load(path) == OK:
		for action: String in DEFAULT_BINDINGS:
			var saved: Variant = cfg.get_value("controls", action, [])
			if action not in FIXED and saved is Array and not saved.is_empty() and saved.all(is_valid):
				bindings[action] = saved
				own.append(action)
		_make_room_for(own)
	for action: String in bindings:
		_register(action, bindings[action])


## An update may bring an action whose usual key the player has given to something else: it moves aside.
func _make_room_for(own: Array[String]) -> void:
	for action: String in DEFAULT_BINDINGS:
		if action in own or action in FIXED:
			continue
		var free: Array = bindings[action].filter(func(spec: String) -> bool: return not _is_taken(spec, action, own))
		if free.is_empty():
			var spare := SPARE.filter(func(spec: String) -> bool: return not _is_taken(spec, action, bindings.keys()))
			free = [spare[0]] if not spare.is_empty() else bindings[action]
		bindings[action] = free


func _is_taken(spec: String, action: String, by: Array) -> bool:
	return by.any(func(other: String) -> bool: return other != action and bindings[other].has(spec) and not _may_share(action, other))


func save_file() -> void:
	var cfg := ConfigFile.new()
	for action: String in bindings:
		if bindings[action] != DEFAULT_BINDINGS[action]:
			cfg.set_value("controls", action, bindings[action])
	cfg.save(path)


func _may_share(a: String, b: String) -> bool:
	return MAY_SHARE.any(func(pair: Array) -> bool: return a in pair and b in pair)


func _register(action: String, specs: Array) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.2)
	for spec: String in specs:
		InputMap.action_add_event(action, make_event(spec))


## Short name of the first key or button bound to an action, for on-screen prompts.
func key_name(action: StringName) -> String:
	var spec: String = bindings[String(action)][0]
	var what := spec.get_slice(":", 1)
	if spec.begins_with("mouse"):
		return {"1": "LMB", "2": "RMB", "3": "MMB", "4": "Wheel up", "5": "Wheel down", "8": "Mouse 4", "9": "Mouse 5"}.get(what, "Mouse " + what)
	return what


## Binding for a key or button the player pressed; "" if it can't be used.
static func spec_of(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return "key:" + OS.get_keycode_string(code)
	if event is InputEventMouseButton and event.pressed:
		return "mouse:%d" % event.button_index
	return ""


static func is_valid(spec: Variant) -> bool:
	if not spec is String or spec.count(":") != 1:
		return false
	var what: String = spec.get_slice(":", 1)
	return OS.find_keycode_from_string(what) != KEY_NONE if spec.begins_with("key:") else spec.begins_with("mouse:") and what.is_valid_int()


## Turns a binding into an InputEvent.
static func make_event(spec: String) -> InputEvent:
	var what := spec.get_slice(":", 1)
	if spec.begins_with("mouse"):
		var button := InputEventMouseButton.new()
		button.button_index = int(what) as MouseButton
		return button
	var key := InputEventKey.new()
	key.physical_keycode = OS.find_keycode_from_string(what)
	return key
