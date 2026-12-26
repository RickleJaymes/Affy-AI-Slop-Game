## One pooled zombie: body, senses and motion. Decisions live in the state objects
## (scenes/zombies/states); ZombieManager calls think() at a distance-based rate and tick()
## every physics frame, so zombies have no _process of their own.
class_name Zombie
extends CharacterBody3D

signal died(zombie: Zombie)
signal released(zombie: Zombie)

const GROANS: Array[AudioStream] = [
	preload("res://assets/audio/generated/zombie_groan_1.wav"),
	preload("res://assets/audio/generated/zombie_groan_2.wav"),
	preload("res://assets/audio/generated/zombie_groan_3.wav"),
	preload("res://assets/audio/generated/zombie_groan_4.wav"),
]
const ALERT_SOUND := preload("res://assets/audio/generated/zombie_alert.wav")
const ATTACK_SOUND := preload("res://assets/audio/generated/zombie_attack.wav")
const DEATH_SOUND := preload("res://assets/audio/generated/zombie_death.wav")

## States hold no per-zombie data, so all zombies share one instance of each.
static var STATES := {
	&"idle": ZombieIdleState.new(),
	&"wander": ZombieWanderState.new(),
	&"investigate": ZombieInvestigateState.new(),
	&"chase": ZombieChaseState.new(),
	&"brace": ZombieBraceState.new(),
	&"attack": ZombieAttackState.new(),
	&"break": ZombieBreakState.new(),
	&"stagger": ZombieStaggerState.new(),
	&"special": ZombieSpecialState.new(),
	&"dead": ZombieDeadState.new(),
	&"hacked": ZombieHackedState.new(),
	&"feed": ZombieFeedState.new(),
	&"held": ZombieHeldState.new(),
	&"grapple": ZombieGrappleState.new(),
	&"reach": ZombieReachState.new(),
}

@onready var health: HealthComponent = $Health
@onready var model: ZombieModel = $Model
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var agent: NavigationAgent3D = $Agent

var data: ZombieData
var manager: ZombieManager
var nav := ZombieNavigator.new()
var active := false
## Always knows where the player is; all others must see or hear them.
var hunting := false
var leash_length := 0.0              ## above 0 = chained to `leash`, and can get so far from it
var leash := Vector3.ZERO
## Part of a side job: never cleared away to make room.
var pinned := false
## 0 near (full physics), 1 mid, 2 far (path-following without physics).
var tier := 0
var index := 0                           ## place in the pool, the same on every computer
var rank := 0                            ## place in the crowd, 0 = closest to a player
var pace := 1                            ## moves on every so many ticks, see ZombieManager
var generation := 0                      ## how often this one has been put to use
var entries := 0                         ## states entered, so guests notice a second attack
var target: Player                       ## whom it is after

# --- on a guest's computer, see ZombieEcho ---
var echo_goal := Vector3.INF
var echo_from := Vector3.ZERO
var echo_speed := Vector3.ZERO
var echo_facing := 0.0
var echo_age := 0.0
var hit_until := 0
var confirmed := false                   ## the host says it is dead, too

# --- scratch data used by the states ---
var state_id: StringName = &""
var state_time := 0.0
var state_duration := 0.0
var last_known := Vector3.ZERO
var lost_time := 0.0
var attack_landed := false
var braced := false                      # arms are up already
var hit_dir_local := Vector3.BACK
var on_stairs := false                   # on its way up to somebody
var holder: Player                       # who drags it along, or null
var stagger_length := 0.5
var skirting := 0.0                      # seconds left of going along something instead of up to it
var special_wait := 0.0                  # until its trick is ready again
var leap := Vector3.ZERO                 # flies or charges at this speed instead of walking
var hit_someone := false
var last_blow: DamageInfo                # what killed it
var fell_freely := false                 # physical fall instead of the plain animation
var can_see_player := false
var seen_share := 0.0                    # how much of them shows, 0..1
var seen_ago := 0.0                      # seconds since it last saw anybody
var alarm := 0.0                         # 0 = no idea, 1 = sure that somebody is there, see ZombieAwareness
var searches := 0                        # places it still looks at before it gives up
var still := false                       # stands with its face to the wall: never wanders off, and notices less
var post := Vector3.INF                  # where it belongs and goes back to
var post_facing := 0.0
var habit: StringName = &"idle"          # what it does there: idle or feed
var beat: Array[Vector3] = []            # walks round and round between these places
var beat_at := 0
var target_structure: Structure          # what the break state is tearing at
var target_point := Vector3.ZERO         # where it touched it
var hacked := 0.0                        # seconds left on Lapper's side
var hacker := 1                          # peer who gets the credit
var hack_power := 0.0
var hack_blast := 0.0
var prey: Zombie                         # the one it goes for then
var call_wait := 0.0

