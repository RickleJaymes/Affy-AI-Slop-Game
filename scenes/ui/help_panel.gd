## Controls card on the left. Shows itself at the start of a run and with F1.
extends Control

const ROWS := [[["move_forward", "move_left", "move_back", "move_right"], "Move"], [["sprint"], "Sprint"], [["crouch"], "Crouch"], [["jump"], "Jump"], [["fire"], "Fire / swing"], [["aim"], "Aim"], [["shove"], "Shove them off"],
		[["reload"], "Reload"], [["interact"], "Use / search"], [["inventory"], "Backpack & crafting"], [["skill_1", "skill_2"], "Skills"], [["skills"], "Perks"], [["heal"], "Patch yourself up"], [["flashlight"], "Flashlight"], [["point"], "Mark a spot"], [["horn"], "Horn (driving)"], [["map"], "Map"], [["journal"], "Journal"], [["aim_shoulder"], "Swap shoulder (aiming)"], [["skip_wait"], "Hold: skip the wait"], [["pause"], "Menu"]]
const FIRST_SHOW := 16.0

var _time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_time = FIRST_SHOW if Settings.get_value("show_hints") else 0.0
	self_modulate.a = 1.0 if _time > 0.0 else 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("help"):
		_time = 0.0 if _time > 0.0 else INF
		Settings.set_value("show_hints", _time > 0.0)


func _process(delta: float) -> void:
	_time -= delta
	var to := 1.0 if _time > 0.0 else 0.0
	if self_modulate.a != to:
		self_modulate.a = move_toward(self_modulate.a, to, delta * 2.5)
	visible = self_modulate.a > 0.0


func _draw() -> void:
	HudDraw.plate(self, Rect2(0, 0, 340, 52 + ROWS.size() * 29), Color(HudDraw.PLATE, 0.6), 10, HudDraw.AMBER)
	HudDraw.text(self, Vector2(18, 30), "CONTROLS", 18, HudDraw.AMBER)
	HudDraw.key_cap(self, Vector2(298, 13), Controls.key_name(&"help"), 22)
	var y := 44.0
	for row: Array in ROWS:
		var x := 18.0
		for action: String in row[0]:
			x += HudDraw.key_cap(self, Vector2(x, y), Controls.key_name(action), 23) + 3
		HudDraw.text(self, Vector2(134, y + 17), row[1], 16, HudDraw.BONE, -1, HudDraw.BODY)
		y += 29
