## Handles the equipped weapon: drawing, firing, reloading, melee swings and ammo.
## Weapons are items in the player's hotbar; loaded rounds live on their ItemStack.
## Hit detection lives in WeaponTrace, visuals in Fx / MuzzleFlash, numbers in WeaponData.
class_name WeaponHolder
extends Node

enum State { READY, EQUIPPING, RELOADING, SWINGING }

## Seconds the body keeps facing the aim direction after an attack.
@export var combat_pose_time := 0.9
@export var max_cleave := 3   ## melee: max targets hit per swing

const MAG_OUT_SOUND := preload("res://assets/audio/generated/mag_out.wav")
const BOLT_BACK_SOUND := preload("res://assets/audio/generated/bolt_back.wav")
const BOLT_HOME_SOUND := preload("res://assets/audio/generated/bolt_home.wav")
const GUN_MATERIAL := preload("res://assets/materials/gun.tres")
const MELEE_HIT_SOUND := preload("res://assets/audio/generated/melee_hit.wav")

var current: WeaponData          ## null = empty hands
var state := State.READY
var combat_timer := 0.0
var active_slot := -1            ## hotbar slot of the equipped weapon

var _player: Player
var _stack: ItemStack
var _state_time := 0.0
var _cooldown := 0.0
var _bloom := 0.0
var _model: Node3D
var _muzzle: Node3D
var _flash: MuzzleFlash
var _melee_hit_done := false
var _reload_sounds := 0          ## how many sounds of the current reload have played


func _ready() -> void:
	_player = get_parent() as Player
	_player.inventory.changed.connect(_on_inventory_changed)
	(_player.get_node("Model") as SurvivorModel).magazine_dropped.connect(_throw_magazine)
	(func() -> void:                      # unless a continued run already drew something
		if active_slot < 0:
			equip(0)).call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not _player.has_control():
		return
	if event.is_action_pressed("weapon_next"):
		_cycle(1)
	elif event.is_action_pressed("weapon_prev"):
		_cycle(-1)
	elif event.is_action_pressed("reload") and not _player.builder.is_active():
		start_reload()


func _physics_process(delta: float) -> void:
	if current == null:
		return
	_cooldown -= delta
	combat_timer -= delta
	_state_time += delta
	_bloom = move_toward(_bloom, 0.0, current.spread_recovery * delta)
	match state:
		State.EQUIPPING:
			if _state_time >= draw_time():
				state = State.READY
		State.RELOADING:
			_play_reload_sounds()
			if _state_time >= reload_time():
				_finish_reload()
		State.SWINGING:
			_update_swing()
	_handle_trigger()


# ---------------------------------------------------------------- public API

## Draws the weapon in a hotbar slot. Does nothing if that slot holds something else.
func equip(slot: int) -> void:
	var stack := _player.inventory.slots[slot]
	if stack == null or stack == _stack or not stack.item.is_weapon() or state == State.SWINGING:
		return
	_player.item_use.cancel()
	_player.builder.cancel()
	_stack = stack
	active_slot = slot
	current = stack.item.weapon
	state = State.EQUIPPING
	_state_time = 0.0
	_bloom = 0.0
	_swap_model()
	Events.weapon_equipped.emit(current)
	_emit_ammo()


## Empty hands.
func unequip() -> void:
	_stack = null
	active_slot = -1
	current = null
	state = State.READY
	combat_timer = 0.0
	_swap_model()
	Events.weapon_equipped.emit(null)


## Stops a reload (using an item needs the hands).
func interrupt() -> void:
	if state == State.RELOADING:
		state = State.READY


func start_reload() -> void:
	if current == null or current.is_melee() or state != State.READY:
		return
	if get_mag() >= current.mag_size or get_reserve() <= 0:
		return
	state = State.RELOADING
	_state_time = 0.0
	_reload_sounds = 0
	Events.reload_started.emit(reload_time())


