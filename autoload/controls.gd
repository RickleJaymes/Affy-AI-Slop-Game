## Registers the default input actions at startup. Keeping defaults in code gives one source
## of truth for the key-rebinding menu (M7), which stores overrides in user://controls.cfg.
extends Node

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
	"repair": ["key:F"],
	"dismantle": ["key:X"],
	"rotate_build": ["key:R"],
	"shoulder_swap": ["key:Q"],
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
	"map": ["key:M"],
	"help": ["key:F1"],
	"inventory": ["key:Tab", "key:I"],
	"pause": ["key:Escape"],
}


func _ready() -> void:
	for action in DEFAULT_BINDINGS:
		_register(action, DEFAULT_BINDINGS[action])


func _register(action: String, bindings: Array) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.2)
	for spec in bindings:
		var ev := make_event(spec)
		if ev:
			InputMap.action_add_event(action, ev)


## Short name of the first key or button bound to an action, for on-screen prompts.
func key_name(action: StringName) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string(ev.physical_keycode)
		if ev is InputEventMouseButton:
			return {1: "LMB", 2: "RMB", 3: "MMB"}.get(ev.button_index, "Mouse %d" % ev.button_index)
	return "?"


## Turns a binding string into an InputEvent. Returns null for unknown specs.
static func make_event(spec: String) -> InputEvent:
	var parts := spec.split(":")
	match parts[0]:
		"key":
			var ev := InputEventKey.new()
			ev.physical_keycode = OS.find_keycode_from_string(parts[1])
			return ev
		"mouse":
			var ev := InputEventMouseButton.new()
			ev.button_index = int(parts[1]) as MouseButton
			return ev
	push_warning("Unknown binding spec: %s" % spec)
	return null
