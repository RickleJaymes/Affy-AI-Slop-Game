## Nobody is safe just because they are higher up. Zombies take the stairs somebody built, some of them tear at
## what holds the floor instead, and where there are no stairs they pile up at the foot of the wall until one of
## them gets a hand over the edge.
class_name ZombieClimb

const TOO_HIGH := 1.2                 ## metres above the ground a zombie walks on
const CARE := 24.0                    ## metres from which it thinks about the way up
const WRECKERS := 4                   ## one in this many goes for the supports
const PILE := 3                       ## so many at the foot of a wall climb over each other
const CALLS := 32.0                   ## metres its moaning carries while it is alone down there
const CALLS_EVERY := 5000             ## milliseconds
const UP_SPEED := 0.8
const OVER_SPEED := 1.4


## Where a player is that zombies can't simply walk to: {} if they can. Worked out for all zombies at once.
static func look_up_to(p: Player, map: RID) -> Dictionary:
	if p.vehicle or not p.is_inside_tree():
		return {}
	var on := Platforms.below(p, p.global_position)
	if on:
		var ways := Platforms.ways(on)
		ways.on = on
		var floor_y := on.global_position.y if Platforms.is_floor(on) else on.global_position.y + 0.1
		return ways if floor_y > Ground.nearest(map, on.global_position).y + 0.4 or not Platforms.is_floor(on) else {}
	var ground := Ground.nearest(map, p.global_position)
	return {"roof": true} if p.global_position.y - ground.y > (TOO_HIGH if p.on_vehicle else 1.9) and p.grounded() else {}


## Takes the next step towards a player who is up somewhere. False: nothing special, go on as always.
static func go_up(z: Zombie) -> bool:
	z.climbing = false
	var p := z.player()
	var where: Dictionary = z.manager.perches.get(p, {})
	if where.is_empty() or z.tier == 2 or z.distance_to_player() > CARE:
		return false
	var speed := z.data.chase_speed
	if where.has("roof"):
		return _to_the_roof(z, p, speed)
	if not is_instance_valid(where.on):
		return false
	var on := Platforms.below(z, z.global_position, 0.5)
	var next: Dictionary = where.next
	if on and next.has(on):
		z.climbing = true
		z.move_directly_to(_step(z, on, where.on, next[on], p), speed)
		return true
	if p.global_position.y - z.global_position.y < TOO_HIGH:
		return false
	var doors: Array = where.doors.filter(func(s: Variant) -> bool: return is_instance_valid(s) and absf(s.global_position.y - z.global_position.y) < 1.2)
	if doors.is_empty() or z.index % WRECKERS == 0:
		return _tear_down(z, where.props + doors, speed)
	var stairs: Structure = doors[0]
	for s: Structure in doors:
		if Platforms.foot_of(s).distance_to(z.global_position) < Platforms.foot_of(stairs).distance_to(z.global_position):
			stairs = s
	var foot := Platforms.foot_of(stairs)
	var local := stairs.global_transform.affine_inverse() * z.global_position
	if foot.distance_to(z.global_position) < 1.0 or (absf(local.x) < 0.8 and local.z > 0.9 and local.z < 3.2):
		z.climbing = true
		z.move_directly_to(Platforms.top_of(stairs), speed)
	else:
		z.move_to(foot, speed)
	return true


## From one piece of the building to the next.
static func _step(z: Zombie, on: Structure, goal: Structure, to: Variant, p: Player) -> Vector3:
	if on == goal or not is_instance_valid(to):
		return p.global_position
	if Platforms.is_stairs(on):
		var top := Platforms.top_of(on)
		return top + on.global_basis.z.normalized() * -0.6 if Vector2(top.x - z.global_position.x, top.z - z.global_position.z).length() > 0.5 else (to as Structure).global_position
	if Platforms.is_stairs(to):
		var foot := Platforms.foot_of(to)
		return foot if Vector2(foot.x - z.global_position.x, foot.z - z.global_position.z).length() > 0.7 else Platforms.top_of(to)
	return (to as Structure).global_position


