## Shared helpers for the automated play tests. Subclasses implement _run().
extends Node

var argument := ""
var _player: Player
static var _failures: Array[String] = []   # static so results survive a scene reload


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_player.input_override = true
	_start.call_deferred()


func _start() -> void:
	await _run()
	if _failures.is_empty():
		print("SMOKE TEST PASSED")
	else:
		print("SMOKE TEST FAILED:\n  - " + "\n  - ".join(_failures))
	App.quit(get_tree(), 0 if _failures.is_empty() else 1)


func _run() -> void:
	pass


## Points the camera so the screen center looks at `target` (iterates: the camera moves as it turns).
func _aim_at(target: Vector3, iterations := 12) -> void:
	var rig := _player.camera_rig
	for i in iterations:
		var dir := target - rig.camera.global_position
		rig.yaw = atan2(-dir.x, -dir.z)
		rig.pitch = asin(dir.normalized().y)
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


## Sends a real press + release event so both polling and _unhandled_input code see it.
func _tap(action: String) -> void:
	_send(action, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_send(action, false)
	await get_tree().physics_frame


func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


## Waits for something, but not for ever. True if it came.
func _until(done: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0 and not done.call():
		await get_tree().physics_frame
		left -= 1.0 / 60.0
	return done.call()


## The presses of a quiet kill, each `off` seconds after the middle of its moment. True if it was done to the end.
func _on_the_beat(off := 0.0) -> bool:
	var t := _player.takedown
	while t.active() and t.beat < t.beats.size():
		var b := t.beats[t.beat]
		if t.time >= (b.x + b.y) * 0.5 + off:
			t.press()
			if not t.active():
				return false
		await get_tree().physics_frame
	while t.active():
		await get_tree().physics_frame
	return t._done
