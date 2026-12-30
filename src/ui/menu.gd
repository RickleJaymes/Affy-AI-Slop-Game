## Title and pause: the same menu, over the living Yard or over the game.
class_name Menu
extends CanvasLayer

## The Yard as a picture behind the title.
class Backdrop extends World:
	var cam := Camera3D.new()
	var t := 0.0

	func build(_p := {}) -> void:
		zone = Game.YARD
		yard = Yard.new()
		yard.world = self
		add_child(yard)
		yard.build(self)
		for id: StringName in yard.folk:                     # everybody by the fire
			yard.folk[id].node.visible = true
		var spots := {&"rick": [Vector3(1.5, 0, 6.6), 0.35], &"affy": [Vector3(2.6, 0, 6.2), 0.5], &"moist": [Vector3(3.8, 0, 7.2), 0.75], &"bunny": [Vector3(0.5, 0, 5.4), 0.2], &"tdog": [Vector3(2.0, 0, 4.7), 0.3],
				&"old_man": [Vector3(3.5, 0, 5.1), 0.55], &"lapper": [Vector3(4.6, 0, 5.8), 0.75], &"bd": [Vector3(-0.8, 0, 3.4), 0.1], &"gob": [Vector3(5.2, 0, 4.2), 0.7]}
		for id: StringName in spots:
			yard.folk[id].node.position = spots[id][0]
			yard.folk[id].node.rotation.y = spots[id][1] + PI
		cam.fov = 38.0
		cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(cam)
		_process(0.0)
		cam.current = true

	func played() -> Array:
		return []

	func eye() -> Vector3:
		return cam.global_position

	func nearest_person(_at: Vector3) -> Vector3:
		return Vector3(-1.5, 0, 9.5)

	func _process(delta: float) -> void:
		t += delta
		cam.look_at_from_position(Vector3(-2.6 + sin(t * 0.13) * 0.5, 1.5 + sin(t * 0.17) * 0.12, 13.2), Vector3(-0.1 + sin(t * 0.1) * 0.25, 3.0, -4))

var main: Node
var in_game := false
var page := ""
var root := Control.new()
var _box: VBoxContainer
var _side: VBoxContainer
var _shade: TextureRect
var _word: Label
var _code: LineEdit
var _relay: LineEdit
var _name: LineEdit
var _lan: VBoxContainer
var _games := {}
var _host_with: Variant = null           ## null: alone; {} or a relay: with friends
var _listening := ""                     ## the action waiting for its new key


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(root)
	Ui.full(root)
	_shade = TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.03, 0.025, 0.04, 0.94), Color(0.03, 0.025, 0.04, 0.7), Color(0.03, 0.025, 0.04, 0.0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.85])
	_shade.texture = g
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(_shade)
	Ui.full(_shade)
	var h := Ui.cols(60)
	root.add_child(h)
	Ui.full(h)
	h.offset_left = 90
	h.offset_right = -60
	h.offset_top = 60
	h.offset_bottom = -40
	_box = Ui.rows(4)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.custom_minimum_size.x = 640
	h.add_child(_box)
	_side = Ui.rows(8)
	_side.alignment = BoxContainer.ALIGNMENT_CENTER
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_side)
	Net.changed.connect(func() -> void:
		if root.visible and page == "invite":
			show_page("invite"))
	Net.join_failed.connect(_say.bind(true))
	Net.joined.connect(_say.bind("In. Building the place...", false))
	Net.lan_found.connect(_on_lan)


func open(p_in_game: bool, first := "main") -> void:
	in_game = p_in_game
	root.visible = true
	_shade.modulate.a = 0.85 if in_game else 1.0
	show_page(first)


func shut() -> void:
	root.visible = false
	page = ""
	Net.look_around(false)


func is_open() -> bool:
	return root.visible


## Escape: a page back. False when there is nothing to go back to.
func back() -> bool:
	if page in ["", "main"]:
		return false
	if Net.is_joining():
		Net.leave()
	show_page({"who": "slots", "slots": "friends" if _host_with != null else "main"}.get(page, "main"))
	return true


func show_page(p: String) -> void:
	page = p
	_listening = ""
	for box: Control in [_box, _side]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_word = null
	call("_page_" + p)
	for c in _box.get_children():
		if c is Button and not c.disabled:
			c.grab_focus()
			break


func _head(text: String) -> void:
	_box.add_child(Ui.shadow(Ui.label(text, 52, Ui.BONE, "title")))
	_box.add_child(Ui.gap(12))


