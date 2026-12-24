## A crate comes down on a parachute, trailing red smoke. Everything dead in the area looks up.
extends Job

const DATA := preload("res://resources/containers/supply.tres")
const HEIGHT := 55.0
const FALL := 6.5

var _crate: LootContainer
var _chute: MeshInstance3D
var _ground := Vector3.ZERO
var _name := "crate_%d" % randi()              # the same on every computer, see NetLoot
var _landed := false


func _init() -> void:
	id = &"supply"
	title = "Supply drop"
	hint = "Get to the crate and open it"
	xp = 110


func _begin() -> bool:
	var place := _pick_place("job_supply")
	if place == null:
		return false
	_ground = place.global_position * Vector3(1, 0, 1)
	_send_down()
	_point("SUPPLY DROP", _ground + Vector3.UP * 1.4)
	return true


func _send_down() -> void:
	_crate = LootContainer.new()
	_crate.data = DATA
	_crate.set_meta(&"crate", _name)
	_crate.position = _ground + Vector3.UP * HEIGHT
	add_child(_crate)
	_chute = _make_chute()
	_crate.add_child(_chute)
	var smoke := Fx.make_cloud([Color(0.75, 0.09, 0.05, 0.55), 42, 1.5, 1.9], 6.0, 16.0)
	smoke.one_shot = false
	smoke.explosiveness = 0.0
	(smoke.process_material as ParticleProcessMaterial).gravity = Vector3(0.25, 0.9, 0.1)
	smoke.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 24, 16))
	smoke.position.y = 1.1
	smoke.emitting = true
	_crate.add_child(smoke)
	Events.container_opened.connect(_on_opened)


func _own() -> Dictionary:
	return {"ground": _ground, "landed": _landed, "crate": _name}


## The crate comes down on every screen, with the same things in it.
func _mirror(state: Dictionary) -> void:
	if _crate == null:
		_ground = state.ground
		_name = state.crate
		_send_down()
		if state.landed:
			_crate.position.y = 0.1


func act(what: StringName, _number: int) -> void:
	if what == &"open":
		finish()


func _physics_process(delta: float) -> void:
	if _landed or _crate == null:
		return
	_crate.position.y = maxf(_crate.position.y - FALL * delta, 0.0)
	_crate.rotation.y += delta * 0.25
	if _crate.position.y <= 0.0:
		_landed = true
		_chute.queue_free()
		AudioManager.play_3d(preload("res://assets/audio/generated/slam.wav"), _ground, 0.0, 0.05, 14.0, 120.0)
		SkillFx.dust(self, _ground, 3.0)
		if remote:
			return
		Events.noise_emitted.emit(_ground, 55.0, self)
		_send_zombies(3 + mini(GameState.wave, 8) / 2, _ground)
		_send_zombies(3 + mini(GameState.wave, 8) / 2, _ground)


func progress() -> String:
	return "" if _landed else "Coming down"


func _on_opened(container: LootContainer) -> void:
	if container != _crate or is_done:
		return
	if remote:
		Net.plot.ask_job(self, &"open")
	else:
		finish()


## The emptied crate stays where it is.
func _cleanup() -> void:
	way.active = false


func _make_chute() -> MeshInstance3D:
	var k := MeshKit.new()
	var cloth := Color(0.33, 0.35, 0.24)
	k.lathe([Vector2(2.9, 0.0), Vector2(2.6, 0.75), Vector2(1.7, 1.4), Vector2(0.25, 1.75)], MeshKit.place(Vector3(0, 5.2, 0)), cloth, 0.0, 0.95, 12)
	k.lathe([Vector2(0.24, 1.7), Vector2(1.65, 1.35), Vector2(2.55, 0.7), Vector2(2.86, 0.0)], MeshKit.place(Vector3(0, 5.2, 0)), cloth * 0.6, 0.0, 0.95, 12)
	for i in 8:
		var a := TAU * i / 8.0
		k.rod(Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.4), Vector3(cos(a) * 2.8, 5.25, sin(a) * 2.8), 0.012, Color(0.7, 0.68, 0.6))
	var mi := MeshInstance3D.new()
	mi.mesh = k.commit()
	return mi
