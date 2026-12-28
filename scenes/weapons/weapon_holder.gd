## Handles the equipped weapon: drawing, firing, reloading, melee swings and ammo.
## Weapons are items in the player's hotbar; loaded rounds live on their ItemStack.
## Hit detection lives in WeaponTrace, visuals in Fx / MuzzleFlash, numbers in WeaponData.
class_name WeaponHolder
extends Node

## What the player at this computer does, so friends can be shown it.
signal clip_played(id: StringName, length: float, loading: bool)
signal swung(id: StringName)
signal shot(ends: PackedVector3Array)

enum State { READY, EQUIPPING, RELOADING, SWINGING }

## Seconds the body keeps facing the aim direction after an attack.
@export var combat_pose_time := 0.9
## Shares of the reload time for raising and lowering a gun that is loaded shell by shell.
const EARLY := 0.3                ## seconds a click for the next swing can come too soon
const STICKS := 0.07              ## seconds a swing hangs where it hit
const RAISE := 0.35
const LOWER := 0.75
const CHAMBER := 0.9                    ## more for a gun that has been run dry

## Share of the walking and rapid fire spread that is left while aiming down the sights.
const AIM_STEADY := 0.3
## A swing is a decision: it goes where it was aimed, the feet are slow until the hands are free again, and one
## that hits nobody takes longer to recover from.
const SWING_PACE := 0.42
const RECOVER_PACE := 0.65
const SWING_TURN := 0.6                 ## radians the blow can still follow the view
const MISSED := 1.8
const SECOND := 0.55                    ## of the blow is left for each one after the first

const SOUNDS := {
	&"mag_out": preload("res://assets/audio/generated/mag_out.wav"), &"mag_in": preload("res://assets/audio/generated/mag_in.wav"), &"mag_slap": preload("res://assets/audio/generated/mag_slap.wav"),
	&"bolt_back": preload("res://assets/audio/generated/bolt_back.wav"), &"bolt_home": preload("res://assets/audio/generated/bolt_home.wav"), &"bolt_slap": preload("res://assets/audio/generated/bolt_slap.wav"),
	&"shell_in": preload("res://assets/audio/generated/shell_in.wav"), &"pump_back": preload("res://assets/audio/generated/pump_back.wav"), &"pump_home": preload("res://assets/audio/generated/pump_home.wav"),
	&"cylinder": preload("res://assets/audio/generated/cylinder.wav"), &"casings": preload("res://assets/audio/generated/casings.wav"), &"string_creak": preload("res://assets/audio/generated/string_creak.wav"), &"bow_draw": preload("res://assets/audio/generated/bow_draw.wav"),
	&"dry_fire": preload("res://assets/audio/generated/dry_fire.wav"),
}
## Reload sounds that shake the view a little, degrees.
const JOLTS := {&"mag_in": 0.35, &"mag_slap": 0.4, &"bolt_home": 0.35, &"bolt_slap": 0.4, &"pump_home": 0.45, &"pump_back": 0.2, &"shell_in": 0.14}
const GUN_MATERIAL := preload("res://assets/materials/gun.tres")
const BREAK_SOUND := preload("res://assets/audio/generated/wood_snap.wav")
const MELEE_HIT_SOUND := preload("res://assets/audio/generated/melee_hit.wav")

var current: WeaponData          ## null = empty hands
var state := State.READY
var combat_timer := 0.0
var active_slot := -1            ## hotbar slot of the equipped weapon
var clip := &""                  ## what the hands are doing with the gun (WeaponClips.GUN), "" = just holding it
var swing_clip := &"slash"       ## current melee swing (WeaponClips.SWINGS)

