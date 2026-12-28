## The health screen next to the backpack: a body with everything that is wrong with it, how far the
## infection has got and how long that leaves, what it does to the player, and what helps.
class_name HealthPanel
extends PanelContainer

const WIDTH := 600.0
const BODY_HEIGHT := 330.0
const LIST := 208.0                   ## where the list beside the body begins
const ILL := Color(0.62, 0.7, 0.24)
const WORDS := {&"stamina_regen": "Slower to catch your breath", &"hunger": "Hungry and thirsty faster", &"spread": "Shaky aim",
		&"max_health": "Less health", &"move_speed": "Slower"}

var _player: Player
var _drawing: Control
var _sick: Control
var _needs: Control
var _buttons := {}                    # "wound", "sick", "food", "water" -> Button


func setup(player: Player) -> void:
	_player = player
	_drawing = Control.new()
	_sick = Control.new()
	_needs = Control.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = WIDTH
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title := Label.new()
	title.theme_type_variation = &"Title"
	title.text = "HEALTH"
	box.add_child(title)
	for part: Array in [[_drawing, BODY_HEIGHT, _draw_body], [_sick, 132.0, _draw_sick], [_needs, 92.0, _draw_needs]]:
		(part[0] as Control).custom_minimum_size = Vector2(WIDTH, part[1])
		(part[0] as Control).draw.connect(part[2])
		box.add_child(part[0])
	var row := GridContainer.new()
	row.columns = 2
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	box.add_child(row)
	for what: String in ["wound", "sick", "food", "water"]:
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2((WIDTH - 8.0) * 0.5, 40)
		b.add_theme_font_size_override("font_size", 16)
		b.clip_text = true
		b.pressed.connect(func() -> void: use(what))
		row.add_child(b)
		_buttons[what] = b


## Anything somebody should look at.
static func trouble(player: Player) -> bool:
	return player.wounds.bleeding or player.wounds.infection > 0.0 or player.health.health < player.health.max_health * 0.5 \
			or player.needs.food < PlayerNeeds.LOW or player.needs.water < PlayerNeeds.LOW


func _process(_delta: float) -> void:
	if _player == null or not is_visible_in_tree():
		return
	for c: Control in [_drawing, _sick, _needs]:
		c.queue_redraw()
	for what: String in _buttons:
		var slot := remedy(what)
		var b: Button = _buttons[what]
		var verb: String = {"wound": "Treat", "sick": "Cure", "food": "Eat", "water": "Drink"}[what]
		b.disabled = slot < 0 or not _wants(what) or _player.item_use.is_active()
		b.text = "%s: %s" % [verb, _player.inventory.slots[slot].item.display_name if slot >= 0 else "nothing left"]


func use(what: String) -> void:
	var slot := remedy(what)
	if slot >= 0 and _wants(what) and not _player.item_use.is_active():
		_player.item_use.activate_slot(slot)


func _wants(what: String) -> bool:
	match what:
		"wound":
			return _player.wounds.bleeding or _player.health.health < _player.health.max_health - 0.5
		"sick":
			return _player.wounds.infection > 0.0
		"food":
			return _player.needs.food < 97.0
	return _player.needs.water < 97.0


## The slot with the best thing for it, or -1.
func remedy(what: String) -> int:
	var slots := _player.inventory.slots
	if what == "wound":
		return slots.find(_player.item_use.best_medicine()) if _player.item_use.best_medicine() else -1
	if what in ["food", "water"]:
		return _player.item_use.best_meal(what == "water")
	var best := -1
	var most := 0.0
	for i in slots.size():
		if slots[i] == null or not slots[i].item.is_consumable():
			continue
		var item := slots[i].item
		var good := item.cures
		if item.infects > 0.0:
			good *= 0.2
		if good > most:
			most = good
			best = i
	return best


## Minutes until it is over, if nothing is done.
static func minutes_left(infection: float, speed: float) -> float:
	var fever := Wounds.LEVELS[Wounds.Stage.FEVER]
	var t := maxf(fever - infection, 0.0) / Wounds.CREEP + (100.0 - maxf(infection, fever)) / Wounds.CREEP_LATE
	return t / maxf(speed, 0.05) / 60.0


func _color_of(part: StringName) -> Color:
	var c := Color(0.33, 0.35, 0.36)
	for m in _player.wounds.marks:
		if m.part == part:
			if m.what == "Bite":
				return ILL
			c = HudDraw.AMBER.darkened(0.3) if m.tended else HudDraw.RED
	return c


