## Quiet kills. From close behind, on somebody dead who has no idea: one press puts an arm around the neck and a hand
## over the mouth. The second one has to come at the right moment, when the head is back far enough. Too early or too late
## and it twists out, turns around and knows. With bare hands there are two such moments, and whoever is close hears it.
## Straight behind it, crouched, with nothing on its mind: that leaves the most time.
## Or drag it off first: around a corner, where none of the others see it happen.
class_name Takedown
extends Node

signal began(victim: Zombie, seconds: float)
signal finished(killed: bool)
signal hauled(victim: Zombie, seconds: float)
signal beaten(good: bool)              ## a press while it was held, or none in time

const LENGTH := 1.3                   ## seconds with a small knife; every other weapon has its own time
const BARE := 2.9
const DIES := 0.6                     ## share of it after which it is dead
const REACH := 1.7
const ARMS := 0.7                     ## metres between the two
const BEHIND := -0.4                  ## cosine: this far round its back one has to be
const UNEASY := 0.4                   ## alarm from which on it would turn around at the first touch
const WINDOW := 0.3                   ## seconds in which the second press counts, with everything right
const SLOPPY := 0.55                  ## share of it that is left with nothing right
const SOONEST := 0.5                  ## seconds before that moment can come
const FUMBLE_NOISE := 9.0
const FUMBLED := 0.35                 ## seconds the player needs to get steady again
const BARE_NOISE := 7.0
const HEAVY_SHARE := 0.55             ## what it does to the big ones instead of killing them
const XP := 12
const HAUL := 14.0                    ## seconds until it works itself loose
const HAUL_SPEED := 1.35
const HAUL_NOISE := 3.5
const LOST := 2.4                     ## metres at which it is out of the player's hands
const WITNESS := 15.0                 ## metres from which another one can see what goes on
const SOUND := preload("res://assets/audio/generated/quiet_kill.wav")
const GRAB_SOUND := preload("res://assets/audio/generated/cloth_rip.wav")

var target: Zombie                    ## who could be next
var victim: Zombie                    ## who is being killed right now
var time := 0.0
var length := 1.0

## When to press, in seconds after it began: [from, to]. `beat`: the one that is next.
var beats: Array[Vector2] = []
var beat := 0

var dragging := false                 ## has it by the neck and walks off with it

var _hush := 0.0
var _hurt := false
var _blade: ItemStack
var _done := false
var _which := 0                        # bodies are used again

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)
		return
	(func() -> void: _player.health.damaged.connect(func(i: DamageInfo) -> void: _hurt = _hurt or i.type != DamageInfo.Type.STARVATION)).call_deferred()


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
	if dragging:
		_haul(delta)
		return
	if active():
		_go_on(delta)
		return
	target = _look() if _player.has_control() and _player.is_on_floor() and not _player.is_sprinting and not _player.builder.is_active() else null
	if target and Input.is_action_just_pressed("shove"):
		start(target)
	elif target and can_drag(target) and Input.is_action_just_pressed("interact"):
		grab(target)


static func can_drag(z: Zombie) -> bool:
	return not z.data.elite and z.data.max_health < 700.0


## 0..1: how much longer it lets itself be dragged.
func grip() -> float:
	return clampf(1.0 - time / length, 0.0, 1.0) if dragging else 0.0


## Hands on it, and away with it. It goes where the player goes.
func grab(z: Zombie) -> void:
	victim = z
	_which = z.generation
	target = null
	time = 0.0
	_hush = 0.6
	_hurt = false
	length = HAUL * _player.role.mult(&"grab_strength")
	dragging = true
	z.drag(length + 0.5)
	_player.item_use.cancel()
	_player.model.take_hold(SurvivorModel.Hold.DRAG, z, length, null)
	_player.model.rotation.y = z.rotation.y
	AudioManager.play_3d(GRAB_SOUND, z.global_position + Vector3.UP * 1.4, -12.0, 0.1, 3.0, 10.0)
	hauled.emit(z, length)