var separation := Vector3.ZERO
var slide_every := 1                      # check for collisions every so many ticks
var _unchecked := 0
var speed_factor := 1.0

const BURN_DAMAGE := 16.0      ## per second
const CRASH_REACH := 3.5       ## metres around a hacked one that crashes
const STEADIES := 0.3          ## per second it forgets how to take a hit again
const HEARD_FROM := 18.0       ## metres from which the groans of one on the hunt grow
const NOTICE_ANYWAY := 3.5     ## a lured zombie still goes for a player this close

var _state: ZombieState
var _move_speed := 0.0
var _direct_goal := Vector3.INF   # when set, walk straight at it instead of along the path
var _knock := Vector3.ZERO
var _stagger_buildup := 0.0
var _braced_for := 0.0                    # how used to being hit it is: each time it takes more, and it is up again sooner
var _way := Vector3.ZERO                  # the velocity the agent suggests, around the others
var _stuck_time := 0.0
var _last_pos := Vector3.ZERO
var _voice_timer := 0.0
var _slow_time := 0.0
var _frozen := 0.0                        # seconds left of standing there, stared at
var _frenzy := 0.0                        # seconds left of running faster
var _burning := 0.0                       # seconds left on fire
var _lured := 0.0                         # seconds left of chasing a decoy instead of the player
var _blocked_by: CollisionObject3D        # bumped into since the last think
var _move_dir := Vector3.ZERO
var _detour := PackedVector3Array()       # way around an obstacle, walked before the path
var _detour_cooldown := 0.0
var _hitter := 0                           # peer who hurt it last
var _hit_at := -100000


