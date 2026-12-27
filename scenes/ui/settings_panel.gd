## Settings UI built from a declarative row list, bound to the Settings autoload.
## To expose a new setting: add its default in Settings.DEFAULTS and a row here.
class_name SettingsPanel
extends VBoxContainer

signal back_pressed

const TABS := {
	"DISPLAY": [
		{"key": "fullscreen", "label": "Full screen", "type": "toggle"},
		{"key": "resolution", "label": "Resolution", "type": "choice", "choices": {0.0: "Automatic", 720.0: "1280 x 720", 900.0: "1600 x 900", 1080.0: "1920 x 1080", 1440.0: "2560 x 1440", 2160.0: "3840 x 2160"}},
		{"key": "wait_for_screen", "label": "Vertical sync", "type": "toggle"},
		{"key": "fps_limit", "label": "Frame rate limit", "type": "choice", "choices": {0.0: "None", 30.0: "30", 60.0: "60", 90.0: "90", 120.0: "120", 144.0: "144"}},
		{"key": "show_fps", "label": "Show frame rate", "type": "toggle"},
		{"key": "full_hud", "label": "Everything on the screen", "type": "toggle"},
		{"key": "show_hints", "label": "Hints", "type": "toggle"},
	],
	"CAMERA": [
		{"key": "camera_side", "label": "Camera position", "type": "choice", "choices": {1.0: "Over the right shoulder", -1.0: "Over the left shoulder", 0.0: "Centered"}},
		{"key": "camera_fov", "label": "Field of view (FOV)", "type": "slider", "min": 70.0, "max": 120.0, "step": 1.0},
		{"key": "mouse_sensitivity", "label": "Mouse sensitivity", "type": "slider", "min": 0.05, "max": 1.0, "step": 0.01},
		{"key": "ads_sensitivity", "label": "Aim sensitivity", "type": "slider", "min": 0.2, "max": 1.5, "step": 0.05},
		{"key": "invert_y", "label": "Invert Y", "type": "toggle"},
		{"key": "head_bob", "label": "Camera bob & sway", "type": "toggle"},
	],
	"GRAPHICS": [
		{"key": "quality", "label": "Quality", "type": "choice", "choices": {-1.0: "Automatic", 0.0: "Low", 1.0: "Medium", 2.0: "High", 3.0: "Ultra"}},
		{"key": "render_scale", "label": "Render scale", "type": "slider", "min": 0.5, "max": 1.0, "step": 0.05},
	],
	"GAME": [
		{"key": "toggle_aim", "label": "Aim: press instead of hold", "type": "toggle"},
		{"key": "toggle_sprint", "label": "Sprint: press instead of hold", "type": "toggle"},
		{"key": "walk_over_ammo", "label": "Pick up ammo by walking over it", "type": "toggle"},
		{"key": "damage_numbers", "label": "Damage numbers", "type": "toggle"},
	],
	"SOUND": [
		{"key": "comments", "label": "Character comments", "type": "toggle"},
		{"key": "voices", "label": "Spoken voices", "type": "toggle"},
		{"key": "volume_master", "label": "Master volume", "type": "slider", "min": 0.0, "max": 1.0, "step": 0.05},
		{"key": "volume_effects", "label": "Effects", "type": "slider", "min": 0.0, "max": 1.0, "step": 0.05},
		{"key": "volume_ambience", "label": "Ambience", "type": "slider", "min": 0.0, "max": 1.0, "step": 0.05},
		{"key": "volume_music", "label": "Music", "type": "slider", "min": 0.0, "max": 1.0, "step": 0.05},
	],
}

const KEYS := "CONTROLS"