var _player: Player
var _stack: ItemStack
var _state_time := 0.0
var _cooldown := 0.0
var _bloom := 0.0
var _model: Node3D
var _flashes: Array[MuzzleFlash] = []
var _melee_hit_done := false
var _swing_yaw := 0.0            # where the swing was aimed when it began
var _swing_missed := false
var _wanted := 0.0               # seconds a click made too early still counts
var _stuck := 0.0                # the blade stays in for a moment
var _recover := 0.0              # seconds until the hands are free after a swing
var _clip_time := 0.0
var _clip_length := 1.0
var _clip_sounds := 0            ## how many sounds of the clip have played
var _clip_loads := 0
var _shots := 0
var _last_hit := Vector3.ZERO
var _swings := 0
var _special := false            # the gun in hand does something for its owner
var _ends := PackedVector3Array()    # where the bullets of the last shot went


func _ready() -> void:
	_player = get_parent() as Player
	if _player is Teammate:
		(_player.get_node("Model") as SurvivorModel).magazine_dropped.connect(_throw_magazine)
		return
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
	if _player is Teammate:
		_act_out(delta)
		return
	if current == null:
		return
	_cooldown -= delta
	_recover -= delta
	combat_timer -= delta
	_wanted -= delta
	_stuck -= delta
	if _stuck <= 0.0:
		_state_time += delta
	_bloom = move_toward(_bloom, 0.0, current.spread_recovery * delta)
	_run_clip(delta)
	match state:
		State.EQUIPPING:
			if _state_time >= draw_time():
				state = State.READY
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
	clip = &""
	_swap_model()
	Events.weapon_equipped.emit(current)
	_emit_ammo()


## Empty hands.
func unequip() -> void:
	_stack = null
	active_slot = -1
	current = null
	state = State.READY
	clip = &""
	combat_timer = 0.0
	_swap_model()
	Events.weapon_equipped.emit(null)


## Stops a reload (using an item needs the hands).
func interrupt() -> void:
	if state == State.RELOADING:
		state = State.READY
		clip = &""


## Hit or seized in the middle of a swing: nothing comes of it.
func break_off() -> void:
	interrupt()
	if state == State.SWINGING:
		state = State.READY
		_recover = maxf(_recover, 0.25)


## In a swing or still getting over it: no guard up. They don't plan for that, but it is when they get through.
func is_open() -> bool:
	return state == State.SWINGING or _recover > 0.0


## What a swing leaves of the walking speed.
func pace() -> float:
	return SWING_PACE if state == State.SWINGING else RECOVER_PACE if _recover > 0.0 else 1.0


## Where the body faces during a swing: it follows the view only a little.
func swing_yaw() -> float:
	return _swing_yaw + clampf(wrapf(_player.camera_rig.yaw - _swing_yaw, -PI, PI), -SWING_TURN, SWING_TURN)


func start_reload() -> void:
	if current == null or current.is_melee() or state != State.READY:
		return
	if get_mag() >= current.mag_size or get_reserve() <= 0:
		return
	state = State.RELOADING
	_state_time = 0.0
	var clips: Array = WeaponData.RELOADS[current.reload]
	if not current.loads_singly():
		_play_clip(clips[0], reload_time())
	elif get_mag() == 0:
		_play_clip(WeaponClips.RUN_DRY[clips[0]], (RAISE + CHAMBER) / _reload_speed())
	else:
		_play_clip(clips[0], RAISE / _reload_speed())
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
	return is_open() or _player.item_use.is_active() or (_player.has_control() and Input.is_action_pressed("fire"))


## Current cone half-angle in degrees (used for shots and the crosshair).
func get_spread_degrees() -> float:
	if current == null or current.is_melee():
		return 0.0
	var aiming := _player.is_aiming
	var s := current.spread_aim if aiming else current.spread_hip
	s += clampf(_player.get_horizontal_speed() / _player.sprint_speed, 0.0, 1.0) * current.spread_move * (AIM_STEADY if aiming else 1.0)
	if not _player.is_on_floor():
		s += current.spread_air
	s += _bloom * (AIM_STEADY if aiming else 1.0)
	if _player.crouching:
		s *= 0.8
	return s * _player.role.mult(&"spread")


## How long things take for this player's character. Shell by shell it depends on how many are missing.
func reload_time() -> float:
	if current.loads_singly():
		var dry := get_mag() == 0
		var shells := mini(current.mag_size - get_mag(), get_reserve()) - int(dry)
		return (RAISE + LOWER + (CHAMBER if dry else 0.0)) / _reload_speed() + _trip_time() * _trips(shells)
	return current.reload_time / _reload_speed()


func _reload_speed() -> float:
	return _player.role.mult(&"reload_speed")


## Seconds for one trip to the pouch and back, so that a dry gun takes its reload_time.
func _trip_time() -> float:
	return (current.reload_time - RAISE - LOWER - CHAMBER) / _trips(current.mag_size - 1) / _reload_speed()


## Trips to the pouch for this many shells; the last one ends when its last shell is in.
func _trips(shells: int) -> float:
	if shells <= 0:
		return 0.0
	var moments: Array = WeaponClips.GUN[WeaponData.RELOADS[current.reload][1]].loads
	var last := ceili(float(shells) / current.shells_per_load) - 1
	@warning_ignore("integer_division")
	return last / moments.size() + float(moments[last % moments.size()])


func draw_time() -> float:
	return current.equip_time / _player.role.mult(&"draw_speed")


func swing_time() -> float:
	return current.swing_time / _player.role.mult(&"melee_speed")


## Puts rounds back into the loaded gun, up to a full magazine.
func refund(rounds: int) -> void:
	if rounds > 0 and current and not current.is_melee():
		_stack.rounds = mini(_stack.rounds + rounds, current.mag_size)
		_emit_ammo()


## 0..1 while reloading, -1 otherwise. For shotguns: how full the tube is.
func reload_progress() -> float:
	if state != State.RELOADING:
		return -1.0
	if current.loads_singly():
		return float(get_mag()) / current.mag_size
	return clampf(_state_time / reload_time(), 0.0, 1.0)


## 0..1 through the current clip.
func clip_progress() -> float:
	return clampf((_clip_time + _between_ticks()) / _clip_length, 0.0, 1.0)


## 0..1 through a melee swing, -1 otherwise.
func swing_progress() -> float:
	return clampf((_state_time + _between_ticks()) / swing_time(), 0.0, 1.0) if state == State.SWINGING else -1.0


## 0..1 while drawing a weapon, 1 when ready.
func equip_progress() -> float:
	return clampf((_state_time + _between_ticks()) / draw_time(), 0.0, 1.0) if state == State.EQUIPPING else 1.0


## Time since the last physics tick, for smooth motion at high frame rates.
func _between_ticks() -> float:
	return 0.0 if _stuck > 0.0 or Engine.is_in_physics_frame() or not is_physics_processing() else Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second


# ---------------------------------------------------------------- firing

