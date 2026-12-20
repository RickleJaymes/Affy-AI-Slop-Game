## Automated smoke test: drives the player with simulated input and checks core movement.
## Run: godot --headless --path . -- --smoke-test   (exit code 0 = pass)
extends Node

var _player: Player
var _failures: Array[String] = []


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_player.input_override = true
	_run.call_deferred()


func _run() -> void:
	await _wait(0.6)
	_check(_player.is_on_floor(), "player lands on the ground")

	var start := _player.global_position
	Input.action_press("move_forward")
	await _wait(1.5)
	var walked := start.distance_to(_player.global_position)
	_check(walked > 3.5, "walking moves the player (%.2f m)" % walked)
	_check(absf(_player.get_horizontal_speed() - _player.walk_speed) < 0.3, "reaches walk speed")

	var stamina_before := _player.stats.stamina
	Input.action_press("sprint")
	await _wait(1.0)
	_check(_player.is_sprinting, "sprinting while holding sprint")
	_check(_player.get_horizontal_speed() > _player.walk_speed + 1.5, "sprint is faster than walking (%.2f m/s at %s)" % [_player.get_horizontal_speed(), _player.global_position])
	_check(_player.stats.stamina < stamina_before - 5.0, "sprint drains stamina")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	await _wait(0.8)
	_check(_player.get_horizontal_speed() < 0.3, "player decelerates to a stop")

	await _tap("crouch")
	await _wait(0.5)
	_check(_player.crouching and _player.crouch_amount > 0.9, "crouch toggles on")
	await _tap("crouch")
	await _wait(0.5)
	_check(not _player.crouching, "crouch toggles off")

	await _tap("jump")
	await _wait(0.15)
	_check(not _player.is_on_floor() and _player.velocity.y > 0.0, "jump leaves the ground")
	await _wait(1.0)
	_check(_player.is_on_floor(), "lands after jumping")

	var rig := _player.camera_rig
	var base_fov := rig.camera.fov
	Input.action_press("aim")
	await _wait(0.6)
	_check(rig.camera.fov < base_fov - 10.0, "aiming zooms the camera")
	Input.action_release("aim")

	var pause := get_tree().current_scene.get_node("PauseMenu")
	pause.set_paused(true)
	_check(get_tree().paused, "pause menu pauses the tree")
	pause.set_paused(false)

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		get_tree().quit(0)
	else:
		print("SMOKE TEST FAILED:\n  - " + "\n  - ".join(_failures))
		get_tree().quit(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_failures.append(what)


func _tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout
