## The join code in big letters, a button that copies it, and who is there already. For the title
## screen's friends page and the pause menu.
class_name InvitePanel
extends VBoxContainer

var _code: Label
var _copy: Button
var _door: Label
var _people: Label


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	custom_minimum_size.x = 560
	_code = _line("", 62, HudDraw.AMBER)
	_code.theme_type_variation = &"Title"
	_copy = Button.new()
	_copy.text = "COPY THE CODE"
	_copy.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Net.code)
		_copy.text = "COPIED. NOW SEND IT TO THEM")
	add_child(_copy)
	_door = _line("", 17, HudDraw.BONE)
	_line("If Windows asks about the firewall, click \"Allow\". Friends choose PLAY WITH FRIENDS on the title screen and type the code. They need the same version of the game.", 15, HudDraw.MUTED)
	_people = _line("", 18, HudDraw.BONE)
	Net.changed.connect(refresh)
	refresh()


func _line(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
	return l


func refresh() -> void:
	var hosting := Net.active and not Net.guest
	_code.add_theme_font_size_override("font_size", 62 if Net.code.length() < 16 else 30)
	for part: Control in [_code, _copy, _door, get_child(3)]:
		part.visible = hosting
	_code.text = Net.code if Net.code != "" else "ONE MOMENT..."
	_copy.disabled = Net.code == ""
	_door.text = Net.door_text()
	_door.add_theme_color_override("font_color", HudDraw.GREEN if Net.door in [Net.Door.OPEN, Net.Door.MEET, Net.Door.RELAY] else (HudDraw.BONE if Net.door == Net.Door.CHECKING else HudDraw.AMBER))
	var names := PackedStringArray()
	for id: int in Net.roster:
		names.append(Net.name_of(id) + ("" if Net.roster[id].in_game else "  (coming in)"))
	_people.text = "%d of %d playing:  %s" % [Net.roster.size(), Net.MOST, ",  ".join(names)]
