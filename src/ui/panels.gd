## What opens in the middle of the screen: loadouts, the board, the mirror, the radio, paper somebody left, and how it went.
class_name Panels
extends RefCounted

var hud: Hud
var title := ""
var text := ""
var result := {}
var extra := {}                      ## what the run won: {"levels", "won", "steps"}
var _body: VBoxContainer
var _edit := 0


func build(kind: String, into: Control) -> void:
	var dark := ColorRect.new()
	dark.color = Color(0.02, 0.015, 0.025, 0.55)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(dark)
	Ui.full(dark)
	var mid := CenterContainer.new()
	into.add_child(mid)
	Ui.full(mid)
	var box := Ui.panel(Color(Ui.INK, 0.95), 30)
	mid.add_child(box)
	_body = Ui.rows(10)
	box.add_child(_body)
	_fill(kind)


func _again(kind: String) -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_fill(kind)


func _fill(kind: String) -> void:
	call("_" + kind)
	_focus.call_deferred()


func _focus() -> void:
	if not is_instance_valid(_body) or not _body.is_inside_tree():
		return
	for b: Button in _body.find_children("*", "Button", true, false):
		if not b.disabled and not b.has_meta("quiet"):
			b.grab_focus()
			return


func _head(t: String, sub := "") -> void:
	_body.add_child(Ui.label(t, 42, Ui.BONE, "title"))
	if sub != "":
		_body.add_child(Ui.label(sub, 18, Ui.DIM))


