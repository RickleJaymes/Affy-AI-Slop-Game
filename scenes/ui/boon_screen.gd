## After each night: pick one of three finds for the rest of the run. The game waits meanwhile.
class_name BoonScreen
extends CanvasLayer

const FROST := preload("res://assets/shaders/frost.gdshader")
const THEME := preload("res://assets/ui/theme.tres")
const DELAY := 2.6                ## lets the "horde defeated" banner be read first

## Unattended runs pick by themselves.
var automatic := false

var _player: Player
var _root: Control
var _cards: HBoxContainer
var _foot: Control
var _wait := DELAY


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_player = get_tree().get_first_node_in_group("player") as Player
	Events.player_died.connect(close)


func is_open() -> bool:
	return _root != null


func _process(delta: float) -> void:
	if is_open():
		if _player.health.is_dead():       # with friends the world goes on; the choice waits for better times
			close()
		return
	if _player.boons.hand.is_empty() or _player.health.is_dead():
		_wait = DELAY
		return
	if App.is_frozen(get_tree()) or not GameState.running:
		return
	_wait -= delta
	if _wait <= 0.0 and not _player.menu_open:       # finish with the backpack first
		_wait = DELAY
		if automatic:
			_player.boons.take(randi() % _player.boons.hand.size())
		else:
			open()


func open() -> void:
	if is_open() or _player.boons.hand.is_empty() or _player.health.is_dead():
		return
	_build()
	_fill()
	_player.menu_open = true
	App.freeze(get_tree(), true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not is_open():
		return
	_root.queue_free()
	_root = null
	_player.menu_open = false
	App.freeze(get_tree(), false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## For tests: whatever is still open is settled.
func close_and_take() -> void:
	close()
	while not _player.boons.hand.is_empty():
		_player.boons.take(0)


func pick(index: int) -> void:
	if not is_open() or index >= _player.boons.hand.size():
		return
	close()
	_player.boons.take(index)


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.physical_keycode - KEY_1
		if n >= 0 and n < RunBoons.HAND:
			pick(n)
		elif event.is_action_pressed("reload") and _player.boons.reroll():
			_fill()
	if not event.is_action("ui_left") and not event.is_action("ui_right") and not event.is_action("ui_accept") and not event is InputEventMouse:
		get_viewport().set_input_as_handled()


func _build() -> void:
	_root = Control.new()
	_root.theme = THEME
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = FROST
	mat.set_shader_parameter("tint", Color(0.02, 0.024, 0.028, 0.66))
	dim.material = mat
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 34)
	center.add_child(column)
	var night := _player.boons.pending[0]
	var head := Control.new()
	head.custom_minimum_size = Vector2(1024, 78)
	head.draw.connect(func() -> void:
		HudDraw.text(head, Vector2(512, 40), "NIGHT %d SURVIVED" % night if night > 0 else "BOSS DEFEATED", 44, HudDraw.AMBER, 0)
		HudDraw.text(head, Vector2(512, 72), "Take one. It stays with you for the rest of this run.", 18, HudDraw.BONE, 0, HudDraw.BODY))
	column.add_child(head)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 32)
	column.add_child(_cards)
	_foot = Control.new()
	_foot.custom_minimum_size = Vector2(1024, 30)
	_foot.draw.connect(func() -> void:
		if _player.boons.rerolled:
			HudDraw.text(_foot, Vector2(512, 20), "No more swaps tonight", 16, HudDraw.MUTED, 0, HudDraw.BODY)
		else:
			HudDraw.key_cap(_foot, Vector2(400, 0), Controls.key_name(&"reload"), 24, HudDraw.BONE)
			HudDraw.text(_foot, Vector2(434, 19), "Show me three others (once)", 16, HudDraw.BONE, -1, HudDraw.BODY))
	column.add_child(_foot)


func _fill() -> void:
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	var boons := _player.boons
	for i in boons.hand.size():
		var card := BoonCard.new(boons.hand[i], i + 1, boons.owned.get(boons.hand[i].id, 0))
		card.picked.connect(pick.bind(i))
		_cards.add_child(card)
	(_cards.get_child(mini(1, _cards.get_child_count() - 1)) as Control).grab_focus.call_deferred()
	_foot.queue_redraw()