func _add(text: String, act: Callable, size := 27) -> Button:
	var b := Ui.button(text, act, size)
	_box.add_child(b)
	return b


func _text(text: String, size := 18, color := Ui.DIM, into: Control = null) -> Label:
	var l := Ui.shadow(Ui.label(text, size, color))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 600
	(into if into else _box).add_child(l)
	return l


func _say(text: String, bad := false) -> void:
	if _word:
		_word.text = text
		_word.add_theme_color_override("font_color", Ui.AMBER if bad else Ui.BONE)

# --- Pages ---------------------------------------------------------------------------------------------------------------------

func _page_main() -> void:
	if in_game:
		_head("PAUSED" if not Net.active else "STILL RUNNING")
		_add("Go on", func() -> void: main.call("resume"))
		_add("Friends", show_page.bind("invite"))
		_add("Settings", show_page.bind("settings"))
		_add("Keys", show_page.bind("keys"))
		if not Net.guest and Game.world and Game.world.zone != Game.YARD:
			_add("Give up and go back to the Yard", func() -> void:
				main.call("resume")
				if Game.world.over:
					return
				Game.world.player.pocket = 0
				Game.run.visit[Game.world.zone] = Game.world.snapshot()
				Game.travel(Game.YARD), 22)
			_text("What is solved and found stays. The scrap in your pockets doesn't.", 15)
		_add("To the title", func() -> void: Game.to_menu())
		return
	var t := Ui.shadow(Ui.label("NO PULSE", 124, Ui.BONE, "title"))
	_box.add_child(t)
	_text("Five mazes. Five stolen hours. Read everything, fight nothing you can walk around.", 20, Ui.AMBER)
	_box.add_child(Ui.gap(22))
	if Net.parting != "":
		_text(Net.parting, 19, Ui.RED)
		Net.parting = ""
	_add("Play", func() -> void:
		_host_with = null
		show_page("slots"), 34)
	_add("Play with friends", show_page.bind("friends"))
	_add("Settings", show_page.bind("settings"))
	_add("Keys", show_page.bind("keys"))
	_add("Quit", Game.quit)
	_box.add_child(Ui.gap(14))
	_text("Version %s" % ProjectSettings.get_setting("application/config/version"), 14)


func _page_slots() -> void:
	_head("WHICH RUN?")
	for i in Game.SLOTS:
		var d := Game.saved(i)
		if d.is_empty():
			_add("%d.  New run" % (i + 1), func() -> void:
				Game.slot = i
				show_page("who"))
		else:
			_add("%d.  %d of 5 hours home   %d clears" % [i + 1, d.hours.count(true), d.clears.reduce(func(a: int, b: int) -> int: return a + b, 0)], _begin.bind(i, d))
			var e := _add("       Erase this one", func() -> void: pass, 15)
			e.pressed.connect(func() -> void:
				if e.has_meta("sure"):
					Game.erase(i)
					show_page("slots")
				else:
					e.set_meta("sure", true)
					e.text = "       Really? Press again and it's gone")
	_word = _text("", 18)
	_box.add_child(Ui.gap(10))
	_add("Back", back, 21)


func _page_who() -> void:
	_head("WHO ARE YOU?")
	_text("You can change at the mirror in the Yard whenever you like.")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	_box.add_child(g)
	for id: StringName in Data.ORDER:
		g.add_child(Hud.card(self, id, id == Game.character, func() -> void:
			Game.set_character(id)
			_begin(Game.slot, {}), 335))
	_add("Back", back, 21)


func _begin(i: int, d: Dictionary) -> void:
	if _host_with != null and not Net.active and not Net.host(_host_with):
		_say("No free network port. Is another copy of the game open?", true)
		return
	Game.start(i, d)