var _controls := {}
var _pages := {}
var _page := ""
var _keys := KeyList.new()
var _note: Label


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var title := Label.new()
	title.text = "SETTINGS"
	title.theme_type_variation = &"Title"
	title.add_theme_font_size_override("font_size", 32)
	add_child(title)

	var tabs := HBoxContainer.new()
	add_child(tabs)
	var group := ButtonGroup.new()
	var body := Control.new()
	body.custom_minimum_size = Vector2(0, 300)
	add_child(body)
	for id: String in TABS.keys() + [KEYS]:
		var tab := Button.new()
		tab.text = id
		tab.theme_type_variation = &"Tab"
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_show_page.bind(id))
		tabs.add_child(tab)
		if id == KEYS:
			_keys.set_anchors_preset(Control.PRESET_FULL_RECT)
			body.add_child(_keys)
			_pages[id] = _keys
			continue
		var grid := GridContainer.new()
		grid.columns = 3
		grid.set_anchors_preset(Control.PRESET_FULL_RECT)
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 12)
		body.add_child(grid)
		_pages[id] = grid
		for row: Dictionary in TABS[id]:
			_add_row(grid, row)
	(tabs.get_child(0) as Button).button_pressed = true
	_show_page(TABS.keys()[0])
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 16)
	_note.add_theme_color_override("font_color", HudDraw.MUTED)
	add_child(_note)
	_keys.told.connect(func(text: String) -> void: _note.text = text)
	Settings.changed.connect(func(_key: String, _value: Variant) -> void: _refresh())

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	add_child(buttons)
	var reset := Button.new()
	reset.text = "RESET THIS PAGE"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	var back := Button.new()
	back.text = "BACK"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(back_pressed.emit)
	buttons.add_child(back)


func _show_page(id: String) -> void:
	_page = id
	for page: String in _pages:
		_pages[page].visible = page == id


func _add_row(grid: GridContainer, row: Dictionary) -> void:
	var label := Label.new()
	label.text = row.label
	label.custom_minimum_size.x = 270
	grid.add_child(label)
	var key: String = row.key
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 56
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match row.type:
		"slider":
			var slider := HSlider.new()
			slider.min_value = row.min
			slider.max_value = row.max
			slider.step = row.step
			slider.custom_minimum_size = Vector2(290, 30)
			slider.value = Settings.get_value(key)
			value_label.text = _fmt(slider.value, row.step)
			slider.value_changed.connect(func(v: float):
				value_label.text = _fmt(v, row.step)
				Settings.set_value(key, v))
			grid.add_child(slider)
			_controls[key] = slider
		"toggle":
			var check := CheckButton.new()
			check.toggled.connect(func(on: bool):
				value_label.text = "On" if on else "Off"
				Settings.set_value(key, on))
			value_label.text = "Off"
			check.button_pressed = Settings.get_value(key)
			grid.add_child(check)
			_controls[key] = check
		"choice":
			var pick := OptionButton.new()
			for value: float in row.choices:
				pick.add_item(row.choices[value])
				pick.set_item_metadata(pick.item_count - 1, value)
			pick.item_selected.connect(func(i: int): Settings.set_value(key, pick.get_item_metadata(i)))
			grid.add_child(pick)
			_controls[key] = pick
			_select_choice(pick, Settings.get_value(key))
	grid.add_child(value_label)


static func _select_choice(pick: OptionButton, value: float) -> void:
	for i in pick.item_count:
		if is_equal_approx(pick.get_item_metadata(i), value):
			pick.select(i)


## Resets the page that is open.
func _on_reset() -> void:
	if _page == KEYS:
		Controls.reset()
		return
	for row: Dictionary in TABS[_page]:
		Settings.set_value(row.key, Settings.DEFAULTS[row.key])
	_refresh()


## Settings can also change elsewhere (F11, F1).
func _refresh() -> void:
	for key in _controls:
		var c: Control = _controls[key]
		if c is HSlider:
			c.value = Settings.get_value(key)
		elif c is CheckButton:
			c.button_pressed = Settings.get_value(key)
		elif c is OptionButton:
			_select_choice(c, Settings.get_value(key))


static func _fmt(v: float, step: float) -> String:
	return str(int(v)) if step >= 1.0 else "%.2f" % v