func _handle_trigger() -> void:
	if not _player.has_control():
		_wanted = 0.0
		return
	if Input.is_action_just_pressed("fire") and current.is_melee():
		_wanted = EARLY
	if not Input.is_action_pressed("fire") and _wanted <= 0.0 \
			or _player.item_use.is_active() or _player.builder.blocks_fire():
		return
	var just := Input.is_action_just_pressed("fire")
	if state == State.RELOADING and just and current.loads_singly() and get_mag() > 0:
		interrupt()                     # enough shells, back to work
	if state != State.READY or _cooldown > 0.0 or _recover > 0.0:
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
	var aim := _player.camera_rig.get_aim_ray()
	var muzzle := _player.model.weapon.muzzle(_shots)
	var from := muzzle.global_position if muzzle else _player.get_shoulder_position()
	var spread := get_spread_degrees()
	var struck := false
	_ends.clear()
	for i in data.pellets:
		struck = _trace(aim.origin, _spread_direction(aim.direction, spread), from) or struck
	if struck and randf() < data.recover:
		Net.loot.drop(Items.stack(data.ammo_type, 1), _last_hit)
	_bloom = minf(_bloom + data.spread_per_shot, data.spread_max_bloom)
	var mult := (data.aim_recoil_mult if _player.is_aiming else 1.0) * role.mult(&"recoil")
	_player.camera_rig.add_recoil(deg_to_rad(data.recoil_pitch) * mult,
			deg_to_rad(randf_range(-data.recoil_yaw, data.recoil_yaw)) * mult, data.recoil_recovery)
	_player.model.kick(clampf(data.recoil_pitch * 0.7, 0.8, 2.2))
	if _flashes:
		_flashes[_shots % _flashes.size()].flash()
	_shots += 1
	shot.emit(_ends)
	if data.cycle == &"" and not data.reload in [WeaponData.Reload.CYLINDER, WeaponData.Reload.CROSSBOW, WeaponData.Reload.BOW]:
		_eject(data)
	if data.cycle:
		_play_clip(data.cycle, data.fire_interval() / role.mult(&"fire_rate") * 0.96)
	AudioManager.play_2d(data.fire_sound, data.fire_volume_db, 0.04)
	Events.noise_emitted.emit(_player.global_position, data.noise_radius * _player.role.mult(&"noise"), _player)
	role.on_attack()
	_emit_ammo()


## Brass flies out to the right.
func _eject(data: WeaponData) -> void:
	var mount := _player.model.weapon.mounts[0 if data.hold != WeaponData.Hold.DUAL else _shots % 2].global_transform
	var speed := mount.basis * Vector3(randf_range(1.4, 2.3), randf_range(1.2, 2.1), randf_range(-0.2, 0.7)) + _player.velocity
	Fx.casing(mount * Vector3(0.03, 0.05, -0.12), speed, 2 if data.pellets > 1 else (0 if data.ammo_type == &"pistol_ammo" else 1))


## One bullet or pellet, through as many bodies as it can pierce. True if it hit somebody.
func _trace(origin: Vector3, dir: Vector3, muzzle: Vector3) -> bool:
	var space := _player.get_world_3d().direct_space_state
	var shoulder := _player.get_shoulder_position()
	var exclude: Array[RID] = [_player.get_rid()]
	var left := current.pierce + int(_player.role.bonus(&"pierce"))
	var damage := current.damage * _player.role.mult(&"gun_damage")
	var struck := false
	while true:
		var hit := WeaponTrace.hitscan(space, origin, dir, shoulder, current.range, exclude)
		var body := hit.collider as Hitbox if hit and not hit.get("miss", false) else null
		if (body == null or left <= 0) and hit:
			_ends.append(hit.position)
		if body == null or left <= 0:
			if current.beam:
				SkillFx.spark(_player.get_parent(), muzzle, hit.position)
			elif current.tracer:
				Fx.tracer(muzzle, hit.position)
		if not hit or hit.get("miss", false):
			break
		_last_hit = hit.position + hit.normal * 0.1
		_apply_hit(hit, dir, damage * _falloff(shoulder.distance_to(hit.position)), DamageInfo.Type.BULLET)
		struck = struck or body != null
		if body == null or left <= 0:
			break
		left -= 1
		damage *= 0.8
		for part in (body.health.get_parent() as Zombie).model.hitboxes if body.health.get_parent() is Zombie else ([body] as Array[Hitbox]):
			exclude.append(part.get_rid())
	return struck


