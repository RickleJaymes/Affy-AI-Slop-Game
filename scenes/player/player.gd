## Player controller: camera-relative movement with smooth acceleration, sprint (stamina),
## crouch (with ceiling check), jump (coyote time + input buffer).
class_name Player
extends CharacterBody3D

const RUNGS: Array[AudioStream] = [preload("res://assets/audio/generated/step_metal_1.wav"), preload("res://assets/audio/generated/step_metal_2.wav"), preload("res://assets/audio/generated/step_metal_3.wav")]
const DROP_SOUND := preload("res://assets/audio/generated/item_drop.wav")

@export_group("Speeds")
@export var walk_speed := 3.2
@export var sprint_speed := 5.7
@export var crouch_speed := 1.9
@export var aim_speed := 2.5

@export_group("Acceleration")
@export var ground_accel := 13.0     ## higher = snappier start
@export var ground_decel := 16.0     ## higher = snappier stop
@export var air_accel := 2.0
@export var turn_sharpness := 12.0   ## how fast the body turns to face movement/aim

@export_group("Jump & Gravity")
@export var jump_velocity := 4.8
@export var fall_gravity_mult := 1.7 ## heavier fall = less floaty jumps
@export var coyote_time := 0.12
@export var jump_buffer_time := 0.12

@export_group("Stamina Costs")
@export var sprint_cost := 13.0      ## per second
@export var jump_cost := 10.0

@export_group("Noise")
@export var sprint_noise := 16.0     ## radius zombies hear running footsteps in
@export var walk_noise := 5.5        ## on concrete, see UNDERFOOT for the rest

@export_group("Crouch")
@export var stand_height := 1.8
@export var crouch_height := 1.15
@export var crouch_sharpness := 12.0

@export_group("Inventory")
@export var backpack_slots := 16
@export var hotbar_slots := 8
@export var carry_weight := 30.0     ## kg
## Item id -> amount given at the start of a run.
@export var starting_kit := {&"bandage": 1}

@onready var camera_rig: CameraRig = $CameraRig
@onready var model: SurvivorModel = $Model
@onready var stats: PlayerStats = $Stats
@onready var needs: PlayerNeeds = $Needs
@onready var role: PlayerRole = $Role
@onready var boons: RunBoons = $Boons
@onready var unseen: Unseen = $Unseen
@onready var goals: SmallGoals = $SmallGoals
@onready var health: HealthComponent = $Health
@onready var item_use: ItemUse = $ItemUse
@onready var builder: Builder = $Builder
@onready var crafter: Crafter = $Crafter
@onready var interactor: Interactor = $Interactor
@onready var weapons: WeaponHolder = $WeaponHolder
@onready var push_off: Shove = $Shove
@onready var pointer: Pointer = $Pointer
@onready var wounds: Wounds = $Wounds
@onready var struggle: Struggle = $Struggle
@onready var takedown: Takedown = $Takedown
@onready var flashlight: Flashlight = $Flashlight
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var ceiling_check: ShapeCast3D = $CeilingCheck

