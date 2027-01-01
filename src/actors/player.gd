## One of the living who is run on this computer: whoever sits at it, or (at the host) a friend the computer plays.
## Moves, shoots, uses things, minds its own health. `brain` is empty for the one at the keyboard.
class_name Player
extends CharacterBody3D

signal hurt_by(from: Vector3)
signal hit_something(kind: int)               ## 0 body, 1 head, 2 it died, 3 armour, 4 a friend

const JOG := 4.4
const SPRINT := 6.3
const CROUCH := 2.1
const JUMP := 5.4
const GRAVITY := 15.0
const RADIUS := 0.32
const BLEED := 45.0                           ## seconds on the ground
const GRIP := 40.0                            ## seconds at an edge

var world: World
var pid := 1
var id: StringName = &"rick"
var brain: RefCounted                         ## Bot
var body := Body.new()
var cam: Follow
var state := Survivor.UP
var hp := 100.0
var most := 100.0
var temp := 0.0                               ## painkillers: goes away by itself
var downs := 0
var yaw := 0.0                                ## where it looks
var pitch := 0.0
var busy := false                             ## a menu is open
var still_story := false
# What it carries
var kit := {}                                 ## primary, secondary, medical, gadget (&"" = nothing)
var slot := 0
var mag := {0: 0, 1: 0}
var spare := 0
var gadgets := 0
var mount := {}                               ## the fixed gun one stands at: {"id", "at", "yaw", "arc"}
var gun_heat := 0.0
var _too_hot := false
var traits := {}                              ## perks and gear that are always on
var _once := false                            ## Not Today has been used
var _kills := 0
var cased := &""                              ## a part of something that has to go somewhere: both hands full
# Everything that is under way
var target: Thing
var mate: Survivor                            ## somebody next to one who needs something
var mate_need := ""
var using := 0.0                              ## how far a held key is, 0..1
var heat := 0.0                               ## how much wider than usual it shoots
var wait := 0.0                               ## for the ability
var show_time := 0.0                          ## and how long it still lasts
var rush := 0.0                               ## adrenaline
var held_by := 0
var tired := 0.0                              ## shoves, see shove()
var hot := 0.0                                ## seconds since the last shot
var god := false
var since_hurt := 99.0
var spectate := 0
var stats := {}

var _aim := 0.0
var _raise := 0.0
var _next_shot := 0.0
var _trigger := false
var _soon := 0.0
var _burst := 0
var _clip := &""
var _clip_u := 0.0
var _clip_time := 1.0
var _loads := 0
var _stop_load := false
var _swap := -1.0
var _swap_to := 0
var _swing := -1.0
var _swing_kind := 0
var _swing_hit := false
var _shove := 0.0
var _heal := -1.0
var _heal_who := 0
var _roll := -1.0
var _roll_way := Vector3.ZERO
var _roll_rest := 0.0
var _safe := 0.0
var _flinch := 0.0
var _crouch := false
var _sprint := false
var _air := 0.0
var _jumped := false
var _top := 0.0                               ## where a fall began
var _edge := Vector3.ZERO
var _edge_out := Vector3.ZERO
var _grip := 0.0
var _climb := -1.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _turn := 0.0                              ## where the body looks
var _throw := -1.0
var _fan := 0
var _fan_wait := 0.0
var _use := 0.0
var _use_done := false
var _heart := 0.0
var _asked := {}
var _carry_t := 0.0
var _last_ground := Vector3.ZERO
var _torch: SpotLight3D
var torch_on := true
var _push_wait := 0.0
var _ability_hit := 0.0


func setup(w: World, p_pid: int, p_id: StringName, at: Vector3, p_yaw: float, p_brain: RefCounted = null) -> void:
	world = w
	pid = p_pid
	id = p_id
	brain = p_brain
	yaw = p_yaw
	_turn = p_yaw
	collision_layer = 0
	collision_mask = Build.WALLS | Build.THINGS
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = RADIUS
	s.height = 1.74
	c.shape = s
	c.position.y = 0.88
	add_child(c)
	position = at
	_top = at.y
	_last_ground = at
	body.setup(People.survivor(id))
	body.top_level = true
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.stepped = _on_step
	add_child(body)
	if brain == null:
		cam = Follow.new()
		cam.top_level = true
		cam.skip = [get_rid()]
		add_child(cam)
		cam.reset(at, p_yaw)
		cam.current = true
		_torch = SpotLight3D.new()
		_torch.light_energy = 5.0
		_torch.light_color = Color(1.0, 0.94, 0.82)
		_torch.spot_range = 32.0
		_torch.spot_angle = 30.0
		_torch.spot_attenuation = 0.75
		_torch.shadow_enabled = Display.level() > 0
		cam.add_child(_torch)
		_torch.position = Vector3(0.1, -0.3, -0.9)
	most = Data.CAST[id].health
	hp = most
	traits = Game.traits(id) if brain == null else {}
	outfit({})
	reset_physics_interpolation()


## Somebody else from now on: at the mirror.
func become(who: StringName) -> void:
	id = who
	var hat := Game.hat_of(who)
	body.queue_free()
	body = Body.new()
	body.setup(People.survivor(id))
	body.top_level = true
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.stepped = _on_step
	add_child(body)
	body.wear(hat)
	most = Data.CAST[id].health
	hp = most
	traits = Game.traits(who) if brain == null else {}
	outfit(Game.loadout(who))


## Everything new: at the start, out of the safe room, back from the dead.
func outfit(loadout: Dictionary) -> void:
	kit = Arsenal.fix(loadout)
	mag = {0: most_rounds(0), 1: most_rounds(1)}
	spare = most_spare() if traits.has(&"press") else most_spare() * 2 / 3
	gadgets = Arsenal.GADGETS[kit.gadget].count + (1 if traits.has(&"pockets") else 0) + (1 if traits.has({&"lure": &"lures", &"wire": &"reel"}.get(kit.gadget, &"")) else 0)
	temp = 30.0 if traits.has(&"stove") and world.fight() else 0.0
	slot = 0
	_stop_all()
	_dress()


## Into the next map: what one has on them, a little better off than one came in.
func packed_up() -> Dictionary:
	var up := state != Survivor.DEAD and state != Survivor.WAITING
	return {"kit": kit.duplicate(), "mag": {0: most_rounds(0), 1: most_rounds(1)}, "spare": maxi(spare, most_spare() / 3), "gadgets": gadgets, "slot": slot,
		"hp": maxf(hp if up and state != Survivor.DOWN else 0.0, most * 0.5)}


func unpack(d: Dictionary) -> void:
	kit = Arsenal.fix(d.kit)
	for s: String in ["medical", "gadget"]:                     # used up is used up
		kit[s] = d.kit[s]
	mag = d.mag.duplicate()
	spare = d.spare
	gadgets = d.gadgets
	slot = d.slot
	hp = d.hp
	_stop_all()
	_dress()


func _dress() -> void:
	var g := held()
	body.fits = Arsenal.parts_of(kit) if slot == 0 and state != Survivor.DOWN and mount.is_empty() else []
	if state == Survivor.DOWN:
		body.hold("")
		body.arm(g)
		body.sling(&"")
		return
	if cased != &"":
		body.arm(&"")
		body.hold(String(cased))
	elif Arsenal.is_gun(g):
		body.hold("")
		body.arm(g)
	else:
		body.arm(&"")
		body.hold(String(g))
	body.sling(kit.get("secondary" if slot == 0 else "primary", &"") if cased == &"" else kit.get("primary", &""))


func held() -> StringName:
	if not mount.is_empty():
		return &"mounted"
	if state == Survivor.DOWN:
		return kit.secondary if Arsenal.is_gun(kit.get("secondary", &"")) else &"nine"
	return kit.get("primary" if slot == 0 else "secondary", &"nine")


func gun() -> Dictionary:
	if slot != 0 or state == Survivor.DOWN or not mount.is_empty():
		return Arsenal.of(held())
	return _main_gun()


var _fitted := {}
var _fitted_for := ""

func _main_gun() -> Dictionary:
	var key := "%s %s %s %s" % [kit.get("primary"), kit.get("barrel"), kit.get("sight"), kit.get("clip")]
	if key != _fitted_for:
		_fitted_for = key
		_fitted = Growth.fitted(kit.primary, Arsenal.parts_of(kit))
	return _fitted


func most_rounds(which: int) -> int:
	return int(_main_gun().mag) if which == 0 else int(Arsenal.of(kit.get("secondary", &"nine")).get("mag", 0))


