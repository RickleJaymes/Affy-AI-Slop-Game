## Somebody from town who came to help: stands their ground and shoots at whatever comes close.
class_name Ally
extends Npc

const REACH := 24.0
const TURN := 5.0

var weapon: WeaponData

var _target: Zombie
var _look := 0.0
var _fire := 1.2
var _manager: ZombieManager


static func join(parent: Node, p_data: NpcData, at: Vector3, p_weapon: StringName) -> Ally:
	var a := Ally.new()
	a.data = p_data
	a.name = "Ally_" + p_data.id
	a.weapon = Items.get_item(p_weapon).weapon
	parent.add_child(a)
	a.global_position = at
	return a


func _ready() -> void:
	super()
	remove_from_group("npc")            # the one in town is still the one to talk to
	collision_layer = 0                 # nobody gets stuck on a friend
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	_model.arm(weapon)


## No bulb on a cord out here.
func _hang_lamp() -> void:
	pass


func _physics_process(delta: float) -> void:
	_time += delta
	_busy = maxf(_busy - delta, 0.0)
	_look -= delta
	_fire -= delta
	if _look <= 0.0 or not _in_reach(_target):
		_look = 0.4
		_target = _find()
	_model.pointing = _target != null
	_model.watching = _target != null
	if _target == null:
		return
	var at := _target.global_position + Vector3.UP * 1.2 * _target.data.height_scale
	_model.point_at = at
	_model.look_at_point = at
	var to := global_transform.affine_inverse() * at
	var yaw := atan2(-to.x, -to.z)
	_turn = rotate_toward(_turn, yaw, delta * TURN)
	_model.rotation.y = _turn
	if _fire <= 0.0 and absf(angle_difference(_turn, yaw)) < 0.15:
		_shoot(at)


func _shoot(at: Vector3) -> void:
	_fire = maxf(0.75, 1.0 / maxf(weapon.fire_rate, 0.1)) * randf_range(0.9, 1.35)
	var from := _model.muzzle()
	var dir := (at - from).normalized()
	Fx.tracer(from, at)
	Fx.impact(at, -dir, &"flesh", false)
	AudioManager.play_3d(weapon.fire_sound, from, -4.0, 0.06, 9.0, 80.0)
	var info := DamageInfo.create(70.0, DamageInfo.Type.BULLET, at, dir, null)
	info.impulse = 2.0
	Net.as_ghost(Net.guest, from, func() -> void:         # the host's friend does the killing
		Fx.damage_number(at, _target.health.take_damage(info), false, not _target.is_alive()))


func _in_reach(z: Zombie) -> bool:
	return is_instance_valid(z) and z.is_alive() and not z.is_hacked() and z.global_position.distance_to(global_position) <= REACH


func _find() -> Zombie:
	var best: Zombie = null
	var nearest := REACH
	for z in _manager.alive_zombies():
		var d := z.global_position.distance_to(global_position)
		if d < nearest and not z.is_hacked() and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				global_position + Vector3.UP * 1.5, z.eye_position(), Layers.WORLD)).is_empty():
			best = z
			nearest = d
	return best
