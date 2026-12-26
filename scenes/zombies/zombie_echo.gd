## Zombies on a guest's computer: no mind of their own, they do what the host's do. Stateless like the
## zombie states; what belongs to one zombie lives on it.
class_name ZombieEcho

const CATCH_UP := 11.0
const TOO_FAR := 4.0
const FORESIGHT := 0.55               ## seconds it walks on without news; those far away are only heard of every quarter
const DOUBT := 1.2                    ## seconds after which one that only died here gets up again


## News from the host, `gap` seconds after the last.
static func hear(z: Zombie, at: Vector3, facing: float, state: StringName, entry: int, life: float, flags: int, gap: float) -> void:
	z.echo_from = z.global_position
	z.echo_speed = z.echo_speed.lerp((at - z.echo_goal) / gap, 0.5) if z.echo_goal.is_finite() else Vector3.ZERO
	z.echo_speed = z.echo_speed.limit_length(14.0)
	z.echo_goal = at
	z.echo_facing = facing
	z.echo_age = 0.0
	z.hunting = flags & 4
	z.alarm = (flags >> 3) / 31.0
	z.set_frozen(flags & 2)
	if z.state_id == &"dead":
		if z.confirmed or z.state_time < DOUBT:
			return
		z.release()                          # the host knows better, and the next snapshot puts it back
		return
	if Time.get_ticks_msec() > z.hit_until:  # or an older word would undo what was just hit
		z.health.health = life * z.health.max_health
		z.model.set_wounds(1.0 - life)
	z.model.set_burning(flags & 1)
	if state != z.state_id or entry != z.entries & 15:
		z.entries = entry
		_enter(z, state)


static func _enter(z: Zombie, state: StringName) -> void:
	var before := z.state_id
	if before == &"stagger":
		z.model.rotation = Vector3.ZERO
	z.braced = before == &"brace"
	z.state_id = state
	z.state_time = 0.0
	z.attack_landed = false
	match state:
		&"attack":
			z.play_voice(Zombie.ATTACK_SOUND, -4.0)
		&"chase":
			if before in [&"idle", &"feed", &"wander", &"investigate"]:
				z.play_voice(Zombie.ALERT_SOUND)
		&"special":
			SpecialMoves.announce(z)
		&"hacked":
			HackMark.put(z)


static func tick(z: Zombie, delta: float) -> void:
	z.state_time += delta
	if z.state_id == &"dead":
		Zombie.STATES[&"dead"].tick(z, delta)
		return
	z.echo_age += delta
	_move(z, delta)
	if z.is_frozen():
		return
	var d := z.data
	match z.state_id:
		&"feed":
			z.model.pose_feed(z.state_time, clampf(z.alarm * 2.0, 0.0, 1.0), delta)
		&"held":
			var by := z.manager.people.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p.model.drags(z))
			if by.is_empty():
				z.model.pose_held(z.state_time, Takedown.LENGTH, delta)
			else:
				z.model.pose_dragged(z.state_time, by[0].get_horizontal_speed(), delta)
		&"grapple":
			z.model.pose_grapple(z.state_time, delta)
		&"idle", &"wander":
			z.model.stare = 1.0 - clampf(z.alarm * 3.0, 0.0, 1.0)
			z.model.animate(delta, z.flat_speed(), 0.0)
		&"investigate":
			z.model.animate(delta, z.flat_speed(), 0.35)
		&"attack", &"break":
			z.model.animate(delta, z.flat_speed(), 1.0)
			var u := z.state_time / d.attack_duration
			z.model.pose_attack(fmod(u, 1.0) if z.state_id == &"break" else minf(u, 1.0), d.attack_windup / d.attack_duration, z.braced)
		&"reach":
			z.model.pose_reach(z.state_time, delta)
		&"brace":
			z.model.animate(delta, z.flat_speed(), 1.0)
			z.model.pose_brace(z.state_time)
		&"stagger":
			z.model.pose_stagger(minf(z.state_time / d.stagger_time, 1.0), z.hit_dir_local)
		&"hacked":
			ZombieHackedState.pose(z, delta)
		&"special":
			var s := d.special
			z.model.pose_special(s.kind, 1.0 if z.attack_landed else minf(z.state_time / s.windup, 1.0), maxf(z.state_time - s.windup, 0.0) if z.attack_landed else 0.0, delta)
		_:
			z.model.animate(delta, z.flat_speed(), 1.0)


static func _move(z: Zombie, delta: float) -> void:
	if not z.echo_goal.is_finite():
		return
	var to := z.echo_goal + z.echo_speed * minf(z.echo_age, FORESIGHT)
	if z.global_position.distance_to(to) > TOO_FAR:
		z.global_position = to
		z.reset_physics_interpolation()
	else:
		z.global_position = z.global_position.lerp(to, 1.0 - exp(-CATCH_UP * delta))
	z.velocity = z.echo_speed
	z.rotation.y = lerp_angle(z.rotation.y, z.echo_facing, 1.0 - exp(-12.0 * delta))


## The player here hit it: it shows at once, the host gets to know.
static func strike(z: Zombie, info: DamageInfo) -> float:
	if z.health.is_dead():
		return 0.0
	var dealt := Net.horde.hit(z, info)
	z.health.health -= dealt
	z.hit_until = Time.get_ticks_msec() + 350
	z.hit_dir_local = z.flat_local(info.direction)
	z.model.set_wounds(1.0 - z.health.health / z.health.max_health)
	if z.health.is_dead():
		z.confirmed = false
		fall(z, info)
	return dealt


static func fall(z: Zombie, info: DamageInfo) -> void:
	if z.state_id == &"dead":
		return
	z.health.health = 0.0
	z.hit_dir_local = z.flat_local(info.direction)
	z.last_blow = info
	z.model.set_burning(false)
	z.set_frozen(false)
	z.change_state(&"dead")
	z.died.emit(z)
	if z.data.special and z.data.special.kind == SpecialData.Kind.BURST:
		SpecialMoves.show_burst(z)