func most_spare() -> int:
	var g: Dictionary = Arsenal.GUNS[kit.primary]
	return int(g.spare * (1.15 if world.bonus(&"moist") else 1.0))


func rounds() -> int:
	if not mount.is_empty():
		return 99
	return mag[1] if state == Survivor.DOWN or slot == 1 else mag[0]


func is_up() -> bool:
	return state == Survivor.UP


func is_free() -> bool:
	return state == Survivor.UP and held_by == 0 and _climb < 0.0


func look_way() -> Vector3:
	return -cam.global_basis.z if cam and brain == null else Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD


func flat_way() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func eyes() -> Vector3:
	return position + Vector3(0, 0.8 if state == Survivor.DOWN else 1.15 if _crouch else 1.6, 0)


func aiming() -> float:
	return _aim


func low() -> bool:
	return _crouch and state == Survivor.UP


func dodges() -> bool:
	return _safe > 0.0


func health() -> float:
	return hp + temp


func quick() -> float:
	return 1.55 if rush > 0.0 else 1.0


## Behind a gun that stands there.
func take_mount(m: Dictionary) -> void:
	_stop_all()
	_crouch = false
	mount = m
	gun_heat = 0.0
	position = m.at
	yaw = m.yaw
	if cam:
		cam.yaw = yaw
		cam.pitch = 0.0
	_dress()
	reset_physics_interpolation()


func leave_mount() -> void:
	if mount.is_empty():
		return
	Net.ask("unmount", [pid, mount.id])
	mount = {}
	_dress()


func _stop_all() -> void:
	leave_mount()
	_clip = &""
	_loads = 0
	_burst = 0
	_swing = -1.0
	_heal = -1.0
	_throw = -1.0
	_swap = -1.0
	_use = 0.0
	body.clip = &""

# --- Input -------------------------------------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if brain:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.turn(event.screen_relative)
		return
	if busy:
		return
	if event.is_action_pressed("shoulder"):
		cam.swap()
	elif event.is_action_pressed("point"):
		world.point_at()
	elif event.is_action_pressed("torch"):
		torch_on = not torch_on
		Sound.ui("lamp_out", -14.0, 1.5)
	if state == Survivor.DEAD:
		if event.is_action_pressed("attack") or event.is_action_pressed("jump"):
			spectate += 1
		return
	if state == Survivor.DOWN:
		if event.is_action_pressed("attack"):
			_trigger = true
			_soon = 0.12
		elif event.is_action_pressed("reload"):
			reload()
		elif event.is_action_pressed("ability") and id == &"rick":
			use_ability()
		return
	if state != Survivor.UP or held_by > 0:
		return
	if not mount.is_empty():
		for a: String in ["interact", "jump", "swap", "first", "second", "dodge", "crouch"]:
			if event.is_action_pressed(a):
				leave_mount()
				_use_done = true
		return
	if event.is_action_pressed("attack"):
		_trigger = true
		_soon = 0.12
	elif event.is_action_pressed("shove"):
		shove()
	elif event.is_action_pressed("dodge"):
		dodge(_stick())
	elif event.is_action_pressed("jump"):
		jump()
	elif event.is_action_pressed("crouch"):
		_crouch = not _crouch if Settings.get_value("toggle_crouch") else true
	elif event.is_action_released("crouch") and not Settings.get_value("toggle_crouch"):
		_crouch = false
	elif event.is_action_pressed("gadget"):
		use_gadget()
	elif event.is_action_pressed("reload") and not (event is InputEventJoypadButton and (target or mate)):
		reload()
	elif event.is_action_pressed("ability"):
		use_ability()
	elif event.is_action_pressed("swap"):
		swap(1 - slot)
	elif event.is_action_pressed("first"):
		swap(0)
	elif event.is_action_pressed("second"):
		swap(1)
	elif event.is_action_pressed("share"):
		share()
	elif event.is_action_pressed("sprint") and (event is InputEventJoypadButton or Settings.get_value("toggle_sprint")):
		_sprint = not _sprint


func _stick() -> Vector3:
	var s := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if not busy else Vector2.ZERO
	return Basis(Vector3.UP, yaw) * Vector3(s.x, 0, s.y)

# --- Every step ---------------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if world == null or world.frozen:
		return
	var way := Vector3.ZERO
	var wants_run := false
	if brain:
		brain.call("think", delta)
		way = brain.get("move")
		wants_run = brain.get("sprint")
	else:
		yaw = cam.yaw
		pitch = cam.pitch
		way = _stick()
		wants_run = not busy and (_sprint or not Settings.get_value("toggle_sprint") and not Controls.pad and Input.is_action_pressed("sprint"))
	_timers(delta)
	match state:
		Survivor.DEAD, Survivor.WAITING:
			velocity = Vector3(0, velocity.y - GRAVITY * delta, 0)
			move_and_slide()
			return
		Survivor.HANG:
			_hanging(delta)
			return
		Survivor.DOWN:
			hp -= delta * 100.0 / BLEED * (0.55 if using_on_me() else 1.0) * (0.66 if traits.has(&"stubborn") else 1.0)
			if hp <= 0.0 and not god:
				die()
	if _climb >= 0.0:
		_climb += delta / 0.42
		var u := clampf(_climb, 0.0, 1.0)
		position = Vector3(lerpf(_climb_from.x, _climb_to.x, smoothstep(0.3, 1.0, u)), lerpf(_climb_from.y, _climb_to.y, smoothstep(0.0, 0.6, u)), lerpf(_climb_from.z, _climb_to.z, smoothstep(0.3, 1.0, u)))
		velocity = Vector3.ZERO
		_top = position.y
		if _climb >= 1.0:
			_climb = -1.0
			velocity = (_climb_to - _climb_from).normalized() * Vector3(1, 0, 1) * 3.0
		return
	if held_by > 0:
		_dragged(delta)
		return
	if not mount.is_empty():
		yaw = mount.yaw + clampf(wrapf(yaw - mount.yaw, -PI, PI), -mount.arc, mount.arc)
		pitch = clampf(pitch, -0.45, 0.35)
		if cam:
			cam.yaw = yaw
			cam.pitch = pitch
		position = mount.at
		velocity = Vector3.ZERO
		_top = position.y
		return
	if state == Survivor.DOWN:
		way = Vector3.ZERO
	var on_floor := is_on_floor()
	var flat := Vector3(velocity.x, 0, velocity.z)
	if _roll >= 0.0:
		_roll += delta / 0.46
		var k := lerpf(8.6, 4.0, _roll)
		flat = _roll_way * k
		if _roll >= 1.0:
			_roll = -1.0
	else:
		var forward := way.length() > 0.3 and way.normalized().dot(flat_way()) > 0.35
		var fighting := _next_shot > 0.0 and hot < 0.35 or _aim > 0.3 or _swing >= 0.0 or _heal >= 0.0 or _use > 0.05
		var runs := wants_run and forward and not fighting and state == Survivor.UP
		if runs:
			_crouch = false
		elif way.length() < 0.1:
			_sprint = false
		var pace := SPRINT if runs else CROUCH if _crouch else JOG
		pace *= float(Data.CAST[id].speed) * (1.16 if rush > 0.0 else 1.0)
		if Arsenal.is_gun(held()) and state == Survivor.UP:
			pace *= float(gun().get("heavy", 1.0))
		if cased != &"":
			pace *= 0.82
		pace = lerpf(pace, minf(pace, 2.9), _aim * (1.0 - 0.0))
		if _heal >= 0.0:
			pace = minf(pace, 1.6)
		if _use > 0.05:
			pace = 0.0
		if _flinch > 0.0:
			pace *= 0.72
		if health() < 25.0 and state == Survivor.UP and rush <= 0.0:
			pace *= 0.86
		pace *= world.drag_at(position)
		if not runs and way.length() > 0.1 and way.normalized().dot(flat_way()) < -0.4:
			pace *= 0.88
		var want := way.limit_length(1.0) * pace
		flat = flat.lerp(want, 1.0 - exp(-(14.0 if on_floor else 2.6) * delta))
		if cam:
			cam.run = lerpf(cam.run, 1.0 if runs and flat.length() > 5.0 else 0.0, 1.0 - exp(-5.0 * delta))
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y = velocity.y - GRAVITY * delta if not on_floor else maxf(velocity.y, -0.5)
	_past_others(delta)
	var before := position
	move_and_slide()
	_on_air(delta, before)
	if position.y < world.bottom(position):
		position = _last_ground
		velocity = Vector3.ZERO
		_top = position.y
		hurt(30.0, position, 0)


