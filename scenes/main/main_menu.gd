## Title screen. Command-line tools skip it and go straight to the game.
extends Node3D

const THEME := preload("res://assets/ui/theme.tres")
const WIND := preload("res://assets/audio/loops/wind.ogg")
const MUSIC := preload("res://assets/audio/music/town_loop.mp3")
const LEFT := 110.0
const WIDTH := 400.0

var _root: Control
var _pages := {}            # name -> Control
var _page := ""
var _saved := {}
var _credits: RichTextLabel
var _name: LineEdit
var _code: LineEdit
var _relay: LineEdit
var _relay_word: Label
var _word: Label               # how joining is going
var _near: VBoxContainer       # games in the same network
var _near_known := {}          # code -> true


func _enter_tree() -> void:
	if Game.is_requested():
		get_tree().change_scene_to_file.call_deferred(App.GAME)
		return
	add_child(MenuBackdrop.new())


func _ready() -> void:
	if Game.is_requested():
		return
	SaveSystem.enabled = true
	Records.enabled = true
	GameState.running = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_saved = SaveSystem.latest()
	_loop(MUSIC, AudioManager.MUSIC, -8.0)
	_loop(WIND, AudioManager.AMBIENCE, -14.0)
	_build()
	Net.join_failed.connect(func(why: String) -> void: _say(why, HudDraw.AMBER))
	Net.joined.connect(func() -> void: _say("Coming in...", HudDraw.GREEN))
	Net.lan_found.connect(_show_near)
	show_page("friends" if Net.parting != "" else "main")
	if Net.parting != "":
		_say(Net.parting, HudDraw.AMBER)
		Net.parting = ""
	for arg in OS.get_cmdline_user_args():
		var tool := {"--menu-test": "res://tools/menu_test.gd", "--net-test": "res://tools/net_test.gd"}.get(arg.get_slice("=", 0), "") as String
		if tool != "" and not get_tree().root.has_node("MenuTest"):
			var test: Node = (load(tool) as GDScript).new()
			test.name = "MenuTest"
			test.argument = arg.get_slice("=", 1) if "=" in arg else ""
			get_tree().root.add_child.call_deferred(test)      # outlives the menu


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _page != "main":
		show_page("main")
		get_viewport().set_input_as_handled()


func show_page(id: String) -> void:
	if _page == "friends" and id != "friends":
		Net.leave()
	_page = id
	Net.look_around(id == "friends")
	for other: String in _pages:
		_pages[other].visible = other == id
	var first := (_pages[id] as Control).find_next_valid_focus()
	if first:
		first.grab_focus()


func _continue() -> void:
	App.continue_run(get_tree(), _saved)


func _new_game() -> void:
	if _saved.is_empty():
		_start_over()
	else:
		show_page("confirm")


func _start_over() -> void:
	SaveSystem.clear()
	App.new_run(get_tree())


# ---------------------------------------------------------------- friends

func _host(go_on: bool) -> void:
	_keep_name()
	if not Net.host():
		_say("No free network port. Is another copy of the game open?", HudDraw.AMBER)
		return
	if go_on:
		_continue()
	else:
		_start_over()


## The same, but friends come in through playit.gg.
func _host_relay(go_on: bool) -> void:
	_keep_name()
	var there := JoinCode.read_relay(_relay.text)
	if there.is_empty():
		_relay_word.text = "That isn't a relay address. playit.gg shows it next to your tunnel, for example  some-name.at.ply.gg:12345  with the number after the colon."
		_relay_word.add_theme_color_override("font_color", HudDraw.AMBER)
		return
	Settings.set_value("relay_address", _relay.text.strip_edges())
	if not Net.host(there):
		_relay_word.text = "No free network port. Is another copy of the game open?"
		return
	if go_on:
		_continue()
	else:
		_start_over()


func _join() -> void:
	_keep_name()
	_say("Looking for your friend's game...", HudDraw.BONE)
	Net.join(_code.text)


func _keep_name() -> void:
	Settings.set_value("player_name", _name.text.strip_edges().left(18))


func _say(what: String, color: Color) -> void:
	_word.text = what
	_word.add_theme_color_override("font_color", color)


