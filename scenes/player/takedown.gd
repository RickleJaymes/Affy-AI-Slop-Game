## Quiet kills. Behind somebody dead who has no idea: hold the shove key. With a knife it takes a second and
## makes no sound; with bare hands it takes long, and somebody close by may hear it.
class_name Takedown
extends Node

signal finished(killed: bool)

const REACH := 1.75
const BEHIND := 0.25                  ## cosine: anywhere but in front of it
const BARE := 3.4                     ## seconds without a blade
const BARE_NOISE := 6.0
const HEAVY_SHARE := 0.55             ## what it does to the big ones instead of killing them
const XP := 12
const SOUND := preload("res://assets/audio/generated/quiet_kill.wav")

var target: Zombie                    ## who could be next
var victim: Zombie                    ## who is being killed right now
var time := 0.0
var length := 1.0

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)


func active() -> bool:
	return victim != null


func progress() -> float:
	return clampf(time / length, 0.0, 1.0) if active() else -1.0


## The fastest blade in the backpack, or null.
static func blade_of(p: Player) -> ItemStack:
	var best: ItemStack = null
	for s in p.inventory.slots:
		if s and s.item.is_weapon() and s.item.weapon.takedown_time > 0.0 and (best == null or s.item.weapon.takedown_time < best.item.weapon.takedown_time):
			best = s
	return best


func seconds() -> float:
	var blade := blade_of(_player)
	return (blade.item.weapon.takedown_time if blade else BARE) / _player.role.mult(&"takedown_speed")


func prompt() -> String:
	var blade := blade_of(_player)
	return "Kill it quietly  (%s)" % (blade.item.display_name.to_lower() if blade else "bare hands, slow")


func _physics_process(delta: float) -> void:
	if active():
		_go_on(delta)
		return
	target = _look() if _player.has_control() and _player.is_on_floor() and not _player.is_sprinting and not _player.builder.is_active() else null
	if target and Input.is_action_just_pressed("shove"):
		start(target)


func start(z: Zombie) -> void:
	victim = z
	target = null
	time = 0.0
	length = seconds()
	z.seize(length + 0.4)
	_player.weapons.interrupt()
	_player.item_use.cancel()


func _look() -> Zombie:
	if Engine.get_physics_frames() % 4 != 0:
		return target if is_instance_valid(target) and fits(target) else null
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	if manager == null:
		return null
	var best: Zombie = null
	for z in manager.alive_zombies():
		if fits(z) and (best == null or z.global_position.distance_to(_player.global_position) < best.global_position.distance_to(_player.global_position)):
			best = z
	return best


func fits(z: Zombie) -> bool:
	if not z.is_unaware() or z.alarm >= 0.8 or z.data.boss or z.is_frozen():
		return false
	var to := _player.global_position - z.global_position
	if absf(to.y) > 1.2:
		return false
	to.y = 0.0
	if to.length() > REACH:
		return false
	var look := -_player.camera_rig.camera.global_basis.z
	return to.normalized().dot(-z.global_basis.z) < BEHIND and Vector3(look.x, 0, look.z).normalized().dot(-to.normalized()) > 0.2


func _go_on(delta: float) -> void:
	if not is_instance_valid(victim) or not victim.is_alive() or _player.health.is_dead():
		victim = null
		finished.emit(false)
		return
	if not Input.is_action_pressed("shove") or not _player.can_look() or _player.struggle.active() or victim.global_position.distance_to(_player.global_position) > REACH + 1.0:
		victim.let_go(true)
		victim = null
		finished.emit(false)
		return
	time += delta
	_player.velocity = Vector3.ZERO
	if time >= length:
		kill()


func kill() -> void:
	var z := victim
	victim = null
	var blade := blade_of(_player)
	var away := (z.global_position - _player.global_position).normalized()
	var heavy := z.data.elite or z.data.max_health >= 700.0
	var amount := z.health.max_health * HEAVY_SHARE if heavy else 99999.0
	var info := DamageInfo.create(amount, DamageInfo.Type.MELEE, z.eye_position(), away, _player)
	info.is_headshot = blade != null
	if heavy:
		z.let_go(true)
	var dealt := z.health.take_damage(info)
	Events.hit_confirmed.emit(z.eye_position(), minf(dealt, z.health.max_health), true, not z.is_alive())
	AudioManager.play_3d(SOUND, z.global_position + Vector3.UP, -4.0, 0.08, 4.0, 14.0)
	if blade:
		_player.weapons.wear_out(blade, 1)
	else:
		Events.noise_emitted.emit(_player.global_position, BARE_NOISE * _player.role.mult(&"noise"), z)
	if not z.is_alive():
		Events.quiet_kill.emit()
		_player.role.add_xp(XP)
		_player.health.heal(_player.role.bonus(&"quiet_heal"))
		_player.stats.restore(_player.role.bonus(&"quiet_stamina"))
	finished.emit(not z.is_alive())
