## A phone that rings when somebody walks by. Whoever answers hears one of the callers, in order,
## and finds what the last one left in the coin tray.
class_name PhoneBooth
extends Node3D

const RING := preload("res://assets/audio/generated/phone_ring.wav")
const CALLS: Array[Array] = [
	[preload("res://assets/audio/voices/phone_1.wav"), "This is a recorded message. Everything is fine. Please do not look at the wheel.", &"rifle_ammo", 45],
	[preload("res://assets/audio/voices/phone_2.wav"), "I can see you. You are standing at the phone. I am standing behind it.", &"shells", 16],
	[preload("res://assets/audio/voices/phone_3.wav"), "Hi, honey. I'm running late again. Leave the porch light on for me, okay?", &"medkit", 1],
	[preload("res://assets/audio/voices/phone_4.wav"), "Thank you for calling the county. All of our operators are currently outside. They would like to come in.", &"pipe_bomb", 2],
	[preload("res://assets/audio/voices/phone_5.wav"), "Hey. Whoever this is. If you pick up, it means somebody is still out there. So keep going. Okay? Keep going.", &"heavy_ammo", 18],
]
const NEAR := 24.0
const RINGS := 5

var answered := false
var ringing := false

var _spot: Interactable
var _voice := AudioStreamPlayer3D.new()
var _wait := 4.0
var _left := 0
var _player: Player

static var _call := 0


func _ready() -> void:
	_spot = Interactable.create(Vector3(0.7, 0.8, 0.7), Vector3(0, 1.4, -0.15), "Pick up the phone")
	_spot.interacted.connect(_pick_up)
	add_child(_spot)
	_voice.bus = AudioManager.EFFECTS
	_voice.position = Vector3(0, 1.5, -0.2)
	_voice.unit_size = 3.0
	_voice.max_distance = 14.0
	add_child(_voice)


func _physics_process(delta: float) -> void:
	if answered:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _left == 0:                     # quiet, waiting for somebody
		ringing = false
		_wait = 1.0
		if GameState.running and _player.global_position.distance_to(global_position) < NEAR:
			_left = RINGS
			_wait = 0.0
		return
	ringing = true
	_left -= 1
	_wait = 3.6 if _left > 0 else randf_range(35.0, 70.0)
	AudioManager.play_3d(RING, global_position + Vector3.UP * 1.5, -5.0, 0.0, 5.0, 45.0)


func _pick_up(player: Player) -> void:
	if answered:
		Events.notice.emit("The line is dead", Events.NOTICE_INFO)
		return
	answered = true
	ringing = false
	_spot.prompt = "Listen again"
	var call: Array = CALLS[_call % CALLS.size()]
	_call += 1
	_voice.stream = call[0]
	_voice.play()
	Events.spoken.emit("Phone", call[1], call[0].get_length() + 0.5)
	await get_tree().create_timer(call[0].get_length(), false).timeout
	if not is_instance_valid(player) or not is_inside_tree():
		return
	Pickup.spawn(get_parent(), Items.stack(call[2], call[3]), global_position + global_basis.z * 0.7 + Vector3.UP * 0.9)
	Events.notice.emit("Something drops into the coin tray", Events.NOTICE_ITEM)