## A game in the same house needs no code.
func _show_near(game: Dictionary) -> void:
	var id := str(game.get("mark"))         # one game may answer on several addresses
	if _near_known.has(id):
		return
	_near_known[id] = true
	_entry(_near, "JOIN %s  (in your network)" % (str(game.host) if str(game.host) != "" else "a friend").to_upper(), func() -> void:
		_keep_name()
		_say("Knocking...", HudDraw.BONE)
		Net.join_lan(game))


# ---------------------------------------------------------------- looks

func _build() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_root)
	var shade := TextureRect.new()      # darkness on the left, for the text to stand on
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = [0.0, 0.32, 0.75]
	fade.gradient.colors = [Color(0.01, 0.012, 0.015, 0.94), Color(0.01, 0.012, 0.015, 0.8), Color(0.01, 0.012, 0.015, 0.0)]
	shade.texture = fade
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var version := _label("v" + str(ProjectSettings.get_setting("application/config/version")), 14, HudDraw.MUTED)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_root.add_child(version)
	_build_main()
	_build_friends()
	_build_relay()
	_build_confirm()
	_build_records()
	_build_settings()
	_build_credits()


func _build_main() -> void:
	var box := _add_page("main", "")
	if not _saved.is_empty():
		_entry(box, "CONTINUE", _continue)
		var about := _label(RunState.describe(_saved), 16, HudDraw.MUTED)
		box.add_child(about)
		_gap(box, 10)
	_entry(box, "NEW GAME", _new_game)
	_entry(box, "PLAY WITH FRIENDS", show_page.bind("friends"))
	_entry(box, "RECORDS", show_page.bind("records"))
	_entry(box, "SETTINGS", show_page.bind("settings"))
	_entry(box, "CREDITS", _show_credits)
	_entry(box, "QUIT", func() -> void: App.quit(get_tree()))


func _build_friends() -> void:
	var box := _add_page("friends", "PLAY WITH FRIENDS")
	box.add_child(_label("Your name", 16, HudDraw.MUTED))
	_name = _field(box, "What friends see over your head", 18)
	_name.text = Settings.get_value("player_name")
	_gap(box, 8)
	var head := _label("JOIN A FRIEND", 24, HudDraw.AMBER)
	head.theme_type_variation = &"Title"
	box.add_child(head)
	_code = _field(box, "Join code (or an IP address)", 40)
	_code.add_theme_font_size_override("font_size", 28)
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	_entry(box, "JOIN", _join)
	_near = VBoxContainer.new()
	box.add_child(_near)
	_word = _label("", 17)
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.custom_minimum_size = Vector2(620, 52)
	box.add_child(_word)
	var host := _label("OR HOST, AND SEND THEM YOUR CODE", 24, HudDraw.AMBER)
	host.theme_type_variation = &"Title"
	box.add_child(host)
	if not _saved.is_empty():
		_entry(box, "HOST MY SAVED RUN", _host.bind(true))
		box.add_child(_label(RunState.describe(_saved), 16, HudDraw.MUTED))
	_entry(box, "HOST A NEW GAME", _host.bind(false))
	_entry(box, "RELAY HOST  (playit.gg)", show_page.bind("relay"))
	_gap(box, 8)
	_entry(box, "BACK", show_page.bind("main"))


## For routers and providers nothing else gets through: a relay stands in the internet and passes everything on.
func _build_relay() -> void:
	var box := _add_page("relay", "RELAY HOST")
	for step: String in ["1.  Get the free program from playit.gg and start it. Leave it open while you play.",
			"2.  On their website add a tunnel: Custom UDP, local address 127.0.0.1, local port %d." % JoinCode.FIRST_PORT,
			"3.  Copy the address it gives you in here, with the number after the colon.",
			"4.  Host. INVITE FRIENDS then shows a relay code. Your friends need nothing but the game and that code."]:
		var line := _label(step, 17)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 620
		box.add_child(line)
	_gap(box, 6)
	_relay = _field(box, "some-name.at.ply.gg:12345", 80)
	_relay.custom_minimum_size.x = 620
	_relay.add_theme_font_size_override("font_size", 24)
	_relay.text = Settings.get_value("relay_address")
	_relay_word = _label("", 16, HudDraw.MUTED)
	_relay_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relay_word.custom_minimum_size = Vector2(620, 44)
	box.add_child(_relay_word)
	if not _saved.is_empty():
		_entry(box, "RELAY HOST MY SAVED RUN", _host_relay.bind(true))
	_entry(box, "RELAY HOST A NEW GAME", _host_relay.bind(false))
	_gap(box, 8)
	_entry(box, "BACK", show_page.bind("friends"))


