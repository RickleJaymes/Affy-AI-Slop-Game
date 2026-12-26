## A push with whatever is in the hands: whoever is right in front stumbles back, and there is room to shoot.
class_name Shove
extends Node

signal shoved

const COST := 24.0                    ## stamina
const PAUSE := 0.7                    ## seconds between two
const LENGTH := 0.42                  ## of the move
const LANDS := 0.1
const REACH := 2.4
const WIDTH := 0.35                   ## cosine of the angle to either side
const FORCE := 11.0
const HEAVY := 550.0                  ## health from which on they only sway
const SOUND := preload("res://assets/audio/generated/swing.wav")
const HIT_SOUND := preload("res://assets/audio/generated/melee_hit.wav")

var _time := 100.0
var _landed := true

@onready var _player := get_parent() as Player


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shove") and _player.has_control() and _player.takedown.target == null \
			and not (_player.interactor.offers(&"repair") and _in_front().is_empty()):
		push()


## False if it is too soon or the player is out of breath.
func push() -> bool:
	if _time < PAUSE or not _player.has_control() or not _player.stats.try_spend(COST * _player.role.mult(&"melee_stamina")):
		return false
	start()
	shoved.emit()
	return true


func start() -> void:
	_time = 0.0
	_landed = false
	_player.weapons.combat_timer = maxf(_player.weapons.combat_timer, LENGTH)
	AudioManager.play_3d(SOUND, _player.get_shoulder_position(), -4.0, 0.12, 5.0, 25.0)


## How far the arms are out, 0..1.
func reach() -> float:
	if _time >= LENGTH:
		return 0.0
	return smoothstep(0.0, LANDS, _time) * (1.0 - smoothstep(LANDS + 0.08, LENGTH, _time))


func _physics_process(delta: float) -> void:
	_time += delta
	if not _landed and _time >= LANDS:
		_landed = true
		if not _player is Teammate:           # that is up to their own computer
			_land()


## Everybody within reach of the arms.
func _in_front() -> Array[Zombie]:
	var out: Array[Zombie] = []
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	if manager == null:
		return out
	var ahead := -_player.camera_rig.camera.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	for z in manager.alive_zombies():
		var to := z.global_position - _player.global_position
		if absf(to.y) > 1.6:
			continue
		to.y = 0.0
		if to.length() > REACH + _player.role.bonus(&"shove_reach") or (to.length() > 0.5 and to.normalized().dot(ahead) < WIDTH):
			continue
		out.append(z)
	return out


func _land() -> void:
	var there := _in_front()
	for z in there:
		var away := (z.global_position - _player.global_position) * Vector3(1, 0, 1)
		hit(z, away.normalized() if away.length() > 0.1 else _player.global_basis.z)
	if there:
		AudioManager.play_2d(HIT_SOUND, -5.0, 0.12)
		_player.camera_rig.add_recoil(deg_to_rad(-0.5), deg_to_rad(randf_range(-0.6, 0.6)), 1.0)
		Events.noise_emitted.emit(_player.global_position, 8.0, _player)


func hit(z: Zombie, away: Vector3) -> void:
	var damage := _player.role.bonus(&"shove_damage")
	if damage > 0.0:
		var at := z.global_position + Vector3.UP * 1.2
		var dealt := z.health.take_damage(DamageInfo.create(damage, DamageInfo.Type.MELEE, at, away, _player))
		Fx.damage_number(at, dealt, false, not z.is_alive())
	if not z.is_alive():
		return
	var heavy := z.data.boss or z.data.max_health >= HEAVY
	z.add_knockback(away * FORCE * (0.35 if heavy else 1.0))
	if not heavy:
		z.stagger()