## Lets automated tests drive the player without a captured mouse.
var input_override := false
## True while the inventory screen is up: the world keeps going but controls are off.
var menu_open := false
var inventory: Inventory
var input_dir := Vector2.ZERO
var is_sprinting := false
var is_aiming := false
var model_hidden := false      ## by a menu or a photo; the scope hides the body too
var crouching := false
## Standing on a car, see CarRoof.
var on_vehicle := false
## What it is hiding in, or null.
var hidden_in: HideSpot
## 0 = standing, 1 = fully crouched (smoothed, drives collider, camera and model).
var crouch_amount := 0.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _dash := Vector3.ZERO
var _dash_left := 0.0
var _reeling := 0.0            # seconds left of being knocked about
var _climb: Array[Vector3] = []      # what is left of the way up or down a ladder
var _climb_yaw := 0.0
var _steady := 0.0             # and of standing firm after that
var _coyote := 0.0
var _jump_buffer := 0.0
var _was_on_floor := true
var _noise_timer := 0.0
var _last_vertical_speed := 0.0
var _safe_spot := Vector3.INF
var rescues := 0               ## times it had to be put back on the ground
var _capsule: CapsuleShape3D
const FALL_SAFE := 12.5        ## metres per second
const FALL_HURT := 9.0
const CLIMB_SPEED := 1.7       ## metres per second on a ladder
const RUNG_HEARD := 6.0        ## metres
## What the ground makes of a step: standing up, times this; crouched, that many metres. Grass, earth and stone keep quiet
## under somebody who creeps. Boards creak, metal rings, glass always tells.
const UNDERFOOT := {&"grass": [0.7, 0.0], &"dirt": [0.85, 0.0], &"concrete": [1.0, 0.0], &"wood": [1.25, 1.8], &"metal": [1.6, 3.5], &"glass": [2.3, 6.5]}
const LANDS_HEARD := 1.3       ## metres per metre a second of falling
const REELING_PACE := 0.3      ## of the walking speed while reeling
const STANDS_FIRM := 1.1       ## seconds after it in which another blow only hurts
var _latched := {}             # action -> switched on, see _holds()


func _enter_tree() -> void:
	# Before the child nodes' _ready, which connect to it.
	if inventory == null:
		inventory = Inventory.new(hotbar_slots + backpack_slots, carry_weight, hotbar_slots)
		for id: StringName in starting_kit:
			inventory.add(Items.stack(id, starting_kit[id]))


func _ready() -> void:
	# Each player gets its own capsule so resizing it never touches a shared resource.
	_capsule = (collision.shape as CapsuleShape3D).duplicate()
	collision.shape = _capsule


func _physics_process(delta: float) -> void:
	_read_input()
	if is_climbing():
		_go_on_climbing(delta)
		return
	_update_crouch(delta)
	_apply_gravity(delta)
	_handle_jump(delta)
	_apply_movement(delta)
	_last_vertical_speed = velocity.y
	move_and_slide()
	_slip_off_heads()
	_check_landing()
	_catch_fall()
	_update_facing(delta)
	_emit_footstep_noise(delta)
	RenderingServer.global_shader_parameter_set("player_position", global_position)


## The body moves with every picture, not with every physics tick, so gun and hands stay together.
func _process(delta: float) -> void:
	model.animate(delta, self)


## The town is flat. Whoever is below it was squeezed through the ground by something big, and goes back up.
func _catch_fall() -> void:
	if is_on_floor() and global_position.y > -0.5:
		_safe_spot = global_position
	elif global_position.y < -4.0 and _safe_spot.is_finite():
		rescues += 1
		global_position = _safe_spot + Vector3.UP * 0.3
		velocity = Vector3.ZERO
		reset_physics_interpolation()


## True when gameplay input should be read (mouse captured, or tests driving input).
func has_control() -> bool:
	return hidden_in == null and not is_climbing() and not struggle.active() and not takedown.active() and can_look()


## Nobody can find this one: out of sight by a trick, or in something they weren't seen climbing into.
func is_hidden() -> bool:
	return role.hidden or (hidden_in != null and not hidden_in.known)


## The same, but also true while the hands are busy.
func can_look() -> bool:
	if health.is_dead() or menu_open:
		return false
	return input_override or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


## Distance over the ground to something that wants a bite.
func gap_to(from: Vector3) -> float:
	return Vector2(global_position.x - from.x, global_position.z - from.z).length()


## Puts a stack in the inventory and tells the player about it. Returns the number taken.
func pick_up(stack: ItemStack) -> int:
	var item := stack.item
	var taken := inventory.add(stack)
	if taken > 0:
		Events.item_gained.emit(item, taken)
	if stack.count > 0:
		var why := "Too heavy to carry" if inventory.weight_room(item) <= 0 else "No room left"
		Events.notice.emit(why, Events.NOTICE_WARN)
	return taken


