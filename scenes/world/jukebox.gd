## A jukebox with a single song in it. The song takes the place of the game's own music, wherever the
## player goes, from its first note to its last. They take turns: a song asked for while another
## one is on comes next. Two stand in the Big Bunny Bar, one next to Affy. The town map says where (markers jukebox).
class_name Jukebox
extends Node3D

const SONGS := {
	"bbb": ["BBB", preload("res://assets/audio/jukebox/bbb.mp3"), Color(0.95, 0.2, 0.42)],
	"wher": ["WHER TF IS MY BBB", preload("res://assets/audio/jukebox/wher_tf_is_my_bbb.mp3"), Color(0.08, 0.68, 0.62)],
	"affa": ["AFFA", preload("res://assets/audio/jukebox/affa.mp3"), Color(0.95, 0.42, 0.04)],
}
const GROUP := &"jukebox_player"
const TUNES := &"town_tune"          ## radios and the music box, quiet while a song is on
const BARS := 8
const IDLE_GLOW := 0.2
const DRIFT := 1.5                   ## seconds friends may be apart in a song
const VOLUME := -5.0           ## leaves room for footsteps and groans

var title := ""
var queued := false
var spot: Interactable

var _voice := AudioStreamPlayer.new()
var _light := OmniLight3D.new()
var _glow := StandardMaterial3D.new()
var _bars: Array[MeshInstance3D] = []
var _levels := PackedFloat32Array()
var _peak := 0.0
var _record: Node3D


static func create(song: String) -> Jukebox:
	var j := Jukebox.new()
	j.title = SONGS[song][0]
	j._voice.stream = SONGS[song][1]
	j._build(SONGS[song][2])
	return j


## Whether a song is on anywhere.
static func is_on(tree: SceneTree) -> bool:
	return tree.get_nodes_in_group(GROUP).any(func(j: Jukebox) -> bool: return j.is_playing())


func _ready() -> void:
	add_to_group(GROUP)
	_voice.bus = AudioManager.JUKEBOX
	_voice.volume_db = VOLUME
	_voice.add_to_group(&"long_sound")
	_voice.finished.connect(_on_finished)
	add_child(_voice)
	spot = Interactable.create(Vector3(0.9, 1.0, 0.3), Vector3(0, 1.0, -0.46), "")
	spot.interacted.connect(_on_pressed)
	add_child(spot)
	_refresh()


func is_playing() -> bool:
	return _voice.playing


func play(from := 0.0) -> void:
	queued = false
	_peak = 0.0
	_voice.play(from)
	get_tree().set_group(TUNES, "stream_paused", true)
	_refresh()


func _on_pressed(_player: Player) -> void:
	AudioManager.play_3d(preload("res://assets/audio/generated/dry_fire.wav"), global_position + Vector3.UP, -4.0, 0.05, 4.0, 20.0)
	if is_playing():
		var left := ceili(_voice.stream.get_length() - _voice.get_playback_position())
		Events.notice.emit("%s  ·  %d:%02d left" % [title, left / 60, left % 60], Events.NOTICE_INFO)
	else:
		Net.town.ask_song(title)


## Now, or as soon as the other one is over.
func put_on() -> void:
	if is_playing() or queued:
		return
	if is_on(get_tree()):
		queued = true
		_refresh()
	else:
		play()


## What friends have to know to hear the same.
func net_state() -> Array:
	return [title, is_playing(), _voice.get_playback_position(), queued]


## Guest: the host's word on it. The same song at the same place, give or take.
func follow(on: bool, at: float, p_queued: bool) -> void:
	if on and (not is_playing() or absf(_voice.get_playback_position() - at) > DRIFT) and at < _voice.stream.get_length() - 1.0:
		for j: Jukebox in get_tree().get_nodes_in_group(GROUP):
			if j != self:
				j._voice.stop()
				j._refresh()
		play(at)
	queued = p_queued and not is_playing()
	_refresh()


