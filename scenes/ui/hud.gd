## In-game HUD: crosshair (spread, hit markers, reload ring), stamina bar, ammo, help.
extends CanvasLayer

const HIT_SOUND := preload("res://assets/audio/generated/hit_marker.wav")
const KILL_SOUND := preload("res://assets/audio/generated/kill_marker.wav")

@onready var crosshair: Crosshair = $Crosshair
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var hint: Label = $Hint

var _player: Player
var _stamina_visible_timer := 0.0


func _ready() -> void:
	Events.player_stamina_changed.connect(_on_stamina_changed)
	Events.hit_confirmed.connect(_on_hit_confirmed)
	stamina_bar.modulate.a = 0.0


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	_update_crosshair()
	# Stamina bar fades out shortly after it refills.
	_stamina_visible_timer -= delta
	var target_alpha := 1.0 if _stamina_visible_timer > 0.0 else 0.0
	stamina_bar.modulate.a = lerpf(stamina_bar.modulate.a, target_alpha, 1.0 - exp(-6.0 * delta))


## Converts the weapon's spread cone (degrees) into an on-screen pixel gap.
func _update_crosshair() -> void:
	var weapons := _player.weapons
	crosshair.visible = _player.has_control()
	crosshair.dot_only = weapons.current == null or weapons.current.is_melee()
	crosshair.reload_progress = maxf(weapons.reload_progress(), \
			maxf(_player.item_use.progress(), _player.interactor.hold_progress()))
	var cam := _player.camera_rig.camera
	var half_fov := deg_to_rad(cam.fov * 0.5)
	var half_h := get_viewport().get_visible_rect().size.y * 0.5
	crosshair.spread = tan(deg_to_rad(weapons.get_spread_degrees())) / tan(half_fov) * half_h


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		hint.visible = not hint.visible


func _on_hit_confirmed(_pos: Vector3, _damage: float, headshot: bool, killed: bool) -> void:
	crosshair.show_hit(headshot, killed)
	AudioManager.play_2d(KILL_SOUND if killed else HIT_SOUND, -6.0 if killed else -10.0, 0.05)


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current
	if current < maximum:
		_stamina_visible_timer = 1.5
	var low := current < maximum * 0.3
	stamina_bar.self_modulate = Color(1.0, 0.45, 0.35) if low else Color.WHITE