func _ready() -> void:
	collision.shape = CapsuleShape3D.new()
	nav.agent = agent
	agent.velocity_computed.connect(func(safe: Vector3) -> void: _way = safe)
	model.build(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.filter = _through_armor
	if Net.guest:
		health.relay = func(info: DamageInfo) -> float: return ZombieEcho.strike(self, info)
	deactivate()


# ---------------------------------------------------------------- pooling

func activate(p_data: ZombieData, pos: Vector3, p_hunting: bool, health_mult: float) -> void:
	data = p_data
	hunting = p_hunting
	target = Party.nearest(get_tree(), pos)
	generation += 1
	confirmed = false
	echo_goal = Vector3.INF
	echo_speed = Vector3.ZERO
	hit_until = 0
	_hitter = 0
	pinned = false
	leash_length = 0.0
	speed_factor = 1.0 + randf_range(-data.speed_variation, data.speed_variation)
	var capsule := collision.shape as CapsuleShape3D
	capsule.radius = 0.3 * lerpf(1.0, data.width_scale, 0.6)
	capsule.height = 1.8 * data.height_scale
	collision.position.y = capsule.height * 0.5
	seed(index * 1009 + (generation & 255))            # so it looks the same to everybody
	model.setup(data)
	randomize()
	model.set_hitboxes_active(true)
	collision_layer = Layers.ZOMBIE
	collision.disabled = false
	health.max_health = data.max_health * health_mult
	health.reset()
	velocity = Vector3.ZERO
	separation = Vector3.ZERO
	_knock = Vector3.ZERO
	_stagger_buildup = 0.0
	_braced_for = 0.0
	_stuck_time = 0.0
	rank = 0
	pace = 1
	_last_pos = pos
	_voice_timer = randf_range(1.0, 8.0)
	can_see_player = false
	alarm = 1.0 if hunting else 0.0
	seen_share = 0.0
	seen_ago = 0.0
	post = Vector3.INF
	habit = &"idle"
	searches = 0
	still = false
	beat = []
	beat_at = 0
	lost_time = 0.0
	_slow_time = 0.0
	on_stairs = false
	skirting = 0.0
	holder = null
	_burning = 0.0
	_frenzy = 0.0
	_frozen = 0.0
	hacked = 0.0
	prey = null
	set_collision_mask_value(Layers.FIREWALL_BIT, not data.boss)
	leap = Vector3.ZERO
	special_wait = randf_range(0.5, 3.0)
	_lured = 0.0
	_blocked_by = null
	target_structure = null
	_detour.clear()
	_detour_cooldown = 0.0
	nav.clear()
	global_position = pos
	rotation.y = randf() * TAU
	reset_physics_interpolation()
	visible = true
	active = true
	change_state(&"chase" if hunting else &"idle")


func deactivate() -> void:
	active = false
	visible = false
	collision_layer = 0
	collision.disabled = true
	model.set_hitboxes_active(false)
	set_steering(false)
	state_id = &""
	_state = null


func release() -> void:
	deactivate()
	released.emit(self)


func is_alive() -> bool:
	return active and not health.is_dead()


# ---------------------------------------------------------------- driven by ZombieManager

## Decisions and senses. `delta` is the time since this zombie last thought.
func think(delta: float) -> void:
	if state_id == &"dead":
		return
	_choose_target()
	_lured -= delta
	_frenzy -= delta
	special_wait -= delta
	if _burning > 0.0:
		_burning -= delta
		health.take_damage(DamageInfo.create(BURN_DAMAGE * delta, DamageInfo.Type.FIRE, eye_position(), Vector3.UP, null))
		if health.is_dead():
			return
		if _burning <= 0.0:
			model.set_burning(false)
	seen_share = _look()
	can_see_player = seen_share > 0.0
	ZombieAwareness.think(self, delta)
	if can_see_player and data.tip and distance_to_player() < 26.0:
		manager.introduce(data)
	_detour_cooldown -= delta
	if _frozen > 0.0:
		return
	_state.think(self, delta)
	_handle_blocked()
	if not _direct_goal.is_finite() and nav.needs_path(global_position):
		manager.find_path(self)
	_check_stuck(delta)
	_braced_for = maxf(_braced_for - STEADIES * delta, 0.0)
	_stagger_buildup = move_toward(_stagger_buildup, 0.0, data.stagger_threshold * 0.4 * delta)
	groan(delta)


## The closer one that is after somebody comes, the louder it gets and the less it stops. Others that hear it turn around.
func groan(delta: float) -> void:
	_voice_timer -= delta
	var near := 0.0
	if not is_unaware() and not is_hacked():
		near = clampf(inverse_lerp(HEARD_FROM, 2.0, distance_to_player()), 0.0, 1.0)
		_voice_timer = minf(_voice_timer, lerpf(8.0, 2.4, near) * (1.0 + 0.4 * sin(index * 2.4)))
	if _voice_timer > 0.0:
		return
	_voice_timer = randf_range(9.0, 24.0)
	if tier < 2 and not state_id in [&"held", &"dead"] and manager.take_voice():
		play_voice(GROANS.pick_random(), lerpf(-8.0, 3.0, near * near))
		if near > 0.4 and not Net.guest:
			manager.tell_others(self)


## Whether it walks around the others with the help of its agent. Only the ones close by do.
func set_steering(on: bool) -> void:
	if agent.avoidance_enabled != on:
		agent.avoidance_enabled = on
		_way = Vector3.INF


func tick(delta: float) -> void:
	_frozen -= delta
	if _frozen > 0.0 and state_id != &"dead":
		return
	state_time += delta
	_state.tick(self, delta)
	if active and state_id != &"dead":
		_move(delta)


# ---------------------------------------------------------------- API for states

func change_state(id: StringName) -> void:
	if _state:
		_state.exit(self)
	braced = state_id == &"brace"
	state_id = id
	entries += 1
	_state = STATES[id]
	state_time = 0.0
	state_duration = 0.0
	_state.enter(self)


## Tears at something of its own choice.
func wreck(s: Structure, at: Vector3) -> void:
	target_structure = s
	target_point = Vector3(at.x, global_position.y, at.z)
	change_state(&"break")


## Whoever it is after.
func player() -> Player:
	return target if is_instance_valid(target) else manager.player


## Goes for the closest one it can know about. Doesn't change its mind over a step or two.
func _choose_target() -> void:
	if not Net.active:
		target = manager.player
		return
	var best: Player = null
	var nearest := INF
	for p in manager.people:
		if not is_instance_valid(p) or p.health.is_dead():
			continue
		var d := (ZombieAwareness.distance_for(self, p) if is_unaware() else global_position.distance_to(p.global_position)) * (0.7 if p == target else 1.0) + (40.0 if p.is_hidden() else 0.0)
		if d < nearest:
			nearest = d
			best = p
	if best:
		target = best


func distance_to_player() -> float:
	return global_position.distance_to(player().global_position)


func move_to(dest: Vector3, speed: float) -> void:
	_direct_goal = Vector3.INF
	_move_speed = speed * speed_factor
	nav.set_destination(dest)


## Walks straight at a visible target (used for the last few meters).
func move_directly_to(dest: Vector3, speed: float) -> void:
	_direct_goal = dest
	_move_speed = speed * speed_factor
	nav.set_destination(dest)


func stop() -> void:
	_direct_goal = Vector3.INF
	_move_speed = 0.0


func face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(-to.x, -to.z), data.turn_speed * delta)


