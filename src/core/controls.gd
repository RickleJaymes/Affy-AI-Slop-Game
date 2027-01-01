## Registers the input actions at startup: the defaults below, changed by what the player picked
## in the settings (kept in user://controls.cfg).
extends Node

signal changed

const PATH := "user://campaign_controls.cfg"      ## not the maze game's: keys mean other things now

## action -> list of bindings. "key:<Keycode name>", "mouse:<button index>".
const DEFAULT_BINDINGS := {
	"move_forward": ["key:W", "key:Up"],
	"move_back": ["key:S", "key:Down"],
	"move_left": ["key:A", "key:Left"],
	"move_right": ["key:D", "key:Right"],
	"sprint": ["key:Shift"],
	"crouch": ["key:C", "key:Ctrl"],
	"jump": ["key:Space"],
	"dodge": ["key:Alt", "mouse:9"],
	"attack": ["mouse:1"],
	"aim": ["mouse:2"],
	"shoulder": ["key:V"],
	"shove": ["key:F", "mouse:3"],
	"interact": ["key:E"],
	"reload": ["key:R"],
	"first": ["key:1"],
	"second": ["key:2"],
	"swap": ["key:X", "mouse:4", "mouse:5"],
	"heal": ["key:H", "key:3"],
	"gadget": ["key:G", "key:4"],
	"ability": ["key:Q"],
	"share": ["key:Z"],
	"point": ["key:B", "mouse:8"],
	"torch": ["key:T"],
	"scores": ["key:Tab"],
	"director": ["key:F3"],
	"fullscreen": ["key:F11"],
	"pause": ["key:Escape"],
}
## The same on a controller. Not changed in the menu; Steam and the like can do that.
const PAD := {
	"move_forward": ["axis:1:-"], "move_back": ["axis:1:+"], "move_left": ["axis:0:-"], "move_right": ["axis:0:+"],
	"look_up": ["axis:3:-"], "look_down": ["axis:3:+"], "look_left": ["axis:2:-"], "look_right": ["axis:2:+"],
	"sprint": ["pad:7"], "crouch": ["pad:8"], "jump": ["pad:0"], "dodge": ["pad:1"], "attack": ["axis:5:+"], "aim": ["axis:4:+"],
	"shove": ["pad:9"], "ability": ["pad:10"], "interact": ["pad:2"], "reload": ["pad:2"], "swap": ["pad:3"],
	"shoulder": ["pad:11"], "point": ["pad:12"], "heal": ["pad:13"], "gadget": ["pad:14"], "scores": ["pad:4"], "pause": ["pad:6"],
}
const PAD_NAMES := {"pad:0": "A", "pad:1": "B", "pad:2": "X", "pad:3": "Y", "pad:4": "View", "pad:6": "Menu", "pad:7": "L3", "pad:8": "R3", "pad:9": "LB", "pad:10": "RB", "pad:11": "D-pad up", "pad:12": "D-pad down", "pad:13": "D-pad left", "pad:14": "D-pad right",
	"axis:5:+": "RT", "axis:4:+": "LT"}

## Pairs that never apply at the same moment and may share a key.
const MAY_SHARE := []
## Keys nothing uses, see _make_room_for().
const SPARE := ["key:Y", "key:U", "key:O", "key:P", "key:L", "key:F2", "key:F4", "key:N"]
## Always there, so nobody can lock themselves out of the menu.
const FIXED: Array[String] = ["pause"]

## What is in use: action -> list of bindings, the first one is shown and can be changed.
var bindings := {}
var path := PATH
var pad := false                 ## the last thing touched was a controller


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	load_file()


func _input(event: InputEvent) -> void:
	var was := pad
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion and event.relative.length() > 3.0:
		pad = false
	if pad != was:
		changed.emit()


## Puts the names of keys where a text says [action].
func fill(text: String) -> String:
	for action: String in DEFAULT_BINDINGS:
		if text.contains("[%s]" % action):
			text = text.replace("[%s]" % action, "[%s]" % key_name(action))
	return text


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
	for action: String in PAD:
		if not bindings.has(action):
			_register(action, [])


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
	for spec: String in specs + PAD.get(action, []):
		InputMap.action_add_event(action, make_event(spec))


## Short name of the first key or button bound to an action, for on-screen prompts.
func key_name(action: StringName) -> String:
	if pad and PAD.has(String(action)) and PAD_NAMES.has(PAD[String(action)][0]):
		return PAD_NAMES[PAD[String(action)][0]]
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
	if spec.begins_with("pad"):
		var b := InputEventJoypadButton.new()
		b.button_index = int(what) as JoyButton
		b.device = -1
		return b
	if spec.begins_with("axis"):
		var a := InputEventJoypadMotion.new()
		a.axis = int(what) as JoyAxis
		a.axis_value = -1.0 if spec.ends_with("-") else 1.0
		a.device = -1
		return a
	if spec.begins_with("mouse"):
		var button := InputEventMouseButton.new()
		button.button_index = int(what) as MouseButton
		return button
	var key := InputEventKey.new()
	key.physical_keycode = OS.find_keycode_from_string(what)
	return key
