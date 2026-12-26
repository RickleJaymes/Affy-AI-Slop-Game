## In-game HUD. Lays out the panels (each draws itself), feeds the crosshair, and shows pain and
## low health at the screen edges.
extends CanvasLayer

const HIT_SOUND := preload("res://assets/audio/generated/hit_marker.wav")
const KILL_SOUND := preload("res://assets/audio/generated/kill_marker.wav")

@onready var crosshair: Crosshair = $Crosshair
@onready var fps: Label = $Fps

var _player: Player
var _pain: ShaderMaterial
var _team: Control
var _stealth: Control
var _flash := 0.0
var _low := 0.0


func _ready() -> void:
	_team = preload("res://scenes/ui/team_panel.gd").new()
	_team.name = "Team"
	_team.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_team)
	_stealth = preload("res://scenes/ui/stealth_panel.gd").new()
	_stealth.name = "Stealth"
	_stealth.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_stealth)
	_pain = ($Pain as ColorRect).material
	Events.hit_confirmed.connect(_on_hit_confirmed)
	Events.player_damaged.connect(func(info: DamageInfo) -> void: _flash = minf(_flash + 0.35 + info.amount / 60.0, 1.0))
	Events.player_health_changed.connect(func(current: float, maximum: float) -> void: _low = clampf(1.0 - current / (maximum * 0.4), 0.0, 1.0))


func _process(delta: float) -> void:
	_hide_behind_menus()
	_update_pain(delta)
	fps.visible = Settings.get_value("show_fps")
	if fps.visible:
		fps.text = "%d FPS" % Engine.get_frames_per_second()
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	_update_crosshair()


## Only the full map, or nothing, while a screen covers the game.
func _hide_behind_menus() -> void:
	var covered: bool = $BigMap.visible or App.is_frozen(get_tree()) or IntroCard.showing or (_player != null and _player.menu_open) or not GameState.running
	for panel: Control in [$Vitals, $WeaponCard, $Dash, $Hotbar, $SkillBar, $Compass, $Minimap, $Help, $InteractPrompt, $Crosshair, $DamageIndicator, $Waypoints, $Objectives, _team, _stealth]:
		panel.modulate.a = 0.0 if covered else 1.0
	if _player and _player.vehicle:            # both hands on the wheel
		$WeaponCard.modulate.a = 0.0
		$SkillBar.modulate.a = 0.0


func _update_pain(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 1.4)
	var beat := pow(0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0055), 3.0)
	$Pain.visible = maxf(_flash, _low) > 0.01
	_pain.set_shader_parameter("strength", maxf(_flash, _low * (0.55 + 0.25 * beat)))
	_pain.set_shader_parameter("grey", _low * 0.75)


## Converts the weapon's spread cone (degrees) into an on-screen pixel gap.
func _update_crosshair() -> void:
	var weapons := _player.weapons
	var scope := _player.camera_rig.scope
	crosshair.visible = _player.has_control()
	crosshair.scoped = scope > 0.6
	$Scope.visible = scope > 0.6 and _player.has_control()
	if $Scope.visible:
		var mat := $Scope.material as ShaderMaterial
		var view := get_viewport().get_visible_rect().size
		mat.set_shader_parameter("aspect", view.x / view.y)
		mat.set_shader_parameter("open", smoothstep(0.6, 1.0, scope))
		mat.set_shader_parameter("shake", _player.camera_rig.punch())
	crosshair.dot_only = weapons.current == null or weapons.current.is_melee()
	crosshair.reload_progress = maxf(weapons.reload_progress(), \
			maxf(maxf(_player.item_use.progress(), _player.takedown.progress()), _player.interactor.hold_progress()))
	var cam := _player.camera_rig.camera
	var half_fov := deg_to_rad(cam.fov * 0.5)
	var half_h := get_viewport().get_visible_rect().size.y * 0.5
	crosshair.spread = tan(deg_to_rad(weapons.get_spread_degrees())) / tan(half_fov) * half_h


func _on_hit_confirmed(_pos: Vector3, _damage: float, headshot: bool, killed: bool) -> void:
	if Net.ghost:
		return
	crosshair.show_hit(headshot, killed)
	AudioManager.play_2d(KILL_SOUND if killed else HIT_SOUND, -6.0 if killed else -10.0, 0.05)