## Caught on spikes: crawls for `seconds`.
func slow(seconds: float) -> void:
	if _elsewhere(&"slow", [seconds]):
		return
	_slow_time = maxf(_slow_time, seconds)


## Goes for a noisy decoy, even when it was hunting the player, unless the player is right there.
func lure(pos: Vector3, seconds: float) -> void:
	if _elsewhere(&"lure", [pos, seconds]):
		return
	if not is_alive() or distance_to_player() < NOTICE_ANYWAY:
		return
	_lured = seconds
	alarm = minf(alarm, 0.6)
	last_known = pos + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
	if state_id in [&"idle", &"feed", &"wander", &"chase"]:
		change_state(&"investigate")
	elif state_id == &"investigate" and nav.arrived:
		face(pos, 0.5)


## True while it can't know where the player is: they vanished, or a decoy has its attention.
func is_fooled() -> bool:
	return player().is_hidden() or (_lured > 0.0 and distance_to_player() >= NOTICE_ANYWAY)


## Keeps burning for a while after leaving a fire.
func ignite(seconds := 3.0) -> void:
	if _elsewhere(&"ignite", [seconds]):
		return
	if is_alive():
		_burning = maxf(_burning, seconds)
		model.set_burning(true)


## Stops in the middle of whatever it is doing.
func freeze(seconds: float) -> void:
	if _elsewhere(&"freeze", [seconds]):
		return
	if is_alive() and not is_hacked():
		change_state(&"chase")
		stop()
		velocity = Vector3.ZERO
		_frozen = maxf(_frozen, seconds)


func is_frozen() -> bool:
	return _frozen > 0.0


func set_frozen(on: bool) -> void:
	_frozen = 1.0 if on else 0.0


func is_burning() -> bool:
	return _burning > 0.0


## True if this isn't the place to do it: the host does, or nobody because it is only for show.
func _elsewhere(what: StringName, args: Array) -> bool:
	if Net.ghost:
		return true
	if Net.guest:
		Net.horde.act(self, what, args)
	return Net.guest


## Remembers who hurt it, for fire and other things that finish the job later.
func note_hitter(peer: int) -> void:
	_hitter = peer
	_hit_at = Time.get_ticks_msec()


func _killer(info: DamageInfo) -> int:
	if info.source is Teammate:
		return (info.source as Teammate).peer
	if info.source is Player:
		return 1
	return _hitter if Time.get_ticks_msec() - _hit_at < NetHorde.CREDIT * 1000.0 else 0


## Fights for whoever did this until the time is up. The big bosses have better passwords.
func hack(seconds: float, power: float, blast: float) -> void:
	if _elsewhere(&"hack", [seconds, power, blast]):
		return
	if not is_alive() or data.boss or is_hacked():
		return
	hacked = seconds
	hack_power = power
	hack_blast = blast
	hacker = _hitter if _hitter > 0 else 1
	leap = Vector3.ZERO
	on_stairs = false
	_frozen = 0.0
	call_wait = 0.0
	nav.clear()
	change_state(&"hacked")


func is_hacked() -> bool:
	return state_id == &"hacked"