func _field(box: Control, hint: String, most: int) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.max_length = most
	f.custom_minimum_size = Vector2(WIDTH, 44)
	f.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	f.select_all_on_focus = true
	box.add_child(f)
	return f


func _build_confirm() -> void:
	var box := _add_page("confirm", "START OVER?")
	box.add_child(_label("Your current run will be gone:", 18))
	if not _saved.is_empty():
		box.add_child(_label(RunState.describe(_saved), 18, HudDraw.AMBER))
	_gap(box, 14)
	_entry(box, "KEEP IT", show_page.bind("main"))
	_entry(box, "START OVER", _start_over)


func _build_records() -> void:
	var box := _add_page("records", "RECORDS")
	var v := Records.values
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var best := "%d%s" % [v.best_night, "  (%s)" % v.best_character if v.best_character != "" else ""] if v.best_night > 0 else "-"
	for row: Array in [["Most nights survived", best], ["Made it out", "%d of %d runs" % [v.escapes, v.runs]],
			["Quickest way out", Records.duration(v.fastest_escape) if v.fastest_escape > 0.0 else "-"],
			["Zombies killed", str(v.kills)], ["Headshots", "%d%s" % [v.headshots, "  (%d%%)" % (100 * v.headshots / v.kills) if v.kills > 0 else ""]],
			["Quiet kills", str(v.quiet)], ["Longest unseen", str(v.best_unseen)], ["Small goals done", str(v.goals)],
			["Things built", str(v.built)], ["Deaths", str(v.deaths)], ["Time in town", Records.duration(v.seconds)]]:
		var name_label := _label(row[0], 18, HudDraw.MUTED)
		name_label.custom_minimum_size.x = 230
		grid.add_child(name_label)
		grid.add_child(_label(row[1], 18))
	_gap(box, 14)
	_entry(box, "BACK", show_page.bind("main"))


func _build_settings() -> void:
	var box := _add_page("settings", "")
	var panel := SettingsPanel.new()
	panel.can_measure = true
	panel.custom_minimum_size.x = 740
	panel.back_pressed.connect(show_page.bind("main"))
	box.add_child(panel)


func _build_credits() -> void:
	var box := _add_page("credits", "CREDITS")
	_credits = RichTextLabel.new()
	_credits.custom_minimum_size = Vector2(760, 520)
	_credits.add_theme_font_size_override("normal_font_size", 17)
	_credits.add_theme_color_override("default_color", HudDraw.BONE)
	_credits.focus_mode = Control.FOCUS_NONE
	box.add_child(_credits)
	_gap(box, 14)
	_entry(box, "BACK", show_page.bind("main"))


## The licenses are long, so they are only laid out once somebody wants to read them.
func _show_credits() -> void:
	if _credits.text == "":
		_credits.text = CreditsText.full()
	_credits.scroll_to_line(0)
	show_page("credits")


## A column on the left. Without a title of its own it carries the name of the game.
func _add_page(id: String, title: String) -> VBoxContainer:
	var center := VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_left = LEFT
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 8)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	_pages[id] = center
	if id == "main":
		var name_label := _label("AFFY AI SLOP", 104, HudDraw.BONE)
		name_label.theme_type_variation = &"Title"
		center.add_child(name_label)
		center.add_child(_label("Be quiet. Stay together. Get over the wall.", 20, HudDraw.MUTED))
		_gap(center, 34)
	elif title != "":
		var head := _label(title, 44, HudDraw.AMBER)
		head.theme_type_variation = &"Title"
		center.add_child(head)
		_gap(center, 12)
	return center


func _entry(box: Control, text: String, action: Callable) -> void:
	var e := MenuEntry.new(text)
	e.custom_minimum_size.x = WIDTH
	e.pressed.connect(action)
	box.add_child(e)


func _label(text: String, size: int, color := HudDraw.BONE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _gap(box: Control, height: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = height
	box.add_child(c)


func _loop(stream: AudioStream, bus: StringName, volume: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = -50.0
	p.add_to_group(&"long_sound")
	add_child(p)
	p.play()
	create_tween().tween_property(p, "volume_db", volume, 2.5)