func _on_finished() -> void:
	_refresh()
	for j: Jukebox in get_tree().get_nodes_in_group(GROUP):
		if j.queued:
			j.play()
			return
	get_tree().set_group(TUNES, "stream_paused", false)


func _refresh() -> void:
	var on := is_playing()
	spot.prompt = ("Now playing: %s" if on else "Up next: %s" if queued else "Play \"%s\"") % title
	_light.visible = on
	_glow.albedo_color = Color.WHITE * (0.45 if on else 0.32 if queued else IDLE_GLOW)
	set_process(on)
	if not on:
		for i in BARS:
			_set_bar(i, 0.0)


## The bars and the glow follow the song itself.
func _process(delta: float) -> void:
	_record.rotate_object_local(Vector3.UP, delta * 4.7)
	var sound := AudioManager.jukebox_spectrum()
	if sound == null:
		return
	var beat := 0.0
	var now := PackedFloat32Array()
	for i in BARS:
		var low := 45.0 * pow(2.0, i * 1.0)
		now.append(sqrt(sound.get_magnitude_for_frequency_range(low, low * 2.0).length()) * (1.0 + i * 0.35))
	for v in now:
		_peak = maxf(_peak, v)
	_peak = maxf(_peak * (1.0 - delta * 0.12), 0.0001)
	for i in BARS:
		_set_bar(i, maxf(now[i] / _peak, _levels[i] - delta * 2.6))
		beat = maxf(beat, _levels[i]) if i < 3 else beat
	_glow.albedo_color = Color.WHITE * (0.32 + 0.26 * beat)
	_light.light_energy = 0.45 + 0.4 * beat


func _set_bar(i: int, level: float) -> void:
	_levels[i] = clampf(level, 0.0, 1.0)
	_bars[i].scale.y = 0.06 + 0.94 * _levels[i]


# ---------------------------------------------------------------- what it looks like, front towards -Z

func _build(color: Color) -> void:
	var wood := Color(0.11, 0.045, 0.03)
	var chrome := Color(0.5, 0.5, 0.52)
	var black := Color(0.012, 0.012, 0.014)
	var k := MeshKit.new()
	k.block(Vector3(0.9, 0.12, 0.54), MeshKit.place(Vector3(0, 0.06, 0)), black, 0.2, 0.5, 0.02)
	k.block(Vector3(0.86, 0.9, 0.48), MeshKit.place(Vector3(0, 0.55, 0)), wood, 0.05, 0.32, 0.03)
	var round_top: Array[Vector2] = [Vector2(0, -0.24), Vector2(0.4, -0.24), Vector2(0.43, -0.21), Vector2(0.43, 0.21), Vector2(0.4, 0.24), Vector2(0, 0.24)]
	k.lathe(round_top, MeshKit.place(Vector3(0, 1.0, 0), Vector3(PI * 0.5, 0, 0)), wood, 0.05, 0.32, 36)
	var window: Array[Vector2] = [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.285, 0.012), Vector2(0, 0.012)]
	k.lathe(window, MeshKit.place(Vector3(0, 1.03, -0.238), Vector3(-PI * 0.5, 0, 0)), black, 0.1, 0.15, 32)
	# Grille, buttons, coin slot
	k.block(Vector3(0.62, 0.42, 0.02), MeshKit.place(Vector3(0, 0.37, -0.243)), black, 0.2, 0.4, 0.006)
	for x: float in [-0.32, 0.32]:
		k.rod(Vector3(x, 0.15, -0.255), Vector3(x, 0.59, -0.255), 0.014, chrome, 0.9, 0.25, 10)
	for y: float in [0.15, 0.59]:
		k.rod(Vector3(-0.32, y, -0.255), Vector3(0.32, y, -0.255), 0.014, chrome, 0.9, 0.25, 10)
	for i in 10:
		k.block(Vector3(0.036, 0.022, 0.022), MeshKit.place(Vector3(-0.2 + i * 0.0445, 0.645, -0.248)), Color(0.55, 0.5, 0.42), 0.1, 0.4, 0.005)
	k.block(Vector3(0.05, 0.07, 0.02), MeshKit.place(Vector3(0.3, 0.65, -0.246)), chrome, 0.9, 0.3, 0.006)
	k.block(Vector3(0.006, 0.035, 0.004), MeshKit.place(Vector3(0.3, 0.65, -0.257)), black, 0.0, 0.8, 0.001)
	k.instance(self, Vector3.ZERO, 40.0)
	_build_record(color)
	_build_glow(color)

	var name_ := Label3D.new()
	name_.text = title
	name_.font_size = 64
	name_.pixel_size = minf(0.0017, 0.58 / (title.length() * 40.0))
	name_.outline_size = 0
	name_.modulate = Color(0.95, 0.88, 0.74)
	name_.position = Vector3(0, 0.728, -0.262)
	name_.rotation.y = PI
	name_.double_sided = false
	name_.visibility_range_end = 20.0
	add_child(name_)

	_light.light_color = color.lerp(Color.WHITE, 0.25)
	_light.omni_range = 3.2
	_light.position = Vector3(0, 0.95, -0.75)
	_light.light_specular = 0.2
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 22.0
	_light.distance_fade_length = 6.0
	add_child(_light)