func _falloff(distance: float) -> float:
	if current.falloff_from <= 0.0:
		return 1.0
	return lerpf(1.0, 0.4, clampf((distance - current.falloff_from) / maxf(current.range - current.falloff_from, 0.1), 0.0, 1.0))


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
		var info := DamageInfo.create(damage * CombatProcs.strength(_player, hb.health.get_parent() as Zombie), type, hit.position, dir, _player)
		info.impulse = current.impact_force
		var dealt := hb.receive_hit(info, current.headshot_multiplier * role.mult(&"headshot"))
		if dealt > 0.0:
			Events.hit_confirmed.emit(hit.position, dealt, info.is_headshot, hb.health.is_dead())
			role.on_hit(type, info.is_headshot, hb.health.is_dead(), hb.health.get_parent() as Zombie, hit.position)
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
	_wanted = 0.0
	_stuck = 0.0
	_melee_hit_done = false
	_swing_missed = true
	_swing_yaw = _player.camera_rig.yaw
	swing_clip = current.swings[_swings % current.swings.size()]
	_swings += 1
	combat_timer = combat_pose_time
	swung.emit(swing_clip)
	AudioManager.play_2d(current.fire_sound, -4.0, 0.12)


func _update_swing() -> void:
	if not _melee_hit_done and _state_time >= current.hit_time / _player.role.mult(&"melee_speed"):
		_melee_hit_done = true
		_melee_hit()
		if current == null:              # that was the last blow it had in it
			return
	if _state_time >= swing_time():
		state = State.READY
		_recover = current.recovery * (MISSED if _swing_missed else 1.0) / _player.role.mult(&"melee_speed")


func _melee_hit() -> void:
	var role := _player.role
	var noise := current.noise_radius            # it may break on them
	var reach := current.melee_reach + role.bonus(&"melee_reach")
	var space := _player.get_world_3d().direct_space_state
	var aim := _player.camera_rig.get_aim_ray()
	var shoulder := _player.get_shoulder_position()
	var exclude: Array[RID] = [_player.get_rid()]
	var chest := shoulder - Vector3(0, 0.3, 0)
	# An aimed trace upgrades the hit to whatever region the crosshair is on (e.g. the head).
	var aimed := WeaponTrace.hitscan(space, aim.origin, aim.direction, shoulder, reach + 0.4, exclude)
	var aimed_hb: Hitbox = null
	if aimed and not aimed.get("miss", false):
		aimed_hb = aimed.collider as Hitbox
	# The camera sits beside the player, so swing at the point under the crosshair, not along the view.
	var facing: Vector3 = (aimed.position - chest) if aimed else aim.direction
	facing = facing.rotated(Vector3.UP, wrapf(swing_yaw() - _player.camera_rig.yaw, -PI, PI))
	var targets := WeaponTrace.melee_targets(space, chest, facing, reach, current.melee_arc)
	var hits := 0
	for hb in targets:
		if hits >= current.max_targets + int(role.bonus(&"cleave")):
			break
		var use := aimed_hb if aimed_hb and aimed_hb.health == hb.health else hb
		_apply_hit({"position": use.global_position, "normal": -aim.direction, "collider": use},
				aim.direction, current.damage * role.mult(&"melee_damage") * pow(SECOND, hits), DamageInfo.Type.MELEE)
		hits += 1
	_swing_missed = hits == 0
	if hits > 0:
		wear_out(_stack, 1)
		_stuck = STICKS
		AudioManager.play_2d(MELEE_HIT_SOUND, -1.0, 0.1)
		_player.camera_rig.add_recoil(deg_to_rad(-1.1), deg_to_rad(randf_range(-0.8, 0.8)), 1.0)
	elif aimed and not aimed.get("miss", false):
		if aimed.collider is Breakable:
			aimed.collider.strike(current.damage * role.mult(&"melee_damage"), _player)
			wear_out(_stack, 1)
			_swing_missed = false
		Fx.impact(aimed.position, aimed.normal, Town.surface_of(aimed.collider, aimed.position), aimed.collider is StaticBody3D and not aimed.collider is Structure)
	Events.noise_emitted.emit(_player.global_position, noise, _player)
	role.on_attack()


## Gives what is in the hand a share of its life back. False if there is nothing to mend.
func mend(share: float) -> bool:
	if current == null or current.lasts <= 0 or _stack.rounds >= current.lasts:
		return false
	_stack.rounds = mini(_stack.rounds + ceili(current.lasts * share), current.lasts)
	_player.inventory.changed.emit()
	return true