## The end of a hacked one, and bad for those next to it. The toughest get away with a headache.
func crash() -> void:
	change_state(&"stagger")
	for o in manager.alive_zombies():
		if o != self and not o.is_hacked() and o.global_position.distance_to(global_position) < CRASH_REACH:
			o.note_hitter(hacker)
			var way := o.global_position - global_position
			o.health.take_damage(DamageInfo.create(hack_blast, DamageInfo.Type.EXPLOSION, o.eye_position(), way.normalized(), null))
			o.stagger()
	note_hitter(hacker)
	health.take_damage(DamageInfo.create(health.max_health * (0.4 if data.elite else 10.0), DamageInfo.Type.EXPLOSION, eye_position(), Vector3.UP, null))


## Belongs here from now on, looking that way: standing, or on its knees over a meal.
func settle(facing: float, what: StringName = &"idle") -> void:
	post = global_position
	post_facing = facing
	rotation.y = facing
	still = true
	habit = what
	change_state(what)


## Done looking around: back to where it belongs, or nowhere in particular.
func go_home() -> void:
	alarm = minf(alarm, 0.3)
	change_state(&"wander" if post.is_finite() or not beat.is_empty() else &"idle")


## Somebody has it by the throat (`how` = held), or it has somebody by the arms (grapple).
func seize(seconds: float, how: StringName = &"held") -> void:
	if _elsewhere(&"seize", [seconds, how]):
		return
	if is_alive() and not is_hacked() and how in [&"held", &"grapple"]:
		velocity = Vector3.ZERO
		change_state(how)
		state_duration = seconds


## Somebody has it by the neck and takes it along. `who`: the friend, for the host; 0 = the player here.
func drag(seconds: float, who := 0) -> void:
	if _elsewhere(&"drag", [seconds, Net.my_id()]):
		return
	if is_alive() and not is_hacked():
		velocity = Vector3.ZERO
		change_state(&"held")
		state_duration = minf(seconds, 30.0)
		var mate: Variant = Net.crew.mates.get(who) if who != 0 else manager.player
		holder = mate if is_instance_valid(mate) else null


## Saw somebody get hold of another one.
func witness(at: Vector3) -> void:
	if _elsewhere(&"witness", [at]):
		return
	if is_alive() and is_unaware():
		alarm = maxf(alarm, 0.55)
		hear(at)


## Slipped out of somebody's hands, or somebody out of its own.
func let_go(aware: bool) -> void:
	if _elsewhere(&"let_go", [aware]):
		return
	if is_alive() and state_id in [&"held", &"grapple"]:
		alarm = 1.0
		change_state(&"stagger" if aware else &"chase")


## Whipped up by a wailer.
func frenzy(seconds: float) -> void:
	_frenzy = maxf(_frenzy, seconds)


func is_unaware() -> bool:
	return is_alive() and state_id in [&"idle", &"feed", &"wander", &"investigate"]


## Interrupts whatever it is doing.
func stagger() -> void:
	if _elsewhere(&"stagger", []):
		return
	if is_alive() and not is_hacked():
		_reel()


## Nobody can be kept reeling: every time in a row it takes more, and is over sooner.
func _reel() -> void:
	_stagger_buildup = 0.0
	stagger_length = data.stagger_time / (1.0 + 0.6 * _braced_for)
	_braced_for = minf(_braced_for + 1.0, 3.0)
	change_state(&"stagger")


func add_knockback(v: Vector3) -> void:
	if _elsewhere(&"add_knockback", [v]):
		return
	_knock += Vector3(v.x, 0, v.z)


func flat_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func eye_position() -> Vector3:
	return global_position + Vector3.UP * 1.6 * data.height_scale


## Nothing solid between the zombie and the player.
func has_clear_line() -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye_position(), player().get_shoulder_position(),
			Layers.WORLD | Layers.STRUCTURE)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Close enough for a blow, on about the same level. For those who stand on something see ZombiePerch.
func in_attack_range(extra := 0.0) -> bool:
	return player().gap_to(global_position) <= data.attack_range + extra and absf(player().global_position.y - global_position.y) < 1.0


func play_voice(stream: AudioStream, volume_db := -2.0) -> void:
	AudioManager.play_3d(stream, eye_position(), volume_db, 0.12, 6.0, 60.0, data.voice_pitch)