## Falls, landings, and the edge one grabs on the way down.
func _on_air(delta: float, before: Vector3) -> void:
	if is_on_floor():
		if _air > 0.12:
			var deep := _top - position.y
			var v := 0.0 if deep < 3.6 else (deep - 3.6) * 13.0
			if deep > 0.8:
				Sound.at("step_%s_1" % world.step_sound(position), position, -2.0, 4.0)
				if cam:
					cam.kick(-0.02 - minf(deep, 5.0) * 0.012)
			if v > 0.0 and not world.soft_landing(position):
				hurt(v, position, 0)
		_air = 0.0
		_jumped = false
		_top = position.y
		_last_ground = position
		return
	if _air == 0.0:
		_top = maxf(before.y, position.y)
	_air += delta
	_top = maxf(_top, position.y)
	# Walked off something high: hands on the edge. Whoever jumps has meant it, and so has whoever goes down where one is meant to.
	if state == Survivor.UP and not _jumped and _air < 0.3 and velocity.y < -1.0 and _roll < 0.0 and not world.meant_drop(position):
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(position + Vector3(0, 0.3, 0), position - Vector3(0, 4.6, 0), Build.WALLS | Build.THINGS, [get_rid()])
		if space.intersect_ray(q).is_empty():
			_edge = _last_ground
			_edge_out = Vector3(position.x - _last_ground.x, 0, position.z - _last_ground.z).normalized()
			if _edge_out.length_squared() < 0.5:
				_edge_out = flat_way()
			_hang_on()


func _hang_on() -> void:
	# Find the rim: from outside, towards it.
	var space := get_world_3d().direct_space_state
	var out := _edge + _edge_out * 1.1 - Vector3(0, 0.35, 0)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(out, out - _edge_out * 1.6, Build.WALLS | Build.THINGS))
	if not hit.is_empty():
		var n: Vector3 = hit.normal
		n.y = 0.0
		if n.length_squared() > 0.1:
			_edge_out = n.normalized()
		_edge = Vector3(hit.position.x, _edge.y, hit.position.z) - _edge_out * 0.55
	position = _edge + _edge_out * 0.93 - Vector3(0, 1.92, 0)
	velocity = Vector3.ZERO
	_grip = GRIP
	_stop_all()
	_set_state(Survivor.HANG)
	Sound.at("player_hurt", position, -4.0, 5.0, 1.2)


func _hanging(delta: float) -> void:
	velocity = Vector3.ZERO
	yaw = yaw if cam else atan2(_edge_out.x, _edge_out.z)
	_grip -= delta * (0.3 if using_on_me() else 1.0)
	if _grip <= 0.0:
		_set_state(Survivor.UP)
		_jumped = true
		_top = position.y
		position += _edge_out * 0.25
		var q := PhysicsRayQueryParameters3D.create(position, position - Vector3(0, 40, 0), Build.WALLS | Build.THINGS)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			die()


func pulled_up() -> void:
	if state != Survivor.HANG:
		return
	position = _edge
	_top = position.y
	_last_ground = position
	_set_state(Survivor.UP)
	reset_physics_interpolation()


func grip_left() -> float:
	return clampf(_grip / GRIP, 0.0, 1.0)


## Somebody has hold of this one and it goes where it is pulled.
func _dragged(delta: float) -> void:
	var z: Zed = world.horde.all.get(held_by)
	velocity = Vector3(0, velocity.y - GRAVITY * delta if not is_on_floor() else -0.5, 0)
	if z and z.kind == Zed.TOW:
		var to := z.position - position
		if Vector2(to.x, to.z).length() > 1.5:
			var v := Vector3(to.x, 0, to.z).normalized() * 4.2
			velocity.x = v.x
			velocity.z = v.z
			if to.y > 0.4 or is_on_wall():                       # over whatever is in between
				velocity.y = 3.2
	_top = position.y
	move_and_slide()
	if is_on_floor():
		_last_ground = position


func _past_others(delta: float) -> void:
	for id_: int in world.horde.all:
		var z: Zed = world.horde.all[id_]
		var to := position - z.position
		if absf(to.y) > 1.4:
			continue
		to.y = 0.0
		var need: float = 0.3 + Zed.KINDS[z.kind].wide * 0.9
		var d := to.length()
		if d < need and z.clip not in [&"fall_b", &"fall_s", &"fall_f"]:
			velocity += (to / d if d > 0.01 else flat_way()) * minf((need - d) * 90.0 * delta, 1.6)


func _timers(delta: float) -> void:
	_safe = maxf(_safe - delta, 0.0)
	_flinch = maxf(_flinch - delta, 0.0)
	_roll_rest = maxf(_roll_rest - delta, 0.0)
	_next_shot = maxf(_next_shot - delta, 0.0)
	_soon -= delta
	hot += delta
	since_hurt += delta
	wait = maxf(wait - delta, 0.0)
	show_time = maxf(show_time - delta, 0.0)
	rush = maxf(rush - delta, 0.0)
	tired = maxf(tired - delta * (1.5 if traits.has(&"cardio") else 0.75), 0.0)
	if traits.has(&"secondwind") and state == Survivor.UP and hp < 40.0 and since_hurt > 8.0:
		hp = minf(hp + delta * 2.5, 40.0)
	temp = maxf(temp - delta * (0.22 if traits.has(&"slow") else 0.45), 0.0)
	heat = maxf(heat - delta * (5.0 + heat * 2.0), 0.0)
	if not mount.is_empty() and (_next_shot <= 0.0 or _too_hot):
		gun_heat = maxf(gun_heat - delta * 0.34, 0.0)
		_too_hot = _too_hot and gun_heat > 0.25
	_shove = maxf(_shove - delta / 0.45, 0.0)
	if state not in [Survivor.UP, Survivor.DOWN]:
		return
	if _swap >= 0.0:
		_swap += delta / 0.34 * quick() * (2.0 if traits.has(&"fiddle") else 1.0)
		if _swap >= 0.5 and slot != _swap_to:
			slot = _swap_to
			_dress()
		if _swap >= 1.0:
			_swap = -1.0
	_clips(delta)
	_shooting(delta)
	if _swing >= 0.0:
		_swinging(delta)
	if _fan > 0:
		_fan_wait -= delta
		if _fan_wait <= 0.0:
			_fan_wait = 0.14
			_fan_shot()
	if _heal >= 0.0:
		_healing(delta)
	if _throw >= 0.0:
		_throw += delta / 0.5
		if _throw >= 1.0:
			_throw = -1.0
			_dress()
	if state == Survivor.UP and health() < 30.0 and brain == null:
		_heart -= delta
		if _heart <= 0.0:
			_heart = 1.05
			Sound.ui("heartbeat", -12.0)

# --- Shooting ------------------------------------------------------------------------------------------------------------------------------------

func _wants_fire() -> bool:
	if brain:
		return brain.get("fire")
	return not busy and Input.is_action_pressed("attack")


func _shooting(delta: float) -> void:
	var g := gun()
	var aims: bool = brain.get("aim") if brain else not busy and Input.is_action_pressed("aim")
	var can := held_by == 0 and _roll < 0.0 and _heal < 0.0 and _swap < 0.0 and _climb < 0.0 and cased == &"" and state in [Survivor.UP, Survivor.DOWN]
	var is_gun := Arsenal.is_gun(held())
	var aim_now := aims and can and is_gun and _clip not in [&"magazine", &"stick", &"pistol", &"box", &"cylinder", &"tube", &"sniper"] and _shove <= 0.0
	_aim = move_toward(_aim, 1.0 if aim_now or _fan > 0 else 0.0, delta * (7.5 if g.get("small", false) else 6.0 if not g.has("heavy") else 4.5) * float(g.get("raise", 1.0)))
	var hold := _wants_fire()
	if not can or _use > 0.05:
		_trigger = false
		return
	if not is_gun:
		if (hold or _soon > 0.0) and _swing < 0.0 and _shove <= 0.0:
			_soon = 0.0
			_swing = 0.0
			_swing_hit = false
			_swing_kind = 1 - _swing_kind
			Sound.at("melee_swing", position + Vector3(0, 1.3, 0), -6.0, 4.0, 0.95)
		return
	if _burst > 0 and _next_shot <= 0.0:
		_burst -= 1
		_fire()
		if _burst == 0:
			_next_shot += float(g.gap)
		return
	if not mount.is_empty() and _too_hot:
		return
	var wants := hold if g.auto else _trigger or _soon > 0.0 and _next_shot <= 0.0
	if brain and hold:
		wants = true
	if wants and _next_shot <= 0.0 and _shove <= 0.3:
		if rounds() <= 0:
			if _clip == &"" and _trigger:
				Sound.at("dry_fire", position + Vector3(0, 1.3, 0), -6.0, 3.0)
			_trigger = false
			_soon = 0.0
			reload()
			return
		if _loads > 0 or String(_clip).begins_with("shells"):           # a round goes in one by one: that can wait
			_clip = &""
			_loads = 0
		elif _clip in [&"magazine", &"stick", &"pistol", &"box", &"cylinder", &"tube", &"sniper"]:
			return
		_trigger = false
		_soon = 0.0
		if g.has("burst"):
			_burst = int(g.burst) - 1
		_fire()