## Drops (part of) a slot on the ground in front of the player.
func drop_slot(index: int, amount := -1) -> void:
	var stack := inventory.remove_at(index, amount)
	if stack == null:
		return
	var chest := global_position + Vector3.UP * 0.9
	var ahead := chest - model.global_basis.z * 0.9
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(chest, ahead, Layers.WORLD | Layers.STRUCTURE))
	Net.loot.drop(stack, chest if hit else ahead).put_down = true
	AudioManager.play_2d(DROP_SOUND, -6.0, 0.1)


## Nobody stands on a crowd: down between them.
func _slip_off_heads() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var z := hit.get_collider() as Zombie
		if z and hit.get_normal().y > 0.5:
			var off := (global_position - z.global_position) * Vector3(1, 0, 1)
			velocity += (off.normalized() if off.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)) * 2.5
			z.add_knockback(-off.normalized() * 2.0)
			return


## Knocked about by something big.
func shove(speed: Vector3) -> void:
	velocity += speed


## A blow that lands: the swing is gone, and for a moment the legs do what they want.
func stagger(seconds: float, push := Vector3.ZERO) -> void:
	velocity += push
	weapons.break_off()
	camera_rig.jolt(0.5)
	if _steady > 0.0:
		return
	_reeling = seconds
	_steady = seconds + STANDS_FIRM


func is_reeling() -> bool:
	return _reeling > 0.0


## Hands around the legs: down from whatever it stands on, towards `to`.
func pull_down(to: Vector3) -> void:
	let_go_of_ladder()
	var way := ((to - global_position) * Vector3(1, 0, 1)).normalized()
	item_use.cancel()
	dash(way * 3.6, 0.45)
	velocity.y = 1.2
	_steady = 0.0                  # nobody stands firm through this
	stagger(0.9)


## Rushes in one direction, through the crowd instead of around it.
func dash(speed: Vector3, seconds: float) -> void:
	_dash = speed
	_dash_left = seconds
	collision_mask &= ~Layers.ZOMBIE


## Up or down a ladder along these points, hands and eyes on the rungs.
func climb(way: Array[Vector3], yaw: float) -> void:
	if is_climbing() or not has_control():
		return
	weapons.break_off()
	item_use.cancel()
	crouching = false
	_climb = way.duplicate()
	_climb_yaw = yaw


func is_climbing() -> bool:
	return not _climb.is_empty()


func let_go_of_ladder() -> void:
	_climb.clear()


func _go_on_climbing(delta: float) -> void:
	if health.is_dead():
		let_go_of_ladder()
		return
	var before := global_position
	global_position = global_position.move_toward(_climb[0], CLIMB_SPEED * delta)
	velocity = (global_position - before) / delta
	model.rotation.y = lerp_angle(model.rotation.y, _climb_yaw, 1.0 - exp(-turn_sharpness * delta))
	_noise_timer -= delta
	if _noise_timer <= 0.0:
		_noise_timer = 0.45
		AudioManager.play_3d(RUNGS.pick_random(), global_position, -12.0, 0.1, 5.0, 30.0)
		Events.noise_emitted.emit(global_position, RUNG_HEARD * role.mult(&"noise"), self)
	if global_position.distance_to(_climb[0]) < 0.02:
		_climb.pop_front()
		if _climb.is_empty():
			velocity = Vector3.ZERO
	_was_on_floor = true
	_last_vertical_speed = 0.0
	RenderingServer.global_shader_parameter_set("player_position", global_position)


## Feet on something, or on a rung. A friend's body is told so instead of finding out.
func grounded() -> bool:
	return is_on_floor() or is_climbing()


## Where shots are traced from (roughly the right shoulder height).
func get_shoulder_position() -> Vector3:
	return global_position + Vector3.UP * lerpf(1.45, 0.95, crouch_amount)


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _read_input() -> void:
	var captured := has_control()
	input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if captured or (takedown.dragging and can_look()) else Vector2.ZERO
	is_aiming = captured and not builder.is_active() and _holds(&"aim", "toggle_aim")

	if captured and Input.is_action_just_pressed("crouch"):
		if crouching:
			_try_stand()
		else:
			crouching = true

	var wants_sprint := _holds(&"sprint", "toggle_sprint") and input_dir.length() > 0.2 and not is_aiming \
			and not weapons.blocks_sprint() and not is_reeling()
	is_sprinting = wants_sprint and not stats.exhausted and is_on_floor()
	if is_sprinting and crouching and not _try_stand():
		is_sprinting = false
	if is_sprinting and not stats.drain(sprint_cost * role.mult(&"sprint_cost") * get_physics_process_delta_time()):
		is_sprinting = false