## Heard a noise at `pos` (already in range). Does not interrupt a zombie that is on to the player.
func hear(pos: Vector3) -> void:
	if is_unaware():
		var spread := global_position.distance_to(pos) * 0.12
		last_known = pos + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		alarm = minf(maxf(alarm, 0.2) + 0.12, 0.85)
		seen_ago = 0.0
		change_state(&"investigate")


# ---------------------------------------------------------------- internals

## How much of its target it sees right now.
func _look() -> float:
	var p := player()
	if p == null or p.health.is_dead() or is_fooled():
		return 0.0
	return ZombieAwareness.look(self, p)


func _move(delta: float) -> void:
	_walk(delta)
	if leash_length > 0.0:
		var from := (global_position - leash) * Vector3(1, 0, 1)
		if from.length() > leash_length:
			global_position = leash + from.limit_length(leash_length) + Vector3.UP * (global_position.y - leash.y)
			velocity = Vector3.ZERO


func _walk(delta: float) -> void:
	if leap != Vector3.ZERO:
		leap.y -= 14.0 * delta if data.special and data.special.kind == SpecialData.Kind.POUNCE else 0.0
		velocity = leap if leap.y != 0.0 else leap + Vector3.DOWN * 2.0
		move_and_slide()
		return
	var dir := Vector3.ZERO
	var speed := _move_speed * (1.4 if _frenzy > 0.0 else 1.0) * (1.0 if is_unaware() else ZombieManager.haste)
	if _slow_time > 0.0:
		_slow_time -= delta
		speed *= 0.4
	if _move_speed > 0.0:
		if not _detour.is_empty():
			dir = _follow_detour()
		elif _direct_goal.is_finite():
			dir = _direct_goal - global_position
			dir.y = 0.0
			dir = dir.normalized()
		else:
			dir = nav.direction(global_position, delta)
	_move_dir = dir
	if dir != Vector3.ZERO:
		face(global_position + dir, delta)
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.lerp(dir * speed, 1.0 - exp(-data.acceleration * delta))
	if agent.avoidance_enabled:
		agent.velocity = flat                 # answered in the next tick
		if _way.is_finite():
			flat = Vector3(_way.x, 0, _way.z)
	velocity.x = flat.x
	velocity.z = flat.z
	if tier == 2:
		# Far away: slide along the navmesh path, no collision checks.
		var y := nav.waypoint_height(global_position.y)
		global_position += flat * delta
		global_position.y = move_toward(global_position.y, y, 2.0 * delta)
		velocity.y = 0.0
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - 14.0 * delta
	var push := _knock + separation
	velocity += Vector3(push.x, 0, push.z)
	_knock *= exp(-7.0 * delta)
	_unchecked += 1
	if _unchecked < slide_every and is_on_floor() and not is_on_wall():
		# Nothing was in the way last time: one plain step, and the next check pushes it out of anything it touched.
		global_position += Vector3(velocity.x, 0, velocity.z) * delta
		velocity.x = flat.x
		velocity.z = flat.z
		return
	_unchecked = 0
	move_and_slide()
	if is_on_wall():
		_note_obstacle()
	velocity.x = flat.x   # pushes must not leak into its own momentum
	velocity.z = flat.z


func _note_obstacle() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var s := hit.get_collider() as CollisionObject3D
		# Only what is ahead counts, not a wall it is brushing along.
		if s is Structure and hit.get_normal().y < 0.6 and hit.get_normal().dot(_move_dir) < -0.35:
			_blocked_by = s
			target_point = Vector3(hit.get_position().x, global_position.y, hit.get_position().z)


## Bumped into something that isn't on its map, because the player built it: around it if there is a gap, else break it.
func _handle_blocked() -> void:
	if not is_instance_valid(_blocked_by):         # fell to pieces meanwhile
		_blocked_by = null
		return
	var s := _blocked_by as Structure
	_blocked_by = null
	if not is_instance_valid(s) or s.collision_layer != Layers.STRUCTURE \
			or not state_id in [&"chase", &"investigate"]:
		return
	if _detour_cooldown <= 0.0 and data.structure_damage < 50.0 and _find_detour():
		_detour_cooldown = 5.0
		return
	_detour.clear()
	target_structure = s
	change_state(&"break")


