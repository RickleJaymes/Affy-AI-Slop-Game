## Lapper's drone: hovers over his shoulder and shoots at whatever he shoots at, else at whatever comes closest.
class_name Drone
extends SentryGun

const HUM := preload("res://assets/audio/generated/drone_hum.wav")
const UP := 2.35                    ## metres over his feet
const ASIDE := 0.95
const CATCH_UP := 5.0
const MINDS_HIM := 2.5              ## seconds it stays on what he shot at

static var _body_mesh: Mesh
static var _rotor_mesh: Mesh
static var _barrel_mesh: Mesh

var follow: Player
var place := 0                      ## the second one flies on the other side

var _rotors: Array[Node3D] = []
var _hull := Node3D.new()
var _age := randf() * 5.0
var _hum := AudioStreamPlayer3D.new()


func _build() -> Node3D:
	add_to_group("drone")
	if _body_mesh == null:
		_make_meshes()
	add_child(_hull)
	SentryModel._add_mesh(_hull, _body_mesh)
	for i in 4:
		var r := Node3D.new()
		r.position = _arm(i) + Vector3.UP * 0.05
		_hull.add_child(r)
		SentryModel._add_mesh(r, _rotor_mesh)
		_rotors.append(r)
	var head := Node3D.new()
	head.position = Vector3(0, -0.07, 0)
	add_child(head)
	SentryModel._add_mesh(head, _barrel_mesh)
	_flash.position = Vector3(0, 0, -0.3)
	_hum.stream = HUM
	_hum.unit_size = 3.0
	_hum.volume_db = -10.0
	_hum.max_distance = 30.0
	_hum.bus = AudioManager.EFFECTS
	add_child(_hum)
	_hum.play()
	return head


static func _arm(i: int) -> Vector3:
	var a := PI * 0.25 + i * PI * 0.5
	return Vector3(sin(a), 0, cos(a)) * 0.24


static func _make_meshes() -> void:
	var dark := Color(0.05, 0.055, 0.06)
	var shell := Color(0.3, 0.29, 0.27)
	var b := MeshKit.new()
	b.block(Vector3(0.17, 0.07, 0.25), MeshKit.place(Vector3.ZERO), shell, 0.1, 0.5, 0.02)
	b.block(Vector3(0.1, 0.03, 0.15), MeshKit.place(Vector3(0, 0.045, 0.01)), dark, 0.2, 0.4, 0.01)
	b.block(Vector3(0.06, 0.012, 0.03), MeshKit.place(Vector3(0, 0.062, -0.03)), Color(0.1, 0.5, 0.38), 0.0, 0.3, 0.003)
	for i in 4:
		var at := _arm(i)
		b.rod(at * 0.25, at, 0.012, dark, 0.3, 0.5, 8)
		b.rod(at - Vector3.UP * 0.02, at + Vector3.UP * 0.045, 0.02, shell, 0.5, 0.4, 10)
	for x: float in [-0.07, 0.07]:
		b.rod(Vector3(x, -0.03, 0.09), Vector3(x * 1.3, -0.12, 0.1), 0.007, dark, 0.3, 0.6, 6)
		b.rod(Vector3(x, -0.03, -0.07), Vector3(x * 1.3, -0.12, -0.08), 0.007, dark, 0.3, 0.6, 6)
		b.rod(Vector3(x * 1.3, -0.12, -0.13), Vector3(x * 1.3, -0.12, 0.14), 0.007, dark, 0.3, 0.6, 6)
	_body_mesh = b.commit()
	var r := MeshKit.new()
	r.block(Vector3(0.24, 0.004, 0.018), MeshKit.place(Vector3.ZERO, Vector3(0.12, 0, 0)), dark, 0.0, 0.6, 0.001)
	_rotor_mesh = r.commit()
	var g := MeshKit.new()
	g.block(Vector3(0.05, 0.05, 0.08), MeshKit.place(Vector3.ZERO), dark, 0.4, 0.4, 0.01)
	g.rod(Vector3(0, 0, -0.03), Vector3(0, 0, -0.27), 0.011, dark, 0.8, 0.35, 10)
	g.rod(Vector3(0.036, 0.004, -0.02), Vector3(0.036, 0.004, -0.045), 0.011, Color(0.7, 0.05, 0.03), 0.0, 0.15, 10)
	_barrel_mesh = g.commit()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(follow) or follow.is_queued_for_deletion():
		queue_free()
		return
	_age += delta
	_fly(delta)
	super(delta)


func _process(delta: float) -> void:
	for i in _rotors.size():
		_rotors[i].rotation.y += delta * (47.0 if i % 2 else -47.0)


func _fly(delta: float) -> void:
	var side := -ASIDE if place % 2 == 0 else ASIDE + 0.5
	var turn := Basis(Vector3.UP, follow.camera_rig.yaw)
	var head := follow.global_position + Vector3.UP * 1.5
	var goal := follow.global_position + turn * Vector3(side, UP + 0.07 * sin(_age * 2.3) + 0.2 * place, -0.5 + 0.1 * sin(_age * 1.3))
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head, goal, Layers.WORLD | Layers.STRUCTURE))
	if wall:
		goal = wall.position + (head - goal).normalized() * 0.3
	var before := global_position
	if global_position.distance_to(goal) > 12.0:
		global_position = goal
		reset_physics_interpolation()
	global_position = global_position.lerp(goal, 1.0 - exp(-CATCH_UP * delta))
	var speed := (global_position - before) / delta
	_hull.rotation.x = lerpf(_hull.rotation.x, clampf(speed.z * 0.05, -0.4, 0.4), delta * 6.0)
	_hull.rotation.z = lerpf(_hull.rotation.z, clampf(-speed.x * 0.05, -0.4, 0.4), delta * 6.0)


func _find_target() -> Zombie:
	var his := follow.role.focus
	if is_instance_valid(his) and Time.get_ticks_msec() - follow.role.focus_at < MINDS_HIM * 1000.0 and _is_target(his) and _can_see(his):
		return his
	return super()


## A newer one takes over.
func recall() -> void:
	time_left = 0.0
	remove_from_group("drone")


func _switch_off() -> void:
	set_physics_process(false)
	remove_from_group("drone")
	remove_from_group("sentry")
	AudioManager.play_3d(POWER_DOWN, global_position, -8.0, 0.03, 5.0, 30.0)
	_hum.stop()
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y + 1.6, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(self, "scale", Vector3.ONE * 0.05, 0.6)
	tw.tween_callback(queue_free)