## Makeshift things don't last. `rounds` of a stack counts what is left in them.
func wear_out(stack: ItemStack, blows: int) -> void:
	if stack == null or not stack.item.is_weapon() or stack.item.weapon.lasts <= 0:
		return
	for i in blows:
		if randf() < _player.role.mult(&"wear"):
			stack.rounds -= 1
	if stack.rounds == 8:
		Events.notice.emit("%s won't last much longer" % stack.item.display_name, Events.NOTICE_WARN)
	if stack.rounds > 0:
		_player.inventory.changed.emit()
		return
	var slot := _player.inventory.slots.find(stack)
	if slot >= 0:
		AudioManager.play_2d(BREAK_SOUND, -3.0, 0.08)
		Events.weapon_broke.emit()
		Events.notice.emit("%s broke" % stack.item.display_name, Events.NOTICE_WARN)
		_player.inventory.remove_at(slot, 1)


# ---------------------------------------------------------------- helpers

func _play_clip(id: StringName, length: float) -> void:
	clip = id
	_clip_time = 0.0
	_clip_length = maxf(length, 0.05)
	_clip_sounds = 0
	_clip_loads = 0
	if not _player is Teammate:
		clip_played.emit(id, length, state == State.RELOADING)


# ---------------------------------------------------------------- a friend's hands, for show

## The weapon with this item id, or empty hands.
func show_held(id: StringName) -> void:
	if (held_item().id if held_item() else &"") == id:
		return
	_stack = Items.stack(id) if Items.has(id) and Items.get_item(id).is_weapon() else null
	current = _stack.item.weapon if _stack else null
	if _stack:
		_stack.rounds = maxi(current.mag_size, 1)
	state = State.EQUIPPING if current else State.READY
	_state_time = 0.0
	clip = &""
	_swap_model()


func show_clip(id: StringName, length: float, loading: bool) -> void:
	if current == null or current.is_melee():
		return
	state = State.RELOADING if loading else State.READY
	_play_clip(id, length)


func show_swing(id: StringName) -> void:
	if current == null or not current.is_melee():
		return
	state = State.SWINGING
	_state_time = 0.0
	swing_clip = id
	combat_timer = combat_pose_time
	AudioManager.play_3d(current.fire_sound, _player.get_shoulder_position(), -4.0, 0.12)


func show_shot(ends: PackedVector3Array) -> void:
	if current == null or current.is_melee():
		return
	combat_timer = combat_pose_time
	var muzzle := _player.model.weapon.muzzle(_shots)
	var from := muzzle.global_position if muzzle else _player.get_shoulder_position()
	_player.model.kick(clampf(current.recoil_pitch * 0.7, 0.8, 2.2))
	if _flashes:
		_flashes[_shots % _flashes.size()].flash()
	_shots += 1
	if current.cycle == &"" and not current.reload in [WeaponData.Reload.CYLINDER, WeaponData.Reload.CROSSBOW, WeaponData.Reload.BOW]:
		_eject(current)
	if current.tracer:
		for at in ends:
			if current.beam:
				SkillFx.spark(_player.get_parent(), from, at)
			else:
				Fx.tracer(from, at)
	AudioManager.play_3d(current.fire_sound, from, current.fire_volume_db + 2.0, 0.04, 16.0, 160.0)


func _act_out(delta: float) -> void:
	combat_timer -= delta
	_state_time += delta
	if current == null:
		return
	if clip:
		_clip_time += delta
		var sounds: Array = WeaponClips.GUN[clip].get("sounds", [])
		while _clip_sounds < sounds.size() and clip_progress() >= sounds[_clip_sounds][0]:
			AudioManager.play_3d(SOUNDS[sounds[_clip_sounds][1]], _player.get_shoulder_position(), -3.0, 0.05, 5.0, 30.0)
			_clip_sounds += 1
		if _clip_time > _clip_length + 0.15:             # nothing followed
			clip = &""
			state = State.READY
	if (state == State.EQUIPPING and _state_time >= current.equip_time) or (state == State.SWINGING and _state_time >= current.swing_time):
		state = State.READY