func _page_friends() -> void:
	_head("WITH FRIENDS")
	_text("Your name", 16)
	_name = Ui.field(Data.CAST[Game.character].name, 18)
	_name.text = Settings.get_value("player_name")
	_name.text_changed.connect(func(t: String) -> void: Settings.set_value("player_name", t.strip_edges()))
	_box.add_child(_name)
	_box.add_child(Ui.gap(8))
	_text("Join: type the code your friend sent you", 16)
	var h := Ui.cols()
	_box.add_child(h)
	_code = Ui.field("K7QF-2M9X-4TR", 60)
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	h.add_child(_code)
	h.add_child(Ui.button("Join", _join))
	_lan = Ui.rows(2)
	_box.add_child(_lan)
	_games.clear()
	_word = _text("", 18)
	_box.add_child(Ui.gap(8))
	_text("Host through playit.gg: paste the address of your UDP tunnel", 16)
	_relay = Ui.field("some-name.at.ply.gg:12345", 90, 520)
	_relay.text = Settings.get_value("relay_address")
	_box.add_child(_relay)
	_add("Relay Connect: host a game", _host_relay, 24)
	_add("Host without a relay", func() -> void:
		_host_with = {}
		show_page("slots"), 20)
	_text("The playit.gg tunnel is UDP and points at 127.0.0.1, port %d. Keep the playit program running while you play." % JoinCode.FIRST_PORT, 15)
	_add("Back", back, 21)
	Net.look_around(true)


func _join() -> void:
	_say("Looking for your friend's game...")
	Net.join(_code.text)


func _host_relay() -> void:
	var there := JoinCode.read_relay(_relay.text)
	if there.is_empty():
		_say("That isn't a relay address. playit.gg shows it next to your tunnel, like  some-name.at.ply.gg:12345", true)
		return
	Settings.set_value("relay_address", _relay.text.strip_edges())
	if in_game:
		Net.host(there)
		show_page("invite")
		return
	_host_with = there
	show_page("slots")


func _on_lan(game: Dictionary) -> void:
	if page != "friends" or not is_instance_valid(_lan) or _games.has(game.get("mark")) or Net.is_joining():
		return
	_games[game.get("mark")] = true
	_lan.add_child(Ui.button("In your house: %s's game (%d in it)" % [game.get("host", "?"), int(game.get("players", 1))], func() -> void:
		_say("Knocking...")
		Net.join_lan(game), 20))


func _page_invite() -> void:
	_head("FRIENDS")
	if not Net.active:
		_text("Friends can come into the running game at any time, up to eight of you.")
		_text("Your playit.gg tunnel address (UDP, to 127.0.0.1 port %d)" % JoinCode.FIRST_PORT, 16)
		_relay = Ui.field("some-name.at.ply.gg:12345", 90, 520)
		_relay.text = Settings.get_value("relay_address")
		_box.add_child(_relay)
		_word = _text("", 18)
		_add("Relay Connect: let friends in", _host_relay, 24)
		_add("Let friends in without a relay", func() -> void:
			if not Net.host({}):
				_say("No free network port. Is another copy of the game open?", true)
			else:
				show_page("invite"), 20)
	else:
		if not Net.guest:
			_text(Net.door_text(), 18)
			var c := Ui.field("", 80)
			c.text = Net.code
			c.editable = false
			c.add_theme_font_size_override("font_size", 40)
			_box.add_child(c)
			_add("Copy the code", func() -> void:
				DisplayServer.clipboard_set(Net.code)
				_say("Copied."), 22)
			_word = _text("", 16)
		for id: int in Net.roster:
			var r: Dictionary = Net.roster[id]
			var n := Ui.shadow(Ui.label("%s   (%s)%s" % [Net.name_of(id), Data.CAST[r.character].name, "" if r.in_game else "   on the way"], 21, Net.color_of(id), "bold"))
			_box.add_child(n)
	_box.add_child(Ui.gap(8))
	_add("Back", back, 21)


func _page_settings() -> void:
	_head("SETTINGS")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	_box.add_child(g)
	_pick(g, "Graphics", "quality", [[0.0, "Low"], [1.0, "Medium"], [2.0, "High"], [3.0, "Ultra"]])
	_pick(g, "3D resolution", "render_scale", [[0.5, "50%"], [0.67, "67%"], [0.8, "80%"], [1.0, "100%"]])
	_pick(g, "Full screen", "fullscreen", [[true, "On"], [false, "Off"]])
	_pick(g, "Vertical sync", "wait_for_screen", [[false, "Off"], [true, "On"]])
	_pick(g, "Frame limit", "fps_limit", [[0.0, "None"], [60.0, "60"], [90.0, "90"], [120.0, "120"], [144.0, "144"], [240.0, "240"]])
	_pick(g, "Frame counter", "show_fps", [[false, "Off"], [true, "On"]])
	_slide(g, "Field of view", "camera_fov", 70, 110, 1, "°")
	_slide(g, "Mouse speed", "mouse_sensitivity", 0.05, 1.0, 0.01)
	_slide(g, "Mouse speed, aiming", "aim_sensitivity", 0.2, 1.5, 0.05)
	_pick(g, "Mouse up and down", "invert_y", [[false, "Normal"], [true, "Reversed"]])
	_slide(g, "Camera shake", "camera_shake", 0.0, 1.5, 0.05)
	_pick(g, "Sprint", "toggle_sprint", [[false, "Hold"], [true, "Press once"]])
	_pick(g, "Hints", "show_hints", [[true, "On"], [false, "Off"]])
	_slide(g, "Text speed", "text_speed", 0.5, 2.5, 0.1)
	_slide(g, "Volume", "volume_master", 0.0, 1.0, 0.05)
	_slide(g, "Effects", "volume_effects", 0.0, 1.0, 0.05)
	_slide(g, "Surroundings", "volume_ambience", 0.0, 1.0, 0.05)
	_slide(g, "Truck radio", "volume_music", 0.0, 1.0, 0.05)
	_box.add_child(Ui.gap(8))
	_add("Back", back, 21)