## The item in the hands, or null.
func held_item() -> ItemData:
	return _stack.item if _stack else null


func get_mag() -> int:
	return _stack.rounds if _stack else 0


func get_reserve() -> int:
	return _player.inventory.count(current.ammo_type) if current and not current.is_melee() else 0


## True while attacking, so the player can't sprint at the same time.
func blocks_sprint() -> bool:
	return state == State.SWINGING or _player.item_use.is_active() or (_player.has_control() and Input.is_action_pressed("fire"))


## Current cone half-angle in degrees (used for shots and the crosshair).
func get_spread_degrees() -> float:
	if current == null or current.is_melee():
		return 0.0
	var s := current.spread_aim if _player.is_aiming else current.spread_hip
	s += clampf(_player.get_horizontal_speed() / _player.sprint_speed, 0.0, 1.0) * current.spread_move
	if not _player.is_on_floor():
		s += current.spread_air
	s += _bloom
	if _player.crouching:
		s *= 0.8
	return s * _player.role.mult(&"spread")


## How long things take for this player's class.
func reload_time() -> float:
	return current.reload_time / _player.role.mult(&"reload_speed")


func draw_time() -> float:
	return current.equip_time / _player.role.mult(&"draw_speed")


func swing_time() -> float:
	return current.swing_time / _player.role.mult(&"melee_speed")


## Puts rounds back into the loaded gun, up to a full magazine.
func refund(rounds: int) -> void:
	if rounds > 0 and current and not current.is_melee():
		_stack.rounds = mini(_stack.rounds + rounds, current.mag_size)
		_emit_ammo()


## 0..1 while reloading, -1 otherwise.
func reload_progress() -> float:
	return clampf(_state_time / reload_time(), 0.0, 1.0) if state == State.RELOADING else -1.0


## 0..1 through a melee swing, -1 otherwise.
func swing_progress() -> float:
	return clampf(_state_time / swing_time(), 0.0, 1.0) if state == State.SWINGING else -1.0


## 0..1 while drawing a weapon, 1 when ready.
func equip_progress() -> float:
	return clampf(_state_time / draw_time(), 0.0, 1.0) if state == State.EQUIPPING else 1.0


# ---------------------------------------------------------------- firing

func _handle_trigger() -> void:
	if not _player.has_control() or not Input.is_action_pressed("fire") \
			or _player.item_use.is_active() or _player.builder.blocks_fire():
		return
	var just := Input.is_action_just_pressed("fire")
	if state != State.READY or _cooldown > 0.0:
		return
	if current.is_melee():
		_start_swing()
	elif not current.automatic and not just:
		return
	elif get_mag() > 0:
		_fire()
	elif just:
		AudioManager.play_2d(current.empty_sound, -6.0)
		_cooldown = 0.25
		start_reload()


func _fire() -> void:
	var data := current
	var role := _player.role
	if role.bonus(&"free_shots") <= 0.0:
		_stack.rounds -= 1
	_cooldown = data.fire_interval() / role.mult(&"fire_rate")
	combat_timer = combat_pose_time
	var space := _player.get_world_3d().direct_space_state
	var aim := _player.camera_rig.get_aim_ray()
	var shoulder := _player.get_shoulder_position()
	var muzzle_pos := _muzzle.global_position if _muzzle else shoulder
	var exclude: Array[RID] = [_player.get_rid()]
	var spread := get_spread_degrees()
	for i in data.pellets:
		var dir := _spread_direction(aim.direction, spread)
		var hit := WeaponTrace.hitscan(space, aim.origin, dir, shoulder, data.range, exclude)
		Fx.tracer(muzzle_pos, hit.position)
		if hit and not hit.get("miss", false):
			_apply_hit(hit, dir, data.damage * role.mult(&"gun_damage"), DamageInfo.Type.BULLET)
	_bloom = minf(_bloom + data.spread_per_shot, data.spread_max_bloom)
	var mult := (data.aim_recoil_mult if _player.is_aiming else 1.0) * role.mult(&"recoil")
	_player.camera_rig.add_recoil(deg_to_rad(data.recoil_pitch) * mult,
			deg_to_rad(randf_range(-data.recoil_yaw, data.recoil_yaw)) * mult, data.recoil_recovery)
	_player.model.kick(1.0)
	if _flash:
		_flash.flash()
	AudioManager.play_2d(data.fire_sound, data.fire_volume_db, 0.04)
	Events.noise_emitted.emit(_player.global_position, data.noise_radius, _player)
	role.on_attack()
	_emit_ammo()