func spread() -> float:
	var g := gun()
	if not Arsenal.is_gun(held()):
		return 1.0
	var v := Vector2(velocity.x, velocity.z).length()
	var wide: float = lerpf(g.spread, g.aim, _aim)
	wide += heat * lerpf(1.0, 0.55, _aim) + clampf((v - 2.0) / 5.0, 0.0, 1.0) * 1.5 * (1.0 - _aim * 0.7) + (1.6 if not is_on_floor() else 0.0)
	return wide * ((0.55 if traits.has(&"planted") else 0.82) if _crouch else 1.0) * ((0.6 if traits.has(&"lastword") else 1.25) if state == Survivor.DOWN else 1.0)


func _fire() -> void:
	var g := gun()
	var name := held()
	if not mount.is_empty():
		gun_heat += 0.013
		if gun_heat >= 1.0:
			_too_hot = true
			Sound.at("steam", position + Vector3(0, 1.2, 0), -6.0, 5.0)
	elif state == Survivor.DOWN or slot == 1:
		mag[1] -= 1
	else:
		mag[0] -= 1
	var rate := float(g.rate) * (2.0 if id == &"moist" and show_time > 0.0 else 1.0)
	_next_shot = 1.0 / rate
	hot = 0.0
	stats.shots = stats.get("shots", 0) + 1
	if show_time > 0.0 and id == &"bd":
		show_time = 0.0
		Net.ask("seen", [pid])
	var from := cam.global_position if cam and brain == null else eyes()
	var way := look_way()
	var skip := 0.0
	if cam and brain == null:                          # what is between the camera and oneself can't be hit
		skip = maxf((eyes() - from).dot(way), 0.0) + 0.1
	var jolt := Arsenal.weight(name)
	body.fire(jolt)
	body.empty = rounds() <= 0 and name == &"nine"
	heat = minf(heat + float(g.bloom), 4.5)
	if cam:
		var steady := lerpf(1.0, 0.7, _aim) * ((0.5 if traits.has(&"planted") else 0.8) if _crouch else 1.0)
		cam.recoil(float(g.kick) * steady, randf_range(-1.0, 1.0) * float(g.side) * steady)
	if cam and brain == null:
		cam.punch(jolt * lerpf(1.0, 0.75, _aim))
		world.hud.draw.kick(jolt)
		if Controls.pad and float(Settings.get_value("camera_shake")) > 0.0:
			Input.start_joy_vibration(0, jolt * 0.5, minf(0.35 + jolt * 0.6, 1.0), 0.06 + jolt * 0.1)
	if g.has("blast"):
		var at := _muzzle_end(from + way * skip, way, 60.0)
		var start := body.muzzle()
		Net.ask("lob", [pid, name, start, (at - start).normalized() * 30.0 + Vector3(0, 2.2, 0)])
		world.shot_fx(pid, name, start, PackedVector3Array())
		Net.shot(pid, name, start, PackedVector3Array())
		_after_shot(g)
		return
	var ends := PackedVector3Array()
	var hits := []
	var wide := deg_to_rad(spread())
	var n := int(g.get("pellets", 1))
	for i in n:
		var a := randf() * TAU
		var r := sqrt(randf()) * wide * (1.0 if n > 1 else 0.62)
		var side := way.cross(Vector3.UP).normalized()
		var up := side.cross(way)
		var w := (way + (side * cos(a) + up * sin(a)) * tan(r)).normalized()
		ends.append(_trace(from + w * skip, w, g, hits))
	world.shot_fx(pid, name, body.muzzle(), ends)
	Net.shot(pid, name, body.muzzle(), ends)
	_send_hits(name, hits, way)
	_after_shot(g)


func _after_shot(g: Dictionary) -> void:
	if g.has("cycle") and rounds() > 0:
		_start(g.cycle, minf(0.95 / float(g.rate), 0.75))
	elif rounds() <= 0 and not (brain == null and _burst > 0):
		_soon = -1.0


## Where the muzzle can really reach on the way to what the middle of the picture points at.
func _muzzle_end(from: Vector3, way: Vector3, far: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, from + way * far, Build.WALLS | Build.THINGS, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if not h.is_empty() else from + way * far


## One bullet. Collects into `hits`: zid -> what goes into it. Returns where it ends.
func _trace(from: Vector3, way: Vector3, g: Dictionary, hits: Array) -> Vector3:
	var far := 140.0
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * far, Build.WALLS | Build.THINGS, [get_rid()]))
	# Standing behind something: the gun is behind it, whatever the eye sees over it.
	if cam and brain == null and not wall.is_empty() and from.distance_to(wall.position) > 1.2:
		var m := eyes() - Vector3(0, 0.12, 0)
		var near := space.intersect_ray(PhysicsRayQueryParameters3D.create(m, m + (wall.position - m).limit_length(1.6), Build.WALLS, [get_rid()]))
		if not near.is_empty():
			wall = near
	var stop: float = from.distance_to(wall.position) if not wall.is_empty() else far
	var left := int(g.through)
	var strong := 1.0
	var end := from + way * stop
	for h: Array in world.horde.probe(from, way, stop):
		var z: Zed = h[2]
		var d: float = h[0]
		if d > stop:
			break
		var fade := lerpf(1.0, float(g.least), clampf((d - float(g.near)) / (float(g.far) - float(g.near)), 0.0, 1.0))
		var place := from + way * d
		z.hit(h[1], place, way, float(g.push))
		_gather(hits, z.id, h[1], float(g.damage) * fade * strong, place, way)
		if h[1] == Zed.ARMOR:
			left = 0
		left -= 1
		strong *= 0.7
		end = place
		if left <= 0:
			break
	if left > 0:
		end = from + way * stop
		if brain == null and (Data.FRIENDLY[world.level_no] > 0.0 or world.friendly):           # a computer's bullets never hurt a friend
			var f := world.friend_in_line(pid, from, way, stop)
			if f:
				Net.ask("friendly", [pid, f.pid, float(g.damage) * strong])
				hit_something.emit(4)
				return f.chest()
		if not wall.is_empty():
			var what: Object = wall.collider
			if what.has_meta("shot"):
				Net.ask("shot_at", [pid, what.get_meta("shot"), float(g.damage), wall.position])
			world.impact(wall.position, wall.normal, what)
	return end


func _gather(hits: Array, zid: int, part: int, damage: float, place: Vector3, _way: Vector3) -> void:
	for h: Array in hits:
		if h[0] == zid:
			h[2] += damage * (3.0 if part == Zed.HEAD and h[1] != Zed.HEAD else 1.0) if h[1] != Zed.ARMOR else damage
			h[3] += 1
			if part == Zed.WEAK or part == Zed.HEAD and h[3] > 2 and h[1] == Zed.TORSO:
				h[1] = part if part == Zed.WEAK else h[1]
			return
	hits.append([zid, part, damage, 1, place])


func _send_hits(name: StringName, hits: Array, way: Vector3) -> void:
	if hits.is_empty():
		return
	stats.hits = stats.get("hits", 0) + 1
	var push := float(Arsenal.of(name).get("push", 1.0))
	var pellets := int(Arsenal.of(name).get("pellets", 1))
	var out := []
	for h: Array in hits:
		out.append([h[0], h[1], h[2], push * (1.0 if pellets == 1 else clampf(h[3] / (pellets * 0.45), 0.25, 1.2))])
	Net.ask("hits", [pid, name, out, way])
	var kind := 0
	for h: Array in hits:
		kind = maxi(kind, 1 if h[1] in [Zed.HEAD, Zed.WEAK] else 0) if h[1] != Zed.ARMOR else 3 if hits.size() == 1 else kind
	hit_something.emit(kind)

