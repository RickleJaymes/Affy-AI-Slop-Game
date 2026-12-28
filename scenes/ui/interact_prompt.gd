## Under the crosshair: key caps with what they would do, a ring that fills while holding.
extends Control

const ROW := 34.0
const BADLY := 15.0          ## food or water left at which it reminds of what is in the backpack
const HOLD := "HOLD"

var _player: Player
var _clock: DayNight
var _dark_for := 0.0          # seconds in the dark without a light, tonight


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
	elif _clock and _clock.darkness < 0.3:
		_dark_for = 0.0
	elif not _player.flashlight.on:
		_dark_for += delta
	else:
		_dark_for = INF
	queue_redraw()


func _draw() -> void:
	if _player and _player.hidden_in:
		_draw_row(0.0, {"key": &"interact", "text": "Get out"})
		return
	if _player and _player.takedown.dragging:
		_draw_row(0.0, {"key": &"shove", "text": _player.takedown.prompt()})
		_draw_row(ROW, {"key": &"interact", "text": "Let it go"})
		var line := Rect2(size.x * 0.5 - 90, ROW * 2.0 + 4.0, 180, 3)
		draw_rect(line, Color(1, 1, 1, 0.14))
		draw_rect(Rect2(line.position, Vector2(line.size.x * _player.takedown.grip(), 3)), HudDraw.AMBER)
		return
	if _player == null or not _player.has_control():
		return
	var rows: Array[Dictionary] = []
	var title := ""
	var warn := false
	var target := _player.interactor.focused
	if _player.item_use.is_active():
		title = _player.item_use.current_item().use_verb + "..."
		rows = [{"key": &"fire", "text": "Stop"}]
	elif _player.builder.is_active():
		var b := _player.builder
		warn = b.problem != ""
		title = b.problem if warn else b.structure_name()
		rows = [{"key": &"fire", "text": "Place"}, {"key": &"rotate_build", "text": "Rotate"}, {"key": &"aim", "text": "Cancel"}]
	elif _player.takedown.target:
		rows.append({"key": &"shove", "text": _player.takedown.prompt()})
		if Takedown.can_drag(_player.takedown.target):
			rows.append({"key": &"interact", "text": "Drag it away"})
	elif is_instance_valid(target):
		for o in target.options():
			rows.append({"key": o.action, "text": o.prompt, "hold": o.hold})
	elif (_player.wounds.bleeding or _player.health.health < _player.health.max_health * 0.45) and _player.item_use.best_medicine():
		rows.append({"key": &"heal", "text": "Patch yourself up"})
	elif _hungry_for(true) >= 0:
		rows.append(_meal(_hungry_for(true)))
	elif _hungry_for(false) >= 0:
		rows.append(_meal(_hungry_for(false)))
	elif _clock and _clock.darkness > 0.45 and _dark_for < 25.0:
		rows.append({"key": &"flashlight", "text": "Switch on the flashlight"})
	var y := 0.0
	if title != "":
		HudDraw.text(self, Vector2(size.x * 0.5, 20), title, 19, HudDraw.RED if warn else HudDraw.BONE, 0)
		y = 32.0
	for row in rows:
		_draw_row(y, row)
		y += ROW


## The slot with something to drink or to eat when that is badly needed, else -1.
func _hungry_for(drink: bool) -> int:
	return _player.item_use.best_meal(drink) if (_player.needs.water if drink else _player.needs.food) < BADLY else -1


func _meal(slot: int) -> Dictionary:
	var item := _player.inventory.slots[slot].item
	var what := ("Drink: " if item.category == ItemData.Category.DRINK else "Eat: ") + item.display_name
	if slot < _player.inventory.hotbar_size:
		return {"key": StringName("hotbar_%d" % (slot + 1)), "text": what}
	return {"key": &"inventory", "text": what + ", in your backpack"}


func _draw_row(y: float, row: Dictionary) -> void:
	var key := Controls.key_name(row.key)
	var font := HudDraw.BODY
	var text_w := font.get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var key_w := maxf(HudDraw.HEAD.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0, 26.0)
	var held: bool = row.get("hold", 0.0) > 0.0
	var word := font.get_string_size(HOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0 if held else 0.0
	var total := word + key_w + 10.0 + text_w
	var x := (size.x - total) * 0.5
	HudDraw.plate(self, Rect2(x - 12, y - 3, total + 26, 32), Color(HudDraw.PLATE, 0.5), 6)
	if held:
		HudDraw.text(self, Vector2(x, y + 18), HOLD, 13, HudDraw.MUTED, -1, font)
	x += word
	HudDraw.key_cap(self, Vector2(x, y), key, 26.0)
	HudDraw.text(self, Vector2(x + key_w + 10, y + 19), row.text, 18, HudDraw.BONE, -1, font)
	x -= word
	if held:
		var p := _player.interactor.hold_progress()
		var bar := Rect2(x - 8, y + 27, total + 16, 2.5)
		draw_rect(bar, Color(1, 1, 1, 0.12))
		if p > 0.0:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)), HudDraw.AMBER)
