## Switch on the transmitter and stay close while it calls out. Everything hears it.
extends Job

const HOLD := 50.0
const REACH := 16.0

var _on := false
var _time := 0.0
var _next := 3.0
var _at := Vector3.ZERO
var _switch: Interactable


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
	_offer()
	_point("TRANSMITTER", _at + Vector3.UP * 1.8)
	return true


func _offer() -> void:
	_switch = Interactable.create(Vector3(1.1, 1.4, 1.1), _at + Vector3.UP * 0.9, "Switch on the transmitter")
	_switch.hold_time = 1.5
	_switch.interacted.connect(func(_p: Player) -> void:
		if remote:
			Net.plot.ask_job(self, &"switch")
		else:
			act(&"switch", 0))
	add_child(_switch)


func act(what: StringName, _number: int) -> void:
	if what != &"switch" or _on:
		return
	_on = true
	hint = "Stay close until the message is out"
	_switch.queue_free()
	Events.noise_emitted.emit(_at, 70.0, self)


func _own() -> Dictionary:
	return {"on": _on, "at": _at}


func _mirror(state: Dictionary) -> void:
	_at = state.at
	if not state.on and _switch == null:
		_offer()
	elif state.on and is_instance_valid(_switch):
		_switch.queue_free()


func _physics_process(delta: float) -> void:
	if not _on or is_done or remote:
		return
	if _somebody_near():
		_time += delta
	_next -= delta
	if _next <= 0.0:
		_next = 6.0
		_send_zombies(3 + GameState.wave / 3)
		AudioManager.play_3d(preload("res://assets/audio/generated/decoy_beep.wav"), _at, 2.0, 0.0, 10.0, 90.0)
	if _time >= HOLD:
		finish()


func progress() -> String:
	if not _on:
		return ""
	return "%d%%" % int(fraction() * 100.0) if _somebody_near() else "Too far away"


func _somebody_near() -> bool:
	return Party.anybody_near(get_tree(), _at, REACH)


func fraction() -> float:
	return clampf(_time / HOLD, 0.0, 1.0) if _on else -1.0
