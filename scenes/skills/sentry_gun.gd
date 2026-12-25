## Automatic gun on a tripod. Shoots the nearest zombie it can see until its battery is empty.
## Zombies ignore it and walk past.
class_name SentryGun
extends Node3D

signal fired

const SHOT := preload("res://assets/audio/generated/sentry_shot.wav")
const DEPLOY := preload("res://assets/audio/generated/build_place.wav")
const POWER_DOWN := preload("res://assets/audio/generated/sentry_off.wav")
const FIRE_INTERVAL := 0.2
const LOOK_INTERVAL := 0.25
const TURN := 9.0                   ## radians per second

var damage := 16.0
var reach := 17.0
var time_left := 25.0               ## INF = runs for good
var carrier := RID()                ## the car it is bolted to, which isn't in its way
var rounds := -1                    ## shots left, -1 = as many as it likes

var _target: Zombie
var _look := 0.0
var _fire := 0.6                    # a moment to unfold
var _head: Node3D
var _flash := MuzzleFlash.new()
var _manager: ZombieManager
var _ghost := Net.ghost               # a friend's, for show
## Part of a building or a car: the host's one does the shooting.
var fixed := false


func _ready() -> void:
	add_to_group("sentry")
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	_head = _build()
	_flash.position = Vector3(0, 0.02, -0.56)
	_head.add_child(_flash)
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(DEPLOY, global_position, 0.0, 0.05, 6.0, 40.0)


func _build() -> Node3D:
	return SentryModel.create(self).get_node("Head")


func _physics_process(delta: float) -> void:
	Net.as_ghost(_ghost or (fixed and Net.guest), global_position, _live.bind(delta))


func _live(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		_switch_off()
		return
	if rounds == 0:
		_head.rotation.x = lerpf(_head.rotation.x, -0.45, delta * 3.0)      # hangs its head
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
	if rounds > 0:
		rounds -= 1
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
	fired.emit()


func _is_target(z: Zombie) -> bool:
	return z != null and z.is_alive() and not z.is_hacked() and z.global_position.distance_to(global_position) <= reach


func _find_target() -> Zombie:
	var best: Zombie = null
	var best_distance := reach
	for z in _manager.alive_zombies():
		var d := z.global_position.distance_to(global_position)
		if d < best_distance and not z.is_hacked() and _can_see(z):
			best = z
			best_distance = d
	return best


func _can_see(z: Zombie) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			_head.global_position, z.eye_position(), Layers.WORLD, [carrier] if carrier.is_valid() else [])).is_empty()


func _switch_off() -> void:
	set_physics_process(false)
	AudioManager.play_3d(POWER_DOWN, global_position, -4.0, 0.03, 6.0, 40.0)
	Fx.impact(global_position + Vector3.UP * SentryModel.HEAD_HEIGHT, Vector3.UP, &"metal", false)
	var tw := create_tween()
	tw.tween_property(_head, "rotation:x", -0.6, 0.35)
	tw.tween_property(self, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.5)
	tw.tween_callback(queue_free)