func _build_record(color: Color) -> void:
	var k := MeshKit.new()
	var vinyl: Array[Vector2] = [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.004), Vector2(0.075, 0.006), Vector2(0.012, 0.006), Vector2(0, 0.012)]
	var colors: Array[Color] = [Color(0.02, 0.02, 0.022), Color(0.03, 0.03, 0.033), Color(0.02, 0.02, 0.022), color * 0.6, Color(0.6, 0.6, 0.6)]
	k.lathe(vinyl, Transform3D.IDENTITY, Color.BLACK, 0.1, 0.25, 32, colors)
	k.block(Vector3(0.07, 0.001, 0.012), MeshKit.place(Vector3(0.035, 0.0068, 0)), Color(0.8, 0.75, 0.65), 0.0, 0.6, 0.0003)      # shows that it turns
	_record = Node3D.new()
	_record.position = Vector3(0, 1.03, -0.252)
	_record.rotation.x = -PI * 0.5
	add_child(_record)
	k.instance(_record, Vector3.ZERO, 25.0)


## Everything that lights up shares one material.
func _build_glow(color: Color) -> void:
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.vertex_color_use_as_albedo = true
	var warm := Color(0.85, 0.42, 0.1)
	var k := MeshKit.new()
	for tube: Array in [[0.385, 0.021, color * 0.8], [0.33, 0.012, warm * 0.8]]:
		var r: float = tube[0]
		var from := Vector3(r, 0.16 if r > 0.35 else 0.8, -0.25)
		for i in 19:
			var a := PI * i / 18.0
			var to := Vector3(cos(a) * r, 1.0 + sin(a) * r, -0.25)
			k.rod(from, to, tube[1], tube[2], 0.0, 0.5, 8)
			from = to
		k.rod(from, Vector3(-r, 0.16 if r > 0.35 else 0.8, -0.25), tube[1], tube[2], 0.0, 0.5, 8)
	k.block(Vector3(0.6, 0.075, 0.01), MeshKit.place(Vector3(0, 0.728, -0.252)), color * 0.16, 0.0, 0.5, 0.003)
	_lit(k, self)
	_levels.resize(BARS)
	for i in BARS:
		var bar := MeshKit.new()
		bar.block(Vector3(0.05, 0.36, 0.008), MeshKit.place(Vector3(0, 0.18, 0)), color.lerp(warm, i / (BARS - 1.0)) * 0.75, 0.0, 0.5, 0.002)
		var mi := _lit(bar, self)
		mi.position = Vector3(0.255 - i * 0.073, 0.185, -0.257)
		_bars.append(mi)


func _lit(k: MeshKit, parent: Node3D) -> MeshInstance3D:
	var mi := k.instance(parent, Vector3.ZERO, 40.0)
	mi.material_override = _glow
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