## Looks for an opening to either side of the obstacle.
func _find_detour(offsets := [1.0, 1.8, 2.6]) -> bool:
	var space := get_world_3d().direct_space_state
	var ahead := _move_dir
	var side := ahead.cross(Vector3.UP)
	var knee := global_position + Vector3.UP * 0.5 - ahead * 0.15
	var first := 1.0 if randf() < 0.5 else -1.0   # a crowd splits both ways
	for offset: float in offsets:
		for s: float in [first, -first]:
			var beside := knee + side * offset * s
			var beyond := beside + ahead * 1.7
			if _is_free(space, knee, beside) and _is_free(space, beside, beyond) \
					and _is_free(space, beside + side * 0.35 * s, beyond + side * 0.35 * s) \
					and _is_free(space, beside - side * 0.35 * s, beyond - side * 0.35 * s):
				_detour = PackedVector3Array([beside, beyond])
				return true
	return false


func _is_free(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.STRUCTURE)).is_empty()


func _follow_detour() -> Vector3:
	var to := _detour[0] - global_position
	to.y = 0.0
	if to.length() < 0.3 or _detour_cooldown <= 1.5:   # reached it, or it's taking too long
		_detour.remove_at(0)
		nav.clear()                                   # the old path leads back into the wall
	return to.normalized()


## Snaps a wedged zombie back onto the navmesh after a few seconds without progress.
func _check_stuck(delta: float) -> void:
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if _move_speed < 0.1 or nav.arrived or moved > _move_speed * delta * 0.2:
		_stuck_time = 0.0
		return
	_stuck_time += delta
	if _stuck_time > 2.5:
		_stuck_time = 0.0
		if on_stairs:                                   # queueing there
			return
		nav.clear()
		global_position = Ground.nearest(manager.nav_map, global_position)
		reset_physics_interpolation()


func _on_damaged(info: DamageInfo) -> void:
	if is_hacked():
		return
	if state_id == &"held":                 # it is all but over
		model.set_wounds(1.0 - health.health / health.max_health)
		return
	hit_dir_local = flat_local(info.direction)
	add_knockback(info.direction * info.impulse * data.knockback * 0.6)
	if info.source is Player:
		note_hitter(_killer(info))
		if not state_id in [&"attack", &"brace"]:
			target = info.source
	last_known = player().global_position
	lost_time = 0.0
	model.set_wounds(1.0 - health.health / health.max_health)
	if health.is_dead():
		return
	_stagger_buildup += info.amount
	if _stagger_buildup >= data.stagger_threshold * (1.0 + 1.2 * _braced_for) and state_id != &"stagger":
		_reel()
	elif info.source is Player and is_unaware():
		alarm = 1.0
		change_state(&"chase")


## Plates stop bullets from the front; get behind it, or use fire, blasts and hammers.
func _through_armor(info: DamageInfo) -> float:
	if is_hacked():                      # it is one of ours
		return 0.0
	var share := armor_against(info)
	if share < 1.0 and info.type == DamageInfo.Type.BULLET:
		Fx.impact(info.position, -info.direction, &"metal", false)
	return share


func armor_against(info: DamageInfo) -> float:
	if is_hacked():
		return 0.0
	if info.type != DamageInfo.Type.BULLET or data.armor_body >= 1.0:
		return 0.75 if data.armor_body < 1.0 and info.type == DamageInfo.Type.MELEE else 1.0
	if info.direction.dot(-global_basis.z) > 0.25:
		return 1.0
	return data.armor_head if info.is_headshot else data.armor_body


func _on_died(info: DamageInfo) -> void:
	hit_dir_local = flat_local(info.direction)
	last_blow = info
	model.set_burning(false)
	change_state(&"dead")
	var killer := _killer(info) if Net.active else 1
	if Net.active:
		Net.horde.died(self, killer)
	Net.others_kill = killer != 1
	Events.zombie_killed.emit(data, info.is_headshot, global_position)
	Net.others_kill = false
	died.emit(self)
	if data.special and data.special.kind == SpecialData.Kind.BURST:
		SpecialMoves.burst(self)


func flat_local(world_dir: Vector3) -> Vector3:
	var d := global_basis.inverse() * world_dir
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK
