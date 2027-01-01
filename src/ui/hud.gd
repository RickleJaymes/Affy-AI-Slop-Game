## Everything on the screen while playing. Health is always there; the rest comes when it matters and goes again.
class_name Hud
extends CanvasLayer

var world: World
var root := Control.new()
var draw := HudDraw.new()
var map := MapView.new()
var panel: Control                       ## the open note, notebook, mirror, result or ending
var panel_kind := ""
var _talk_box: PanelContainer
var _talk_name: Label
var _talk_text: Label
var _talk_face: TextureRect
var _talk_mark: Label
var _lines: Array = []
var _line: Array = []
var _shown := 0.0
var _left := 0.0
var _notes: VBoxContainer
var _title: Label
var _sub: Label
var _big := 0.0
var _black: ColorRect
var _black_to := 0.0
var _fps: Label
var _hints: Array = []
var _hint_time := 0.0
var _hint: Label
var _tip: PanelContainer                 ## how something works, the first time it happens
var _tip_text: Label
var _tip_time := 0.0
var _then := Callable()                  ## once the talking is over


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
	map.world = world
	map.visible = false
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(map)
	map.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	map.set_anchor_and_offset(SIDE_LEFT, 1.0, -600)
	map.set_anchor_and_offset(SIDE_RIGHT, 1.0, -30)
	map.set_anchor_and_offset(SIDE_TOP, 0.5, -370)
	map.set_anchor_and_offset(SIDE_BOTTOM, 0.5, 305)
	_black = ColorRect.new()
	_black.color = Color(0.02, 0.01, 0.015, 1.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	Ui.full(_black)
	_build_talk()
	_notes = Ui.rows(4)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_notes)
	_notes.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_notes.position = Vector2(34, 30)
	_title = Ui.shadow(Ui.label("", 64, Ui.BONE, "title"))
	_sub = Ui.shadow(Ui.label("", 22, Ui.AMBER, "bold"))
	for l: Array in [[_title, 0.2], [_sub, 0.29]]:
		l[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l[0].modulate.a = 0.0
		root.add_child(l[0])
		l[0].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		l[0].anchor_top = l[1]
		l[0].anchor_bottom = l[1]
	_hint = Ui.shadow(Ui.label("", 20, Ui.BONE, "bold"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.anchor_top = 0.09
	_hint.anchor_bottom = 0.09
	_hint.modulate.a = 0.0
	_tip = Ui.panel(Color(Ui.INK, 0.92), 16, Ui.AMBER, SIDE_LEFT)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_text = Ui.label("", 22, Ui.BONE, "bold")
	_tip.add_child(_tip_text)
	root.add_child(_tip)
	_tip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip.offset_top = 22
	_tip.modulate.a = 0.0
	_fps = Ui.shadow(Ui.label("", 16, Ui.DIM, "bold"))
	root.add_child(_fps)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.position += Vector2(-90, 12)
	for who: String in Data.ORDER.map(func(id: StringName) -> String: return String(id)) + ["gob", "dukes"]:
		Ui.face(self, who)


func start() -> void:
	_black.color.a = 1.0
	_black_to = 0.0
	var look: Dictionary = Looks.ALL[world.zone]
	if world.zone != Game.YARD:
		big(look.name, "Bonus goal: " + Data.dares(world.zone)[world.st.dare][0] if world.heat > 0 else look.sub, 5.5)
	else:
		big(look.name, "%d of 5 clocks found" % Game.run.hours.count(true), 4.0)
	if Settings.get_value("show_hints"):
		var k := func(a: String) -> String: return Controls.key_name(a)
		if world.zone == Game.YARD and not Game.told("back0"):
			_hints = ["%s %s %s %s: move     %s: sprint" % [k.call("move_forward"), k.call("move_left"), k.call("move_back"), k.call("move_right"), k.call("sprint")], "%s: talk and use things" % k.call("interact"), "Go through the first gate: THE ROWS"]
		elif world.zone == 0 and Game.run.clears[0] == 0:
			_hints = ["Solve 3 puzzles to open the vault", "Clues are in the dead ends.   %s: map   %s: notebook" % [k.call("map"), k.call("notebook")], "%s: light hit     Hold %s: heavy hit" % [k.call("attack"), k.call("attack")], "%s: shove     %s: roll out of the way" % [k.call("shove"), k.call("dodge")],
				"%s: crouch. Zombies can't hear you" % k.call("crouch"), "Sneak up from behind, then %s: stealth kill" % k.call("interact"), "%s: throw a bottle. Zombies go look at it" % k.call("throw"), "%s: bandage" % k.call("heal"), "%s: %s" % [k.call("ability"), Data.CAST[Game.character].ability], "When you hear the horn, walls are about to move"]
		elif world.zone == 1 and Game.run.clears[1] == 0:
			_hints = ["Metal floors are loud. Walk around them, or crouch (%s)" % k.call("crouch"), "Sealed containers: crouch to listen before you open them", "Zombies can't see into steam. They can't hear while the train passes"]
		elif world.zone == 2 and Game.run.clears[2] == 0:
			_hints = ["Some mannequins are zombies. They move when you look away", "Real mannequins stand on a round plate. No plate? Zombie", "Dead cashiers sell things. Don't hit them and they won't hit you"]
	_hint_time = 8.0


func _build_talk() -> void:
	_talk_box = Ui.panel(Color(Ui.INK, 0.9), 14, Ui.AMBER, SIDE_LEFT)
	_talk_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_talk_box)
	_talk_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_talk_box.set_anchor_and_offset(SIDE_LEFT, 0.5, -390)
	_talk_box.set_anchor_and_offset(SIDE_RIGHT, 0.5, 390)
	_talk_box.set_anchor_and_offset(SIDE_TOP, 1.0, -190)
	_talk_box.set_anchor_and_offset(SIDE_BOTTOM, 1.0, -54)
	_talk_box.visible = false
	var h := Ui.cols(18)
	_talk_box.add_child(h)
	var frame := Ui.panel(Color(0.22, 0.2, 0.24), 0)
	frame.custom_minimum_size = Vector2(108, 108)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_talk_face = TextureRect.new()
	_talk_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_talk_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(_talk_face)
	_talk_mark = Ui.label("", 60, Ui.DIM, "title")
	_talk_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_talk_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.add_child(_talk_mark)
	h.add_child(frame)
	var v := Ui.rows(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_talk_name = Ui.label("", 20, Ui.AMBER, "bold")
	v.add_child(_talk_name)
	_talk_text = Ui.label("", 23)
	_talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_talk_text)

# --- Text boxes ------------------------------------------------------------------------------------------------------------------------

## Adds lines to what is being said; `now` drops what was still to come.
func talk(lines: Array, now := false) -> void:
	if now:
		_lines.clear()
		_line = []
	_lines.append_array(lines)
	if _lines.size() > 14:
		_lines = _lines.slice(-14)


func speaking() -> String:
	return _line[0] if not _line.is_empty() and _shown < (_line[1] as String).length() else ""


func _next_line() -> void:
	if _lines.is_empty():
		_line = []
		_talk_box.visible = false
		if _then.is_valid():
			var t := _then
			_then = Callable()
			t.call()
		return
	_line = _lines.pop_front()
	var who: String = _line[0]
	_shown = 0.0
	_left = 1.6 + (_line[1] as String).length() * 0.034
	_talk_name.text = Lines.NAMES[who]
	_talk_name.add_theme_color_override("font_color", Ui.color_of(who))
	(_talk_box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Ui.color_of(who)
	_talk_text.text = _line[1]
	_talk_text.add_theme_font_override("font", Ui.font("hand" if who == "scrappy" else "text"))
	_talk_text.visible_characters = 0
	_talk_face.texture = Ui.face(self, who)
	_talk_mark.text = {"blank": "?", "scrappy": "S."}.get(who, "")
	_talk_box.visible = true


func _talking(delta: float) -> void:
	if _line.is_empty():
		if not _lines.is_empty() and _black.color.a < 0.5 and panel_kind in ["", "ending"]:
			_next_line()
		return
	_talk_box.visible = panel_kind == ""
	var all: int = (_line[1] as String).length()
	if _shown < all:
		_shown += delta * 46.0 * float(Settings.get_value("text_speed"))
		_talk_text.visible_characters = int(_shown)
	else:
		_talk_text.visible_characters = -1
		_left -= delta * float(Settings.get_value("text_speed"))
		if _left <= 0.0:
			_next_line()


func skip() -> void:
	if _line.is_empty():
		return
	if _shown < (_line[1] as String).length():
		_shown = 9999.0
	else:
		_next_line()

# --- Short words ----------------------------------------------------------------------------------------------------------------------------

func note(text: String) -> void:
	for c in _notes.get_children():
		if (c as Label).text == text:
			c.set_meta("t", 0.0)
			return
	var l := Ui.shadow(Ui.label(text, 21, Ui.BONE, "bold"))
	l.set_meta("t", 0.0)
	_notes.add_child(l)
	if _notes.get_child_count() > 5:
		_notes.get_child(0).queue_free()


func tip(text: String) -> void:
	_tip_text.text = text
	_tip.reset_size()
	_tip_time = 6.0


func tipping() -> bool:
	return _tip_time > 0.0


func gain(kind: String, n: int) -> void:
	if kind == "scrap":
		draw.gained(n)
	else:
		note("+%d %s" % [n, {"bandage": "bandage", "bottle": "bottle", "ammo": "rounds"}[kind]])
	draw.items_time = 4.0


func big(title: String, sub := "", time := 4.0) -> void:
	_title.text = title.to_upper()
	_sub.text = sub
	_big = time


func kill() -> void:
	draw.kill = 1.0


func hurt(from: Vector3) -> void:
	draw.red = 1.0
	draw.hurt_from = from


func point(peer: int, at: Vector3) -> void:
	draw.points[peer] = [at, 7.0]


func look_twice(at: Vector3, reach: float, time: float) -> void:
	draw.twice = time
	draw.twice_at = at
	draw.twice_reach = reach
	for d: Dead in world.horde.all.values():
		if d.position.distance_to(at) < reach:
			world.horde.reveal(d.id, time)


func black(on: bool) -> void:
	_black_to = 1.0 if on else 0.0

# --- Panels ------------------------------------------------------------------------------------------------------------------------------------

func _open(kind: String, wide: float, color := Color(Ui.INK, 0.96), pad := 34) -> VBoxContainer:
	close(false)
	panel_kind = kind
	var c := CenterContainer.new()
	root.add_child(c)
	Ui.full(c)
	var p := Ui.panel(color, pad)
	p.custom_minimum_size.x = wide
	c.add_child(p)
	var v := Ui.rows(8)
	p.add_child(v)
	panel = c
	c.modulate.a = 0.0
	create_tween().tween_property(c, "modulate:a", 1.0, 0.14)
	_busy()
	return v


func close(ask := true) -> void:
	if ask and panel_kind in ["results", "ending", "choice"]:
		return
	if panel:
		panel.queue_free()
	panel = null
	panel_kind = ""
	_busy()


func _busy() -> void:
	if Game.main:
		Game.main.call("mind_mouse")
	elif world.player:
		world.player.busy = panel_kind != ""


func _para(v: Control, text: String, size := 22, color := Ui.BONE, kind := "text", wide := 0.0) -> Label:
	var l := Ui.label(text, size, color, kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if wide > 0.0:
		l.custom_minimum_size.x = wide
	v.add_child(l)
	return l


func read(n: Dictionary) -> void:
	var v := _open("note", 620, Ui.PAPER, 44)
	Sound.ui("note", -6.0)
	_para(v, n.title, 27, Color(0.3, 0.16, 0.1), "title")
	v.add_child(Ui.gap(6))
	_para(v, n.text, 26, Color(0.17, 0.13, 0.12), "text", 530)
	v.add_child(Ui.gap(14))
	_para(v, "Clue for: %s     Saved in your notebook (%s)     %s: close" % [world.plan.riddles[n.puzzle].title, Controls.key_name("notebook"), Controls.key_name("interact")], 16, Color(0.42, 0.34, 0.27))


## Something that isn't a clue.
func read_page(title: String, text: String) -> void:
	var v := _open("note", 600, Ui.PAPER.darkened(0.07), 44)
	Sound.ui("note", -6.0)
	_para(v, title, 23, Color(0.3, 0.16, 0.1), "title", 510)
	v.add_child(Ui.gap(6))
	_para(v, text, 24, Color(0.17, 0.13, 0.12), "text", 510)
	v.add_child(Ui.gap(14))
	_para(v, "Story page. Saved in your notebook (%s)     %s: close" % [Controls.key_name("notebook"), Controls.key_name("interact")], 16, Color(0.42, 0.34, 0.27))


## Everything found so far, by set. What's missing is only counted.
func found() -> void:
	var v := _open("notebook", 1060)
	var head := Ui.cols(20)
	v.add_child(head)
	head.add_child(Ui.label("STORY PAGES", 38, Ui.BONE, "title"))
	var lore: Array = Game.run.get("lore", [])
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(990, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var all := Ui.rows(10)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(all)
	for set_: String in Lore.SETS:
		var ids := Lore.of(set_)
		var have := ids.filter(func(k: String) -> bool: return k in lore)
		all.add_child(Ui.label("%s   %d of %d%s" % [Lore.SETS[set_], have.size(), ids.size(), "   " + Lore.REWARD[set_] if have.size() == ids.size() else ""], 21, Ui.GREEN if have.size() == ids.size() else Ui.AMBER, "bold"))
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 12)
		all.add_child(g)
		for id: String in have:
			var p := Ui.panel(Ui.PAPER, 10)
			g.add_child(p)
			var pv := Ui.rows(2)
			p.add_child(pv)
			_para(pv, Lore.PAGES[id][0], 15, Color(0.35, 0.18, 0.1), "bold", 296)
			_para(pv, Lore.PAGES[id][1], 15, Color(0.17, 0.13, 0.12), "text", 296)
	v.add_child(Ui.button("Back", notebook, 20))


func _found_button(v: Control) -> void:
	var lore: Array = Game.run.get("lore", [])
	if not lore.is_empty():
		v.add_child(Ui.button("Story pages: %d of %d" % [lore.size(), Lore.PAGES.size()], found, 18))


func notebook() -> void:
	if world.zone == Game.YARD:
		_yard_book()
		return
	var v := _open("notebook", 1060)
	var head := Ui.cols(20)
	v.add_child(head)
	head.add_child(Ui.label(Looks.ALL[world.zone].name, 38, Ui.BONE, "title"))
	var sub := Ui.label("%s     Bonus goal: %s" % [Ui.clock(world.st.clock), Data.dares(world.zone)[world.st.dare][0]], 18, Ui.DIM)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(sub)
	var goal: String = world.objective().text
	v.add_child(Ui.label(goal, 21, Ui.AMBER, "bold"))
	v.add_child(Ui.gap(4))
	var h := Ui.cols(16)
	v.add_child(h)
	for i in 3:
		var r: Dictionary = world.plan.riddles[i]
		var p := Ui.panel(Color(1, 1, 1, 0.05), 16)
		p.custom_minimum_size = Vector2(320, 380)
		h.add_child(p)
		var c := Ui.rows(6)
		p.add_child(c)
		var found := _found(i)
		var known: bool = world.st.cells.has(world.plan.cell_at(world.plan.room_middle(world.plan.room("puzzle", i)))) or not found.is_empty()
		_para(c, "%d. %s" % [i + 1, r.title if known else "Not found yet"], 22, Ui.GREEN if world.st.solved[i] else Ui.BONE, "bold", 288)
		_para(c, "Solved" if world.st.solved[i] else Riddles.TASKS[r.kind] + ".\nClues: %d of %d" % [found.size(), r.notes.size()] if known else "", 16, Ui.DIM)
		for n: Dictionary in found:
			var page := Ui.panel(Ui.PAPER, 10)
			var pv := Ui.rows(2)
			page.add_child(pv)
			_para(pv, n.title, 15, Color(0.35, 0.18, 0.1), "bold", 264)
			_para(pv, n.text, 17, Color(0.17, 0.13, 0.12), "text", 264)
			c.add_child(page)
	v.add_child(Ui.gap(2))
	var it := world.player.items
	v.add_child(Ui.label("Scrap %d (+%d at home)     Bandages %d     Bottles %d%s     Boxes opened %d     Scrappy's chalk %d of 5" % [world.player.pocket, Game.run.scrap, it.bandage, it.bottle, "    Rounds %d+%d" % [world.player.loaded, it.ammo] if world.player.has_gun else "", world.st.count.boxes, world.marks_here()], 17, Ui.DIM))
	_found_button(v)


func _found(i: int) -> Array:
	var out := []
	for k in world.plan.notes.size():
		if world.st.read.has(k) and world.plan.notes[k].puzzle == i:
			out.append(world.plan.notes[k])
	return out


func _yard_book() -> void:
	var v := _open("notebook", 860)
	v.add_child(Ui.label("PROGRESS", 38, Ui.BONE, "title"))
	for z in 5:
		var h := Ui.cols(14)
		v.add_child(h)
		var home: bool = Game.run.hours[z]
		var n := Ui.label(Data.ZONES[z], 22, Ui.BONE if z <= Game.reached() else Ui.DIM, "bold")
		n.custom_minimum_size.x = 190
		h.add_child(n)
		var m: int = Game.run.medals[z]
		var s := "Clock found     Best time %s (goal %s)     Cleared %d times" % [Ui.clock(Game.run.best[z]), Ui.clock(Data.PAR[z]), Game.run.clears[z]] if home else "Clock not found yet" if z <= Game.reached() else "Locked"
		var l := Ui.label(s, 18, Ui.DIM)
		l.custom_minimum_size.x = 420
		h.add_child(l)
		h.add_child(Ui.label(("FAST  " if m & 1 else "") + ("NO DEATHS  " if m & 2 else "") + ("CHALK" if m & 4 else ""), 17, Ui.AMBER, "bold"))
	v.add_child(Ui.gap(6))
	_para(v, "Scrap: %d     Skill points: %d (%d left for %s)     Scrappy's chalk: %d of 25     Kills: %d" % [Game.run.scrap, Game.run.nerve, Game.nerve_left(Game.character), Data.CAST[Game.character].name, Game.run.marks.size(), Game.run.kills], 18, Ui.BONE)
	_para(v, "Scrap: build things in the Yard. Skill points: spend them at the mirror by the trailer. Medals: be fast, don't die, find all 5 chalk messages.", 16, Ui.DIM, "text", 780)
	_found_button(v)

# --- The mirror: who one is, and what they have learned -----------------------------------------------------------------------------------------------

func open_mirror() -> void:
	var v := _open("mirror", 1120)
	var top := Ui.cols(12)
	v.add_child(top)
	var title := Ui.label("CHARACTER AND SKILLS", 34, Ui.BONE, "title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Ui.button("Done", close, 22))
	var h := GridContainer.new()
	h.columns = 4
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 10)
	v.add_child(h)
	for id: StringName in Data.ORDER:
		h.add_child(card(self, id, id == Game.character, func() -> void:
			world.become(id)
			open_mirror(), 335))
	v.add_child(Ui.gap(6))
	var left := Game.nerve_left(Game.character)
	v.add_child(Ui.label("SKILL POINTS: %d" % left, 24, Ui.AMBER, "bold"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	v.add_child(g)
	for t: String in Data.COMMON + Data.OWN[Game.character]:
		var d: Array = Data.TRAITS[t]
		var has := Game.has_trait(t)
		var b := Ui.button("%s   %s   %s" % [d[0], d[1], "OWNED" if has else "%d point%s" % [d[2], "" if d[2] == 1 else "s"]], func() -> void: Net.ask("learn", [Game.character, t]), 16)
		b.custom_minimum_size.x = 530
		b.disabled = has or left < d[2]
		if has:
			b.add_theme_color_override("font_disabled_color", Ui.GREEN)
		g.add_child(b)
	var hats := Data.HATS.keys().filter(func(k: String) -> bool: return Lore.has_all(Data.HATS[k][1], Game.run.get("lore", [])))
	if not hats.is_empty():
		var row := Ui.cols(12)
		v.add_child(row)
		row.add_child(Ui.label("HAT:", 20, Ui.AMBER, "bold"))
		var on: String = Game.run.get("wear", {}).get(Game.character, "")
		for k: String in [""] + hats:
			var b := Ui.button("No hat" if k == "" else Data.HATS[k][0], func() -> void:
				Net.ask("wear", [Game.character, k])
				open_mirror.call_deferred(), 17)
			b.disabled = k == on
			row.add_child(b)


static func card(into: Node, id: StringName, chosen: bool, act: Callable, wide := 240) -> Control:
	var c: Dictionary = Data.CAST[id]
	var p := Ui.panel(Ui.INK.lerp(c.color, 0.2 if chosen else 0.04), 12, c.color if chosen else Color(1, 1, 1, 0.1))
	p.custom_minimum_size.x = wide
	var v := Ui.rows(4)
	p.add_child(v)
	var h := Ui.cols(8)
	v.add_child(h)
	var f := TextureRect.new()
	f.texture = Ui.face(into, String(id))
	f.custom_minimum_size = Vector2(84, 84)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(f)
	var side := Ui.rows(2)
	h.add_child(side)
	var b := Ui.button(c.name, act, 22)
	b.add_theme_color_override("font_color", c.color)
	b.custom_minimum_size.x = wide - 118
	side.add_child(b)
	var tag := Ui.label(c.tag, 13, Ui.DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size.x = wide - 118
	side.add_child(tag)
	for l: Array in [[c.passive + ": " + c.passive_text, 14, Ui.BONE], [c.get("passive2", "") + ": " + c.get("passive2_text", ""), 14, Ui.BONE], ["%s: %s" % [c.ability, c.ability_text], 14, Ui.AMBER]]:
		if l[0] == ": ":
			continue
		var t := Ui.label(l[0], l[1], l[2])
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = wide - 26
		v.add_child(t)
	return p

# --- The end of a zone, and of it all ---------------------------------------------------------------------------------------------------------------------

func results(r: Dictionary) -> void:
	var v := _open("results", 640)
	map.visible = false
	v.add_child(Ui.label("YOU GOT THE CLOCK", 46, Ui.AMBER, "title"))
	v.add_child(Ui.label("%s     Time: %s     Kills: %d     Deaths: %d" % [Data.ZONES[r.zone], Ui.clock(r.time), r.kills, r.deaths], 20, Ui.DIM))
	v.add_child(Ui.gap(8))
	for m: Array in [["FAST", "Finish within %s" % Ui.clock(Data.PAR[r.zone]), r.fast], ["NO DEATHS", "Nobody died", r.clean], ["CHALK", "Find all 5 chalk messages", r.marks], ["BONUS", Data.dares(world.zone)[world.st.dare][0], r.dare]]:
		var h := Ui.cols(16)
		var a := Ui.label(m[0], 22, Ui.AMBER if m[2] else Color(Ui.DIM, 0.4), "bold")
		a.custom_minimum_size.x = 140
		h.add_child(a)
		h.add_child(Ui.label(m[1], 20, Ui.BONE if m[2] else Color(Ui.DIM, 0.5)))
		v.add_child(h)
	v.add_child(Ui.gap(8))
	v.add_child(Ui.label("+%d scrap     +%d skill points" % [r.scrap, r.nerve], 28, Ui.GREEN, "bold"))
	v.add_child(Ui.gap(8))
	if Net.guest:
		v.add_child(Ui.label("Waiting for the host.", 18, Ui.DIM))
	else:
		if r.get("to", Game.YARD) != Game.YARD:
			v.add_child(Ui.button("Go to %s" % Data.ZONES[r.to], func() -> void: Game.travel(r.to)))
		var b := Ui.button("Back to the Yard", func() -> void: Game.travel(Game.YARD))
		v.add_child(b)
		b.grab_focus()


func finale() -> void:
	talk(Lines.FINALE, true)
	_then = func() -> void:
		if Net.guest:
			note("The host picks what happens to the sack.")
			return
		if Game.run.ending != "":
			return
		var v := _open("choice", 620)
		v.add_child(Ui.label("THE SACK", 40, Ui.AMBER, "title"))
		for c: Array in Lines.CHOICES:
			v.add_child(Ui.button(c[1], func() -> void: Net.ask("ending", [c[0]])))


func show_ending(id: String) -> void:
	_lines.clear()
	_line = []
	_then = Callable()
	_talk_box.visible = false
	var v := _open("ending", 760)
	Sound.ui("dawn_breaks", 0.0)
	var e: Array = Lines.ENDINGS[id]
	v.add_child(Ui.label(e[0], 46, Ui.AMBER, "title"))
	_para(v, e[1], 23, Ui.BONE, "text", 690)
	v.add_child(Ui.gap(10))
	_para(v, "You can keep playing. The mazes change every time and get harder.", 17, Ui.DIM, "text", 690)
	v.add_child(Ui.button("Back to the Yard", func() -> void:
		close(false)
		if world.yard:
			world.yard.refresh()))

# --- Every frame --------------------------------------------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("notebook"):
		if panel_kind in ["notebook", "note"]:
			close()
		elif panel_kind == "" and world.player.state == Player.UP:
			notebook()
	elif event.is_action_pressed("map") and world.plan:
		map.visible = not map.visible
		Sound.ui("note", -14.0)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ENTER:
		skip()
	elif event.is_action_pressed("interact") and panel_kind in ["note", "notebook"]:
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_black.color.a = move_toward(_black.color.a, _black_to, delta * 1.3)
	_talking(delta)
	_big = maxf(_big - delta, 0.0)
	_title.modulate.a = move_toward(_title.modulate.a, 1.0 if _big > 0.0 and panel_kind == "" else 0.0, delta * 2.0)
	_sub.modulate.a = _title.modulate.a
	for l in _notes.get_children():
		var t: float = l.get_meta("t") + delta
		l.set_meta("t", t)
		(l as Label).modulate.a = clampf(minf(t * 6.0, 5.5 - t), 0.0, 1.0)
		if t > 5.5:
			l.queue_free()
	_tip_time = maxf(_tip_time - delta, 0.0)
	_tip.modulate.a = move_toward(_tip.modulate.a, 1.0 if _tip_time > 0.0 and panel_kind == "" else 0.0, delta * 5.0)
	if not _hints.is_empty() and _tip_time <= 0.0 and draw._puzzle_a <= 0.0 and _line.is_empty() and _big <= 0.0 and panel_kind == "":
		if _hint.text != _hints[0]:
			_hint.text = _hints[0]
			_hint_time = 7.0
		_hint_time -= delta
		_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_time > 0.6 else 0.0, delta * 2.0)
		if _hint_time <= 0.0:
			_hints.pop_front()
	else:
		_hint.modulate.a = move_toward(_hint.modulate.a, 0.0, delta * 3.0)
	_fps.visible = Settings.get_value("show_fps")
	if _fps.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()
	map.modulate.a = 1.0 if panel_kind == "" else 0.0
	draw.visible = not panel_kind in ["results", "ending", "choice"]
