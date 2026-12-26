## In-game HUD. Usually health, hunger, thirst and noise are all there is (Vitals). Whatever else there is to
## know shows up for a few seconds when it matters and leaves again; "Everything on the screen" in the settings
## keeps it there. Also feeds the crosshair, and shows pain and low health at the edges.
extends CanvasLayer

const HIT_SOUND := preload("res://assets/audio/generated/hit_marker.wav")
const KILL_SOUND := preload("res://assets/audio/generated/kill_marker.wav")

@onready var crosshair: Crosshair = $Crosshair
@onready var fps: Label = $Fps

var _player: Player
var _pain: ShaderMaterial
var _team: Control
var _stealth: Control
const DREAD_FROM := 8.0           ## metres

var _manager: ZombieManager
var _flash := 0.0
var _dread := 0.0                 # one that is after the player is close, 0..1
var _low := 0.0
var _shown := {}                      ## panel -> seconds it still stays
var _story: StoryLine
var _step: ChapterData
var _covered := false


func _ready() -> void:
	_team = preload("res://scenes/ui/team_panel.gd").new()
	_team.name = "Team"
	_team.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_team)
	_stealth = preload("res://scenes/ui/stealth_panel.gd").new()
	_stealth.name = "Stealth"
	_stealth.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_stealth)
	var lessons := preload("res://scenes/ui/lessons.gd").new()
	lessons.name = "Lessons"
	lessons.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lessons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	lessons.offset_top = -330.0
	lessons.offset_bottom = -294.0
	add_child(lessons)
	Events.weapon_equipped.connect(func(_w: WeaponData) -> void:
		show_for($WeaponCard, 2.5)
		show_for($Hotbar, 2.5))
	Events.ammo_changed.connect(func(_mag: int, _reserve: int) -> void: show_for($WeaponCard, 2.5))
	Events.item_gained.connect(func(_i: ItemData, _n: int) -> void: show_for($Hotbar, 2.5))
	var gap := Hideaway.new()
	gap.name = "Hideaway"
	add_child(gap)
	move_child(gap, 0)
	_pain = ($Pain as ColorRect).material
	Events.hit_confirmed.connect(_on_hit_confirmed)
	Events.player_damaged.connect(func(info: DamageInfo) -> void: _flash = minf(_flash + 0.35 + info.amount / 60.0, 1.0))
	Events.player_health_changed.connect(func(current: float, maximum: float) -> void: _low = clampf(1.0 - current / (maximum * 0.4), 0.0, 1.0))


## Shows one of the panels that are out of the way otherwise.
func show_for(panel: Control, seconds: float) -> void:
	_shown[panel] = maxf(_shown.get(panel, 0.0), seconds)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	for i in range(1, 9):
		if event.is_action("hotbar_%d" % i):
			show_for($Hotbar, 2.5)
	if event.is_action("weapon_next") or event.is_action("weapon_prev"):
		show_for($Hotbar, 2.5)
	if event.is_action("skill_1") or event.is_action("skill_2"):
		show_for($SkillBar, 3.5)


## What there is to do: when that changes, while something is being held, and after a look at the map.
func _watch_goal(covered: bool) -> void:
	if _story == null:
		_story = get_tree().get_first_node_in_group("story") as StoryLine
		return
	if _story.current() != _step and not covered:
		_step = _story.current()
		show_for($Objectives, 11.0)
		show_for($Waypoints, 11.0)
	elif _story.fraction() >= 0.0 or (_covered and not covered):
		show_for($Objectives, 6.0)
		show_for($Waypoints, 6.0)
	_covered = covered


func _process(delta: float) -> void:
	_hide_behind_menus(delta)
	_update_pain(delta)
	fps.visible = Settings.get_value("show_fps")
	if fps.visible:
		fps.text = "%d FPS" % Engine.get_frames_per_second()
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if not Settings.get_value("full_hud"):
		$BossBar.visible = false
	_update_crosshair()