func _wrap(t: String, wide: float, size := 17, color := Ui.DIM) -> Label:
	var l := Ui.label(t, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	return l


func _close_button(t := "Done") -> void:
	var b := Ui.button(t, func() -> void: hud.close(), 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_body.add_child(b)

# --- Paper ------------------------------------------------------------------------------------------------------------------------------

func _paper() -> void:
	var p := Ui.panel(Ui.PAPER, 34)
	_body.add_child(p)
	var v := Ui.rows(14)
	p.add_child(v)
	v.add_child(Ui.label(title, 30, Color(0.24, 0.16, 0.12), "title"))
	var l := Ui.label(text, Ui.pt(21), Color(0.16, 0.13, 0.13), "hand")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	v.add_child(l)
	_close_button("Put it back")

# --- Loadouts -----------------------------------------------------------------------------------------------------------------------------

func _stats(id: StringName) -> String:
	var g := Arsenal.of(id)
	if Arsenal.MELEE.has(id):
		return "Damage %d    Hits up to %d at once" % [g.damage, g.wide]
	var n := int(g.get("pellets", 1))
	return "Damage %s    %.1f shots a second    %d rounds" % ["%d" % g.damage if n == 1 else "%d x %d" % [n, g.damage], g.rate, g.mag]


func _bench() -> void:
	var who := Game.character
	var all: Array = Game.loadouts(who)
	var now := Game.picked(who)
	_head("LOADOUT", "%s carries this. Three to choose from, each character has their own." % Data.CAST[who].name)
	var tabs := Ui.cols(8)
	_body.add_child(tabs)
	for i in all.size():
		var b := Ui.button(("● " if i == now else "    ") + "Loadout %d" % (i + 1), func() -> void:
			Game.profile.pick[who] = i
			_kit()
			_again("bench"), 22)
		tabs.add_child(b)
	var more := Ui.button("    Better gadgets", func() -> void: hud.open("gadgets"), 22)
	more.set_meta("quiet", true)
	tabs.add_child(more)
	tabs.add_child(_money())
	var l := Arsenal.fix(all[now])
	var row := Ui.cols(20)
	_body.add_child(row)
	for part: Array in [["primary", "Main gun", Arsenal.PRIMARIES], ["secondary", "Sidearm or melee", Arsenal.SECONDARIES], ["medical", "Medical", Arsenal.MEDICAL.keys()], ["gadget", "Gadget", Arsenal.GADGETS.keys()]]:
		var v := Ui.rows(0)
		v.custom_minimum_size = Vector2(212, 0)
		row.add_child(v)
		v.add_child(Ui.label(part[1], 17, Ui.AMBER, "bold"))
		v.add_child(Ui.gap(4))
		for id: StringName in part[2]:
			var on: bool = l[part[0]] == id
			var b := Ui.button(Arsenal.title(id), func() -> void:
				all[now] = l.duplicate()
				all[now][part[0]] = id
				_kit()
				_again("bench"), 19)
			b.add_theme_color_override("font_color", Ui.AMBER if on else Ui.BONE)
			b.set_meta("quiet", true)
			b.mouse_entered.connect(_tell.bind(id))
			b.focus_entered.connect(_tell.bind(id))
			v.add_child(b)
	var v := Ui.rows(0)
	v.custom_minimum_size = Vector2(300, 0)
	row.add_child(v)
	for slot: String in Growth.SLOTS:
		v.add_child(Ui.label(Growth.SLOTS[slot], 17, Ui.AMBER, "bold"))
		for id: StringName in Growth.PARTS:
			var g: Dictionary = Growth.PARTS[id]
			if g.slot != slot:
				continue
			var own: bool = id in Game.profile.parts
			var on: bool = own and l[slot] == id
			var b := Ui.button(("● " if on else "") + g.name + ("" if own else "   %d" % g.price), func() -> void:
				if not own:
					if not Game.buy(id, g.price, "parts"):
						Sound.ui("dry_fire", -14.0)
						return
					Sound.ui("till", -10.0)
				all[now] = l.duplicate()
				all[now][slot] = &"" if on else id
				_kit()
				_again("bench"), 18)
			b.add_theme_color_override("font_color", Ui.AMBER if on else Ui.BONE if own or Game.profile.scrap >= g.price else Ui.DIM)
			b.set_meta("quiet", true)
			b.mouse_entered.connect(_tell_part.bind(id))
			b.focus_entered.connect(_tell_part.bind(id))
			v.add_child(b)
		v.add_child(Ui.gap(5))
	_info = _wrap("", 1220, 19, Ui.BONE)
	_info.custom_minimum_size.y = 56
	_body.add_child(_info)
	_tell(l.primary)
	_close_button()


func _money() -> Label:
	var l := Ui.label("        %d scrap" % Game.profile.scrap, 21, Ui.AMBER, "bold")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _tell_part(id: StringName) -> void:
	if is_instance_valid(_info):
		var g: Dictionary = Growth.PARTS[id]
		_info.text = "%s: %s\n%s" % [g.name, g.text, "Yours. Goes on any main gun, click to put it on or take it off." if id in Game.profile.parts else "%d scrap, once. Goes on any main gun." % g.price]

# --- Bought once, always on ---------------------------------------------------------------------------------------------------------------

func _gadgets() -> void:
	_head("BETTER GADGETS", "Bought once, always on, whoever you play.")
	_shop("bench", "gadgets")


func _clinic() -> void:
	_head("DOC'S CLINIC", "\"I've only ever treated cows. Lie down and moo.\"")
	_shop("doc", "clinic")


func _works() -> void:
	_head("FIX UP THE YARD", "Affy builds it, you pay for it. Everybody here gets to look at it.")
	_shop("yard", "works")


func _shop(where: String, again: String) -> void:
	_body.add_child(_money())
	_body.add_child(Ui.gap(2))
	for id: StringName in Growth.GEAR:
		var g: Dictionary = Growth.GEAR[id]
		if g.where != where:
			continue
		var own: bool = id in Game.profile.gear
		var h := Ui.cols(20)
		_body.add_child(h)
		var b := Ui.button(("● " if own else "") + g.name, func() -> void:
			if Game.buy(id, g.price, "gear"):
				Sound.ui("till", -10.0)
				_refresh()
				_again(again), 22)
		b.custom_minimum_size.x = 270
		b.disabled = own or Game.profile.scrap < g.price
		if own:
			b.add_theme_color_override("font_disabled_color", Ui.AMBER)
		h.add_child(b)
		var p := Ui.label("yours" if own else "%d scrap" % g.price, 18, Ui.DIM if own or Game.profile.scrap < g.price else Ui.AMBER)
		p.custom_minimum_size.x = 100
		p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(p)
		var l := _wrap(g.text, 560, 18, Ui.BONE)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
	_body.add_child(Ui.gap(6))
	_close_button()


## The one in the Yard has it from now on.
func _refresh() -> void:
	var p := hud.world.player
	if p:
		p.traits = Game.traits(p.id)
		if not hud.world.fight():
			p.outfit(Game.loadout(p.id))
			hud.world.level.people_changed()

# --- Perks ------------------------------------------------------------------------------------------------------------------------------------

func _perks() -> void:
	var who := Game.character
	var now := Game.level_now(who)
	var left := Game.unpicked(who)
	_head("PERKS", "%s is level %d. Pick one of two at every level. You can change your mind here any time." % [Data.CAST[who].name, now])
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 1)
	_body.add_child(g)
	for lv in range(1, Growth.MOST + 1):
		var open := lv <= now
		var picked := Game.perk(who, lv)
		var n := Ui.label(str(lv), 24, Ui.AMBER if open and picked == &"" else Ui.BONE if open else Ui.DIM, "title")
		n.custom_minimum_size.x = 34
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.add_child(n)
		for id: StringName in Growth.choices(who, lv):
			var v := Ui.rows(0)
			v.custom_minimum_size.x = 640
			g.add_child(v)
			var b := Ui.button(("● " if picked == id else "") + Growth.TEXT[id][0], func() -> void:
				Game.pick_perk(who, lv, id)
				Sound.ui("keys", -16.0)
				_refresh()
				_again("perks"), 19)
			for s: String in ["normal", "hover", "focus", "pressed", "disabled"]:
				var st: StyleBox = b.get_theme_stylebox(s)
				st.content_margin_top = 1
				st.content_margin_bottom = 1
			b.disabled = not open
			if picked == id:
				b.add_theme_color_override("font_color", Ui.AMBER)
			if picked != &"":
				b.set_meta("quiet", true)
			v.add_child(b)
			v.add_child(_wrap("    " + Growth.TEXT[id][1], 640, 16, Ui.BONE if picked == id else Ui.DIM))
	if left > 0:
		_body.add_child(Ui.label("%d left to pick" % left, 19, Ui.AMBER, "bold"))
	_close_button()

# --- What has been done --------------------------------------------------------------------------------------------------------------------------

func _marks() -> void:
	_head("THE WALL", "What you've done, and what you've found.")
	var h := Ui.cols(44)
	_body.add_child(h)
	var left := Ui.rows(3)
	left.custom_minimum_size.x = 620
	h.add_child(left)
	left.add_child(Ui.label("Challenges", 20, Ui.AMBER, "bold"))
	for c: Array in Growth.CHALLENGES:
		var won: bool = c[0] in Game.profile.won
		var n := mini(int(Game.profile.tally.get(c[2], 0)), c[3])
		var row := Ui.cols(12)
		left.add_child(row)
		var what := Ui.label(("● " if won else "") + String(c[1]), 18, Ui.DIM if won else Ui.BONE)
		what.custom_minimum_size.x = 350
		row.add_child(what)
		var much := Ui.label("done" if won else "%d / %d" % [n, c[3]], 18, Ui.good() if won else Ui.BONE)
		much.custom_minimum_size.x = 80
		row.add_child(much)
		row.add_child(Ui.label("%d scrap%s" % [c[4], " + " + Data.HATS[c[5]][0] if c[5] != "" else ""], 16, Ui.DIM))
	var right := Ui.rows(3)
	right.custom_minimum_size.x = 480
	h.add_child(right)
	right.add_child(Ui.label("Secrets", 20, Ui.AMBER, "bold"))
	var any := false
	for k: String in Game.profile.secrets:
		any = true
		right.add_child(Ui.label("%s: %s" % [Data.MAPS.get(StringName(k.get_slice("/", 0)), {"name": "?"}).name, Game.profile.secrets[k]], 17, Ui.BONE))
	if not any:
		right.add_child(Ui.label("None yet. Every map hides one.", 17, Ui.DIM))
	right.add_child(Ui.gap(8))
	right.add_child(Ui.label("Notes", 20, Ui.AMBER, "bold"))
	var box := ScrollContainer.new()
	box.custom_minimum_size = Vector2(480, 220)
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(box)
	var list := Ui.rows(0)
	box.add_child(list)
	any = false
	for k: String in Game.profile.notes:
		if Game.profile.notes[k] is Array:
			any = true
			var b := Ui.button(Game.profile.notes[k][0], func() -> void: hud.paper(Game.profile.notes[k][0], Game.profile.notes[k][1]), 17)
			b.set_meta("quiet", true)
			list.add_child(b)
	if not any:
		list.add_child(Ui.label("None yet. Read what people left lying around.", 17, Ui.DIM))
	_body.add_child(Ui.gap(4))
	_close_button()


var _info: Label

func _tell(id: StringName) -> void:
	if is_instance_valid(_info):
		var g := Arsenal.of(id)
		_info.text = "%s: %s\n%s" % [g.name, g.text, _stats(id) if g.has("kind") else ""]


func _kit() -> void:
	Game.changed()
	if hud.world.player:
		hud.world.player.outfit(Game.loadout(Game.character))

# --- The board --------------------------------------------------------------------------------------------------------------------------------

var _where: StringName = &"detour"

func _board() -> void:
	if not Game.may_start(_where):
		_where = &"detour"
	var boss := not Net.guest
	_head("WHERE TO", "Gob runs the board. Don't touch her pins." if boss else "Only the host can pick. Talk them into something stupid.")
	var h := Ui.cols(40)
	_body.add_child(h)
	var left := Ui.rows(6)
	left.custom_minimum_size.x = 520
	h.add_child(left)
	for c: Dictionary in Data.CAMPAIGNS:
		left.add_child(Ui.label(c.name, 28, Ui.AMBER, "title"))
		left.add_child(_wrap(c.text, 500))
		left.add_child(Ui.gap(6))
		for i: int in c.maps.size():
			var m: StringName = c.maps[i]
			var done := int(Game.profile.done.get(m, -1))
			var may := Game.may_start(m)
			var b := Ui.button("%s%d.  %s%s" % ["● " if m == _where else "    ", i + 1, Data.MAPS[m].name, "     done on %s" % Data.LEVELS[done] if done >= 0 else ""], func() -> void:
				_where = m
				_again("board"), 22)
			b.disabled = not boss or not may
			b.set_meta("quiet", true)
			if m == _where:
				b.add_theme_color_override("font_color", Ui.AMBER)
			left.add_child(b)
	left.add_child(Ui.gap(4))
	left.add_child(_wrap("The maps follow each other, and you keep what you carry. Once you've reached one you can start from it here.", 500, 16))
	var right := Ui.rows(4)
	right.custom_minimum_size.x = 480
	h.add_child(right)
	right.add_child(Ui.label("How hard", 17, Ui.AMBER, "bold"))
	var hard := clampi(int(Game.run.get("hard", 1)), 0, 3)
	for i in 4:
		var b := Ui.button(("● " if i == hard else "    ") + Data.LEVELS[i], func() -> void:
			_host_pick("hard", i), 21)
		b.disabled = not boss
		b.set_meta("quiet", true)
		if i == hard:
			b.add_theme_color_override("font_color", Ui.AMBER)
			b.add_theme_color_override("font_disabled_color", Ui.AMBER)
		right.add_child(b)
	right.add_child(_wrap("%s  Pays x%s." % [Data.LEVELS_TEXT[hard], str(Data.PAY[hard])], 460))
	right.add_child(Ui.gap(8))
	var ff: bool = Game.run.get("friendly", false)
	var f := Ui.button("Friendly fire: %s" % ("always on" if ff else "as the difficulty says"), func() -> void: _host_pick("friendly", not ff), 20)
	f.disabled = not boss
	f.set_meta("quiet", true)
	right.add_child(f)
	if boss:
		var n := int(Game.profile.bots)
		var b := Ui.button("Computer teammates: %s" % ("fill up to 4" if n >= 3 else "none" if n == 0 else "at most %d" % n), func() -> void:
			Game.profile.bots = (n + 1) % 4
			Game.changed()
			_again("board"), 20)
		b.set_meta("quiet", true)
		right.add_child(b)
	_body.add_child(Ui.gap(4))
	var go := Ui.cols(20)
	_body.add_child(go)
	if boss:
		go.add_child(Ui.button("Start", func() -> void:
			hud.close()
			Game.travel(_where), 32))
	go.add_child(Ui.button("Not yet", func() -> void: hud.close(), 22))


func _host_pick(key: String, value: Variant) -> void:
	Game.run[key] = value
	Game.profile[key] = value
	Game.changed()
	Game.update()
	_again("board")

# --- The mirror --------------------------------------------------------------------------------------------------------------------------------

func _mirror() -> void:
	var c: Dictionary = Data.CAST[Game.character]
	_head("WHO ARE YOU", "")
	var h := Ui.cols(34)
	_body.add_child(h)
	var v := Ui.rows(2)
	h.add_child(v)
	for id: StringName in Data.ORDER:
		var lv: Array = Game.level_of(int(Game.profile.xp.get(id, 0)))
		var b := Ui.button("%s   level %d" % [Data.CAST[id].name, lv[0]], func() -> void:
			Game.set_character(id)
			if not Net.active:
				hud.world._match_roster()
			_again("mirror"), 22)
		b.add_theme_color_override("font_color", Data.CAST[id].color if id == Game.character else Ui.BONE)
		b.custom_minimum_size.x = 330
		v.add_child(b)
	var r := Ui.rows(5)
	r.custom_minimum_size.x = 620
	h.add_child(r)
	var top := Ui.cols(18)
	r.add_child(top)
	var f := TextureRect.new()
	f.texture = Ui.face(hud, String(Game.character))
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.custom_minimum_size = Vector2(120, 120)
	top.add_child(f)
	var t := Ui.rows(2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(t)
	t.add_child(Ui.label(c.name, 32, c.color, "title"))
	t.add_child(Ui.label(c.tag, 18, Ui.DIM))
	var lv: Array = Game.level_of(int(Game.profile.xp.get(Game.character, 0)))
	t.add_child(Ui.label("Level %d     %d of %d to the next" % [lv[0], lv[1], lv[2]], 17, Ui.BONE))
	for p: Array in [["Ability", c.ability, c.ability_text + "  Every %d s." % c.wait], ["Always", c.passive, c.passive_text], ["For the team", c.team, c.team_text]]:
		r.add_child(Ui.gap(2))
		r.add_child(Ui.label("%s: %s" % [p[0], p[1]], 19, Ui.AMBER, "bold"))
		r.add_child(_wrap(p[2], 620, 18, Ui.BONE))
	r.add_child(Ui.gap(4))
	var left := Game.unpicked(Game.character)
	var pk := Ui.button("Perks%s" % ("   %d to pick" % left if left > 0 else ""), func() -> void: hud.open("perks"), 24)
	pk.set_meta("quiet", true)
	if left > 0:
		pk.add_theme_color_override("font_color", Ui.AMBER)
	r.add_child(pk)
	r.add_child(Ui.label("Hats        you have %d scrap" % Game.profile.scrap, 19, Ui.AMBER, "bold"))
	var g := Ui.cols(4)
	r.add_child(g)
	var wears := Game.hat_of(Game.character)
	var col := Ui.rows(0)
	g.add_child(col)
	var k := 0
	for hat: String in [""] + Data.HATS.keys():
		if k % 3 == 0 and k > 0:
			col = Ui.rows(0)
			g.add_child(col)
		k += 1
		var own: bool = hat == "" or hat in Game.profile.hats
		var price: int = 0 if hat == "" else Data.HATS[hat][1]
		var b := Ui.button(("● " if hat == wears else "") + ("No hat" if hat == "" else Data.HATS[hat][0]) + ("" if own else "   %d scrap" % price if price > 0 else "   (a challenge)"), func() -> void:
			if not own:
				Game.profile.scrap -= price
				Game.profile.hats.append(hat)
				Sound.ui("till", -10.0)
			Game.profile.wear[Game.character] = hat
			Game.changed()
			hud.world.player.body.wear(hat)
			Game.set_character(Game.character)
			_again("mirror"), 18)
		b.disabled = not own and (Game.profile.scrap < price or price == 0)
		b.set_meta("quiet", true)
		col.add_child(b)
	_close_button()

# --- The radio ------------------------------------------------------------------------------------------------------------------------------------

const SONGS := ["BBB", "AFFA", "WHER TF IS MY BBB"]

func _radio() -> void:
	_head("TRUCK RADIO")
	for i in SONGS.size() + 1:
		_body.add_child(Ui.button("Off" if i == 0 else SONGS[i - 1], func() -> void:
			Net.ask("radio", [Net.my_id(), i])
			hud.close(), 24))

# --- How it went -----------------------------------------------------------------------------------------------------------------------------------

## One each, the most fitting first. [title, what for, key, how much at least]
const AWARDS := [["Big Game Hunter", "%d specials and bosses", "big", 4], ["Headhunter", "%d heads", "heads", 15], ["Babysitter", "picked up %d people", "saves", 2], ["Mass Grave", "%d kills", "kills", 40], ["Santa Claus", "gave away %d things", "gifts", 1],
	["Hazard to Friends", "%d damage to people with a pulse", "friendly", 40], ["Human Shield", "took %d damage", "taken", 120], ["Floor Inspector", "down %d times", "downs", 2], ["Field Surgeon", "patched up %d friends", "healed", 1], ["Wall Decorator", "%d shots into nothing", "missed", 80]]

static func awards(score: Dictionary, names: Dictionary) -> Dictionary:
	var out := {}
	var all := {}
	for pid: int in names:
		var s: Dictionary = score.get(pid, {}).duplicate()
		s.big = s.get("specials", 0) + 3 * s.get("bosses", 0)
		s.missed = s.get("shots", 0) - s.get("hits", 0)
		all[pid] = s
	for a: Array in AWARDS:
		var best := 0
		var top := float(a[3]) - 0.5
		for pid: int in all:
			if not out.has(pid) and all[pid].get(a[2], 0) > top:
				top = all[pid].get(a[2], 0)
				best = pid
		if best != 0:
			out[best] = [a[0], a[1] % int(all[best][a[2]] if a[2] != "big" else all[best].get("specials", 0) + all[best].get("bosses", 0))]
	for pid: int in all:
		if not out.has(pid):
			out[pid] = ["Was Also There", "nobody can prove otherwise"]
	return out


func _results() -> void:
	var won: bool = result.won
	var ends := won and hud.world.map == Data.CAMPAIGNS[0].maps[-1]
	var l := Ui.label("YOU GOT DOC OUT" if ends else "YOU MADE IT" if won else "EVERYBODY'S DEAD", 60, Ui.good() if won else Ui.bad(), "title")
	_body.add_child(l)
	_body.add_child(Ui.label("%s, %s     %s     %s" % [Data.MAPS.get(hud.world.map, Data.MAPS[&"base"]).name, Data.LEVELS[hud.world.level_no], Ui.clock(result.secs), "all the way" if won else "%d%% of the way" % int(result.share * 100.0)], 20, Ui.DIM))
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 8)
	_body.add_child(g)
	for t: String in ["", "Kills", "Specials", "Heads", "Saves", "Downs", ""]:
		g.add_child(Ui.label(t, 16, Ui.DIM, "bold"))
	var prizes := awards(result.score, result.names)
	var ids: Array = result.names.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return result.score.get(a, {}).get("kills", 0) > result.score.get(b, {}).get("kills", 0))
	for pid: int in ids:
		var s: Dictionary = result.score.get(pid, {})
		var n := Ui.label(result.names[pid][0], 23, Data.CAST[result.names[pid][1]].color, "bold")
		n.custom_minimum_size.x = 190
		g.add_child(n)
		for k: String in ["kills", "specials", "heads", "saves", "downs"]:
			g.add_child(Ui.label(str(int(s.get(k, 0) + (s.get("bosses", 0) if k == "specials" else 0))), 23))
		var v := Ui.rows(0)
		v.add_child(Ui.label(prizes[pid][0], 20, Ui.AMBER, "bold"))
		v.add_child(Ui.label(prizes[pid][1], 15, Ui.DIM))
		v.custom_minimum_size.x = 300
		g.add_child(v)
	_body.add_child(Ui.gap(6))
	var lv: Array = Game.level_of(int(Game.profile.xp.get(Game.character, 0)))
	_body.add_child(Ui.label("+%d experience for %s (level %d)      %d scrap in all" % [result.xp, Data.CAST[Game.character].name, lv[0], Game.profile.scrap], 20, Ui.BONE))
	if extra.get("levels", 0) > 0:
		_body.add_child(Ui.label("New perk to pick, at the mirror in the Yard", 20, Ui.AMBER, "bold"))
	for c: Array in extra.get("won", []):
		_body.add_child(Ui.label("Challenge done: %s      +%d scrap%s" % [c[1], c[4], ", " + Data.HATS[c[5]][0] if c[5] != "" else ""], 19, Ui.good(), "bold"))
	if ends:
		_body.add_child(_wrap("Doc Hollis is coming home with you. This Old Man has what they all have, only slower. Next question: how does it work?", 900, 20, Ui.BONE))
	_body.add_child(Ui.gap(6))
	if Net.guest:
		_body.add_child(Ui.label("The host picks what happens next.", 20, Ui.DIM))
		return
	var h := Ui.cols(16)
	_body.add_child(h)
	var next := Game.next_map(hud.world.map)
	if ends:
		h.add_child(Ui.button("Take Doc to the Yard", func() -> void: Net.ask("home", [Net.my_id()]), 28))
	if won and next != &"":
		h.add_child(Ui.button("Go on: %s" % Data.MAPS[next].name, func() -> void: Net.ask("next", [Net.my_id()]), 28))
	h.add_child(Ui.button("Again" if won else "Try again", func() -> void: Net.ask("again", [Net.my_id()]), 28))
	if not ends:
		h.add_child(Ui.button("Back to the Yard", func() -> void: Net.ask("home", [Net.my_id()]), 28))
