## Switch on the transmitter and stay close while it calls out. Everything hears it.
extends Job

const HOLD := 50.0
const REACH := 16.0

var _on := false
var _time := 0.0
var _next := 3.0
var _at := Vector3.ZERO


func _init() -> void:
	id = &"radio"
	title = "Dead air"
	hint = "Switch on the transmitter"
	xp = 220
	reward = {&"medkit": 1, &"turret": 1}
	once = true


func _begin() -> bool:
	var place := get_tree().get_first_node_in_group("job_radio") as Node3D
	if place == null:
		return false
	_at = place.global_position
	var it := Interactable.create(Vector3(1.1, 1.4, 1.1), _at + Vector3.UP * 0.9, "Switch on the transmitter")
	it.hold_time = 1.5
	it.interacted.connect(func(_p: Player) -> void:
		_on = true
		hint = "Stay close until the message is out"
		it.queue_free()
		Events.noise_emitted.emit(_at, 70.0, self))
	add_child(it)
	_point("TRANSMITTER", _at + Vector3.UP * 1.8)
	return true


func _physics_process(delta: float) -> void:
	if not _on or is_done:
		return
	if player.global_position.distance_to(_at) < REACH:
		_time += delta
	_next -= delta
	if _next <= 0.0:
		_next = 6.0
		var from := _at + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 38.0
		_spawn_zombies(3 + GameState.wave / 3, from, 4.0, true)
		AudioManager.play_3d(preload("res://assets/audio/generated/decoy_beep.wav"), _at, 2.0, 0.0, 10.0, 90.0)
	if _time >= HOLD:
		finish()


func progress() -> String:
	if not _on:
		return ""
	return "%d%%" % int(fraction() * 100.0) if player.global_position.distance_to(_at) < REACH else "Too far away"


func fraction() -> float:
	return clampf(_time / HOLD, 0.0, 1.0) if _on else -1.0