## Whether a key counts as held. If the settings say so one press switches it on and the next one off;
## it also ends by itself: aiming with the controls (a menu, the wheel, building) or by running, sprinting when standing still.
func _holds(action: StringName, setting: String) -> bool:
	if not Settings.get_value(setting):
		_latched.erase(action)
		return Input.is_action_pressed(action)
	var over := not has_control() or builder.is_active() or Input.is_action_just_pressed("sprint") if action == &"aim" else input_dir.length() <= 0.2
	if over:
		_latched.erase(action)
	elif Input.is_action_just_pressed(action):
		_latched[action] = not _latched.get(action, false)
	return _latched.get(action, false)


func _try_stand() -> bool:
	ceiling_check.force_shapecast_update()
	if ceiling_check.is_colliding():
		return false
	crouching = false
	return true


func _update_crouch(delta: float) -> void:
	var target := 1.0 if crouching else 0.0
	crouch_amount = lerpf(crouch_amount, target, 1.0 - exp(-crouch_sharpness * delta))
	_capsule.height = lerpf(stand_height, crouch_height, crouch_amount)
	collision.position.y = _capsule.height * 0.5


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		_coyote = coyote_time
		return
	_coyote -= delta
	var mult := fall_gravity_mult if velocity.y < 0.0 else 1.0
	velocity.y -= _gravity * mult * delta


func _handle_jump(delta: float) -> void:
	_jump_buffer -= delta
	if has_control() and Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	if _jump_buffer <= 0.0 or _coyote <= 0.0:
		return
	_jump_buffer = 0.0
	if crouching:
		_try_stand()   # jump while crouched = stand up
		return
	if not is_reeling() and stats.try_spend(jump_cost):
		velocity.y = jump_velocity
		_coyote = 0.0


func _apply_movement(delta: float) -> void:
	_reeling -= delta
	_steady -= delta
	if _dash_left > 0.0:
		_dash_left -= delta
		velocity.x = _dash.x
		velocity.z = _dash.z
		if _dash_left <= 0.0:
			velocity *= Vector3(0.35, 1.0, 0.35)
			collision_mask |= Layers.ZOMBIE
		return
	var speed := walk_speed
	if crouch_amount > 0.5:
		speed = crouch_speed * role.mult(&"crouch_speed")
	elif is_aiming:
		speed = aim_speed * role.mult(&"aim_move") * (weapons.current.aim_move_speed_mult if weapons.current else 1.0)
	elif is_sprinting:
		speed = sprint_speed

	if takedown.dragging:
		speed = Takedown.HAUL_SPEED
	speed *= role.mult(&"move_speed") * weapons.pace() * (REELING_PACE if is_reeling() else 1.0)
	# Movement is relative to where the camera looks (yaw only).
	var dir := (Basis(Vector3.UP, camera_rig.yaw) * Vector3(input_dir.x, 0.0, input_dir.y))
	var target := dir * speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate := air_accel
	if is_on_floor():
		rate = ground_accel if target.length() > horizontal.length() else ground_decel
	horizontal = horizontal.lerp(target, 1.0 - exp(-rate * delta))
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _check_landing() -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and _last_vertical_speed < -2.0:
		Events.player_landed.emit(-_last_vertical_speed)
		Events.noise_emitted.emit(global_position, -_last_vertical_speed * LANDS_HEARD * UNDERFOOT[Town.surface_below(self)][0] * role.mult(&"noise"), self)
		var hard := -_last_vertical_speed - FALL_SAFE
		if hard > 0.0:                             # six metres hurt, fifteen kill
			health.take_damage(DamageInfo.create(hard * FALL_HURT, DamageInfo.Type.MELEE, global_position, Vector3.UP, null))
	_was_on_floor = on_floor
	# Counts until the feet touch something else, so hopping on the roof stays safe.
	if on_floor and Engine.get_physics_frames() % 6 == 0:
		on_vehicle = _floor_is_vehicle()