# --- Reloading -------------------------------------------------------------------------------------------------------------------------------------

func reload() -> void:
	var g := gun()
	if not mount.is_empty():
		return
	if not Arsenal.is_gun(held()) or _clip != &"" and not _clip in [&"pump", &"lever", &"bolt_action"] or _swap >= 0.0 or _heal >= 0.0 or rounds() >= int(g.mag) or cased != &"":
		return
	if slot == 0 and state == Survivor.UP and spare <= 0:
		if brain == null and rounds() <= 0:
			world.hud_note("out")
			swap(1)
		return
	_burst = 0
	if g.clip == &"shells":
		_start(&"shells_start", 0.34)
		_loads = 1
		_stop_load = false
	else:
		_start(g.clip, float(g.reload))
	Net.ask("reloads", [pid])


func _start(name: StringName, secs: float) -> void:
	_clip = name
	_clip_u = 0.0
	_clip_time = secs
	body.clip = name
	body.clip_u = 0.0


func _clips(delta: float) -> void:
	if _clip == &"":
		return
	var before := _clip_u
	var speed := quick() if _clip not in [&"pump", &"lever", &"bolt_action"] else 1.0
	if id == &"rick" and held() == &"sixer":
		speed *= 1.35
	if traits.has(&"lastword") and state == Survivor.DOWN:
		speed *= 2.0
	elif traits.has(&"topup") and _clip not in [&"pump", &"lever", &"bolt_action"] and rounds() > 0:
		speed *= 1.43
	_clip_u += delta / _clip_time * speed
	body.clip_u = minf(_clip_u, 1.0)
	_clip_sounds(before, _clip_u)
	if String(_clip).begins_with("shells"):
		var g := gun()
		if _clip == &"shells_load":
			for t: float in GunClips.GUN[&"shells_load"].get("loads", [0.3, 0.63, 0.96]):
				if before < t and _clip_u >= t and rounds() < int(g.mag) and spare > 0:
					mag[0] += 1
					spare -= 1
		if _clip_u >= 1.0:
			if _clip == &"shells_end":
				_clip = &""
				_loads = 0
			elif rounds() >= int(g.mag) or spare <= 0 or _stop_load:
				_start(&"shells_end", 0.36)
			else:
				_start(&"shells_load", float(g.reload) * 3.0)
		body.clip = _clip
		return
	if _clip_u >= 1.0:
		if _clip not in [&"pump", &"lever", &"bolt_action"]:
			_filled()
		_clip = &""
		body.clip = &""


func _filled() -> void:
	var g := gun()
	body.empty = false
	if slot == 1 or state == Survivor.DOWN:
		mag[1] = int(g.mag)
		return
	var n := mini(int(g.mag) - mag[0], spare)
	mag[0] += n
	spare -= n


func _clip_sounds(a: float, b: float) -> void:
	var c: Dictionary = GunClips.GUN.get(_clip, {})
	for m: Array in c.get("sounds", []):
		if a < m[0] and b >= m[0]:
			Sound.at(String(m[1]), position + Vector3(0, 1.2, 0), -9.0, 3.0)
	if c.has("casing") and a < c.casing and b >= c.casing or _clip in [&"lever", &"bolt_action"] and a < 0.4 and b >= 0.4:
		world.casing(held(), body.port())


func swap(to: int) -> void:
	if to == slot and _swap < 0.0 or state != Survivor.UP or _heal >= 0.0 or _swing >= 0.0 and _swing < 0.5:
		return
	if cased != &"":
		drop_case()
		return
	_clip = &""
	body.clip = &""
	_loads = 0
	_burst = 0
	_swing = -1.0
	_swap = 0.0
	_swap_to = to
	heat = 0.0

# --- Close up ----------------------------------------------------------------------------------------------------------------------------------------

func _swinging(delta: float) -> void:
	var w: Dictionary = Arsenal.MELEE.get(held(), {})
	if w.is_empty():
		_swing = -1.0
		return
	_swing += delta / float(w.time) * quick()
	if not _swing_hit and _swing >= 0.4:
		_swing_hit = true
		var way := look_way()
		var flat := flat_way()
		var hits := []
		var near := []
		for zid: int in world.horde.all:
			var z: Zed = world.horde.all[zid]
			var d := z.position - position
			var long := Vector2(d.x, d.z).length()
			if absf(d.y) > 1.9 or long > float(w.reach) + Zed.KINDS[z.kind].wide or long > 0.6 and Vector3(d.x, 0, d.z).normalized().dot(flat) < 0.45:
				continue
			near.append([long, z])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for n: Array in near.slice(0, int(w.wide)):
			var z: Zed = n[1]
			var part := Zed.TORSO
			var h := z.probe(eyes(), way, 4.0, 0.25)
			if not h.is_empty():
				part = h[1]
			elif randf() < 0.35 and not z.crawls:
				part = Zed.HEAD
			var place := z.middle()
			z.hit(part, place, flat, float(w.push))
			hits.append([z.id, part, float(w.damage), 1, place])
		if not hits.is_empty():
			Sound.at("melee_hit", position + flat + Vector3(0, 1.2, 0), -3.0, 5.0)
			if cam:
				cam.shake(0.22)
			_send_hits(held(), hits, (flat + flat.cross(Vector3.UP) * (0.7 if _swing_kind == 0 else -0.7)).normalized())
		else:
			world.smash(position + Vector3(0, 1.1, 0), flat, float(w.reach), pid, float(w.damage))
	if _swing >= 1.0 or _swing > 0.72 and _wants_fire():
		_swing = -1.0


func shoves_left() -> int:
	return maxi(ceili((5.0 if world.bonus(&"bunny") else 4.0) - tired - 0.01), 0)


func shove() -> void:
	if not is_free() or _shove > 0.25 or _roll >= 0.0 or shoves_left() <= 0:
		if shoves_left() <= 0 and brain == null:
			Sound.ui("dry_fire", -16.0, 0.6)
		return
	tired += 1.0 if tired > 0.0 else 1.15
	_shove = 1.0
	_heal = -1.0
	if _clip != &"" and _loads > 0:
		_clip = &""
		_loads = 0
	var far := 2.3 * (1.3 if id == &"bunny" else 1.0) * (1.2 if traits.has(&"doorman") else 1.0)
	Sound.at("melee_swing", position + Vector3(0, 1.3, 0), -7.0, 4.0, 0.75)
	Net.ask("shove", [pid, position, flat_way(), far])


func dodge(way: Vector3) -> void:
	if not is_free() or _roll >= 0.0 or _roll_rest > 0.0 or not is_on_floor() or cased != &"":
		return
	_roll_way = way.normalized() if way.length() > 0.2 else -flat_way()
	_roll = 0.0
	_roll_rest = 0.7 if traits.has(&"slippery") else 1.25
	_safe = 0.42
	_heal = -1.0
	_use = 0.0
	_crouch = false
	_swing = -1.0
	Sound.at("melee_swing", position + Vector3(0, 0.6, 0), -9.0, 4.0, 0.6)


func jump() -> void:
	if not is_free() or _roll >= 0.0 or not is_on_floor():
		return
	_crouch = false
	# Something waist-high in front: over it.
	var space := get_world_3d().direct_space_state
	var way := flat_way()
	var v := Vector3(velocity.x, 0, velocity.z)
	if v.length() > 1.0:
		way = v.normalized()
	for reach: float in [0.75, 1.1]:
		var from := position + way * reach + Vector3(0, 1.95, 0)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 1.6, 0), Build.WALLS | Build.THINGS))
		if h.is_empty():
			continue
		var up: float = h.position.y - position.y
		if up > 0.55 and up < 1.75 and (h.normal as Vector3).y > 0.75:
			var to: Vector3 = h.position + way * 0.12 + Vector3(0, 0.03, 0)
			var q := PhysicsShapeQueryParameters3D.new()
			var s := CapsuleShape3D.new()
			s.radius = 0.26
			s.height = 1.5
			q.shape = s
			q.transform = Transform3D(Basis.IDENTITY, to + Vector3(0, 0.85, 0))
			q.collision_mask = Build.WALLS | Build.THINGS
			if space.intersect_shape(q, 1).is_empty():
				_climb = 0.0
				_climb_from = position
				_climb_to = to
				Sound.at("step_wood_1", position, -8.0, 4.0)
				return
	velocity.y = JUMP
	_jumped = true

