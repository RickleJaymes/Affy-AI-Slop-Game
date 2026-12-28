## One line at a time about what can be done here, the first time it is of any use. No list of keys.
extends Control

const HOLD := 7.0
## Told once each time the game is started, not on every new run.
static var told := {}

var _player: Player
var _manager: ZombieManager
var _keys: Array[StringName] = []
var _text := ""
var _left := 0.0
var _wait := 14.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func say(id: StringName, keys: Array[StringName], text: String) -> bool:
	if told.has(id) or _left > 0.0:
		return false
	told[id] = true
	_keys = keys
	_text = text
	_left = HOLD
	return true


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return
	if not _player.has_control() or IntroCard.showing or not Settings.get_value("show_hints"):
		return
	if _left > 0.0:
		_left -= delta
		queue_redraw()
		if _left <= 0.0:
			_wait = 2.5
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		_look_around()


func _look_around() -> void:
	var near := INF
	var hunted := false
	var behind := false
	for z in _manager.alive_zombies():
		var d := z.global_position.distance_to(_player.global_position)
		if d < near and absf(z.global_position.y - _player.global_position.y) < 3.0:
			near = d
			behind = z.is_unaware()
		hunted = hunted or (not z.is_unaware() and d < 18.0)
	if hunted:
		if say(&"run", [], "It has seen you. Get out of its sight and it loses you"):
			return
		if near < 6.0 and say(&"lunge", [], "Arms up means it is about to jump. Step aside, then hit. One is a fight, two are a risk, three are a reason to run"):
			return
	elif near < 26.0:
		if say(&"crouch", [&"crouch"], "Crouch and keep to the shade. They hear running, and they see whatever moves in the light"):
			return
		if near < 17.0 and say(&"throw", [&"throw"], "Hold and let go: throw something, and they go and look there"):
			return
		if near < 9.0 and behind and _player.crouching and say(&"behind", [&"shove"], "Get close behind it. Press once to grab it, and again when the hand is on the mark"):
			return
	if told.has(&"crouch") and say(&"map", [&"map", &"journal"], "The map, and what you have found out so far"):
		return
	if _player.unseen.count > 1 and say(&"unseen", [], "Every quiet thing you do while nobody notices makes the next one worth more. One blow and it is gone"):
		return
	if told.has(&"map") and say(&"goals", [&"map"], "Close the map and the small goals stay up for a moment. Three done teach you something"):
		return
	if told.has(&"map") and _player.inventory.count(&"wood") + _player.inventory.count(&"scrap") > 0 and say(&"craft", [&"inventory"], "Make something out of what you carry"):
		return
	if told.has(&"map"):
		say(&"keys", [&"help"], "All the keys")


func _draw() -> void:
	if _left <= 0.0:
		return
	var a := clampf(minf(_left * 1.5, (HOLD - _left) * 3.0), 0.0, 1.0)
	var w := HudDraw.BODY.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var caps := 0.0
	for k in _keys:
		caps += maxf(HudDraw.HEAD.get_string_size(Controls.key_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0, 26.0) + 8.0
	var x := (size.x - w - caps) * 0.5
	modulate.a = a
	draw_rect(Rect2(x - 40, 0, w + caps + 80, 36), Color(0, 0, 0, 0.42))
	for k in _keys:
		x += HudDraw.key_cap(self, Vector2(x, 5), Controls.key_name(k), 26.0) + 8.0
	HudDraw.text(self, Vector2(x, 25), _text, 19, HudDraw.BONE, -1, HudDraw.BODY)
