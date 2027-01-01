## The one at this keyboard: moving, looking, fighting, using things. Tells the others what it does through Net.
class_name Player
extends CharacterBody3D

signal hurt_by(from: Vector3)

const JOG := 4.3
const SPRINT := 6.3
const CROUCH := 1.9
const AIM_SPEED := 2.3
const JUMP := 5.2
const RADIUS := 0.32
const REACH_ANGLE := 0.35

enum {UP, DOWN, DEAD}

var world: World
var body := Body.new()
var cam := Follow.new()
var id: StringName
var state := UP
var hp := 100.0
var hp_most := 100.0
var stamina := 100.0
var items := {"bandage": 1, "bottle": 1, "ammo": 0}
var loaded := 0
var has_gun := false
var weapon: Dictionary = Data.WEAPONS[0]
var pocket := 0                       ## scrap that isn't home yet
var target: Thing                     ## what E would use
var prey: Dead                        ## who E would put down quietly
var holding := 0.0                    ## how far a held key is, 0..1
var wait := 0.0                       ## until the ability is back
var show_time := 0.0
var unseen := 0.0                     ## the dead have lost this one, whatever they see
var still := 0.0
var bleed := 0.0
var second_wind := false
var seen := 1.0                       ## how well one can be seen
var bot := false                      ## tests move it
var bot_move := Vector3.ZERO
var bot_sprint := false
var busy := false                     ## a menu or note is open
var torch: SpotLight3D
var wants_torch := false
var god := false
var fallen: Dead                      ## who lies there and can be finished
var held_by := 0                      ## the one that has hold of this one; 0 = nobody
var struggle := 0.0                   ## how far one has torn loose, 0..1
var edge := 0.0                       ## Rick, after a smooth exit: the next blow does double
var _held_time := 0.0
var _held_sure := false               ## the host has said so too
var _fan := 0                         ## Rick: shots of the six still to come
var _fan_wait := 0.0
var _fan_hits := {}

var _yaw := 0.0
var _swing := -1.0
var _swing_heavy := false
var _swing_hit := false               ## the blow has gone past
var _swing_met := {}                  ## who it has met on the way
var _shove_due := -1.0
var _combo := 0
var _queued := 0                      ## 1 a light blow comes next, 2 a heavy one
var _held := false                    ## raised, and not decided yet: let go it is a light blow, kept down a heavy one
var _soon := 0.0                      ## a click that came a moment too early still counts
var _blow := Vector3.FORWARD          ## where the blow goes
var _stop := 0.0                      ## a blow that lands stands still for a blink
var _step_to: Dead                    ## who the blow is for
var _victim: Dead
var _press := -1.0
var _roll := -1.0
var _roll_way := Vector3.ZERO
var _safe := 0.0                      ## can't be hurt
var _tired := 0.0
var _rest := 0.0
var _crouch := false
var _sprint := false
var _aim := 0.0
var _gun_wait := 0.0
var _reload := -1.0
var _heal := -1.0
var _throw := -1.0
var _quiet := -1.0
var _flinch := 0.0
var _push := 0.0
var _noise_left := 0.0
var _struck := {}                     ## dead id -> true while its blow has been dealt with
var _asked := {}                      ## thing -> when it may be asked for again
var _use := 0.0
var _use_done := false
var _air := 0.0
var _heart := 0.0


func setup(w: World, p_id: StringName, at: Vector3, yaw: float) -> void:
	world = w
	id = p_id
	collision_layer = 0
	collision_mask = Build.WALLS | Build.THINGS
	floor_snap_length = 0.3
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = RADIUS
	s.height = 1.76
	c.shape = s
	c.position.y = 0.88
	add_child(c)
	position = at
	_yaw = yaw
	body.setup(People.survivor(id))
	body.top_level = true
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.stepped = _on_step
	add_child(body)
	cam.top_level = true
	cam.skip = [get_rid()]
	add_child(cam)
	cam.reset(at, yaw)
	cam.current = true
	torch = SpotLight3D.new()
	torch.light_energy = 5.0
	torch.light_color = Color(1.0, 0.93, 0.8)
	torch.spot_range = 24.0
	torch.spot_angle = 31.0
	torch.spot_attenuation = 0.8
	torch.shadow_enabled = Display.level() > 0
	cam.add_child(torch)
	torch.position = Vector3(0.1, -0.35, -0.9)
	refit()
	hp = hp_most
	reset_physics_interpolation()


## Traits and what has been built count from now on.
func refit() -> void:
	var c: Dictionary = Data.CAST[id]
	var before := hp_most
	hp_most = float(c.health) + (25.0 if Game.has_trait("tough") else 0.0) + (20.0 if Game.yard("kitchen") > 1 else 0.0)
	if hp_most > before:
		hp += hp_most - before
	hp = minf(hp, hp_most)
	weapon = Data.WEAPONS[Game.yard("bench")]
	if "corn_knife" in Game.run.get("gear", []) and Game.yard("bench") < 3:
		weapon = Data.CORN_KNIFE
	body.wear(Game.run.get("wear", {}).get(id, ""))
	has_gun = Game.yard("locker") > 0 or id == &"rick"                 # his own, always
	if _aim < 0.5:
		body.hold(weapon.model if world.zone != Game.YARD else "")


## What one starts a zone with.
func stock() -> void:
	items = {"bandage": 1 + (2 if Game.yard("kitchen") > 0 else 0), "bottle": 1, "ammo": [0, 0, 6][Game.yard("locker")] + (6 if id == &"rick" else 0)}
	loaded = 6 if has_gun else 0
	second_wind = Game.yard("bunks") > 1


func most(what: String) -> int:
	var more := Game.has_trait("pockets")
	return {"bandage": 5 if more else 3, "bottle": 5 if more else 3, "ammo": 18 if more else 12}[what]


func is_up() -> bool:
	return state == UP


func look_way() -> Vector3:
	return -cam.global_basis.z


func flat_way() -> Vector3:
	return Vector3(-sin(cam.yaw), 0, -cos(cam.yaw))

# --- Input ----------------------------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam.turn(event.screen_relative)
		return
	if busy or state != UP:
		return
	if held_by > 0 and not (event.is_action_pressed("ability") and id == &"rick"):
		for a: String in ["interact", "attack", "shove", "dodge", "jump"]:
			if event.is_action_pressed(a):
				tear_loose(0.16)
				break
		return
	if event.is_action_pressed("attack"):
		if _aim > 0.6:
			fire()
		else:
			_press = 0.0                                  # it starts at once; held, it turns into a heavy one
			strike(false, true)
	elif event.is_action_released("attack"):
		_press = -1.0
		if _held:
			_commit()
	elif event.is_action_pressed("shove"):
		shove()
	elif event.is_action_pressed("dodge"):
		dodge()
	elif event.is_action_pressed("jump"):
		jump()
	elif event.is_action_pressed("crouch"):
		_crouch = not _crouch
	elif event.is_action_pressed("heal"):
		heal()
	elif event.is_action_pressed("throw"):
		throw_bottle()
	elif event.is_action_pressed("reload"):
		reload()
	elif event.is_action_pressed("ability"):
		use_ability()
	elif event.is_action_pressed("torch"):
		wants_torch = not wants_torch
		Sound.ui("lamp_out", -12.0, 1.5)
	elif event.is_action_pressed("point"):
		Net.ask("point", [cam.target()])
	elif event.is_action_pressed("sprint") and Settings.get_value("toggle_sprint"):
		_sprint = not _sprint

# --- Every step ---------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var free := not busy and state == UP
	var stick := Vector2.ZERO
	if free and not bot:
		stick = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var way := Basis(Vector3.UP, cam.yaw) * Vector3(stick.x, 0, stick.y)
	if bot and free:
		way = bot_move
	_timers(delta)
	if held_by > 0:
		velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-14.0 * delta))
		velocity.z = lerpf(velocity.z, 0.0, 1.0 - exp(-14.0 * delta))
	elif _roll >= 0.0:
		_roll += delta / 0.48
		way = _roll_way
		velocity.x = way.x * lerpf(8.2, 3.4, _roll)
		velocity.z = way.z * lerpf(8.2, 3.4, _roll)
		if _roll >= 1.0:
			_roll = -1.0
	else:
		var hold_sprint := _sprint if Settings.get_value("toggle_sprint") else Input.is_action_pressed("sprint")
		var forward := way.length() > 0.3 and way.normalized().dot(flat_way()) > 0.2
		var runs := (hold_sprint and forward and not bot or bot and bot_sprint and way.length() > 0.3) and stamina > 1.0 and _tired <= 0.0 and _aim < 0.2 and _swing < 0.0 and _heal < 0.0
		if runs:
			_crouch = false
			spend(11.0 * delta, 0.35)
			if stamina <= 1.0:
				_tired = 1.6
		elif way.length() < 0.1:
			_sprint = false
		var pace := SPRINT if runs else CROUCH if _crouch else JOG
		pace *= Data.CAST[id].speed
		pace = lerpf(pace, minf(pace, AIM_SPEED), _aim)
		if _swing >= 0.0:
			pace *= 0.45 if _swing_heavy else 0.72
		if _heal >= 0.0 or _reload >= 0.0:
			pace = minf(pace, 2.4)
		if _quiet >= 0.0 or _use > 0.05:
			pace = 0.0
		if _fan > 0:
			pace = minf(pace, 2.6)
		if _flinch > 0.0:
			pace *= 0.45
		if world.wet() and not runs:
			pace *= 0.92
		if not runs and way.normalized().dot(flat_way()) < -0.4:
			pace *= 0.82
		var want := way.limit_length(1.0) * pace
		var quick := false
		if _quiet >= 0.0 and _quiet < 0.4 and is_instance_valid(_victim):      # up close behind it
			var gap := (_victim.position - position) * Vector3(1, 0, 1)
			want = gap.normalized() * clampf((gap.length() - 0.8) * 7.0, 0.0, 5.0)
		elif _swing >= 0.0 and _swing < 0.44 and is_instance_valid(_step_to) and _step_to.is_up():      # a step into the blow
			var gap := (_step_to.position - position) * Vector3(1, 0, 1)
			if gap.length() > 1.9 and way.dot(gap) > -0.2 and not _held:      # unless one is backing off
				want = gap.normalized() * 5.5
				quick = true
		var grip := 34.0 if quick else 13.0 if want.length() > 0.1 else 16.0
		if not is_on_floor():
			grip = 2.5
		var v := Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-grip * delta))
		velocity.x = v.x
		velocity.z = v.z
		cam.run = lerpf(cam.run, 1.0 if runs and v.length() > 5.0 else 0.0, 1.0 - exp(-5.0 * delta))
	velocity.y = velocity.y - 14.0 * delta if not is_on_floor() else maxf(velocity.y, -0.5)
	_out_of_walls(delta)
	_away_from_dead(delta)
	_room_behind(delta)
	move_and_slide()
	if position.y < -3.0:                                 # fell through something that shouldn't be possible
		position = world.safe_spot(position)
		velocity = Vector3.ZERO
	_sounds(delta)
	_check_blows()
	_in_its_arms(delta)
	if state == DOWN:
		bleed -= delta
		if bleed <= 0.0:
			die()