# --- Healing, gadgets, abilities -----------------------------------------------------------------------------------------------------------------------

func heal_target() -> Survivor:
	if kit.medical != &"medkit":
		return null
	var best: Survivor
	var near := 2.4
	for p: Survivor in world.people.values():
		if p.pid != pid and p.state == Survivor.UP and p.hp < p.most * 0.75 and p.at.distance_to(position) < near and (p.at - position).normalized().dot(flat_way()) > 0.6:
			near = p.at.distance_to(position)
			best = p
	return best


func can_heal() -> bool:
	return kit.medical != &"" and (kit.medical != &"medkit" or hp < most * 0.97 or downs > 0) and kit.medical != &"paddles"


## On the ground with nobody else in the game: whatever one carries gets one up, once.
func can_save_self() -> bool:
	return state == Survivor.DOWN and world.people.size() == 1 and kit.get("medical", &"") != &"" and world.fight()


func start_heal(who := 0) -> void:
	if can_save_self() and _heal < 0.0:
		_heal = 0.0
		_heal_who = 0
		return
	if _heal >= 0.0 or not is_free() or kit.medical == &"" or _swap >= 0.0:
		return
	if who == 0 and not can_heal():
		return
	_heal = 0.0
	_heal_who = who
	_clip = &""
	_loads = 0
	body.clip = &""
	body.arm(&"")
	body.hold(Arsenal.MEDICAL[kit.medical].model)


func _healing(delta: float) -> void:
	var keep: bool = brain != null or Input.is_action_pressed("heal")
	if state == Survivor.DOWN:
		_heal = _heal + delta / 3.0 if keep and can_save_self() else -1.0
		if _heal >= 1.0:
			_heal = -1.0
			kit.medical = &""
			Net.ask("shove", [pid, position, flat_way(), 3.2, true])        # room to stand
			get_up(0.4)
			_safe = 1.5
		return
	if not keep or not is_free() or since_hurt < 0.15 and kit.medical == &"medkit" and brain != null:
		_heal = -1.0
		_dress()
		return
	var before := _heal
	_heal += delta / float(Arsenal.MEDICAL[kit.medical].time) * quick() * (1.5 if traits.has(&"medic") else 1.0) * (1.3 if traits.has(&"gauze") and kit.medical == &"medkit" else 1.0)
	if fmod(before, 0.35) > fmod(_heal, 0.35):
		Sound.at("cloth_rip", position + Vector3(0, 1, 0), -14.0, 3.0, 1.2)
	if _heal < 1.0:
		return
	_heal = -1.0
	var what: StringName = kit.medical
	kit.medical = &""
	_dress()
	if _heal_who != 0:
		Net.ask("patch", [pid, _heal_who, traits.has(&"gauze")])
		if id == &"tdog":
			mend(most * 0.4)
		return
	take_medicine(what)
	Net.ask("healed", [pid, what])


func take_medicine(what: StringName, all_of_it := false) -> void:
	var k := 1.1 if world.bonus(&"tdog") else 1.0
	match what:
		&"medkit":
			hp += (most - hp) * (1.0 if all_of_it or traits.has(&"gauze") and _heal_who == 0 else 0.8) * k
			hp = minf(hp, most)
			downs = 0
		&"pills":
			temp = minf(temp + 50.0 * k, most - hp)
		&"shot":
			temp = minf(temp + 25.0 * k, most - hp)
			rush = 30.0 if traits.has(&"cow") else 18.0
	Sound.at("item_pickup", position + Vector3(0, 1, 0), -6.0, 3.0, 1.2)


func mend(much: float) -> void:
	hp = minf(hp + much, most)


## Hands a friend what one carries: something that heals if they have none, or else the gadget.
func share() -> void:
	if not is_free() or _heal >= 0.0:
		return
	var what: StringName = &""
	for p: Survivor in world.people.values():
		if p.pid != pid and p.is_up() and p.at.distance_to(position) < 3.0:
			if kit.medical != &"" and p.medical == &"":
				what = kit.medical
			elif kit.gadget != &"" and gadgets > 0 and p.gadget == &"" and what == &"":
				what = kit.gadget
	if what == &"":
		if brain == null:
			world.hud_note("nobody")
		return
	if what == kit.medical:
		kit.medical = &""
	else:
		gadgets -= 1
		if gadgets <= 0:
			kit.gadget = &""
	Net.ask("share", [pid, what])


func use_gadget() -> void:
	if not is_free() or _throw >= 0.0 or _heal >= 0.0:
		return
	if cased != &"":
		drop_case()
		return
	if kit.gadget == &"" or gadgets <= 0:
		return
	var what: StringName = kit.gadget
	if what == &"boards":
		var a := world.doorway_near(position, flat_way())
		if a < 0:
			if brain == null:
				world.hud_note("doorway")
			return
		Net.ask("gadget", [pid, what, position, flat_way(), a])
	elif what == &"lure":
		_throw = 0.0
		Net.ask("gadget", [pid, what, eyes() + flat_way() * 0.4, look_way() * 13.0 + Vector3(0, 3.0, 0), 0])
	else:
		var at := _floor_ahead(1.3)
		if at == Vector3.INF:
			return
		_throw = 0.0
		Net.ask("gadget", [pid, what, at, flat_way(), 0])
	gadgets -= 1
	if gadgets <= 0:
		kit.gadget = &""


func _floor_ahead(far: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	for d: float in [far, far * 0.6, 0.2]:
		var from := position + flat_way() * d + Vector3(0, 1.0, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3(0, 1, 0), from, Build.WALLS | Build.THINGS)).is_empty():
			continue
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 1.8, 0), Build.WALLS | Build.THINGS))
		if not h.is_empty():
			return h.position
	return Vector3.INF


func use_ability() -> void:
	if wait > 0.0 or held_by > 0 and id != &"bunny" or state != Survivor.UP and not (id == &"rick" and state == Survivor.DOWN) or not world.fight():
		return
	wait = float(Data.CAST[id].wait)
	match id:
		&"rick":
			_fan = 8 if traits.has(&"eight") else 6
			_fan_wait = 0.25
			_stop_all()
			body.hold("")
			body.arm(&"sixer")
		&"moist", &"bd":
			show_time = (12.0 if traits.has(&"overtime") else 8.0) if id == &"moist" else 18.0 if traits.has(&"ghost") else 12.0
		_:
			pass
	Net.ask("ability", [pid, id, eyes() + flat_way() * 0.4, look_way() * 12.0 + Vector3(0, 3.0, 0)])


func _fan_shot() -> void:
	_fan -= 1
	_aim = 1.0
	var best: Zed
	var top := 0.72
	var from := eyes()
	for zid: int in world.horde.all:
		var z: Zed = world.horde.all[zid]
		if z.asleep and z.kind != Zed.COMMON:
			continue
		var to := z.middle() - from
		var d := to.length()
		var score := to.normalized().dot(look_way()) - d * 0.012
		if d < 32.0 and score > top and not world.fan_hit.has(zid) and world.clear(from, z.middle()):
			top = score
			best = z
	body.fire(0.5)
	var end := from + look_way() * 30.0
	if best:
		world.fan_hit[best.id] = true
		end = best.joint(People.HEAD) + Vector3(0, 0.1, 0)
		best.hit(Zed.HEAD, end, look_way(), 2.0)
		Net.ask("hits", [pid, &"sixer", [[best.id, Zed.HEAD, 90.0 if best.kind == Zed.COMMON else 110.0, 1.6]], look_way()])
		hit_something.emit(1)
	if cam:
		cam.recoil(0.012, 0.0)
		cam.punch(0.45)
	world.shot_fx(pid, &"sixer", body.muzzle(), PackedVector3Array([end]))
	Net.shot(pid, &"sixer", body.muzzle(), PackedVector3Array([end]))
	if _fan == 0:
		world.fan_hit.clear()
		_dress()


## Something that has to be carried to where it belongs.
func take_case(what: StringName) -> void:
	_stop_all()
	cased = what
	_dress()


func drop_case() -> void:
	if cased == &"":
		return
	Net.ask("drop_case", [pid, position + flat_way() * 0.5])
	cased = &""
	_dress()

# --- Being hurt ------------------------------------------------------------------------------------------------------------------------------------------

func hurt(damage: float, from: Vector3, zid: int, push := Vector3.ZERO, knock := false) -> void:
	if state in [Survivor.DEAD, Survivor.WAITING] or god and zid != 0:
		return
	if _safe > 0.0 and zid != 0 and held_by == 0:
		if id == &"rick":
			Net.ask("ignored", [pid, 3.0])
		return
	if id == &"moist" and show_time > 0.0:
		damage *= 0.5
	if state == Survivor.DOWN:
		hp -= damage * 0.5
		since_hurt = 0.0
		hurt_by.emit(from)
		return
	if state == Survivor.HANG:
		_grip -= damage * 0.25
		return
	since_hurt = 0.0
	var from_temp := minf(temp, damage)
	temp -= from_temp
	hp -= damage - from_temp
	_flinch = 0.28
	_use = 0.0
	hurt_by.emit(from)
	if randf() < 0.6:
		Sound.at("player_hurt", position + Vector3(0, 1.4, 0), -7.0, 4.0, 1.25 if Data.CAST[id].name in ["Big Bunny Bar"] else 1.0)
	if cam:
		cam.shake(clampf(damage * 0.035, 0.12, 0.8))
		cam.kick(0.01)
	if push != Vector3.ZERO and not (knock and id == &"moist"):
		velocity += push
		if knock:
			_jumped = true
			_roll = -1.0
			_air = 0.01
			_stop_all()
			_dress()
	if hp <= 0.0 and not god and traits.has(&"nottoday") and not _once:
		_once = true
		hp = 1.0
		_safe = 1.5
		if brain == null:
			world.hud.note("NOT TODAY", true)
			Sound.ui("sting", -14.0, 1.3)
	elif hp <= 0.0 and not god:
		go_down()
	elif god:
		hp = maxf(hp, 1.0)


func go_down() -> void:
	downs += 1
	if cased != &"":
		drop_case()
	_stop_all()
	_fan = 0
	if downs >= Data.DOWNS or world.instant_death():
		die()
		return
	hp = 100.0
	temp = 0.0
	_crouch = false
	show_time = 0.0
	mag[1] = maxi(mag[1], int(Arsenal.GUNS[kit.secondary if Arsenal.is_gun(kit.get("secondary", &"")) else &"nine"].mag))
	_set_state(Survivor.DOWN)
	_dress()
	Sound.at("player_hurt", position + Vector3(0, 1, 0), 0.0, 6.0, 0.85)


func get_up(share := 0.3) -> void:
	if state != Survivor.DOWN:
		return
	hp = most * share
	temp = 0.0
	if traits.has(&"grudge"):
		rush = maxf(rush, 8.0)
	_set_state(Survivor.UP)
	_dress()


func die() -> void:
	if state == Survivor.DEAD:
		return
	hp = 0.0
	temp = 0.0
	_stop_all()
	if cased != &"":
		drop_case()
	_set_state(Survivor.DEAD)
	body.arm(&"")
	body.hold("")


## From the dead: let out of somewhere, or jumped back to life.
func come_back(at: Vector3, share: float, full := true) -> void:
	position = at
	velocity = Vector3.ZERO
	_top = at.y
	_last_ground = at
	held_by = 0
	downs = 1
	temp = 0.0
	hp = most * share
	cased = &""
	if full:
		spare = maxi(spare, most_spare() / 3)
		mag = {0: most_rounds(0), 1: most_rounds(1)}
	_set_state(Survivor.UP)
	_dress()
	_safe = 1.5
	reset_physics_interpolation()


func grabbed(zid: int) -> void:
	held_by = zid
	_stop_all()
	_roll = -1.0
	_aim = 0.0
	if cased != &"":
		drop_case()
	_dress()
	if cam:
		cam.shake(0.5)


func freed() -> void:
	if traits.has(&"payback") and held_by > 0 and state == Survivor.UP:
		Net.ask("shove", [pid, position, flat_way(), 3.2, 0])
	held_by = 0
	_safe = maxf(_safe, 0.5)


func _set_state(s: int) -> void:
	state = s
	_grip = GRIP if s == Survivor.HANG else _grip
	world.note_state(self)
	Net.ask("state", [pid, s])


## Somebody is helping this one just now.
func using_on_me() -> bool:
	return world.helped.get(pid, 0.0) > 0.0

# --- Using things --------------------------------------------------------------------------------------------------------------------------------------------

func _choose() -> void:
	var was := target
	target = null
	mate = null
	mate_need = ""
	if busy or not is_free() or _swing >= 0.0:
		_use = 0.0
		return
	for p: Survivor in world.people.values():                    # friends come first
		if p.pid == pid:
			continue
		var d := p.at.distance_to(position)
		if p.held_by > 0:
			if d < 2.2 and world.horde.all.has(p.held_by):
				mate = p
				mate_need = "free"
				return
		elif p.state == Survivor.HANG:
			d = Vector2(p.at.x - position.x, p.at.z - position.z).length()
			if d < 2.3 and absf(p.at.y + 1.9 - position.y) < 1.2:
				mate = p
				mate_need = "pull"
				return
		elif p.state == Survivor.DEAD and kit.medical == &"paddles" and d < 2.4 and p.shut_in < 0:
			mate = p
			mate_need = "jump"
			return
		elif d < 2.2 and p.state == Survivor.DOWN and (d < 0.9 or (p.at - position).normalized().dot(flat_way()) > 0.35):
			mate = p
			mate_need = "up"
			return
	var best := 0.52
	var eye := cam.global_position if cam else eyes()
	var ahead := look_way()
	for n in get_tree().get_nodes_in_group("things"):
		var t := n as Thing
		if not t.enabled or not t.is_visible_in_tree():
			continue
		var to := t.global_position - position
		var d := Vector2(to.x, to.z).length()
		if d > t.reach or to.y < -1.4 or to.y > 2.2:
			continue
		if t.walk_over:
			continue
		var at := t.global_position + Vector3(0, t.mark, 0)
		var score := ahead.dot((at - eye).normalized()) - d * 0.05 + (0.1 if d < 0.9 else 0.0) + (0.03 if t == was else 0.0)
		if score > best and world.clear(eyes(), at.lerp(eyes(), 0.12)):
			best = score
			target = t


func _walk_over() -> void:
	if state != Survivor.UP:
		return
	for n in get_tree().get_nodes_in_group("things"):
		var t := n as Thing
		if t.walk_over and t.enabled and t.global_position.distance_to(position) < 1.25 and Time.get_ticks_msec() > _asked.get(t.get_instance_id(), 0):
			_asked[t.get_instance_id()] = Time.get_ticks_msec() + 1500
			Net.ask(t.what, [pid] + t.args)


func _hold_key(delta: float) -> void:
	if held_by > 0 and world._alone(pid):                       # nobody is coming: with both hands
		if Input.is_action_pressed("interact") and not busy:
			_use += delta / 2.6
			if _use >= 1.0:
				_use = 0.0
				Net.ask("break_free", [pid])
		else:
			_use = maxf(_use - delta, 0.0)
		using = _use
		return
	var down := Input.is_action_pressed("interact") and not busy and state == Survivor.UP and held_by == 0
	if not down:
		_use = maxf(_use - delta * 5.0, 0.0)
		_use_done = false
		using = _use
		return
	if _use_done:
		using = 0.0
		return
	work(delta)


## Keeps at whatever is in front: true once it's done.
func work(delta: float) -> bool:
	var long := 0.0
	if mate:
		long = {"up": 3.6, "pull": 1.6, "jump": 2.6, "free": 1.0}[mate_need] * (0.66 if traits.has(&"hands") else 1.0)
		world.help(pid, mate.pid)
	elif target:
		long = target.hold * (0.8 if world.bonus(&"affy") else 1.0)
	else:
		using = 0.0
		return false
	_use += delta * quick() / long if long > 0.0 else 1.0
	using = _use
	if _use < 1.0:
		return false
	_use = 0.0
	using = 0.0
	_use_done = true
	if mate:
		Net.ask("help", [pid, mate.pid, mate_need])
		if mate_need == "jump":
			kit.medical = &""
	else:
		use(target)
	return true


func use(t: Thing) -> void:
	if t.what in ["open", "talk"]:
		if brain == null:
			world.level.open(t.what, t.args)
		return
	if t.what == "take":
		Net.ask("take", [pid] + t.args + give_up_for(world.pieces.kind_of(t.args[0])))
	else:
		Net.ask(t.what, [pid] + t.args)