func _floor_is_vehicle() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.5 and hit.get_collider().has_meta(&"vehicle"):
			return true
	var from := global_position + Vector3.UP * 0.3
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.7, Layers.WORLD | Layers.STRUCTURE, [get_rid()])
	var below := get_world_3d().direct_space_state.intersect_ray(q)
	return not below.is_empty() and below.collider.has_meta(&"vehicle")


## Body faces the camera while aiming or attacking, otherwise the direction of travel.
func _update_facing(delta: float) -> void:
	var target_yaw := model.rotation.y
	if takedown.dragging:              # backwards, with it in front
		if get_horizontal_speed() > 0.3:
			model.rotation.y = lerp_angle(model.rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-4.0 * delta))
		return
	if weapons.state == WeaponHolder.State.SWINGING:
		target_yaw = weapons.swing_yaw()
	elif is_aiming or builder.is_active() or weapons.combat_timer > 0.0:
		target_yaw = camera_rig.yaw
	elif get_horizontal_speed() > 0.4:
		target_yaw = atan2(-velocity.x, -velocity.z)
	model.rotation.y = lerp_angle(model.rotation.y, target_yaw, 1.0 - exp(-turn_sharpness * delta))


func _emit_footstep_noise(delta: float) -> void:
	_noise_timer -= delta
	if _noise_timer > 0.0 or not is_on_floor() or takedown.dragging or get_horizontal_speed() < 0.6:
		return
	_noise_timer = 0.4
	var radius := step_noise(Town.surface_below(self), get_horizontal_speed()) * role.mult(&"noise") * (1.0 if is_sprinting else role.mult(&"step_noise"))
	if radius > 0.8:
		Events.noise_emitted.emit(global_position, radius, self)


## How far a step carries: by what is underfoot, by speed, and by whether one creeps.
func step_noise(surface: StringName, speed: float) -> float:
	var ground: Array = UNDERFOOT[surface]
	if crouch_amount > 0.5:
		return ground[1] * clampf(speed / crouch_speed, 0.4, 1.0)
	var steps := walk_noise * speed / walk_speed
	if speed > walk_speed:
		steps = lerpf(walk_noise, sprint_noise, clampf(inverse_lerp(walk_speed, sprint_speed, speed), 0.0, 1.0))
	return steps * ground[0]


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	return {"at": global_position, "yaw": camera_rig.yaw, "role": role.save_state(), "boons": boons.save_state(), "unseen": unseen.save_state(), "goals": goals.save_state(),
			"items": inventory.save_state(),
			"slot": weapons.active_slot, "health": health.health, "stamina": stats.stamina,
			"food": needs.food, "water": needs.water, "wounds": wounds.save_state(), "light": flashlight.on, "goal": crafter.save_state()}


func load_state(s: Dictionary) -> void:
	global_position = s.at
	reset_physics_interpolation()
	camera_rig.yaw = s.yaw
	model.rotation.y = s.yaw
	role.load_state(s.role)            # resets gear and health, so it goes first
	boons.load_state(s.get("boons", {}))
	unseen.load_state(s.get("unseen", {}))
	goals.load_state(s.get("goals", {}))
	weapons.unequip()
	inventory.load_state(s.items)
	if s.slot >= 0:
		weapons.equip(s.slot)
	health.health = clampf(s.health, 1.0, health.max_health)
	health.health_changed.emit(health.health, health.max_health)
	stats.stamina = s.stamina
	needs.food = s.food
	needs.water = s.water
	wounds.load_state(s.get("wounds", {}))
	flashlight.set_on(s.light)
	crafter.load_state(s.get("goal", &""))
