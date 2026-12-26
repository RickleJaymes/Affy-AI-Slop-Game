## Somebody is off the ground. They never climb: on anything up to the height of a car they get hold of the legs (see
## ZombieReachState), they walk up stairs like up any others, and they tear at whatever holds up a floor that somebody
## built. On top of a real roof nobody gets them, so they stand below and moan until they forget why.
class_name ZombiePerch

const LOW := 0.45                     ## metres above its own feet from which it goes for the legs
const HIGH := 2.3                     ## and to which it gets its hands on them
const ARMS := 1.55                    ## metres over the ground, for one alone
const CROWDED := 2.15                 ## and for one that is pushed over the edge by those behind it
const SLACK := 0.9
const AROUND := 4.2                   ## metres from which they come along the sides
const TOO_HIGH := 1.2                 ## metres above the ground a zombie walks on
const CARE := 24.0                    ## metres from which it thinks about the way up
const WRECKERS := 4                   ## one in this many goes for the supports


## Whether it can get a hand on the legs of whoever it is after.
static func in_reach(z: Zombie, slack := 0.0) -> bool:
	var p := z.player()
	var up := p.global_position.y - z.global_position.y
	var gap := p.gap_to(z.global_position)
	if up < LOW or up > HIGH or gap > CROWDED + slack:
		return false
	return gap < ARMS + slack or z.separation.length() > 0.2


## Closer to somebody it can't reach yet: to the side of the thing they stand on, and along it as long as it is in the way.
static func shuffle_up(z: Zombie, delta: float) -> bool:
	var p := z.player()
	var up := p.global_position.y - z.global_position.y
	if up < LOW or up > HIGH + 1.0 or p.gap_to(z.global_position) > AROUND or not p.grounded():
		return false
	z.skirting -= delta
	var to := (p.global_position - z.global_position) * Vector3(1, 0, 1)
	if z.skirting <= 0.0 and z.is_on_wall():
		z.skirting = 1.1
	if z.skirting > 0.0:
		z.move_directly_to(z.global_position + to.normalized().rotated(Vector3.UP, 1.45 if z.index % 2 else -1.45) * 2.0, z.data.chase_speed)
	else:
		z.move_directly_to(p.global_position, z.data.chase_speed)
	return true


## What a player stands on that zombies can't simply walk to, as long as somebody built it: {} if they can. Worked out
## for all zombies at once.
static func look_up_to(p: Player, map: RID) -> Dictionary:
	if not p.is_inside_tree():
		return {}
	var on := Platforms.below(p, p.global_position)
	if on == null:
		return {}
	var ways := Platforms.ways(on)
	ways.on = on
	var floor_y := on.global_position.y if Platforms.is_floor(on) else on.global_position.y + 0.1
	return ways if floor_y > Ground.nearest(map, on.global_position).y + 0.4 or not Platforms.is_floor(on) else {}


## Takes the next step towards a player who is up on something built. False: nothing special, go on as always.
static func go_after(z: Zombie) -> bool:
	z.on_stairs = false
	var p := z.player()
	var where: Dictionary = z.manager.perches.get(p, {})
	if where.is_empty() or z.tier == 2 or z.distance_to_player() > CARE or not is_instance_valid(where.on):
		return false
	var speed := z.data.chase_speed
	var on := Platforms.below(z, z.global_position, 0.5)
	var next: Dictionary = where.next
	if on and next.has(on):
		z.on_stairs = true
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
		z.on_stairs = true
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
