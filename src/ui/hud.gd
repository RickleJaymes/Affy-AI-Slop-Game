## Everything on the screen while playing, and the panels that open in the Yard. Small, at the edges, gone when it isn't needed.
class_name Hud
extends CanvasLayer

var world: World
var root := Control.new()
var draw := HudDraw.new()
var panel: Control
var panel_kind := ""
var _talk: PanelContainer
var _talk_face: TextureRect
var _talk_name: Label
var _talk_text: Label
var _queue: Array = []
var _left := 0.0
var _notes: VBoxContainer
var _title: Label
var _sub: Label
var _big := 0.0
var _fps: Label
var _black: ColorRect
var _hints: Array = []
var _hint_time := 0.0
var pings: Array = []
var director_on := false
var _panels: Panels


func _init() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	add_child(root)
	Ui.full(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.hud = self
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(draw)
	Ui.full(draw)
	_talk = Ui.panel(Color(Ui.INK, 0.82), 9)
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.modulate.a = 0.0
	root.add_child(_talk)
	_talk.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_talk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var h := Ui.cols(12)
	_talk.add_child(h)
	_talk_face = TextureRect.new()
	_talk_face.custom_minimum_size = Vector2(58, 58)
	_talk_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_talk_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	h.add_child(_talk_face)
	var v := Ui.rows(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	_talk_name = Ui.label("", 15, Ui.AMBER, "bold")
	_talk_text = Ui.label("", 19)
	_talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_text.custom_minimum_size.x = 400
	v.add_child(_talk_name)
	v.add_child(_talk_text)
	_notes = Ui.rows(3)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_notes)
	_notes.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notes.offset_right = -34
	_notes.offset_top = 40
	_title = Ui.shadow(Ui.label("", 58, Ui.BONE, "title"))
	_sub = Ui.shadow(Ui.label("", 21, Ui.AMBER, "bold"))
	for l: Array in [[_title, 0.17], [_sub, 0.255]]:
		l[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l[0].modulate.a = 0.0
		root.add_child(l[0])
		l[0].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		l[0].anchor_top = l[1]
		l[0].anchor_bottom = l[1]
	_fps = Ui.shadow(Ui.label("", 15, Ui.DIM, "bold"))
	root.add_child(_fps)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.position += Vector2(-80, 10)
	_black = ColorRect.new()
	_black.color = Color(0.02, 0.01, 0.015, 1.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	Ui.full(_black)
	_panels = Panels.new()
	_panels.hud = self
	for who: StringName in Data.ORDER:
		Ui.face(self, String(who))
	for who: String in ["gob", "old_man"]:
		Ui.face(self, who)


func start() -> void:
	draw.world = world
	banner(String(Data.MAPS[world.map].name).to_upper() if Data.MAPS.has(world.map) else "", Data.MAPS[world.map].sub if Data.MAPS.has(world.map) else "", 4.5)
	if Settings.get_value("show_hints") and Game.profile.get("played", 0) < 2:
		if world.fight():
			_hints = ["Hold [scores]: what you can do, and what your team does for you", "[attack]: shoot     [aim]: aim     [reload]: reload", "[shove]: shove zombies off you     [dodge]: roll out of the way", "[heal]: heal     [gadget]: gadget     [ability]: your ability", "[swap]: switch weapons     [shoulder]: camera over the other shoulder", "[point]: mark what you're looking at for everybody", "Stay together. If something grabs you, only a friend can help"]
		else:
			_hints = ["[interact]: talk and use things", "Go to the board at the fire to start"]


func _process(delta: float) -> void:
	if _black.color.a > 0.0:
		_black.color.a = maxf(_black.color.a - delta * 1.4, 0.0)
	_big -= delta
	var a := clampf(_big, 0.0, 1.0)
	_title.modulate.a = move_toward(_title.modulate.a, a, delta * 2.5)
	_sub.modulate.a = _title.modulate.a
	_title.visible = not draw.scores
	_sub.visible = not draw.scores
	_talk.visible = not draw.scores
	_fps.visible = Settings.get_value("show_fps")
	if _fps.visible:
		_fps.text = "%d" % Engine.get_frames_per_second()
	_speak(delta)
	for n: Control in _notes.get_children():
		var t: float = n.get_meta("t") - delta
		n.set_meta("t", t)
		n.modulate.a = clampf(t * 2.0, 0.0, 1.0)
		if t <= 0.0:
			n.queue_free()
	for i in range(pings.size() - 1, -1, -1):
		pings[i].left -= delta
		if pings[i].left <= 0.0:
			pings.remove_at(i)
	if not _hints.is_empty() and panel_kind == "" and world.player and not world.player.busy:
		_hint_time -= delta
		if _hint_time <= 0.0:
			_hint_time = 7.0
			note(Controls.fill(_hints.pop_front()), false, 6.5)
	draw.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("director"):
		director_on = not director_on
	elif panel_kind == "" and event.is_action_pressed("scores"):
		draw.scores = true
	elif event.is_action_released("scores"):
		draw.scores = false

# --- Words ------------------------------------------------------------------------------------------------------------------------------

func say(who: StringName, text: String) -> void:
	if _queue.size() > 2:
		_queue.pop_front()
	_queue.append([who, text])


## Somebody was asked: the answer comes at once.
func say_now(who: StringName, text: String) -> void:
	_queue.clear()
	_left = 0.0
	say(who, text)


func _speak(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and not _queue.is_empty():
		var l: Array = _queue.pop_front()
		_talk_name.text = Data.CAST[l[0]].name if Data.CAST.has(l[0]) else {"gob": "Gob", "old_man": "This Old Man"}.get(String(l[0]), "")
		_talk_name.add_theme_color_override("font_color", Ui.color_of(String(l[0])))
		_talk_name.add_theme_font_size_override("font_size", Ui.pt(15))
		_talk_text.text = l[1]
		_talk_text.add_theme_font_size_override("font_size", Ui.pt(18))
		_talk_face.texture = Ui.face(self, String(l[0]))
		_left = (1.9 + String(l[1]).length() * 0.052) / float(Settings.get_value("text_speed"))
		_talk.reset_size()
	_talk.offset_left = 30
	_talk.offset_bottom = -draw.team_top() - 12
	_talk.offset_top = _talk.offset_bottom - _talk.get_combined_minimum_size().y
	_talk.modulate.a = move_toward(_talk.modulate.a, 1.0 if _left > 0.25 and panel_kind == "" else 0.0, delta * 6.0)


func note(text: String, loud := false, secs := 3.4) -> void:
	var l := Ui.shadow(Ui.label(text, Ui.pt(19), Ui.bad().lightened(0.25) if loud else Ui.BONE, "bold"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.set_meta("t", secs)
	_notes.add_child(l)
	if _notes.get_child_count() > 5:
		_notes.get_child(0).queue_free()


func banner(title: String, sub: String, secs := 3.6) -> void:
	_title.text = title
	_sub.text = sub
	_big = secs


func gain(n: int, by: int) -> void:
	note("+%d scrap%s" % [n, "" if by == Net.my_id() else "   (%s)" % world.name_of(by)])

# --- Signs ---------------------------------------------------------------------------------------------------------------------------------

func hit(kind: int) -> void:
	draw.hit(kind)
	if Settings.get_value("hit_sound"):
		match kind:
			0: Sound.ui("tick", -23.0, 1.5)
			1: Sound.ui("tick", -16.0, 2.1)
			2, 5: Sound.ui("kill_tick", -8.0, 1.0 if kind == 2 else 1.3)


func hurt(from: Vector3) -> void:
	draw.hurt(from)


func pulse() -> void:
	draw.pulse = 1.0


func reveal(secs: float) -> void:
	draw.reveal = secs


func point(pid: int, at: Vector3, kind: String, what: Variant) -> void:
	for i in range(pings.size() - 1, -1, -1):
		if pings[i].pid == pid:
			pings.remove_at(i)
	var p := {"pid": pid, "at": at, "kind": kind, "text": "", "left": 7.0, "zed": 0}
	if kind == "zed":
		p.zed = what
		var z: Zed = world.horde.all.get(what)
		if z:
			p.text = Zed.KINDS[z.kind].name if z.kind != Zed.COMMON else "Zombie"
			z.highlight(6.0)
	elif kind == "item":
		p.text = str(what)
	pings.append(p)
	Sound.ui("tick", -12.0, 1.4)
	if pid != Net.my_id() and p.text != "":
		note("%s: %s" % [world.name_of(pid), p.text])

# --- Panels ------------------------------------------------------------------------------------------------------------------------------------

func open(kind: String) -> Control:
	close(false)
	panel_kind = kind
	panel = Control.new()
	root.add_child(panel)
	Ui.full(panel)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panels.build(kind, panel)
	_after()
	return panel


func _after() -> void:
	if Game.main:
		Game.main.call("mind_mouse")
	elif world.player:
		world.player.busy = panel_kind != ""


func close(tell := true) -> void:
	if panel == null:
		return
	if panel_kind == "results" and tell:
		return                                    # one has to choose
	panel.queue_free()
	panel = null
	panel_kind = ""
	if tell:
		_after()


func paper(title: String, text: String) -> void:
	_panels.title = title
	_panels.text = text
	open("paper")


func results(won: bool, score: Dictionary, share: float, secs: float, names: Dictionary, xp: int) -> void:
	_panels.result = {"won": won, "score": score, "share": share, "secs": secs, "names": names, "xp": xp}
	await get_tree().create_timer(1.4 if won else 2.0).timeout
	if is_inside_tree():
		open("results")