func _timers(delta: float) -> void:
	_safe = maxf(_safe - delta, 0.0)
	_tired = maxf(_tired - delta, 0.0)
	_rest = maxf(_rest - delta, 0.0)
	_flinch = maxf(_flinch - delta, 0.0)
	_gun_wait = maxf(_gun_wait - delta, 0.0)
	wait = maxf(wait - delta, 0.0)
	show_time = maxf(show_time - delta, 0.0)
	unseen = maxf(unseen - delta, 0.0)
	edge = maxf(edge - delta, 0.0)
	if _fan > 0:
		_fan_wait -= delta
		if _fan_wait <= 0.0:
			_fan_wait = 0.13
			_fan_shot()
	if _rest <= 0.0 and stamina < 100.0:
		stamina = minf(stamina + (26.0 if velocity.length() < 2.6 else 17.0) * (1.33 if Game.has_trait("uptime") else 1.0) * delta, 100.0)
	still = still + delta if velocity.length() < 0.2 and _swing < 0.0 else 0.0
	if _press >= 0.0 and not bot:
		_press += delta
		if _press >= 0.2:
			_press = -1.0
			if _held:
				_swing_heavy = true
				_swing = 0.2
				_commit()
			else:
				strike(true)
	_stop = maxf(_stop - delta, 0.0)
	if _swing >= 0.0 and _stop <= 0.0:
		var kind := 2 if _swing_heavy else 0
		var before := _swing
		_swing += delta * Body.pace(kind, _swing) * 0.6 / weapon.time
		var top := 0.4 if _swing_heavy else 0.28
		if _held:
			_swing = minf(_swing, 0.27)
			if busy or state != UP:
				_commit()
		elif before < top and _swing >= top:
			Sound.at("melee_swing", position + Vector3(0, 1.4, 0), -5.0, 4.0, 0.8 if _swing_heavy else 1.05)
		if _swing < (0.54 if _swing_heavy else 0.47):           # follows whoever it is meant for until it comes down
			_blow = _blow_way()
		# As long as the weapon comes through, whoever is in its way gets it: no single right moment.
		if not _swing_hit and _swing >= (0.54 if _swing_heavy else 0.47):
			_land()
			if _swing >= (0.68 if _swing_heavy else 0.64):
				_swing_hit = true
				_missed()
		if _swing >= (0.78 if _queued > 0 else 1.0):           # one blow runs into the next
			_swing = -1.0
			if _queued > 0:
				var heavy := _queued == 2
				_queued = 0
				strike(heavy, _press >= 0.0 and not heavy)
	if _shove_due >= 0.0:
		_shove_due -= delta
		if _shove_due < 0.0:
			_shove_lands()
	_soon -= delta
	if _soon > 0.0 and _roll < 0.0 and _quiet < 0.0 and _throw < 0.0 and _swing < 0.0:
		_soon = 0.0
		strike(false)
	if _heal >= 0.0:
		_heal += delta / (1.0 if Game.has_trait("hands") else 1.7)
		if _heal >= 1.0:
			_heal = -1.0
			items.bandage -= 1
			mend((45.0 + (20.0 if Game.has_trait("grease") else 0.0) + (15.0 if "flour" in Game.run.gear else 0.0)) * appetite())
	if _reload >= 0.0:
		_reload += delta / (1.0 if id == &"rick" else 1.9)
		if _reload >= 1.0:
			_reload = -1.0
			var n := mini(6 - loaded, items.ammo)
			loaded += n
			items.ammo -= n
	if _throw >= 0.0:
		var before := _throw
		_throw += delta / 0.55
		if before < 0.55 and _throw >= 0.55:
			items.bottle -= 1
			var from := position + Vector3(0, 1.6, 0) + flat_way() * 0.4
			Net.ask("bottle", [from, look_way() * 13.0 + Vector3(0, 3.2, 0)])
		if _throw >= 1.0:
			_throw = -1.0
	if _quiet >= 0.0:
		_quiet += delta / (0.75 if Game.has_trait("knife") else 1.4)
		if _quiet >= 1.0:
			_quiet = -1.0


func spend(much: float, rest := 0.7) -> void:
	if god:
		return
	stamina = maxf(stamina - much * (0.75 if Game.has_trait("wind") else 1.0), 0.0)
	_rest = maxf(_rest, rest)


func _out_of_walls(delta: float) -> void:
	if world.maze == null:
		return
	var by := world.maze.push_out(position)
	if by != Vector3.ZERO:
		position += by * 3.2 * delta
	elif world.plan.tiles.is_point_solid(world.plan.tile(position)) and not world.maze.shifting() and test_move(global_transform, Vector3.UP * 0.01):
		position = world.safe_spot(position)