func _draw_body() -> void:
	var c := _drawing
	HudDraw.plate(c, Rect2(0, 0, 190, BODY_HEIGHT), Color(0, 0, 0, 0.35), 8)
	var x := 95.0
	c.draw_circle(Vector2(x, 42), 21, _color_of(&"head"), true, -1.0, true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x - 34, 72), Vector2(x + 34, 72), Vector2(x + 25, 176), Vector2(x - 25, 176)]), _color_of(&"chest"))
	# As if looking at oneself: the left arm is on the left.
	for side: float in [-1.0, 1.0]:
		var name_ := "left" if side < 0.0 else "right"
		var arm := _color_of(StringName(name_ + " arm"))
		var leg := _color_of(StringName(name_ + " leg"))
		c.draw_polyline(PackedVector2Array([Vector2(x + side * 43, 80), Vector2(x + side * 54, 126), Vector2(x + side * 58, 176)]), arm, 14.0, true)
		c.draw_polyline(PackedVector2Array([Vector2(x + side * 14, 184), Vector2(x + side * 18, 246), Vector2(x + side * 19, 308)]), leg, 19.0, true)
	var y := 20.0
	var health := _player.health
	HudDraw.text(c, Vector2(LIST, y), "Health  %d / %d" % [ceili(minf(health.health, health.max_health)), roundi(health.max_health)], 20)
	HudDraw.bar(c, Rect2(LIST, y + 10, WIDTH - LIST - 8, 10), (health.health / health.max_health), HudDraw.RED if (health.health / health.max_health) < 0.35 else HudDraw.GREEN, 0.0, 1, 4.0)
	y += 46.0
	HudDraw.text(c, Vector2(LIST, y), "INJURIES", 14, HudDraw.MUTED)
	y += 10.0
	if _player.wounds.bleeding:
		y = _line(c, y, "Bleeding", "You lose health and they smell it. Bandage it.", HudDraw.RED)
	var marks := _player.wounds.marks.duplicate()
	marks.reverse()
	for m: Dictionary in marks:
		if y > BODY_HEIGHT - 40.0:
			break
		var what: String = "%s, %s" % [m.what, m.part]
		if m.what == "Bite":
			y = _line(c, y, what, "Bandaged. The infection is still in it." if m.tended else "This is how it gets in.", ILL)
		else:
			y = _line(c, y, what, "Bandaged, healing." if m.tended else "Will heal, faster with a bandage.", HudDraw.AMBER if m.tended else HudDraw.RED)
	if marks.is_empty() and not _player.wounds.bleeding:
		HudDraw.text(c, Vector2(LIST, y + 20), "None. Keep it that way.", 17, HudDraw.GREEN, -1, HudDraw.BODY)


func _line(c: Control, y: float, title: String, what: String, color: Color) -> float:
	c.draw_rect(Rect2(LIST, y + 6, 4, 30), color)
	HudDraw.text(c, Vector2(LIST + 13, y + 20), title.left(1).to_upper() + title.substr(1), 17, color.lightened(0.25))
	HudDraw.text(c, Vector2(LIST + 13, y + 37), what, 13, HudDraw.MUTED, -1, HudDraw.BODY)
	return y + 45.0


func _draw_sick() -> void:
	var w := _player.wounds
	var stage := w.stage()
	var color := HudDraw.GREEN if stage == Wounds.Stage.CLEAN else ILL if stage < Wounds.Stage.SICK else HudDraw.RED
	HudDraw.plate(_sick, Rect2(0, 0, WIDTH, 132), Color(0, 0, 0, 0.35), 8, color)
	HudDraw.text(_sick, Vector2(16, 28), "SICKNESS:  " + ("NOT INFECTED" if stage == Wounds.Stage.CLEAN else w.stage_name()), 20, color)
	if stage == Wounds.Stage.CLEAN:
		HudDraw.paragraph(_sick, Vector2(16, 44), "A bite infects you, and so can claws, rags and dirty water. Whoever is fed gets over a little of it. A bite never heals.", WIDTH - 32, 15, HudDraw.MUTED)
		return
	HudDraw.text(_sick, Vector2(WIDTH - 14, 28), "%d%%" % ceili(w.infection), 20, color, 1)
	HudDraw.bar(_sick, Rect2(16, 38, WIDTH - 34, 10), w.infection / 100.0, color, 0.0, 1, 4.0)
	for i in range(2, Wounds.LEVELS.size()):
		_sick.draw_rect(Rect2(16 + (WIDTH - 34) * Wounds.LEVELS[i] / 100.0, 36, 2, 14), HudDraw.BONE)
	HudDraw.text(_sick, Vector2(16, 70), "Your body is fighting it off. Keep eating and drinking." if w.fights() else "Dead in %d minutes. Antibiotics, a medkit or a poultice help." % maxi(ceili(minutes_left(w.infection, _player.role.mult(&"infection"))), 1), 14, HudDraw.BONE, -1, HudDraw.BODY)
	var does: Array[String] = []
	for stat: StringName in w.modifiers():
		does.append(WORDS[stat])
	if stage >= Wounds.Stage.SICK:
		does.append("Coughing, which they hear")
	HudDraw.paragraph(_sick, Vector2(16, 80), "No effects yet." if does.is_empty() else "  ·  ".join(does), WIDTH - 32, 14, HudDraw.MUTED if does.is_empty() else HudDraw.AMBER)


func _draw_needs() -> void:
	var n := _player.needs
	var x := 0.0
	for need: Array in [["Food", n.food, HudDraw.FOOD, "Hungry"], ["Water", n.water, HudDraw.WATER, "Thirsty"]]:
		var wide := (WIDTH - 12.0) * 0.5
		var low: bool = need[1] < PlayerNeeds.LOW
		HudDraw.plate(_needs, Rect2(x, 0, wide, 92), Color(0, 0, 0, 0.35), 8, HudDraw.RED if low else Color.TRANSPARENT)
		HudDraw.text(_needs, Vector2(x + 16, 26), "%s  %d%%" % [need[0], ceili(need[1])], 18)
		HudDraw.bar(_needs, Rect2(x + 16, 36, wide - 34, 9), need[1] / 100.0, need[2], 0.0, 1, 4.0)
		var says: String = "Empty: you lose health" if need[1] <= 0.0 else need[3] if low else "Fine"
		if low and need[1] > 0.0 and need[0] == "Water":
			says = "Thirsty: you tire quickly"
		HudDraw.text(_needs, Vector2(x + 16, 72), says, 15, HudDraw.RED if low else HudDraw.MUTED, -1, HudDraw.BODY)
		x += wide + 12.0