static func _tear_down(z: Zombie, holds: Array, speed: float) -> bool:
	var best: Structure = null
	var easiest := INF
	for s: Variant in holds:
		if not is_instance_valid(s) or absf(s.global_position.y - z.global_position.y) > 1.2:
			continue
		var effort: float = s.global_position.distance_to(z.global_position) * (0.4 + s.health_ratio())       # they finish what others began
		if effort < easiest:
			easiest = effort
			best = s
	if best == null:
		return false
	var local := best.global_transform.affine_inverse() * z.global_position
	var half := best.data.size * 0.5
	var near := best.global_transform * Vector3(clampf(local.x, -half.x, half.x), 0, clampf(local.z, -half.z, half.z))
	if Vector2(near.x - z.global_position.x, near.z - z.global_position.z).length() < 0.95:
		z.wreck(best, near)
	else:
		z.move_directly_to(near, speed) if near.distance_to(z.global_position) < 4.0 else z.move_to(near, speed)
	return true


# ---------------------------------------------------------------- up the wall

## To the outside of the building on its own side, and up from there.
static func _to_the_roof(z: Zombie, p: Player, speed: float) -> bool:
	if p.global_position.y - z.global_position.y < TOO_HIGH:
		if absf(p.global_position.y - z.global_position.y) < 1.0:       # made it
			z.climbing = true
			z.move_directly_to(p.global_position, speed)
			return true
		return false
	var now := Time.get_ticks_msec()
	var spot := Vector3.INF
	var room := 0.9
	var crowd := 1
	for o in z.manager.alive_zombies():            # where one stands and calls, the others gather
		if o == z:
			continue
		if o.called_at > 0 and now - o.called_at < CALLS_EVERY + 2500 and o.called_at < (z.called_at if z.called_at > 0 else now + 1) \
				and o.global_position.distance_to(p.global_position) < CARE:
			spot = Ground.nearest(z.manager.nav_map, o.global_position)
			room = 1.9
		crowd += int(o.global_position.distance_to(z.global_position) < 2.6)
	if not spot.is_finite():
		spot = _way_in(z, p)
	if not spot.is_finite():
		return false
	if Vector2(spot.x - z.global_position.x, spot.z - z.global_position.z).length() > room:
		z.move_to(spot, speed)
		return true
	z.stop()
	if crowd >= PILE:
		z.scaling = p.global_position.y + 0.25
	elif room < 1.0 and (z.called_at == 0 or now - z.called_at > CALLS_EVERY):       # waiting them out is no good: more come
		z.called_at = now
		z.play_voice(Zombie.ATTACK_SOUND, 0.0)
		Events.noise_emitted.emit(z.global_position, CALLS, z)
	return true


## The closest place under open sky beside the building.
static func _way_in(z: Zombie, p: Player) -> Vector3:
	var out := z.global_position - p.global_position
	out.y = 0.0
	out = (out.normalized() if out.length() > 0.5 else Vector3.FORWARD).rotated(Vector3.UP, (z.index % 7 - 3) * 0.16)
	var space := z.get_world_3d().direct_space_state
	for i in range(1, 16):
		var at := p.global_position + out * i * 1.0
		var ground := Ground.nearest(z.manager.nav_map, Vector3(at.x, z.global_position.y, at.z))
		if Vector2(ground.x - at.x, ground.z - at.z).length() > 0.5 or p.global_position.y - ground.y < TOO_HIGH:
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 0.6, Vector3(ground.x, p.global_position.y + 1.6, ground.z), Layers.WORLD | Layers.STRUCTURE)).is_empty():
			return ground
	return Vector3.INF


static func scale_wall(z: Zombie, delta: float) -> void:
	var p := z.player()
	var to := p.global_position - z.global_position
	to.y = 0.0
	z.face(p.global_position, delta)
	if z.global_position.y < z.scaling:
		z.velocity = Vector3.UP * UP_SPEED
		z.move_and_slide()
		if z.is_on_ceiling() or p.global_position.y < z.scaling - 1.2:       # no way through, or they came down
			z.scaling = 0.0
		return
	z.velocity = to.normalized() * OVER_SPEED + Vector3.DOWN * 0.4
	z.move_and_slide()
	if z.is_on_floor() or to.length() < 0.8 or z.is_on_wall() or to.length() > 16.0:
		z.scaling = 0.0
