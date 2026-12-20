## Settings UI built from a declarative row list, bound to the Settings autoload.
## To expose a new setting: add its default in Settings.DEFAULTS and a row here.
class_name SettingsPanel
extends VBoxContainer

signal back_pressed

const ROWS := [
	{"key": "mouse_sensitivity", "label": "Mouse sensitivity", "type": "slider", "min": 0.05, "max": 1.0, "step": 0.01},
	{"key": "ads_sensitivity", "label": "Aim sensitivity", "type": "slider", "min": 0.2, "max": 1.5, "step": 0.05},
	{"key": "fov", "label": "Field of view", "type": "slider", "min": 55.0, "max": 100.0, "step": 1.0},
	{"key": "invert_y", "label": "Invert Y", "type": "toggle"},
	{"key": "head_bob", "label": "Camera bob & sway", "type": "toggle"},
	{"key": "damage_numbers", "label": "Damage numbers", "type": "toggle"},
]

var _controls := {}


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for row in ROWS:
		_add_row(grid, row)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	add_child(buttons)
	var reset := Button.new()
	reset.text = "Reset defaults"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	var back := Button.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(back_pressed.emit)
	buttons.add_child(back)


func _add_row(grid: GridContainer, row: Dictionary) -> void:
	var label := Label.new()
	label.text = row.label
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
			slider.custom_minimum_size = Vector2(260, 24)
			slider.value = Settings.get_value(key)
			value_label.text = _fmt(slider.value, row.step)
			slider.value_changed.connect(func(v: float):
				value_label.text = _fmt(v, row.step)
				Settings.set_value(key, v))
			grid.add_child(slider)
			_controls[key] = slider
		"toggle":
			var check := CheckButton.new()
			check.button_pressed = Settings.get_value(key)
			check.toggled.connect(func(on: bool): Settings.set_value(key, on))
			grid.add_child(check)
			_controls[key] = check
	grid.add_child(value_label)


func _on_reset() -> void:
	Settings.reset_to_defaults()
	for key in _controls:
		var c: Control = _controls[key]
		if c is HSlider:
			c.value = Settings.get_value(key)
		elif c is CheckButton:
			c.button_pressed = Settings.get_value(key)


static func _fmt(v: float, step: float) -> String:
	return str(int(v)) if step >= 1.0 else "%.2f" % v
