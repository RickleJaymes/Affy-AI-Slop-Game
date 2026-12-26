## A cutscene in words: black, one page after the other, typed out. Tells people what is going on when they wake up
## and once they have opened the first crate. Alone the world waits for it. With friends it can't wait, so the
## second one is only a strip at the foot of the screen there. The first one ends with a look up at the wall.
class_name IntroCard
extends CanvasLayer

const WAKE: Array[String] = [
	"You don't remember getting here.",
	"This is Main Street. You know this town. You know the taco place, and the gas station, and most of the people who are lying in the road.",
	"There is a wall around all of it. Concrete, ninety-six metres high. It wasn't there yesterday, and there is no door in it.",
	"Your phone says 4:00 PM. It has said that for hours. The sun hasn't moved.",
	"The dead are slow, and there aren't many of them. But they see you and they hear you, and one is enough. Stay low. Stay out of sight. Get behind them.",
	"There is only one way out, and that is up. Somebody will have to build it.\n\nFirst you need water, a weapon, and a door that shuts."]
const CRATE: Array[String] = [
	"Two bottles of water. A knife made out of scrap. One bandage.",
	"There was no plane, and no parachute. It fell out of an empty sky, right where you would find it. Somebody knows you are here.",
	"Everything dead in this town heard it land, too. Get off the street.\n\nThe hardware store has a door that can be blocked. Go there."]
const TYPED := 46.0               ## letters per second
const STAYS := 6.5                ## seconds a page is up in a game with friends
const LOOK := 6.0                 ## seconds of coming round afterwards
const UP := 0.46                  ## how far they look up then

## The HUD stays out of the way meanwhile.
static var showing := false

var pages: Array[String] = WAKE
var rig: CameraRig                ## only for the first one: looks up the wall at the end
var strip := false                ## doesn't stop anybody
var page := 0

var _since := 0.0
var _looking := -1.0              # seconds since the last page, below 0 = still reading
var _looked := UP
var _player: Player
var _view := Control.new()


func _exit_tree() -> void:
	showing = false
	_hands_off(false)


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 7
	_player = get_tree().get_first_node_in_group("player") as Player
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_card)
	add_child(_view)
	showing = not strip
	_hands_off(not strip)


func _hands_off(on: bool) -> void:
	if strip or _player == null or not is_instance_valid(_player):
		return
	if _player.menu_open != on:
		_player.menu_open = on
		App.freeze(get_tree(), on)


func reading() -> bool:
	return _looking < 0.0


func _input(event: InputEvent) -> void:
	if strip or not reading() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action("pause"):
		_done()
	elif event.is_action("interact") or event.is_action("fire") or event.is_action("jump") or event.is_action("ui_accept"):
		if _since * TYPED < pages[page].length():
			_since = pages[page].length() / TYPED           # all of it at once first
		else:
			next()
	elif event.is_action("fullscreen"):
		return
	get_viewport().set_input_as_handled()


func next() -> void:
	page += 1
	_since = 0.0
	if page >= pages.size():
		_done()


func _done() -> void:
	page = pages.size() - 1
	_looking = 0.0
	_hands_off(false)
	if rig == null:
		queue_free()


func _process(delta: float) -> void:
	_since += delta
	if reading():
		if Net.active and _since > pages[page].length() / TYPED + STAYS:
			next()
		if rig:
			rig.pitch = UP
	else:
		_looking += delta
		if rig and absf(rig.pitch - _looked) < 0.02:      # until they move their head themselves
			_looked = lerpf(UP, 0.0, smoothstep(1.2, LOOK - 0.8, _looking))
			rig.pitch = _looked
		elif _looking > 0.3:
			_looking = maxf(_looking, LOOK - 1.0)
		if _looking >= LOOK:
			queue_free()
	_view.queue_redraw()


func _draw_card() -> void:
	var s := _view.size
	if not reading():
		var out := clampf(LOOK - _looking, 0.0, 1.0)
		_view.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 1.0 - smoothstep(0.0, 2.2, _looking)))
		HudDraw.text(_view, Vector2(s.x * 0.5, s.y * 0.32), "4:00 PM", 74, Color(HudDraw.BONE, clampf(_looking - 0.6, 0.0, 1.0) * out), 0)
		return
	var text := pages[page]
	var shown := text.substr(0, int(_since * TYPED))
	var wide := minf(980.0, s.x - 200.0)
	var size_ := 24 if strip else 32
	var tall := HudDraw.BODY.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, size_).y
	var at := Vector2((s.x - wide) * 0.5, s.y - tall - 70.0 if strip else (s.y - tall) * 0.5)
	if strip:
		HudDraw.plate(_view, Rect2(at - Vector2(26, 20), Vector2(wide + 52, tall + 40)), Color(0, 0, 0, 0.82), 8)
	else:
		_view.draw_rect(Rect2(Vector2.ZERO, s), Color.BLACK if rig else Color(0, 0, 0, 0.93))
	_view.draw_multiline_string(HudDraw.BODY, at + Vector2(0, size_), shown, HORIZONTAL_ALIGNMENT_LEFT, wide, size_, -1, HudDraw.BONE)
	if strip:
		return
	for i in pages.size():
		_view.draw_circle(Vector2(s.x * 0.5 + (i - (pages.size() - 1) * 0.5) * 20.0, s.y - 118.0), 3.5, Color(HudDraw.BONE, 0.9 if i == page else 0.25), true, -1.0, true)
	var x := s.x * 0.5 - 130.0
	x += HudDraw.key_cap(_view, Vector2(x, s.y - 88), Controls.key_name(&"interact"), 26.0) + 8.0
	x += HudDraw.text(_view, Vector2(x, s.y - 69), "Go on", 17, HudDraw.MUTED, -1, HudDraw.BODY) + 40.0
	x += HudDraw.key_cap(_view, Vector2(x, s.y - 88), Controls.key_name(&"pause"), 26.0) + 8.0
	HudDraw.text(_view, Vector2(x, s.y - 69), "Skip", 17, HudDraw.MUTED, -1, HudDraw.BODY)