## Backed up against a wall one is eased off it a little, so the camera keeps enough room to show who one is.
func _room_behind(delta: float) -> void:
	const ROOM := 1.15
	var from := global_position + Vector3(0, 1.4, 0)
	var back := Vector3(sin(cam.yaw), 0, cos(cam.yaw))
	var space := get_world_3d().direct_space_state
	for side: float in [0.0, 0.7, -0.35]:
		var way := back.rotated(Vector3.UP, side)
		var q := PhysicsRayQueryParameters3D.create(from, from + way * ROOM, Build.WALLS, [get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n := (hit.normal as Vector3) * Vector3(1, 0, 1)
		var gap := (from - (hit.position as Vector3)).dot(n)
		var into := -Vector3(velocity.x, 0, velocity.z).dot(n)
		if gap < 0.95 and n.length() > 0.5:
			var push := minf((0.95 - gap) * 7.0, 2.4)
			velocity += n * maxf(into + push, 0.0) * minf(delta * 30.0, 1.0)


func _away_from_dead(delta: float) -> void:
	if world.horde == null or _roll >= 0.0:
		return
	for d: Dead in world.horde.all.values():
		var to := position - d.position
		to.y = 0.0
		var l := to.length()
		if d.is_up() and l < 0.68:
			var by := to / maxf(l, 0.01) * (0.68 - l)
			velocity += by * minf(8.0, 60.0 * delta) * 4.0


func _sounds(delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	var loud := 0.0
	if is_on_floor() and v > 0.6:
		loud = 0.0 if _crouch else 13.0 if v > 5.2 else 4.5 if v > 2.6 else 2.5      # sneaking makes no sound at all
	if _air > 0.5 and is_on_floor():
		loud = 9.0
		Sound.at("step_%s_1" % world.step_sound(), position, 0.0, 4.0)
	_air = _air + delta if not is_on_floor() else 0.0
	if world.plan and loud > 0.0 and world.plan.corn.has(world.plan.tile(position)):
		loud += 2.0                                       # it rustles
	if world.plan and loud > 0.0 and world.plan.on_steel(position):                # and steel rings, unless one has the shoes for it
		loud = maxf(loud * 2.0, 8.5) * (0.4 if "galoshes" in Game.run.gear else 1.0)
	loud *= quietness()
	_noise_left -= delta
	if loud > 1.0 and _noise_left <= 0.0:
		_noise_left = 0.45
		Net.ask("noise", [position, loud])
	# How well one can be seen.
	seen = 0.55 if _crouch else 1.0
	if v > 5.2:
		seen = 1.15
	if id == &"bd":
		seen *= 0.7
	if world.plan and world.plan.corn.has(world.plan.tile(position)):
		seen *= 0.4 if _crouch else 0.7
	if world.dark() and not torch_on():
		seen *= 0.65
	if hp < hp_most * 0.3 and state == UP:
		_heart -= delta
		if _heart <= 0.0:
			_heart = lerpf(0.75, 1.1, hp / (hp_most * 0.3))
			Sound.ui("heartbeat", -8.0)


func quietness() -> float:
	return (0.66 if id == &"bd" else 1.0) * (0.66 if Game.has_trait("soft") else 1.0) * (0.8 if Game.has_trait("barefoot") else 1.0) * (0.8 if world.lapper_near() else 1.0)


func is_low() -> bool:
	return _crouch and state == UP


func hidden() -> bool:
	return state != UP or god or unseen > 0.0 or Game.has_trait("afk") and still > 2.0


func torch_on() -> bool:
	return wants_torch != world.dark()


func _on_step(speed: float) -> void:
	if is_on_floor() and state == UP:
		var kind := world.step_sound()
		Sound.at("step_%s_%d" % [kind, randi() % 4 + 1], position, lerpf(-18.0, -5.0, clampf(speed / 6.0, 0.0, 1.0)), 3.0)
		if world.wet():
			Fx.burst(world, position + Vector3(0, 0.18, 0), Color(0.5, 0.75, 0.75), 6, 1.8, 0.05, 0.4)

# --- Every picture ----------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var p := get_global_transform_interpolated().origin
	var aims := not busy and has_gun and state == UP and Input.is_action_pressed("aim") and _swing < 0.0 and _roll < 0.0 and _heal < 0.0 and world.zone != Game.YARD
	_aim = move_toward(_aim, 1.0 if aims or _fan > 0 else 0.0, delta * (11.0 if _fan > 0 else 6.5))
	if state == UP and world.zone != Game.YARD:
		body.hold("revolver" if _aim > 0.05 or _reload >= 0.0 else "bandage" if _heal >= 0.0 else "bottle" if _throw >= 0.0 and _throw < 0.55 else weapon.model)
	var v := velocity * Vector3(1, 0, 1)
	# Forward and strafing the body looks where the camera looks; sprinting it looks where it runs. Standing it only follows far turns.
	var want := cam.yaw
	if v.length() > 5.0 or _roll >= 0.0:
		want = atan2(-v.x, -v.z)
	elif v.length() < 0.4 and _aim < 0.1 and _swing < 0.0 and absf(wrapf(cam.yaw - _yaw, -PI, PI)) < 0.9:
		want = _yaw
	if _swing >= 0.0 or _push > 0.0:
		want = atan2(-_blow.x, -_blow.z)
	if state != UP:
		want = _yaw
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-(28.0 if _swing >= 0.0 or _push > 0.0 or _aim > 0.1 else 11.0) * delta))
	body.global_transform = Transform3D(Basis(Vector3.UP, _yaw), p)
	body.velocity = body.basis.inverse() * v
	body.grounded = is_on_floor()
	body.crouch = Body._damp(body.crouch, 1.0 if _crouch or _quiet >= 0.0 else 0.0, 11.0, delta)
	body.aim = _aim if _reload < 0.0 else Body._damp(body.aim, 0.45, 8.0, delta)
	body.pitch = clampf(cam.pitch, -0.9, 0.9)
	body.roll = _roll
	body.roll_way = body.basis.inverse() * _roll_way if _roll >= 0.0 else Vector3.FORWARD
	body.down = Body._damp(body.down, 1.0 if state == DOWN else 0.0, 7.0, delta)
	body.fall = Body._damp(body.fall, 1.0 if state == DEAD else 0.0, 6.0, delta)
	body.stagger = Body._damp(body.stagger, 0.7 if _flinch > 0.25 else 0.35 + sin(_held_time * 19.0) * 0.3 if held_by > 0 else 0.0, 14.0, delta)
	body.swing = -1.0
	if _swing >= 0.0:
		body.swing = _swing
		body.swing_kind = 2 if _swing_heavy else _combo % 2
	elif _push > 0.0:
		body.swing = 1.0 - _push
		body.swing_kind = 3
	elif _quiet >= 0.0:
		body.swing = _quiet
		body.swing_kind = 4
	elif _throw >= 0.0:
		body.swing = _throw
		body.swing_kind = 5
	_push = maxf(_push - delta / 0.5, 0.0)
	body.animate(delta)
	cam.aim = smoothstep(0.0, 1.0, _aim)
	cam.low = lerpf(cam.low, 1.0 if _crouch else 1.7 if state != UP else 0.0, 1.0 - exp(-9.0 * delta))
	cam.follow(p, delta)
	torch.visible = torch_on() and state == UP
	_choose()
	_hold_key(delta)

# --- Using ----------------------------------------------------------------------------------------------------------------------------------------

func _choose() -> void:
	var was := target
	target = null
	prey = null
	fallen = null
	if busy or state != UP or _swing >= 0.0 or held_by > 0:
		_use = 0.0
		return
	var best := 0.55
	var eye := cam.global_position
	var ahead := look_way()
	for n in get_tree().get_nodes_in_group("things"):
		var t := n as Thing
		if not t.enabled or not t.is_visible_in_tree():
			continue
		var to := t.global_position - position
		var d := Vector2(to.x, to.z).length()
		if d > t.reach or absf(to.y) > 2.0:
			continue
		if t.walk_over:
			if d < 1.15 and Time.get_ticks_msec() > _asked.get(t.get_instance_id(), 0) and world.wants(t):
				_asked[t.get_instance_id()] = Time.get_ticks_msec() + 1500
				Net.ask(t.what, t.args)
			continue
		var at := t.global_position + Vector3(0, t.mark if t.mark > 0.0 else 1.0, 0)
		var score := ahead.dot((at - eye).normalized()) - d * 0.05
		if d < 0.9:
			score += 0.1
		if t == was:                                              # it doesn't flicker between two that are about as close
			score += 0.03
		if score > best and (world.plan == null or world.plan.clear(position, t.global_position, true) or t.what in ["vault", "gate"]):
			best = score
			target = t
	if world.horde and _aim < 0.1 and (target == null or target.what != "help"):
		for d in world.horde.in_front(position, flat_way(), 2.2, 0.35):
			if d.open_to_quiet() and (d.kind == 1 or d.state == Dead.SLEEP or (-d.basis.z).dot((position - d.position).normalized()) < 0.35):
				prey = d
				target = null
				break
		if prey == null:
			fallen = world.horde.on_floor(position, flat_way())
			if fallen:
				target = null


func _hold_key(delta: float) -> void:
	var down := Input.is_action_pressed("interact") and not busy and state == UP and not bot
	if not down:
		_use = maxf(_use - delta * 4.0, 0.0)
		_use_done = false
		holding = _use
		return
	if _use_done:
		holding = 0.0
		return
	if prey:
		quiet_kill(prey)
		_use_done = true
	elif fallen:
		finish(fallen)
		_use_done = true
	elif target:
		var long := target.hold * (0.6 if Game.has_trait("hands") else 1.0)
		_use += delta / long if long > 0.0 else 1.0
		if _use >= 1.0:
			_use = 0.0
			_use_done = true
			use(target)
	holding = _use


func use(t: Thing) -> void:
	Net.ask(t.what, t.args)


func quiet_kill(d: Dead) -> void:
	if _quiet >= 0.0:
		return
	_quiet = 0.0
	_victim = d
	_safe = 0.8
	var to := d.position - position
	_yaw = atan2(-to.x, -to.z)
	Net.ask("act", ["quiet"])
	Net.ask("quiet", [d.id, Game.has_trait("knife")])

# --- Fighting --------------------------------------------------------------------------------------------------------------------------------------

func strike(heavy: bool, hold := false) -> void:
	if state != UP or busy or world.zone == Game.YARD or held_by > 0 or _fan > 0:
		return
	if _swing < 0.0 and world.horde and world.horde.in_front(position, flat_way(), weapon.reach, REACH_ANGLE).is_empty():
		var low := world.horde.on_floor(position, flat_way())        # nobody stands there, but somebody lies there
		if low:
			finish(low)
			return
	if _roll >= 0.0 or _heal >= 0.0 or _quiet >= 0.0 or _reload >= 0.0 or _throw >= 0.0:
		_soon = 0.25
		return
	if _swing >= 0.0:
		if _swing > 0.28 and not _held:
			_queued = 2 if heavy else maxi(_queued, 1)
		return
	if stamina < 12.0:
		_tired = maxf(_tired, 0.4)
		world.hint("Out of breath")
		return
	_swing = 0.0
	_swing_hit = false
	_swing_met.clear()
	_swing_heavy = heavy
	_queued = 0
	_combo += 1
	_blow = _blow_way()
	_held = hold
	if not hold:
		_commit()


## Decided: from here on it comes down.
func _commit() -> void:
	_held = false
	spend(34.0 if _swing_heavy else 17.0, 0.9)
	unseen = 0.0
	Net.ask("act", ["heavy" if _swing_heavy else "swing%d" % (_combo % 2)])


## Towards whoever is closest to the middle of the picture. The camera stands beside the head, so straight ahead of the body is not
## where one is looking; with nobody there the blow goes to the point one looks at.
func _blow_way() -> Vector3:
	var eye := cam.global_position
	var ahead := look_way()
	_step_to = null
	if world.horde:
		var best := 0.62
		for d in world.horde.in_front(position, flat_way(), weapon.reach + 0.6, 0.1):
			var to := (d.position + Vector3(0, 1.2, 0) - eye) * Vector3(1, 0.4, 1)
			var score := (ahead * Vector3(1, 0.4, 1)).normalized().dot(to.normalized()) - d.position.distance_to(position) * 0.06
			if score > best:
				best = score
				_step_to = d
	var at := _step_to.position if _step_to else eye + ahead * (cam._back + 2.2)
	var way := (at - position) * Vector3(1, 0, 1)
	return way.normalized() if way.length() > 0.2 else flat_way()


## One heavy blow for somebody on the floor. That one doesn't get up again.
func finish(d: Dead) -> void:
	if state != UP or _swing >= 0.0 or _roll >= 0.0 or held_by > 0:
		return
	_swing = 0.12
	_swing_heavy = true
	_swing_hit = true
	_swing_met = {d.id: true}
	_held = false
	_press = -1.0
	_queued = 0
	unseen = 0.0
	_blow = ((d.position - position) * Vector3(1, 0, 1)).normalized() if d.position.distance_to(position) > 0.1 else flat_way()
	_step_to = null
	spend(8.0, 0.5)
	Net.ask("act", ["heavy"])
	get_tree().create_timer(0.34).timeout.connect(func() -> void:
		if state == UP and is_instance_valid(d) and d.state in [Dead.FLOOR, Dead.RISE]:
			cam.shake(0.36)
			Sound.at("melee_hit", d.position + Vector3(0, 0.4, 0), 0.0, 5.0, 0.8)
			Net.ask("finish", [d.id]))


func _land() -> void:
	if world.horde == null:
		return
	var most_ := 2 if _swing_heavy else 1
	var hit := 0
	var there := world.horde.in_front(position, _blow, weapon.reach, REACH_ANGLE)
	if is_instance_valid(_step_to) and there.has(_step_to):         # the one it was meant for comes first
		there.erase(_step_to)
		there.push_front(_step_to)
	for d in there:
		if _swing_met.size() >= most_:
			break
		if _swing_met.has(d.id):
			continue
		var dmg: float = weapon["heavy" if _swing_heavy else "light"]
		if show_time > 0.0:
			dmg *= 1.5
		if Game.has_trait("muscle") or Game.has_trait("cleaver"):
			dmg *= 1.2
		if edge > 0.0:
			dmg *= 2.0
		if not _swing_met.is_empty():                                # it goes on through the first one, with less behind it
			dmg *= 0.6
		var way := (d.position - position).normalized()
		Net.ask("hit", [d.id, dmg, way, "heavy" if _swing_heavy else "light"])
		if _swing_heavy or not (d.guards() and way.dot(-d.basis.z) < -0.25):
			d.hit(way, _swing_heavy)
		_swing_met[d.id] = true
		hit += 1
	if hit > 0:
		edge = 0.0
		_stop = 0.085 if _swing_heavy else 0.05
		cam.shake(0.36 if _swing_heavy else 0.2)
		Sound.at("melee_hit", position + Vector3(0, 1.2, 0) + _blow, -2.0, 5.0, 0.85 if _swing_heavy else 1.0)


func _missed() -> void:
	if _swing_met.is_empty() and world.plan and not world.plan.clear(position, position + _blow * 1.3, true):
		Sound.at("stone_hit", position + Vector3(0, 1.2, 0) + flat_way(), -6.0, 4.0)
		Net.ask("noise", [position, 9.0])
		cam.shake(0.2)


func shove() -> void:
	if state != UP or busy or held_by > 0 or _fan > 0 or world.zone == Game.YARD or _push > 0.0 or _roll >= 0.0 or stamina < 12.0 or _swing >= 0.0 and _swing < 0.64 and not _held:
		return
	spend(18.0 * (0.5 if Game.has_trait("stance") else 1.0), 0.8)
	_swing = -1.0
	_heal = -1.0
	_push = 1.0
	_held = false
	unseen = 0.0
	_blow = _blow_way()
	Sound.at("melee_swing", position + Vector3(0, 1.3, 0), -8.0, 4.0, 0.7)
	Net.ask("act", ["shove"])
	_shove_due = 0.13                                     # when the arms are out


func _shove_lands() -> void:
	if world.horde and state == UP:
		var any := false
		for d in world.horde.in_front(position, _blow, 2.1, 0.2).slice(0, 3):
			any = true
			Net.ask("hit", [d.id, 4.0, (d.position - position).normalized() * (1.7 if id == &"bunny" else 1.0), "shove"])
		if any:
			cam.shake(0.22)


func dodge() -> void:
	if state != UP or busy or held_by > 0 or _roll >= 0.0 or not is_on_floor():
		return
	var smooth := id == &"rick" and _nearly_hit()
	if stamina < 20.0 and not smooth:
		return
	if not smooth:
		spend(24.0, 0.8)
	_fan = 0
	var v := Vector3(velocity.x, 0, velocity.z)
	_roll_way = v.normalized() if v.length() > 0.8 else -flat_way()
	_roll = 0.0
	_swing = -1.0
	_held = false
	_heal = -1.0
	_quiet = -1.0
	_crouch = false
	_safe = 0.34
	Sound.at("cloth_rip", position, -14.0, 3.0, 0.8)
	Net.ask("act", ["roll", _roll_way])
	if smooth:                                                # a breath before it would have landed: gone
		_safe = 0.6
		unseen = 6.0 if Game.has_trait("silk") else 3.0
		edge = unseen + 1.0
		Sound.ui("skill_ready", -6.0, 1.25)
		world.hint("Smooth Exit! Next hit does double damage")


## Somebody is about to land a blow, or close their arms.
func _nearly_hit() -> bool:
	if world.horde == null:
		return false
	for d: Dead in world.horde.all.values():
		var l := d.position.distance_to(position)
		var left := 9.0
		match d.state:
			Dead.WINDUP:
				left = d.windup() * 0.8 - d.since if l < 2.9 else 9.0
			Dead.GRAB:
				left = Dead.GRAB_TIME * 0.9 - d.since if l < 2.9 else 9.0
			Dead.CHARGE:
				left = maxf(Dead.ROAR - d.since, 0.0) + maxf(l - 1.1, 0.0) / 7.6 if l < 6.0 and d.since < Dead.ROAR + Dead.RUSH else 9.0
		if left > -0.05 and left < 0.48:
			return true
	return false


func jump() -> void:
	if state == UP and not busy and is_on_floor() and _roll < 0.0 and stamina > 8.0:
		velocity.y = JUMP
		_crouch = false
		spend(6.0, 0.4)


func fire() -> void:
	if _gun_wait > 0.0 or _reload >= 0.0 or _fan > 0:
		return
	if loaded <= 0:
		Sound.ui("dry_fire", -6.0)
		_gun_wait = 0.3
		reload()
		return
	if id != &"moist" or randf() > 0.2:
		loaded -= 1
	_gun_wait = 0.55
	cam.kick(0.075)
	cam.shake(0.5)
	var from := cam.global_position
	var way := look_way()
	var wall := cam.target()
	var got: Array = world.horde.shot(from + way * cam._back, way, minf(wall.distance_to(from), 60.0)) if world.horde else []
	var end: Vector3 = got[1] if not got.is_empty() else wall
	Net.ask("fire", [body.muzzle(), end])
	if not got.is_empty():
		var head: bool = got[2]
		Net.ask("hit", [got[0].id, (999.0 if Game.yard("locker") > 1 else 150.0) if head else 58.0, way * Vector3(1, 0, 1), "shot"])


func reload() -> void:
	if _reload < 0.0 and loaded < 6 and items.ammo > 0 and state == UP:
		_reload = 0.0
		Sound.ui("mag_in", -8.0)


func heal() -> void:
	if _heal < 0.0 and held_by == 0 and state == UP and _roll < 0.0 and _swing < 0.0 and world.zone != Game.YARD:
		if items.bandage <= 0:
			world.hint("No bandages left.")
		elif hp >= hp_most:
			world.hint("You're at full health.")
		else:
			_heal = 0.0
			Sound.at("use_bandage", position + Vector3(0, 1.2, 0), -6.0, 3.0)
			Net.ask("act", ["heal"])


func throw_bottle() -> void:
	if _throw < 0.0 and held_by == 0 and state == UP and _swing < 0.0 and _roll < 0.0 and world.zone != Game.YARD:
		if items.bottle <= 0:
			world.hint("No bottles left.")
		else:
			_throw = 0.0
			Net.ask("act", ["throw"])


func use_ability() -> void:
	if world.zone == Game.YARD or state != UP:
		return
	if wait > 0.0:
		world.hint("%s: ready in %d s" % [Data.CAST[id].ability, ceili(wait)])
		return
	if id == &"old_man" and world.plate_edge(position + flat_way() * 2.4) < 0:
		world.hint("Can't build here. Stand in a hallway.")
		return
	if id == &"rick":
		if _fan_next() == null:
			world.hint("No zombies in front of you")
			return
		_fan = 6
		_fan_wait = 0.22
		_fan_hits.clear()
		_swing = -1.0
		_held = false
		_heal = -1.0
		_reload = -1.0
		_quiet = -1.0
		unseen = 0.0
	wait = Data.CAST[id].wait * (0.67 if Game.has_trait("overtime") or Game.has_trait("soles") else 1.0)
	match id:
		&"moist":
			show_time = 12.0 if Game.has_trait("encore") else 8.0
		&"bd":
			unseen = 22.0 if Game.has_trait("stays") else 15.0
	Net.ask("ability", [id, position, flat_way(), Game.traits(id)])


## Who the next of the six is for: whoever has hold of him first, then those shot least, then the closest.
func _fan_next() -> Dead:
	var best: Dead
	var least := 1e9
	if world.horde == null:
		return null
	for d: Dead in world.horde.all.values():
		var to := (d.position - position) * Vector3(1, 0, 1)
		var l := to.length()
		if not d.is_up() or d.penned or d.state == Dead.SLEEP or d.kind == 1 and d.state in [Dead.IDLE, Dead.WANDER]:
			continue
		if d.id != held_by and (l > 18.0 or l > 0.8 and flat_way().dot(to / l) < 0.3 or not world.plan.clear(position, d.position, true)):
			continue
		var score := (-100.0 if d.id == held_by else 0.0) + int(_fan_hits.get(d.id, 0)) * 12.0 + l
		if score < least:
			least = score
			best = d
	return best


func _fan_shot() -> void:
	var d := _fan_next() if state == UP else null
	if d == null:
		_fan = 0
		return
	_fan -= 1
	_fan_hits[d.id] = int(_fan_hits.get(d.id, 0)) + 1
	cam.shake(0.3)
	var way := ((d.position - position) * Vector3(1, 0, 1)).normalized()
	Net.ask("fire", [body.muzzle(), d.position + Vector3(0, 1.3, 0), 30.0])
	Net.ask("hit", [d.id, 60.0 if Game.has_trait("heavy") else 40.0, way, "shot"])


func killed_one() -> void:
	if show_time > 0.0 and Game.has_trait("crowd"):
		mend(10.0)

# --- Being hit --------------------------------------------------------------------------------------------------------------------------------------------

## Whoever is attacked judges it: what one sees on the own screen is what counts.
func _check_blows() -> void:
	if world.horde == null:
		return
	for d: Dead in world.horde.all.values():
		if d.state not in [Dead.WINDUP, Dead.GRAB, Dead.CHARGE] or d.since < 0.1:
			_struck.erase(d.id)
		elif d.state == Dead.CHARGE:
			if not _struck.has(d.id) and d.since > Dead.ROAR and d.position.distance_to(position) < 1.2 and world.plan.clear(d.position, position, true):
				_struck[d.id] = true
				if _safe <= 0.0 and state == UP and not god:
					var off := (position - d.position) * Vector3(1, 0, 1)
					velocity += off.normalized() * 11.0
					_let_go()
				hurt(Dead.STATS[d.kind][4] + 6.0, d.position)
		elif d.state == Dead.GRAB:
			if not _struck.has(d.id) and d.since > Dead.GRAB_TIME * 0.9:
				_struck[d.id] = true
				var off := (position - d.position) * Vector3(1, 0, 1)
				if d.prey == Net.my_id() or Net.guest:
					if off.length() < 1.5 and (off.length() < 0.7 or (-d.basis.z).dot(off.normalized()) > 0.3) and world.plan.clear(d.position, position, true):
						_taken(d)
		elif not _struck.has(d.id) and d.since > d.windup() * 0.8:
			_struck[d.id] = true
			var to := position - d.position
			to.y = 0.0
			var l := to.length()
			if l < 1.55 and (l < 0.7 or (-d.basis.z).dot(to / l) > 0.35) and world.plan.clear(d.position, position, true):
				hurt(Dead.STATS[d.kind][4], d.position)


func _taken(d: Dead) -> void:
	if state != UP or _safe > 0.0 or god or held_by > 0 or _roll >= 0.0:
		return
	held_by = d.id
	struggle = 0.0
	_held_sure = false
	_held_time = 0.0
	_swing = -1.0
	_held = false
	_press = -1.0
	_queued = 0
	_heal = -1.0
	_reload = -1.0
	_quiet = -1.0
	_crouch = false
	_use = 0.0
	_use_done = true
	unseen = 0.0
	cam.shake(0.7)
	Sound.ui("player_hurt", -6.0, 0.9)
	Net.ask("caught", [d.id])


func _let_go() -> void:
	held_by = 0
	struggle = 0.0


func tear_loose(much: float) -> void:
	if held_by == 0:
		return
	struggle += much
	cam.shake(0.12)
	if struggle >= 1.0:
		Net.ask("broke", [held_by])
		_let_go()
		_safe = 0.7
		Sound.at("cloth_rip", position + Vector3(0, 1.2, 0), -2.0, 5.0)


## While one has hold of somebody it bites. Mashing a key gets one out; so does a friend who hits it.
func _in_its_arms(delta: float) -> void:
	if held_by == 0:
		return
	_held_time += delta
	var d: Dead = world.horde.all.get(held_by) if world.horde else null
	_held_sure = _held_sure or d != null and d.state == Dead.GRIP
	if d == null or state != UP or d.state != Dead.GRIP and (_held_sure or _held_time > 1.6):          # the host's word takes a moment to get here
		_let_go()
		return
	var to := d.position - position
	_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), 1.0 - exp(-9.0 * delta))
	struggle = maxf(struggle - 0.14 * delta, 0.0)
	if bot:
		tear_loose(0.85 * delta)
	elif Input.is_action_pressed("interact"):                       # held down it works as well, only slower
		struggle += 0.5 * delta
	if held_by > 0 and struggle >= 1.0:
		tear_loose(0.0)
	hp -= (10.0 if d.kind != 4 else 18.0) * (0.8 if Game.has_trait("stubborn") else 1.0) * (0.5 if show_time > 0.0 else 1.0) * delta
	if int(_held_time * 2.0) != int((_held_time - delta) * 2.0):
		Fx.blood(world, position + Vector3(0, 1.45, 0), -to.normalized() * 0.3 + Vector3.UP * 0.3)
		hurt_by.emit(d.position)
	if hp <= 0.0:
		_let_go()
		_go_down()


