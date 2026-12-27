## A phone that never rings. Whoever picks it up hears one of the callers, in order,
## and finds what the last one left in the coin tray.
class_name PhoneBooth
extends Node3D

const CALLS: Array[Array] = [
	[preload("res://assets/audio/voices/phone_1.wav"), "This is a recorded message. Everything is fine. Please do not look at the wheel.", &"pistol_ammo", 4],
	[preload("res://assets/audio/voices/phone_2.wav"), "I can see you. You are standing at the phone. I am standing behind it.", &"shells", 2],
	[preload("res://assets/audio/voices/phone_3.wav"), "Hi, honey. I'm running late again. Leave the porch light on for me, okay?", &"bandage", 1],
	[preload("res://assets/audio/voices/phone_4.wav"), "Thank you for calling the county. All of our operators are currently outside. They would like to come in.", &"alcohol", 1],
	[preload("res://assets/audio/voices/phone_5.wav"), "Hey. Whoever this is. If you pick up, it means somebody is still out there. So keep going. Okay? Keep going.", &"canned_food", 1],
]

var answered := false

var _spot: Interactable
var _voice := AudioStreamPlayer3D.new()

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


func _pick_up(player: Player) -> void:
	if answered:
		Events.notice.emit("The line is dead", Events.NOTICE_INFO)
		return
	answered = true
	_spot.prompt = "Listen again"
	var call: Array = CALLS[_call % CALLS.size()]
	_call += 1
	_voice.stream = call[0]
	_voice.play()
	Events.spoken.emit("Phone", call[1], call[0].get_length() + 0.5)
	await get_tree().create_timer(call[0].get_length(), false).timeout
	if not is_instance_valid(player) or not is_inside_tree():
		return
	Net.loot.drop(Items.stack(call[2], call[3]), global_position + global_basis.z * 0.7 + Vector3.UP * 0.9)
	Events.notice.emit("Something drops into the coin tray", Events.NOTICE_ITEM)
