## A townsperson. Zombies take no interest in them and bullets don't hurt them.
## Talk to them with the Interact key and they say the line they are known for first, and after that
## whatever is on their mind: the news, what they want back, or nothing useful at all.
class_name Npc
extends StaticBody3D

signal talked

const NOTICE_RANGE := 9.0
const LAMP := 1.1
const PAUSE := 1.0           ## between two lines, part of `_busy`
const HAIL_RANGE := 6.5
const HAIL_AGAIN := 150.0    ## seconds before they call out to the player again
const EARSHOT := 14.0         ## nobody talks to somebody who has walked off
const FAR := 60.0          ## nobody sees them move from here

var data: NpcData
## What the pointing kind points at (world position).
var point_target := Vector3.INF
var talks := 0                        ## conversations so far
## Returns lines that go before the usual ones (see Favours). Not set in most tests.
var errand := Callable()
var story: StoryLine

var _model := NpcModel.new()
var _player: Player
var _busy := 0.0
var _turn := 0.0
var _voice: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _time := 0.0
var _queue: Array[String] = []         # still to be said in this conversation
var _bag: Array = []                   # small talk not used yet
var _news := {}                        # chapters already commented on
var _hail := 4.0


static func spawn(parent: Node, p_data: NpcData, at: Transform3D) -> Npc:
	var n := Npc.new()
	n.name = p_data.display_name.to_pascal_case()
	n.data = p_data
	n.transform = at
	parent.add_child(n)
	return n


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	add_to_group("npc")
	set_meta(&"surface", &"none")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.88
	add_child(cs)
	_model.setup(data)
	add_child(_model)
	var it := Interactable.create(Vector3(0.7, 1.8, 0.7), Vector3.UP * 1.2, "Talk to " + data.display_name, self)
	it.interacted.connect(_on_talk)
	add_child(it)
	if data.lamp.a > 0.0:
		_hang_lamp()
	if data.voice:
		_voice = AudioStreamPlayer3D.new()
		_voice.bus = AudioManager.EFFECTS
		_voice.unit_size = 5.0
		_voice.volume_db = 4.0
		_voice.max_distance = 40.0
		_voice.position.y = 1.6
		add_child(_voice)


## A bare bulb a step in front of them, so that their face can be seen.
func _hang_lamp() -> void:
	var bulb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.045
	ball.height = 0.1
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = data.lamp * 1.8
	ball.material = glow
	bulb.mesh = ball
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulb.position = Vector3(0.25, 2.45, -0.85)
	add_child(bulb)
	var cord := MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.008
	line.bottom_radius = 0.008
	line.height = 1.0
	cord.mesh = line
	cord.position.y = 0.54
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bulb.add_child(cord)
	_lamp = OmniLight3D.new()
	_lamp.light_color = data.lamp
	_lamp.light_energy = LAMP
	_lamp.omni_range = 6.5
	_lamp.omni_attenuation = 1.2
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 28.0
	_lamp.distance_fade_length = 8.0
	bulb.add_child(_lamp)


func _physics_process(delta: float) -> void:
	_time += delta
	if _lamp and data.lamp_flickers:
		_lamp.light_energy = 0.3 if sin(_time * 1.7) * sin(_time * 2.9) > 0.55 and sin(_time * 47.0) > 0.0 else LAMP
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var away := global_position.distance_to(_player.global_position)
	_model.set_process(away < FAR)
	if away > EARSHOT:
		_queue.clear()
	if away > FAR:
		return
	_busy = maxf(_busy - delta, 0.0)
	if not _queue.is_empty() and _busy <= PAUSE:
		_say(_queue.pop_front())
	var eyes := _player.global_position + Vector3.UP * lerpf(1.62, 1.0, _player.crouch_amount)
	var distance := global_position.distance_to(_player.global_position)
	_model.watching = distance < NOTICE_RANGE or _busy > 0.0
	_hail -= delta
	if _hail <= 0.0 and _busy <= 0.0 and distance < HAIL_RANGE and story and story.automatic:
		_call_out()
	_model.look_at_point = eyes
	if data.manner == NpcData.Manner.POINT:
		_model.pointing = _busy > 0.0 and point_target != Vector3.INF
		_model.point_at = point_target
		if _model.pointing and _busy < 2.4:
			_model.look_at_point = point_target       # a fond glance
	elif _model.watching:
		# Turns to face the player; the starer keeps doing it as long as they are around.
		var to := global_transform.affine_inverse() * eyes
		var yaw := atan2(-to.x, -to.z)
		if absf(angle_difference(_turn, yaw)) > (0.1 if data.manner == NpcData.Manner.STARE else 0.6) or _busy > 0.0:
			_turn = rotate_toward(_turn, yaw, delta * 2.6)
	_model.rotation.y = _turn


func _on_talk(_by: Player) -> void:
	_queue.clear()
	var wants: Array[String] = []
	if errand.is_valid():
		wants.assign(errand.call())
	if talks == 0:
		_queue.append("")                    # the line everybody knows them for
	_queue.append_array(wants)
	if _queue.is_empty():
		_queue.append(_something_to_say())
	talks += 1
	Net.plot.npc_talked(data.id, talks)
	_hail = HAIL_AGAIN
	_say(_queue.pop_front())
	talked.emit()


## Says to a friend what everybody around can hear.
func overheard(line: String) -> void:
	if _player and global_position.distance_to(_player.global_position) < EARSHOT:
		_queue.clear()
		_hail = HAIL_AGAIN
		_say(line, false)


## News first, then small talk, and now and then the old line again.
func _something_to_say() -> String:
	if data.words == null:
		return ""
	if story:
		for chapter: StringName in data.words.after:
			if story.is_done(chapter) and not _news.has(chapter):
				_news[chapter] = true
				return data.words.after[chapter]
	if _bag.is_empty():
		_bag = (data.words.lines.get(&"talk", []) as Array).duplicate()
		_bag.shuffle()
		_bag.append("")
	return _bag.pop_front()


## "" is the line they are known for. BD doesn't even say that one.
func _say(line: String, own := true) -> void:
	if own:
		Net.plot.npc_said(data.id, line)
	var clip := data.voice if line == "" else data.words.clip(line)
	var words := line if line != "" else data.line if data.line != "" else "..."
	var seconds := maxf(clip.get_length() if clip else 0.0, 2.2) + 0.8
	if clip == null:
		seconds = 2.2 + words.length() * 0.045
	_busy = seconds + PAUSE
	if clip and _voice:
		_model.talk(seconds - 0.8)
		_voice.stream = clip
		_voice.play()
	Events.spoken.emit(data.display_name, words, seconds)


## Somebody is coming!
func _call_out() -> void:
	_hail = HAIL_AGAIN
	var line := data.words.pick(&"hail") if data.words else ""
	if line != "" and not story.radio.is_talking():
		_say(line)