func hurt(damage: float, from: Vector3) -> void:
	if state != UP or _safe > 0.0 or god:
		return
	if show_time > 0.0:
		damage *= 0.5
	if Game.has_trait("stubborn"):
		damage *= 0.8
	hp -= damage * (1.0 + minf(world.heat * 0.05, 0.25))
	_safe = 0.55
	_flinch = 0.45
	_heal = -1.0
	_reload = -1.0
	_quiet = -1.0
	_use = 0.0
	cam.shake(0.9)
	body.flash(0.8)
	Sound.ui("player_hurt", -3.0, {&"bunny": 1.2, &"moist": 0.88, &"tdog": 0.92, &"old_man": 0.95}.get(id, 1.0))
	Sound.at("melee_hit", position + Vector3(0, 1.3, 0), 0.0, 4.0)
	Fx.blood(world, position + Vector3(0, 1.3, 0), (position - from).normalized() + Vector3.UP * 0.3)
	hurt_by.emit(from)
	if hp <= 0.0:
		_go_down()


## How much good food and bandages do.
func appetite() -> float:
	return 1.4 if id == &"tdog" else 1.0


func mend(much: float) -> void:
	hp = minf(hp + much, hp_most)
	Sound.ui("skill_ready", -14.0, 0.9)


func _go_down() -> void:
	hp = 0.0
	_let_go()
	_fan = 0
	_crouch = false
	_swing = -1.0
	_held = false
	_roll = -1.0
	_aim = 0.0
	state = DOWN
	show_time = 0.0
	bleed = 35.0
	if second_wind:
		second_wind = false
		bleed = 30.0
		get_tree().create_timer(2.4).timeout.connect(func() -> void:
			if state == DOWN:
				get_up(0.5))
	elif not world.others_up():
		bleed = 1.6
	Net.ask("down")


func get_up(share := 0.4) -> void:
	if state != DOWN:
		return
	state = UP
	hp = hp_most * share
	_safe = 2.0
	stamina = 100.0
	Net.ask("up")


func die() -> void:
	if state == DEAD:
		return
	state = DEAD
	var lost := int(ceil(pocket * (0.25 if Game.yard("bunks") > 0 else 0.5)))
	pocket -= lost
	Net.ask("died", [position, lost])
	world.after_death()


func come_back(at: Vector3) -> void:
	position = at
	velocity = Vector3.ZERO
	state = UP
	hp = hp_most * 0.7
	stamina = 100.0
	_safe = 4.0
	items.bandage = maxi(items.bandage, 1)
	if has_gun:
		loaded = maxi(loaded, 3)
	reset_physics_interpolation()
	cam.reset(at, cam.yaw)
	Net.ask("up")

# --- For the others ------------------------------------------------------------------------------------------------------------------------------------------

func pack() -> Array:
	return [position, _yaw, cam.pitch, velocity, _aim, body.held, state | int(_crouch) << 2 | int(is_on_floor()) << 3 | int(torch_on()) << 4 | int(hidden()) << 5 | int(held_by > 0) << 6, hp / hp_most, seen, cam.yaw, id]