## Random direction inside a cone of `degrees` half-angle (uniform over the disc).
func _spread_direction(dir: Vector3, degrees: float) -> Vector3:
	if degrees <= 0.0:
		return dir
	var radius := sqrt(randf()) * tan(deg_to_rad(degrees))
	var angle := randf() * TAU
	var b := Basis.looking_at(dir)
	return (dir + b.x * cos(angle) * radius + b.y * sin(angle) * radius).normalized()


func _apply_hit(hit: Dictionary, dir: Vector3, damage: float, type: DamageInfo.Type) -> void:
	var collider: Object = hit.collider
	if collider is Hitbox:
		var hb := collider as Hitbox
		var role := _player.role
		var info := DamageInfo.create(damage * role.ambush_mult(hb.health.get_parent()), type, hit.position, dir, _player)
		info.impulse = current.impact_force
		var dealt := hb.receive_hit(info, current.headshot_multiplier * role.mult(&"headshot"))
		if dealt > 0.0:
			Events.hit_confirmed.emit(hit.position, dealt, info.is_headshot, hb.health.is_dead())
			role.on_hit(type, info.is_headshot, hb.health.is_dead())
		Fx.impact(hit.position, hit.normal, hb.surface, false)
		return
	if collider.get_meta(&"surface", &"") == &"none":
		return
	Fx.impact(hit.position, hit.normal, Town.surface_of(collider, hit.position), collider is StaticBody3D and not collider is Structure)
	if collider is RigidBody3D:
		var body := collider as RigidBody3D
		body.apply_impulse(dir * current.impact_force, hit.position - body.global_position)


# ---------------------------------------------------------------- melee

func _start_swing() -> void:
	if not _player.stats.try_spend(current.stamina_cost * _player.role.mult(&"melee_stamina")):
		_cooldown = 0.2
		return
	state = State.SWINGING
	_state_time = 0.0
	_melee_hit_done = false
	combat_timer = combat_pose_time
	AudioManager.play_2d(current.fire_sound, -4.0, 0.12)


func _update_swing() -> void:
	if not _melee_hit_done and _state_time >= current.hit_time / _player.role.mult(&"melee_speed"):
		_melee_hit_done = true
		_melee_hit()
	if _state_time >= swing_time():
		state = State.READY


func _melee_hit() -> void:
	var role := _player.role
	var reach := current.melee_reach + role.bonus(&"melee_reach")
	var space := _player.get_world_3d().direct_space_state
	var aim := _player.camera_rig.get_aim_ray()
	var shoulder := _player.get_shoulder_position()
	var exclude: Array[RID] = [_player.get_rid()]
	var chest := shoulder - Vector3(0, 0.3, 0)
	var targets := WeaponTrace.melee_targets(space, chest, aim.direction, reach, current.melee_arc)
	# An aimed trace upgrades the hit to whatever region the crosshair is on (e.g. the head).
	var aimed := WeaponTrace.hitscan(space, aim.origin, aim.direction, shoulder, reach + 0.4, exclude)
	var aimed_hb: Hitbox = null
	if aimed and not aimed.get("miss", false):
		aimed_hb = aimed.collider as Hitbox
	var hits := 0
	for hb in targets:
		if hits >= max_cleave + int(role.bonus(&"cleave")):
			break
		var use := aimed_hb if aimed_hb and aimed_hb.health == hb.health else hb
		_apply_hit({"position": use.global_position, "normal": -aim.direction, "collider": use},
				aim.direction, current.damage * role.mult(&"melee_damage"), DamageInfo.Type.MELEE)
		hits += 1
	if hits > 0:
		AudioManager.play_2d(MELEE_HIT_SOUND, -2.0, 0.1)
		_player.camera_rig.add_recoil(deg_to_rad(-0.6), deg_to_rad(randf_range(-0.8, 0.8)), 1.0)
	elif aimed and not aimed.get("miss", false):
		Fx.impact(aimed.position, aimed.normal, Town.surface_of(aimed.collider, aimed.position), aimed.collider is StaticBody3D and not aimed.collider is Structure)
	Events.noise_emitted.emit(_player.global_position, current.noise_radius, _player)
	role.on_attack()