func _haul(delta: float) -> void:
	if not is_instance_valid(victim) or not victim.is_alive() or victim.generation != _which or _player.health.is_dead() or _player.struggle.active():
		dragging = false
		_end(false)
		return
	time += delta
	_player.weapons.combat_timer = 0.0
	_hush -= delta
	if _hush <= 0.0:
		_hush = 0.6
		if _player.get_horizontal_speed() > 0.4:
			Events.noise_emitted.emit(_player.global_position, HAUL_NOISE * _player.role.mult(&"noise"), victim)
		_show_others(0.35)
	if time >= length or _hurt or victim.global_position.distance_to(_player.global_position) > LOST:
		_slip()
	elif time > 0.35 and _player.can_look():
		if Input.is_action_just_pressed("shove"):
			dragging = false
			start(victim)
		elif Input.is_action_just_pressed("interact"):
			_slip()


## Out of the player's hands, and it knows who that was.
func _slip() -> void:
	dragging = false
	victim.let_go(true)
	_end(false)


## Whoever looks this way sees one of their own go. `sure` 1: they come at once to have a look.
func _show_others(sure: float) -> void:
	var manager := get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	var at := victim.eye_position()
	for z in manager.alive_zombies():
		if z == victim or not z.is_unaware() or z.is_hacked() or z.global_position.distance_to(at) > WITNESS:
			continue
		var to := (at - z.eye_position()).normalized()
		if (-z.global_basis.z).dot(to) < 0.45 or randf() > sure:
			continue
		if _in_the_clear(z, at):
			z.witness(at)


func _in_the_clear(z: Zombie, at: Vector3) -> bool:
	return z.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(z.eye_position(), at, Layers.WORLD | Layers.STRUCTURE)).is_empty()


func start(z: Zombie) -> void:
	victim = z
	_which = z.generation
	target = null
	time = 0.0
	_done = false
	_blade = blade_of(_player)
	_set_beats(z)
	z.seize(length + 0.3)
	_player.item_use.cancel()
	_player.model.take_hold(SurvivorModel.Hold.KILL, z, length, _blade.item.weapon if _blade else null)
	AudioManager.play_3d(GRAB_SOUND, z.global_position + Vector3.UP * 1.4, -12.0, 0.1, 3.0, 10.0)
	began.emit(z, length)


## 0..1: how well the player stands for it.
func footing(z: Zombie) -> float:
	var to := (_player.global_position - z.global_position) * Vector3(1, 0, 1)
	var behind := clampf(inverse_lerp(BEHIND, -0.95, to.normalized().dot(-z.global_basis.z)), 0.0, 1.0)
	return behind * 0.5 + _player.crouch_amount * 0.3 + (1.0 - clampf(z.alarm / UNEASY, 0.0, 1.0)) * 0.2


func _set_beats(z: Zombie) -> void:
	beat = 0
	beats.clear()
	var wide := WINDOW * lerpf(SLOPPY, 1.0, footing(z)) * _player.role.mult(&"takedown_speed")
	var middle := maxf(seconds() * DIES * randf_range(0.88, 1.15), SOONEST)
	if _blade == null:
		var first := middle * randf_range(0.42, 0.55)
		beats.append(Vector2(first - wide * 0.5, first + wide * 0.5))
	beats.append(Vector2(middle - wide * 0.5, middle + wide * 0.5))
	length = beats[-1].y + 0.45


## The press that counts, or doesn't.
func press() -> void:
	if not active() or dragging or _done:
		return
	var good := time >= beats[beat].x and time <= beats[beat].y
	beaten.emit(good)
	if not good:
		_fumble()
		return
	beat += 1
	if beat >= beats.size():
		_done = true
		kill()
	else:
		AudioManager.play_3d(GRAB_SOUND, victim.global_position + Vector3.UP * 1.4, -14.0, 0.1, 3.0, 10.0)


func _fumble() -> void:
	var z := victim
	Events.noise_emitted.emit(_player.global_position, FUMBLE_NOISE * _player.role.mult(&"noise"), z)
	z.let_go(true)
	_end(false)
	_player.stagger(FUMBLED)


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
	if not z.is_unaware() or z.alarm > UNEASY or z.data.boss or z.is_frozen():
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
		if time > beats[beat].y:
			beaten.emit(false)
			_fumble()
			return
		if time > 0.12 and _player.can_look() and Input.is_action_just_pressed("shove"):
			press()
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
	_show_others(1.0)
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
