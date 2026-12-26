## One of the dead that gets to somebody has them. Then it is push or be bitten: hammer the shove key, stab it
## with a knife, or hope that a friend is close. Others that arrive meanwhile make it quicker. A bite takes half
## of what there is, and it starts the clock (see Wounds).
class_name Struggle
extends Node

signal started
signal ended(bitten: bool)

const PAUSE := 2.5                    ## seconds after one in which the next can only claw
const TIME := 3.0                     ## seconds until it bites
const PUSH := 0.13                    ## how much one press is worth
const SLIPS := 0.2                    ## and how fast that is lost again, per second
const BITE_DAMAGE := 55.0
const CROWDED := 0.8                   ## how much faster it goes for each other one within reach
const STAB := 170.0
const NEAR := 2.6
const FREED := 45.0                   ## damage by others that makes it let go
const BITE_SOUND := preload("res://assets/audio/generated/melee_hit.wav")

var zombie: Zombie                    ## who has got the player, or null
var progress := 0.0
var left := 0.0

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
	if z == null or info.type != DamageInfo.Type.ZOMBIE or active() or _pause > 0.0 or _player.vehicle or _player.health.is_dead() \
			or z.data.boss or z.data.special or z.global_position.distance_to(_player.global_position) > NEAR:
		return
	if randf() < _player.role.mult(&"grab_chance"):
		grab(z)


func grab(z: Zombie) -> void:
	zombie = z
	_which = z.generation
	progress = 0.0
	left = TIME * _player.role.mult(&"grab_time")
	_health = z.health.health
	z.seize(left + 1.0, &"grapple")
	_player.weapons.interrupt()
	_player.item_use.cancel()
	_player.velocity = Vector3.ZERO
	if _player.on_vehicle:                      # and down from there
		_player.velocity = ((z.global_position - _player.global_position) * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 1.5
	_player.model.take_hold(SurvivorModel.Hold.FEND, z, left, null)
	started.emit()


func _physics_process(delta: float) -> void:
	_pause -= delta
	if not active():
		return
	if not is_instance_valid(zombie) or not zombie.is_alive() or zombie.generation != _which or _player.health.is_dead() or _player.vehicle:
		_finish(false)
		return
	if zombie.health.health < _health - FREED:          # somebody helped
		zombie.let_go(true)
		_finish(false)
		return
	left -= delta * (1.0 + CROWDED * _others())
	_player.model.rotation.y = lerp_angle(_player.model.rotation.y, zombie.rotation.y + PI, 1.0 - exp(-12.0 * delta))
	progress = maxf(progress - SLIPS * delta, 0.0)
	if _player.can_look():
		if Input.is_action_just_pressed("shove") or Input.is_action_just_pressed("jump"):
			progress += PUSH * _player.role.mult(&"grab_strength")
			_player.camera_rig.add_recoil(deg_to_rad(randf_range(-0.8, 0.8)), deg_to_rad(randf_range(-1.2, 1.2)), 1.0)
		if Input.is_action_just_pressed("fire") and stab():
			return
	if progress >= 1.0:
		_throw_off()
	elif left <= 0.0:
		_bite()


## A short blade in the pack ends it at once. True if there was one.
func stab() -> bool:
	var knife := Takedown.blade_of(_player)
	if knife == null or not active():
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
func _others() -> int:
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	return manager.alive_zombies().reduce(func(n: int, z: Zombie) -> int:
		return n + int(z != zombie and not z.is_unaware() and z.global_position.distance_to(_player.global_position) < 1.9), 0) if manager else 0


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
	_player.health.take_damage(DamageInfo.create(BITE_DAMAGE * ZombieManager.fury, DamageInfo.Type.ZOMBIE, _player.get_shoulder_position(), Vector3.FORWARD, z))
	AudioManager.play_2d(BITE_SOUND, 0.0, 0.1)
	_player.wounds.bleed()
	_player.wounds.infect(Wounds.BITE)
	_player.wounds.mark("Bite", [&"left arm", &"right arm", &"chest"] as Array[StringName])
	Events.notice.emit("It bit you", HudDraw.RED)


func _finish(bitten: bool) -> void:
	zombie = null
	_player.model.let_go()
	_player.weapons.redraw()
	_pause = PAUSE
	ended.emit(bitten)