# ---------------------------------------------------------------- helpers

func _finish_reload() -> void:
	var need := current.mag_size - get_mag()
	_stack.rounds += _player.inventory.take(current.ammo_type, need)
	state = State.READY
	_emit_ammo()


## Each click comes when the hands get there.
func _play_reload_sounds() -> void:
	var times := ReloadMotion.sound_times(current.hold)
	while _reload_sounds < times.size() and reload_progress() >= times[_reload_sounds]:
		AudioManager.play_2d([MAG_OUT_SOUND, current.reload_sound, BOLT_BACK_SOUND, BOLT_HOME_SOUND][_reload_sounds], -3.0, 0.05)
		if _reload_sounds in [1, 3]:
			_player.camera_rig.add_recoil(deg_to_rad(0.35), deg_to_rad(randf_range(-0.2, 0.2)), 1.0)
		_reload_sounds += 1


## The empty magazine flies off and lies around for a while.
func _throw_magazine(mag: MeshInstance3D) -> void:
	if not mag.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var body := _player.model.global_basis
	var away := body * Vector3(randf_range(-1.6, -0.9), randf_range(0.2, 0.9), randf_range(-0.8, -0.2)) + _player.velocity * 0.6
	var center := mag.global_transform * (ReloadMotion.mag_grip(current.hold) * 0.8)
	var t := Throwable.launch(_player.get_parent(), mag.mesh, center, away, 12.0)
	t.dress(GUN_MATERIAL, ReloadMotion.mag_grip(current.hold) * -0.8, mag.global_basis)


func _swap_model() -> void:
	if _model:
		_model.queue_free()
	_model = null
	_muzzle = null
	_flash = null
	if current == null:
		_player.model.clear_weapon()
	if current == null or current.model == null:
		return
	_model = current.model.instantiate()
	_player.model.attach_weapon(_model, current.hold)
	_muzzle = _model.get_node_or_null("Muzzle")
	if _muzzle:
		_flash = MuzzleFlash.new()
		_muzzle.add_child(_flash)


## Next / previous weapon in the hotbar, skipping everything else.
func _cycle(step: int) -> void:
	var size := _player.inventory.hotbar_size
	var from := active_slot if active_slot >= 0 else (-1 if step > 0 else 0)
	for i in range(1, size + 1):
		var slot := wrapi(from + step * i, 0, size)
		var stack := _player.inventory.slots[slot]
		if stack and stack.item.is_weapon():
			equip(slot)
			return


## Follows the weapon when it is moved within the hotbar; puts it away when it leaves.
func _on_inventory_changed() -> void:
	if _stack == null:
		return
	var slot := _player.inventory.slots.find(_stack)
	if slot >= 0 and slot < _player.inventory.hotbar_size:
		active_slot = slot
		_emit_ammo()
	else:
		unequip()


func _emit_ammo() -> void:
	if current == null or current.is_melee():
		Events.ammo_changed.emit(-1, -1)
	else:
		Events.ammo_changed.emit(get_mag(), get_reserve())