## What goes on the ground when `kind` is picked up: [what, how much of it].
func give_up_for(kind: StringName) -> Array:
	if kind in Arsenal.PRIMARIES:
		return [kit.primary, 1]
	if kind in Arsenal.SECONDARIES:
		return [kit.secondary, 1]
	if Arsenal.MEDICAL.has(kind):
		return [kit.medical, 1]
	if Arsenal.GADGETS.has(kind):
		return [kit.gadget, gadgets]
	return [&"", 0]


func take(kind: StringName, n: int) -> void:
	if kind in Arsenal.PRIMARIES:
		var share := clampf((spare + mag[0]) / maxf(most_spare(), 1.0), 0.15, 1.0)
		kit.primary = kind
		mag[0] = most_rounds(0)
		spare = int(most_spare() * share)
		if slot == 0:
			_stop_all()
	elif kind in Arsenal.SECONDARIES:
		kit.secondary = kind
		mag[1] = int(Arsenal.of(kind).get("mag", 0))
		if slot == 1:
			_stop_all()
	elif Arsenal.MEDICAL.has(kind):
		kit.medical = kind
	elif Arsenal.GADGETS.has(kind):
		kit.gadget = kind
		gadgets = maxi(n, 1)
	if cased == &"":
		_dress()


## The host says this one has killed something.
func scored(head: bool, special: bool) -> void:
	_kills += 1
	if traits.has(&"scav") and _kills % 25 == 0 and kit.gadget != &"" and gadgets < Arsenal.GADGETS[kit.gadget].count + 1:
		gadgets += 1
		Sound.ui("item_pickup", -10.0)
	if special and traits.has(&"hungry") and _clip == &"" and state == Survivor.UP:
		mag[slot] = maxi(mag[slot], most_rounds(slot))
	if special and traits.has(&"encore"):
		wait = maxf(wait - 8.0, 0.0)
	if head and traits.has(&"coolhead") and _fan == 0:
		wait = maxf(wait - 1.0, 0.0)
	if show_time > 0.0 and traits.has(&"seconds"):
		mend(3.0)


func fill(share: float) -> void:
	spare = mini(spare + ceili(most_spare() * share), most_spare())

# --- Every picture ----------------------------------------------------------------------------------------------------------------------------------------------

func _on_step(speed: float) -> void:
	if is_on_floor() and state == Survivor.UP:
		Sound.at("step_%s_%d" % [world.step_sound(position), randi() % 4 + 1], position, lerpf(-22.0, -10.0, clampf(speed / 6.0, 0.0, 1.0)), 3.0)
		world.stepped(position, speed)


func _process(delta: float) -> void:
	if world == null:
		return
	var p := get_global_transform_interpolated().origin
	var v := velocity * Vector3(1, 0, 1)
	var run := v.length() > 5.0 and hot > 0.5 and _aim < 0.1
	var want := yaw
	if run or _roll >= 0.0:
		want = atan2(-v.x, -v.z)
	elif v.length() < 0.4 and _aim < 0.1 and hot > 1.5 and _swing < 0.0 and _shove <= 0.0 and _use < 0.01 and absf(wrapf(yaw - _turn, -PI, PI)) < 0.8:
		want = _turn
	if held_by > 0:
		var z: Zed = world.horde.all.get(held_by)
		if z:
			want = atan2(position.x - z.position.x, position.z - z.position.z)
	if state == Survivor.HANG:
		want = atan2(_edge_out.x, _edge_out.z)
	if state in [Survivor.DEAD, Survivor.WAITING]:
		want = _turn
	_turn = lerp_angle(_turn, want, 1.0 - exp(-(26.0 if _aim > 0.1 or hot < 1.0 or _swing >= 0.0 else 12.0) * delta))
	body.visible = state != Survivor.WAITING
	body.global_transform = Transform3D(Basis(Vector3.UP, _turn), p)
	body.velocity = body.basis.inverse() * v
	body.grounded = is_on_floor() or state != Survivor.UP or _climb >= 0.0
	body.crouch = Body._damp(body.crouch, 1.0 if _crouch or _use > 0.01 and mate != null or _climb >= 0.0 and _climb < 0.8 else 0.0, 11.0, delta)
	body.aim = _aim
	_raise = move_toward(_raise, 1.0 if (hot < 1.6 or state == Survivor.DOWN) and not run else 0.0, delta * 7.0)
	body.raised = _raise
	body.pitch = clampf(pitch, -0.95, 0.95)
	body.roll = _roll
	body.roll_way = body.basis.inverse() * _roll_way if _roll >= 0.0 else Vector3.FORWARD
	body.hang = Body._damp(body.hang, 1.0 if state == Survivor.HANG else 0.0, 12.0, delta)
	var pinned := held_by > 0 and world.horde.all.has(held_by) and (world.horde.all[held_by] as Zed).kind == Zed.PRETENDER
	body.down = Body._damp(body.down, 1.0 if state == Survivor.DOWN or held_by > 0 and not pinned else 0.0, 8.0, delta)
	body.fall = Body._damp(body.fall, 1.0 if state == Survivor.DEAD or pinned else 0.0, 7.0, delta)
	body.stagger = Body._damp(body.stagger, 0.5 if _flinch > 0.12 else 0.0, 14.0, delta)
	body.swing = -1.0
	if _shove > 0.0:
		body.swing = 1.0 - _shove
		body.swing_kind = 3
	elif _swing >= 0.0:
		body.swing = _swing
		body.swing_kind = _swing_kind
	elif _throw >= 0.0:
		body.swing = _throw
		body.swing_kind = 5
	body.animate(delta)
	world.local(self)
	_push_wait -= delta
	if _push_wait <= 0.0:
		_push_wait = 0.05
		Net.push(pack())
	if cam == null:
		return
	var watch := p
	if state == Survivor.DEAD or state == Survivor.WAITING:
		var who := world.watchable(spectate)
		if who:
			watch = who.node.position if who.node is Friend else who.node.get_global_transform_interpolated().origin if who.node else who.at
	cam.aim = smoothstep(0.0, 1.0, _aim)
	cam.zoom = float(gun().get("zoom", 0.74)) if Arsenal.is_gun(held()) else 0.8
	cam.low = lerpf(cam.low, 1.0 if _crouch else 1.7 if state in [Survivor.DOWN] or held_by > 0 else 0.0, 1.0 - exp(-9.0 * delta))
	cam.pad(delta, _on_target())
	cam.follow(watch, delta)
	_torch.visible = torch_on and state != Survivor.DEAD and world.dark_enough()
	if brain == null:
		_choose()
		_hold_key(delta)
	_walk_over()
	if can_save_self() and not busy and _heal < 0.0 and Input.is_action_just_pressed("heal"):
		start_heal()
	elif is_free() and not busy and _heal < 0.0 and Input.is_action_just_pressed("heal"):
		var f := heal_target()
		if kit.medical == &"paddles":
			world.hud_note("paddles")
		elif f and (hp > most * 0.5 or not can_heal()):
			start_heal(f.pid)
		else:
			start_heal()


## Something is in the crosshair: a controller's stick slows down.
func _on_target() -> bool:
	return Input.get_connected_joypads().size() > 0 and not world.horde.probe(cam.global_position + look_way() * 2.0, look_way(), 40.0, 0.25).is_empty()


func healing() -> float:
	return _heal


func pack() -> Array:
	var bits := state | (8 if _crouch else 0) | (16 if is_on_floor() else 0) | (32 if _safe > 0.0 else 0) | (64 if _shove > 0.0 else 0) | (128 if _swing >= 0.0 else 0) | (256 if _roll >= 0.0 else 0) | (512 if _heal >= 0.0 else 0) | (1024 if torch_on else 0)
	return [pid, position, velocity, _turn, yaw, pitch, bits, hp, temp, held() if cased == &"" else cased, _clip, _clip_u, _aim, _raise, kit.get("medical", &""), kit.get("gadget", &"") if gadgets > 0 else &"", downs,
			clampf((spare + mag[0]) / maxf(most_spare(), 1.0), 0.0, 1.0), kit.get("secondary" if slot == 0 else "primary", &""), _roll_way, using, _mask(), body.fits]


var _mask_for := {}
var _mask_is := 0

func _mask() -> int:
	if _mask_for.hash() != traits.hash():
		_mask_for = traits.duplicate()
		_mask_is = Growth.packed(traits)
	return _mask_is
