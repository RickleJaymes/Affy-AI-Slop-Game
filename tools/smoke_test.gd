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

	await _combat_tests()

	var pause := get_tree().current_scene.get_node("PauseMenu")
	pause.set_paused(true)
	_check(get_tree().paused, "pause menu pauses the tree")
	pause.set_paused(false)

	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		App.quit(get_tree(), 0)
	else:
		print("SMOKE TEST FAILED:\n  - " + "\n  - ".join(_failures))
		App.quit(get_tree(), 1)


# ---------------------------------------------------------------- combat

var _hits: Array = []


func _combat_tests() -> void:
	Events.hit_confirmed.connect(func(_p, dmg, head, killed): _hits.append([dmg, head, killed]))
	var w := _player.weapons
	_check(w.current != null and w.current.id == &"rifle", "rifle equipped at start")
	_check(w.get_mag() == 30 and w.get_reserve() == 120, "rifle starts with 30 / 120")

	# Fresh dummy 7 m in front of the player, away from other props.
	_player.global_position = Vector3(40, 0.1, 20)
	_player.reset_physics_interpolation()
	var dummy: TargetDummy = load("res://scenes/world/props/target_dummy.tscn").instantiate()
	get_tree().current_scene.add_child(dummy)
	dummy.global_position = Vector3(40, 0, 13)
	await _wait(0.6)

	Input.action_press("aim")
	await _aim_at(dummy.global_position + Vector3(0, 1.15, 0))
	Input.action_press("fire")
	await _wait(0.45)
	Input.action_release("fire")
	await _wait(0.1)
	var fired := 30 - w.get_mag()
	_check(fired >= 3, "automatic fire uses ammo (%d shots)" % fired)
	_check(_hits.size() >= 3, "shots hit the dummy (%d hits)" % _hits.size())
	_check(dummy.health.health < dummy.health.max_health, "dummy takes damage")

	await _tap("reload")
	await _wait(w.current.reload_time + 0.3)
	_check(w.get_mag() == 30 and w.get_reserve() == 120 - fired, "reload refills from reserve")

	await _tap("weapon_2")
	await _wait(0.5)
	_check(w.current.id == &"pistol", "switch to pistol")
	_hits.clear()
	dummy.health.reset()
	await _aim_at(dummy.global_position + Vector3(0, 1.78, 0))
	await _tap("fire")
	await _wait(0.1)
	_check(_hits.size() == 1 and _hits[0][1], "pistol headshot registers")
	if _hits.size() == 1:
		_check(is_equal_approx(_hits[0][0], 40.0 * 2.5), "headshot multiplier applied (%.0f dmg)" % _hits[0][0])
	Input.action_release("aim")

	await _tap("weapon_3")
	await _wait(0.5)
	_check(w.current.is_melee(), "switch to machete")
	_player.global_position = Vector3(40, 0.1, 14.4)
	_player.reset_physics_interpolation()
	await _wait(0.3)
	await _aim_at(dummy.global_position + Vector3(0, 1.2, 0))
	_hits.clear()
	var stamina := _player.stats.stamina
	await _tap("fire")
	await _wait(0.7)
	_check(_hits.size() == 1, "machete swing hits the dummy")
	_check(_player.stats.stamina < stamina, "melee costs stamina")

	# Finish it with the rifle.
	await _tap("weapon_1")
	await _wait(0.6)
	Input.action_press("aim")
	await _aim_at(dummy.global_position + Vector3(0, 1.15, 0))
	Input.action_press("fire")
	await _wait(1.2)
	Input.action_release("fire")
	Input.action_release("aim")
	_check(dummy.health.is_dead() and _hits.any(func(h): return h[2]), "dummy can be killed")
	dummy.queue_free()


## Points the camera so the screen center looks at `target` (iterates: the camera moves as it turns).
func _aim_at(target: Vector3) -> void:
	var rig := _player.camera_rig
	for i in 12:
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