## Only the full map, or nothing, while a screen covers the game.
func _hide_behind_menus(delta: float) -> void:
	var covered: bool = $BigMap.visible or App.is_frozen(get_tree()) or IntroCard.showing or (_player != null and _player.menu_open) or not GameState.running
	for panel: Control in [$Vitals, $WeaponCard, $Hotbar, $SkillBar, $Compass, $Minimap, $Help, $InteractPrompt, $Crosshair, $DamageIndicator, $Waypoints, $Objectives, _team, _stealth]:
		panel.modulate.a = 0.0 if covered else 1.0
	_watch_goal(covered)
	for panel: Control in _shown:
		_shown[panel] = maxf(_shown[panel] - delta, 0.0)
	if not Settings.get_value("full_hud") and not covered and _player:
		if _player.is_aiming and _player.weapons.current and not _player.weapons.current.is_melee():
			show_for($WeaponCard, 0.6)
		if get_tree().get_nodes_in_group("teammate").any(func(m: Teammate) -> bool: return m.downed) or Net.active and not Net.guest and Net.roster.size() == 1:
			show_for(_team, 1.0)
		for panel: Control in [$WeaponCard, $Hotbar, $SkillBar, $Objectives, $Waypoints, _team]:
			panel.modulate.a = clampf(_shown.get(panel, 0.0) * 1.6, 0.0, 1.0)
		$Objectives.modulate.a = maxf($Objectives.modulate.a, 0.85)          # what to do is never a secret
		$Waypoints.modulate.a = maxf($Waypoints.modulate.a, 0.8)
		$Compass.modulate.a = 0.0
		$Minimap.modulate.a = 0.0


func _update_pain(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 1.4)
	var beat := pow(0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0055), 3.0)
	_dread = move_toward(_dread, _closeness(), delta * (1.1 if _closeness() > _dread else 0.6))
	$Pain.visible = maxf(maxf(_flash, _low), _dread) > 0.01
	_pain.set_shader_parameter("dread", _dread * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.0035)))
	_pain.set_shader_parameter("strength", maxf(_flash, _low * (0.55 + 0.25 * beat)))
	_pain.set_shader_parameter("grey", _low * 0.75)


## How close the next one is that is after the player: nothing from eight metres, all of it at arm's length. Those that
## can't be seen count for more.
func _closeness() -> float:
	if _player == null or _player.health.is_dead() or not GameState.running:
		return 0.0
	if _manager == null:
		_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
		return 0.0
	var most := 0.0
	var ahead := -_player.camera_rig.global_basis.z
	for z in _manager.alive_zombies():
		if z.is_unaware() or z.is_hacked():
			continue
		var to := z.global_position - _player.global_position
		var near := clampf(inverse_lerp(DREAD_FROM, 1.4, to.length()), 0.0, 1.0)
		most = maxf(most, near * (0.7 if to.dot(ahead) > 0.0 else 1.0))
	return most


## Converts the weapon's spread cone (degrees) into an on-screen pixel gap.
func _update_crosshair() -> void:
	var weapons := _player.weapons
	var scope := _player.camera_rig.scope
	crosshair.visible = _player.has_control()
	crosshair.quiet = not Settings.get_value("full_hud") and not _player.is_aiming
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
			maxf(_player.item_use.progress(), _player.interactor.hold_progress()))
	var cam := _player.camera_rig.camera
	var half_fov := deg_to_rad(cam.fov * 0.5)
	var half_h := get_viewport().get_visible_rect().size.y * 0.5
	crosshair.spread = tan(deg_to_rad(weapons.get_spread_degrees())) / tan(half_fov) * half_h


func _on_hit_confirmed(_pos: Vector3, _damage: float, headshot: bool, killed: bool) -> void:
	if Net.ghost:
		return
	if not Settings.get_value("full_hud"):       # the sound of it has to do
		return
	crosshair.show_hit(headshot, killed)
	AudioManager.play_2d(KILL_SOUND if killed else HIT_SOUND, -6.0 if killed else -10.0, 0.05)
