## Automatic gun on a tripod. Shoots the nearest zombie it can see until its battery is empty.
## Zombies ignore it and walk past.
class_name SentryGun
extends Node3D

const SHOT := preload("res://assets/audio/generated/sentry_shot.wav")
const DEPLOY := preload("res://assets/audio/generated/build_place.wav")
const POWER_DOWN := preload("res://assets/audio/generated/sentry_off.wav")
const FIRE_INTERVAL := 0.2
const LOOK_INTERVAL := 0.25
const HEAD_HEIGHT := 0.78
const TURN := 9.0                   ## radians per second

var damage := 16.0
var reach := 17.0
var time_left := 25.0

var _target: Zombie
var _look := 0.0
var _fire := 0.6                    # a moment to unfold
var _head := Node3D.new()
var _flash := MuzzleFlash.new()
var _manager: ZombieManager

static var _stand_mesh: Mesh
static var _head_mesh: Mesh


func _ready() -> void:
	add_to_group("sentry")
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	if _stand_mesh == null:
		_make_meshes()
	_add_mesh(self, _stand_mesh)
	_head.position.y = HEAD_HEIGHT
	add_child(_head)
	_add_mesh(_head, _head_mesh)
	_flash.position = Vector3(0, 0.02, -0.56)
	_head.add_child(_flash)
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(DEPLOY, global_position, 0.0, 0.05, 6.0, 40.0)


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		_switch_off()
		return
	_look -= delta
	_fire -= delta
	if _look <= 0.0 or not _is_target(_target):
		_look = LOOK_INTERVAL
		_target = _find_target()
	if _target == null:
		_head.rotation.y += delta * 0.7      # sweeps while idle
		_head.rotation.x = lerpf(_head.rotation.x, 0.0, delta * 4.0)
		return
	var to := (_target.global_position + Vector3.UP * 1.15 * _target.data.height_scale) - _head.global_position
	var local := global_basis.inverse() * to
	var yaw := atan2(-local.x, -local.z)
	_head.rotation.y = rotate_toward(_head.rotation.y, yaw, TURN * delta)
	_head.rotation.x = rotate_toward(_head.rotation.x, atan2(local.y, Vector2(local.x, local.z).length()), TURN * delta)
	if _fire <= 0.0 and absf(angle_difference(_head.rotation.y, yaw)) < 0.08:
		_shoot(to.normalized())


func _shoot(dir: Vector3) -> void:
	_fire = FIRE_INTERVAL
	var muzzle := _head.global_transform * _flash.position
	var at := _target.global_position + Vector3.UP * randf_range(0.95, 1.35) * _target.data.height_scale
	Fx.tracer(muzzle, at)
	Fx.impact(at, -dir, &"flesh", false)
	_flash.flash()
	AudioManager.play_3d(SHOT, muzzle, -3.0, 0.05, 9.0, 80.0)
	var info := DamageInfo.create(damage, DamageInfo.Type.BULLET, at, dir, null)
	info.impulse = 1.0
	var dealt := _target.health.take_damage(info)
	Fx.damage_number(at, dealt, false, not _target.is_alive())
	Events.noise_emitted.emit(global_position, 18.0, self)


func _is_target(z: Zombie) -> bool:
	return z != null and z.is_alive() and z.global_position.distance_to(global_position) <= reach


func _find_target() -> Zombie:
	var best: Zombie = null
	var best_distance := reach
	for z in _manager.alive_zombies():
		var d := z.global_position.distance_to(global_position)
		if d < best_distance and _can_see(z):
			best = z
			best_distance = d
	return best


func _can_see(z: Zombie) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			_head.global_position, z.eye_position(), Layers.WORLD)).is_empty()


func _switch_off() -> void:
	set_physics_process(false)
	AudioManager.play_3d(POWER_DOWN, global_position, -4.0, 0.03, 6.0, 40.0)
	Fx.impact(global_position + Vector3.UP * HEAD_HEIGHT, Vector3.UP, &"metal", false)
	var tw := create_tween()
	tw.tween_property(_head, "rotation:x", -0.6, 0.35)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.5)
	tw.tween_callback(queue_free)


func _add_mesh(parent: Node3D, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 70.0
	parent.add_child(mi)


static func _make_meshes() -> void:
	var steel := Color(0.3, 0.31, 0.33)
	var dark := Color(0.06, 0.065, 0.07)
	var paint := Color(0.5, 0.3, 0.05)
	var stand := MeshKit.new()
	for i in 3:
		var out := Vector3(sin(i * TAU / 3.0), 0, -cos(i * TAU / 3.0))
		stand.rod(out * 0.4 + Vector3.UP * 0.02, Vector3.UP * 0.58, 0.018, steel, 0.8, 0.45)
		stand.block(Vector3(0.08, 0.025, 0.08), MeshKit.place(out * 0.4 + Vector3.UP * 0.012), dark, 0.0, 0.9, 0.006)
	stand.rod(Vector3(0, 0.42, 0), Vector3(0, HEAD_HEIGHT - 0.06, 0), 0.035, dark, 0.6, 0.5, 12)
	_stand_mesh = stand.commit()
	var head := MeshKit.new()
	head.block(Vector3(0.2, 0.17, 0.32), MeshKit.place(Vector3(0, 0.02, 0.02)), paint, 0.2, 0.55, 0.02)
	head.block(Vector3(0.11, 0.15, 0.2), MeshKit.place(Vector3(-0.16, 0.0, 0.05)), Color(0.12, 0.15, 0.09), 0.1, 0.6, 0.01)   # ammo box
	head.block(Vector3(0.05, 0.05, 0.09), MeshKit.place(Vector3(0.06, 0.13, -0.06)), dark, 0.2, 0.3, 0.008)       # camera
	head.rod(Vector3(0.06, 0.13, -0.104), Vector3(0.06, 0.13, -0.112), 0.016, Color(0.7, 0.05, 0.03), 0.0, 0.15, 12)
	for x: float in [-0.032, 0.032]:
		head.rod(Vector3(x, 0.02, -0.12), Vector3(x, 0.02, -0.52), 0.015, dark, 0.8, 0.35, 10)
	head.block(Vector3(0.11, 0.06, 0.05), MeshKit.place(Vector3(0, 0.02, -0.3)), steel, 0.8, 0.4, 0.008)
	_head_mesh = head.commit()
