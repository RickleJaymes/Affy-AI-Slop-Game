## A townsperson. Zombies take no interest in them and bullets don't hurt them.
## Talk to them with the Interact key and they say their line, whatever it is.
class_name Npc
extends StaticBody3D

signal talked

const NOTICE_RANGE := 9.0
const LAMP := 1.1
const FAR := 60.0          ## nobody sees them move from here

var data: NpcData
## What the pointing kind points at (world position).
var point_target := Vector3.INF

var _model := NpcModel.new()
var _player: Player
var _busy := 0.0
var _turn := 0.0
var _voice: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _time := 0.0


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
		_voice.stream = data.voice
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
	if away > FAR:
		return
	_busy = maxf(_busy - delta, 0.0)
	var eyes := _player.global_position + Vector3.UP * lerpf(1.62, 1.0, _player.crouch_amount)
	var distance := global_position.distance_to(_player.global_position)
	_model.watching = distance < NOTICE_RANGE or _busy > 0.0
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
	talked.emit()
	if data.line == "":
		_busy = 4.0
		Events.spoken.emit(data.display_name, "...", 3.5)
		return
	var seconds := maxf(data.voice.get_length() if data.voice else 0.0, 2.2) + 0.8
	_busy = seconds + 1.5
	_model.talk(seconds - 0.8)
	if _voice:
		_voice.play()
	Events.spoken.emit(data.display_name, data.line, seconds)
