## Quiet kills. One press from behind on somebody dead who has no idea: an arm around the neck, a hand over the
## mouth and the blade goes in. With a knife it is over in a moment and makes no sound. With bare hands it takes
## long, and whoever is close hears it. There is no way back once it has begun.
class_name Takedown
extends Node

signal began(victim: Zombie, seconds: float)
signal finished(killed: bool)

const LENGTH := 1.3                   ## seconds with a small knife; every other weapon has its own time
const BARE := 2.9
const DIES := 0.6                     ## share of it after which it is dead
const REACH := 2.0
const ARMS := 0.7                     ## metres between the two
const BEHIND := 0.2                   ## cosine: anywhere but in front of it
const BARE_NOISE := 7.0
const HEAVY_SHARE := 0.55             ## what it does to the big ones instead of killing them
const XP := 12
const SOUND := preload("res://assets/audio/generated/quiet_kill.wav")
const GRAB_SOUND := preload("res://assets/audio/generated/cloth_rip.wav")

var target: Zombie                    ## who could be next
var victim: Zombie                    ## who is being killed right now
var time := 0.0
var length := 1.0

var _blade: ItemStack
var _done := false
var _which := 0                        # bodies are used again

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)


func active() -> bool:
	return victim != null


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
	return "Kill it quietly" if blade_of(_player) else "Strangle it  ·  slow"


func _physics_process(delta: float) -> void:
	if active():
		_go_on(delta)
		return
	target = _look() if _player.has_control() and _player.is_on_floor() and not _player.is_sprinting and not _player.builder.is_active() else null
	if target and Input.is_action_just_pressed("shove"):
		start(target)


func start(z: Zombie) -> void:
	victim = z
	_which = z.generation
	target = null
	time = 0.0
	_done = false
	_blade = blade_of(_player)
	length = seconds()
	z.seize(length + 0.3)
	_player.item_use.cancel()
	_player.model.take_hold(SurvivorModel.Hold.KILL, z, length, _blade.item.weapon if _blade else null)
	AudioManager.play_3d(GRAB_SOUND, z.global_position + Vector3.UP * 1.4, -12.0, 0.1, 3.0, 10.0)
	began.emit(z, length)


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
	if not z.is_unaware() or z.data.boss or z.is_frozen():
		return false
	var to := _player.global_position - z.global_position
	if absf(to.y) > 1.2:
		return false
	to.y = 0.0
	if to.length() > REACH:
		return false
	var look := -_player.camera_rig.camera.global_basis.z
	return to.normalized().dot(-z.global_basis.z) < BEHIND and Vector3(look.x, 0, look.z).normalized().dot(-to.normalized()) > 0.1


func _go_on(delta: float) -> void:
	if not is_instance_valid(victim) or _player.health.is_dead() or _player.struggle.active():
		_end(false)
		return
	time += delta
	if not _done:
		var back := victim.global_basis.z
		var goal := victim.global_position + back * ARMS
		var way := (goal - _player.global_position) * Vector3(1, 0, 1)
		_player.velocity = (way * 12.0).limit_length(4.5) + Vector3.UP * _player.velocity.y
		_player.model.rotation.y = lerp_angle(_player.model.rotation.y, victim.rotation.y, 1.0 - exp(-14.0 * delta))
		_player.weapons.combat_timer = 0.0
		if time >= length * DIES:
			_done = true
			kill()
	if time >= length:
		_end(_done)


func _end(killed: bool) -> void:
	victim = null
	_player.model.let_go()
	_player.weapons.redraw()
	finished.emit(killed)


func kill() -> void:
	var z := victim
	if not z.is_alive() or z.generation != _which:
		return
	var away := (z.global_position - _player.global_position).normalized()
	var heavy := z.data.elite or z.data.max_health >= 700.0
	var amount := z.health.max_health * HEAVY_SHARE if heavy else 99999.0
	var info := DamageInfo.create(amount, DamageInfo.Type.MELEE, z.eye_position(), away, _player)
	info.impulse = 0.4
	if heavy:
		z.let_go(true)
	z.health.take_damage(info)
	AudioManager.play_3d(SOUND, z.global_position + Vector3.UP, -4.0, 0.08, 4.0, 14.0)
	if _blade:
		Fx.impact(z.eye_position() - Vector3.UP * 0.15, -away, &"flesh", false)
		_player.weapons.wear_out(_blade, 1)
	else:
		Events.noise_emitted.emit(_player.global_position, BARE_NOISE * _player.role.mult(&"noise"), z)
	if not z.is_alive():
		Events.quiet_kill.emit()
		_player.role.add_xp(XP)
		_player.health.heal(_player.role.bonus(&"quiet_heal"))
		_player.stats.restore(_player.role.bonus(&"quiet_stamina"))
