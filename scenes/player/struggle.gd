## What a blow does to somebody. Most of the time the one that lands it holds on, always if there is no guard up or
## others are close. Then it is push or die: hammer the shove key, get a blade free, or have a friend hit it. Others
## within reach make it quicker, tired arms push less. One bite kills; with friends around it is down first, and
## whoever is helped up has the infection (see Wounds). A blow that doesn't become a grab makes the legs give way.
class_name Struggle
extends Node

signal started
signal ended(bitten: bool)

const PAUSE := 2.5                    ## seconds after one in which the next can only claw
const HOLDS_ON := 0.6                 ## chance that a blow from one alone becomes a grab
const CLOSE := 3.2                    ## metres; with a second one this near it always does
const TIME := 3.0                     ## seconds until it bites
const PUSH := 0.15                    ## how much one press is worth
const SLIPS := 0.2                    ## and how fast that is lost again, per second
const TIRED := 0.6                    ## of a push is left without any breath
const DEADLY := 9999.0
const REELS := 0.55                   ## seconds the legs give way after a blow
const PUSHED := 2.5
const HEARD := 13.0                   ## metres a struggle can be heard
const BLADE_AFTER := 0.8              ## seconds until a hand is free for the blade
const CROWDED := 0.25                  ## how much faster it goes for each other one within reach
const MOST := 3                       ## more than that don't get at them
const STAB := 170.0
const NEAR := 2.6
const FREED := 15.0                   ## damage by others that makes it let go
const BITE_SOUND := preload("res://assets/audio/generated/melee_hit.wav")

var zombie: Zombie                    ## who has got the player, or null
var progress := 0.0
var left := 0.0
var held := 0.0                       ## seconds it has had them

var _pause := 0.0
var _health := 0.0
var _which := 0                        # bodies are used again

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)
		return
	(func() -> void: _player.health.damaged.connect(_on_damaged)).call_deferred()


func active() -> bool:
	return zombie != null


func _on_damaged(info: DamageInfo) -> void:
	var z := info.source as Zombie
	if z == null or info.amount <= 0.0 or info.type != DamageInfo.Type.ZOMBIE or active() or _player.health.is_dead():
		return
	if _pause <= 0.0 and not z.data.boss and not z.data.special and z.global_position.distance_to(_player.global_position) < NEAR \
			and randf() < _chance(z):
		grab(z)
	else:
		_player.stagger(REELS, info.direction * Vector3(1, 0, 1) * PUSHED)


func _chance(z: Zombie) -> float:
	var base := HOLDS_ON
	if _player.weapons.is_open() or _player.is_reeling() or _player.stats.exhausted or _others(CLOSE, z) > 0:
		base = 1.0
	return base * _player.role.mult(&"grab_chance")


func grab(z: Zombie) -> void:
	zombie = z
	_which = z.generation
	progress = 0.0
	held = 0.0
	left = TIME * _player.role.mult(&"grab_time")
	_health = z.health.health
	z.seize(left + 1.0, &"grapple")
	_player.weapons.break_off()
	_player.let_go_of_ladder()
	_player.item_use.cancel()
	_player.velocity = Vector3.ZERO
	_player.model.take_hold(SurvivorModel.Hold.FEND, z, left, null)
	started.emit()
	Events.noise_emitted.emit(_player.global_position, HEARD, _player)


func _physics_process(delta: float) -> void:
	_pause -= delta
	if not active():
		return
	if not is_instance_valid(zombie) or not zombie.is_alive() or zombie.generation != _which or _player.health.is_dead():
		_finish(false)
		return
	if zombie.health.health < _health - FREED:          # somebody helped
		zombie.let_go(true)
		_finish(false)
		return
	left -= delta * (1.0 + CROWDED * mini(_others(1.9, zombie), MOST))
	held += delta
	_player.model.rotation.y = lerp_angle(_player.model.rotation.y, zombie.rotation.y + PI, 1.0 - exp(-12.0 * delta))
	progress = maxf(progress - SLIPS * delta, 0.0)
	if _player.can_look():
		if Input.is_action_just_pressed("shove") or Input.is_action_just_pressed("jump"):
			progress += PUSH * _player.role.mult(&"grab_strength") * lerpf(TIRED, 1.0, _player.stats.stamina / _player.stats.max_stamina)
			_player.camera_rig.add_recoil(deg_to_rad(randf_range(-0.8, 0.8)), deg_to_rad(randf_range(-1.2, 1.2)), 1.0)
		if Input.is_action_just_pressed("fire") and stab():
			return
	if progress >= 1.0:
		_throw_off()
	elif left <= 0.0:
		_bite()


## True once there is a blade and a hand free to use it.
func can_stab() -> bool:
	return active() and held >= BLADE_AFTER and Takedown.blade_of(_player) != null


## A blade in the pack ends it. True if it did.
func stab() -> bool:
	var knife := Takedown.blade_of(_player)
	if not can_stab():
		return false
	var z := zombie
	var away := (z.global_position - _player.global_position).normalized()
	var at := z.eye_position()
	var dealt := z.health.take_damage(DamageInfo.create(STAB * _player.role.mult(&"melee_damage"), DamageInfo.Type.MELEE, at, away, _player))
	Events.hit_confirmed.emit(at, dealt, true, not z.is_alive())
	AudioManager.play_2d(BITE_SOUND, -2.0, 0.1)
	_player.weapons.wear_out(knife, 3)
	if z.is_alive():
		z.let_go(true)
		z.add_knockback(away * 5.0)
	_finish(false)
	return true


## Who else is close enough to get a hand on the player.
func _others(within: float, but: Zombie) -> int:
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	return manager.alive_zombies().reduce(func(n: int, z: Zombie) -> int:
		return n + int(z != but and not z.is_unaware() and z.global_position.distance_to(_player.global_position) < within), 0) if manager else 0


func _throw_off() -> void:
	var z := zombie
	z.let_go(true)
	z.add_knockback((z.global_position - _player.global_position).normalized() * 9.0)
	_finish(false)


func _bite() -> void:
	var z := zombie
	_finish(true)
	z.let_go(true)
	z.add_knockback((z.global_position - _player.global_position).normalized() * 5.0)
	AudioManager.play_2d(BITE_SOUND, 0.0, 0.1)
	_player.wounds.bleed()
	_player.wounds.infect(Wounds.BITE)
	_player.wounds.mark("Bite", [&"left arm", &"right arm", &"chest"] as Array[StringName])
	Events.notice.emit("Its teeth went in", HudDraw.RED)
	_pause = PAUSE
	_player.health.take_damage(DamageInfo.create(DEADLY, DamageInfo.Type.ZOMBIE, _player.get_shoulder_position(), Vector3.FORWARD, null))


func _finish(bitten: bool) -> void:
	zombie = null
	_player.model.let_go()
	_player.weapons.redraw()
	_pause = PAUSE
	ended.emit(bitten)
