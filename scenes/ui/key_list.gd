## The controls page of the settings: every action with its key. Click one, press the new key.
class_name KeyList
extends ScrollContainer

const GROUPS := {
	"MOVING": {"move_forward": "Forward", "move_back": "Back", "move_left": "Left", "move_right": "Right", "sprint": "Sprint",
			"crouch": "Crouch", "jump": "Jump"},
	"FIGHTING": {"fire": "Fire / swing", "aim": "Aim", "shove": "Shove, quiet kill", "throw": "Throw something", "reload": "Reload", "aim_shoulder": "Swap shoulder while aiming", "shoulder_swap": "Swap shoulder",
			"weapon_next": "Next weapon", "weapon_prev": "Previous weapon", "skill_1": "First skill", "skill_2": "Second skill"},
	"SURVIVING": {"interact": "Use / search", "inventory": "Backpack, crafting, health", "skills": "Skills & perks", "heal": "Patch yourself up", "point": "Mark a spot (friends see it)", "flashlight": "Flashlight",
			"horn": "Horn / siren (driving)", "map": "Map", "journal": "Journal"},
	"BUILDING": {"rotate_build": "Turn", "repair": "Repair", "dismantle": "Dismantle"},
	"QUICK SLOTS": {"hotbar_1": "Slot 1", "hotbar_2": "Slot 2", "hotbar_3": "Slot 3", "hotbar_4": "Slot 4", "hotbar_5": "Slot 5",
			"hotbar_6": "Slot 6", "hotbar_7": "Slot 7", "hotbar_8": "Slot 8"},
	"OTHER": {"help": "Show controls", "fullscreen": "Full screen"},
}

## What just happened, for the line under the list.
signal told(text: String)

var _buttons := {}           # action -> Button
var _waiting := ""           # action that gets the next key


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for group: String in GROUPS:
		var head := Label.new()
		head.text = group
		head.add_theme_font_size_override("font_size", 14)
		head.add_theme_color_override("font_color", HudDraw.AMBER)
		grid.add_child(head)
		grid.add_child(Control.new())
		for action: String in GROUPS[group]:
			var label := Label.new()
			label.text = GROUPS[group][action]
			label.size_flags_horizontal = SIZE_EXPAND_FILL
			grid.add_child(label)
			var b := Button.new()
			b.custom_minimum_size = Vector2(190, 34)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.pressed.connect(_wait_for.bind(action))
			grid.add_child(b)
			_buttons[action] = b
	visibility_changed.connect(_stop_waiting)
	Controls.changed.connect(_refresh)
	_refresh()


func is_waiting() -> bool:
	return _waiting != ""


func _wait_for(action: String) -> void:
	_stop_waiting()
	_waiting = action
	_buttons[action].text = "PRESS A KEY"
	told.emit("Press the new key for \"%s\". Esc keeps the old one." % label_of(action))


func _stop_waiting() -> void:
	_waiting = ""
	_refresh()
	told.emit("")


func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	var spec := Controls.spec_of(event)
	if spec == "":
		return
	get_viewport().set_input_as_handled()
	var action := _waiting
	_stop_waiting()
	if spec == "key:Escape":
		return
	var other := Controls.rebind(action, spec)
	if other != "":
		told.emit("Escape always opens the menu." if other in Controls.FIXED else "\"%s\" is now on %s." % [label_of(other), Controls.key_name(other)])


func _refresh() -> void:
	for action: String in _buttons:
		_buttons[action].text = Controls.key_name(action)


static func label_of(action: String) -> String:
	for group: String in GROUPS:
		if GROUPS[group].has(action):
			return GROUPS[group][action]
	return "Menu"