func _cell(g: Control, text: String) -> void:
	var l := Ui.shadow(Ui.label(text, 20))
	l.custom_minimum_size = Vector2(230, 32)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.add_child(l)


func _pick(g: Control, text: String, key: String, options: Array) -> void:
	_cell(g, text)
	var b := Ui.button("", func() -> void: pass, 19)
	var show_it := func() -> void:
		var now: Variant = Settings.get_value(key)
		b.text = str(now)
		for o: Array in options:
			if o[0] == now:
				b.text = o[1]
	b.pressed.connect(func() -> void:
		var i := 0
		for k in options.size():
			if options[k][0] == Settings.get_value(key):
				i = k + 1
		Settings.set_value(key, options[i % options.size()][0])
		show_it.call())
	b.custom_minimum_size.x = 240
	show_it.call()
	g.add_child(b)


func _slide(g: Control, text: String, key: String, from: float, to: float, step: float, unit := "") -> void:
	_cell(g, text)
	var h := Ui.cols(10)
	g.add_child(h)
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = step
	s.value = Settings.get_value(key)
	s.custom_minimum_size = Vector2(220, 32)
	h.add_child(s)
	var l := Ui.label("", 18, Ui.DIM)
	h.add_child(l)
	var show_it := func() -> void: l.text = "%d%s" % [int(s.value), unit] if step >= 1.0 else "%d%%" % roundi(s.value * 100.0)
	show_it.call()
	s.value_changed.connect(func(v: float) -> void:
		Settings.set_value(key, v)
		show_it.call())


const ACTIONS := [["move_forward", "Forward"], ["move_back", "Back"], ["move_left", "Left"], ["move_right", "Right"], ["sprint", "Sprint"], ["crouch", "Sneak"], ["jump", "Jump"], ["dodge", "Roll away"], ["attack", "Strike (hold: heavy), shoot"], ["aim", "Aim the revolver"],
	["shove", "Shove"], ["interact", "Use, talk, quiet kill"], ["ability", "Ability"], ["throw", "Throw a bottle"], ["heal", "Bandage"], ["reload", "Reload"], ["torch", "Light"], ["point", "Point at something"], ["notebook", "Notebook"], ["map", "Map"]]


func _page_keys() -> void:
	_head("KEYS")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 0)
	_box.add_child(g)
	for a: Array in ACTIONS:
		_cell(g, a[1])
		var b := Ui.button(Controls.key_name(a[0]), func() -> void: pass, 19)
		b.custom_minimum_size.x = 150
		b.pressed.connect(func() -> void:
			b.text = "press..."
			_listening = a[0])
		g.add_child(b)
	_word = _text("Click one, then press the new key. Escape: menu. Enter: skip what's being said.", 16)
	_add("Everything as it was", func() -> void:
		Controls.reset()
		show_page("keys"), 20)
	_add("Back", back, 21)


func _input(event: InputEvent) -> void:
	if _listening == "" or not root.visible:
		return
	if event is InputEventMouseButton and not event.pressed or event is InputEventMouseMotion:
		return
	var spec := Controls.spec_of(event)
	if spec == "":
		return
	get_viewport().set_input_as_handled()
	var what := _listening
	_listening = ""
	var other := "" if spec == "key:Escape" else Controls.rebind(what, spec)
	show_page("keys")
	if other != "":
		_say("That key was in use; the two have swapped.")