## Moves the hands along, plays each click when they get there, and loads the gun at the end.
func _run_clip(delta: float) -> void:
	if clip == &"":
		return
	_clip_time += delta
	var sounds: Array = WeaponClips.GUN[clip].get("sounds", [])
	while _clip_sounds < sounds.size() and clip_progress() >= sounds[_clip_sounds][0]:
		var id: StringName = sounds[_clip_sounds][1]
		AudioManager.play_2d(SOUNDS[id], -3.0, 0.05)
		if id in [&"pump_back", &"bolt_back"] and state != State.RELOADING:
			_eject(current)
		if id in JOLTS and state == State.RELOADING:
			_player.camera_rig.add_recoil(deg_to_rad(JOLTS[id]), deg_to_rad(randf_range(-0.2, 0.2)), 1.0)
		_clip_sounds += 1
	if state == State.RELOADING and _shells_go_in():
		return
	if _clip_time < _clip_length:
		return
	if state == State.RELOADING:
		_next_reload_clip()
	else:
		clip = &""


## Counts every shell as it clicks in; true when the last one did and the hands moved on.
func _shells_go_in() -> bool:
	var moments: Array = WeaponClips.GUN[clip].get("loads", [])
	while _clip_loads < moments.size() and clip_progress() >= moments[_clip_loads]:
		_clip_loads += 1
		_load(1 if clip in WeaponClips.RUN_DRY.values() else current.shells_per_load)
		if clip == WeaponData.RELOADS[current.reload][1] and not _wants_more():
			_next_reload_clip()
			return true
	return false


func _wants_more() -> bool:
	return get_mag() < current.mag_size and get_reserve() > 0


func _next_reload_clip() -> void:
	var clips: Array = WeaponData.RELOADS[current.reload]
	if clip == clips[-1]:
		if clips.size() == 1:
			_load(current.mag_size)
		state = State.READY
		clip = &""
	elif _wants_more():
		_play_clip(clips[1], _trip_time())
	else:
		_play_clip(clips[2], LOWER / _reload_speed())


## Moves rounds from the backpack into the gun.
func _load(most: int) -> void:
	_stack.rounds += _player.inventory.take(current.ammo_type, mini(most, current.mag_size - get_mag()))
	_emit_ammo()


## The empty magazine flies off and lies around for a while.
func _throw_magazine(mag: MeshInstance3D, grip: Vector3) -> void:
	if not mag.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var body := _player.model.global_basis
	var away := body * Vector3(randf_range(-1.6, -0.9), randf_range(0.2, 0.9), randf_range(-0.8, -0.2)) + _player.velocity * 0.6
	var center := mag.global_transform * (grip * 0.8)
	var t := Throwable.launch(_player.get_parent(), mag.mesh, center, away, 12.0)
	t.dress(GUN_MATERIAL, grip * -0.8, mag.global_basis)


## Back to what is really in the hands, after they were busy with somebody.
func redraw() -> void:
	_swap_model()


func _swap_model() -> void:
	if _special or (current and current.modifiers):
		_special = current != null and not current.modifiers.is_empty()
		_player.role.refresh()
	if _model:
		_model.queue_free()
	_model = null
	_flashes.clear()
	if current == null:
		_player.model.clear_weapon()
	if current == null or current.model == null:
		return
	_model = current.model.instantiate()
	_player.model.attach_weapon(_model, current)
	for i in 2 if current.hold == WeaponData.Hold.DUAL else 1:
		var muzzle := _player.model.weapon.muzzle(i)
		if muzzle:
			_flashes.append(MuzzleFlash.new())
			muzzle.add_child(_flashes[-1])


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
