## In-game HUD. Milestone 1: crosshair, stamina bar, controls hint.
extends CanvasLayer

@onready var crosshair: Crosshair = $Crosshair
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var hint: Label = $Hint

var _player: Player
var _stamina_visible_timer := 0.0


func _ready() -> void:
	Events.player_stamina_changed.connect(_on_stamina_changed)
	stamina_bar.modulate.a = 0.0


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	# Crosshair opens while moving, tightens while aiming or crouched.
	var move_spread := _player.get_horizontal_speed() * 2.5
	if not _player.is_on_floor():
		move_spread += 14.0
	var mult := 0.35 if _player.is_aiming else (0.7 if _player.crouching else 1.0)
	crosshair.spread = move_spread * mult
	crosshair.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	# Stamina bar fades out shortly after it refills.
	_stamina_visible_timer -= delta
	var target_alpha := 1.0 if _stamina_visible_timer > 0.0 else 0.0
	stamina_bar.modulate.a = lerpf(stamina_bar.modulate.a, target_alpha, 1.0 - exp(-6.0 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		hint.visible = not hint.visible


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current
	if current < maximum:
		_stamina_visible_timer = 1.5
	var low := current < maximum * 0.3
	stamina_bar.self_modulate = Color(1.0, 0.45, 0.35) if low else Color.WHITE
