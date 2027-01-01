## All the dead in a level: the host moves them, everybody sees them. They are never thrown away, only used again.
class_name Horde
extends Node3D

const SEND_EVERY := 1.0 / 15.0
const BYTES := 17
const MOST := 110                       ## bodies on the ground included
const CELL := 1.1

var world: World
var nav: Nav
var all := {}                           ## id -> Zed, the living ones (so to speak)
var fallen: Array[Zed] = []
var _spare: Array[Zed] = []
var _next_id := 1
var _clock := 0.0
var _send := 0.0
var _grid := {}
var _ways := 0                          ## looked for in this step
var _gone := {}                         ## id -> when
var _seen := {}                         ## guests: id -> when last heard of
var _tick := 0
var lures: Array[Dictionary] = []       ## [{"at", "left"}]: what they run to rather than to people
var frozen := false                     ## for pictures


func count(commons := true) -> int:
	var n := 0
	for id: int in all:
		if ((all[id] as Zed).kind == Zed.COMMON) == commons:
			n += 1
	return n


func specials() -> Array:
	return all.values().filter(func(z: Zed) -> bool: return z.kind > Zed.COMMON and z.kind < Zed.CARL)


func bosses() -> Array:
	return all.values().filter(func(z: Zed) -> bool: return z.kind >= Zed.CARL)


func hunting() -> int:
	var n := 0
	for id: int in all:
		var z: Zed = all[id]
		if z.kind == Zed.COMMON and not z.asleep:
			n += 1
	return n

# --- Coming and going ---------------------------------------------------------------------------------------------------------------

func _take(id: int, kind: int, look: int, at: Vector3, yaw: float) -> Zed:
	var z: Zed
	if not _spare.is_empty():
		z = _spare.pop_back()
	elif fallen.size() + all.size() >= MOST and not fallen.is_empty():
		z = fallen.pop_front()
	else:
		z = Zed.new()
		add_child(z)
	z.become(id, kind, look, at, yaw)
	all[id] = z
	return z


## Host. `rest` = how it stands about; "" = it comes for them right away.
func spawn(kind: int, at: Vector3, yaw := 0.0, rest := &"", look := -1) -> Zed:
	if look < 0:
		look = randi() % Zed.LOOKS
	_next_id = _next_id % 65000 + 1
	while all.has(_next_id) or _gone.has(_next_id):
		_next_id = _next_id % 65000 + 1
	var z := _take(_next_id, kind, look, at, yaw)
	z.swift = Data.SWIFT[world.level_no] * randf_range(0.93, 1.07) * float(world.director.value("run_speed"))
	if kind == Zed.COMMON:
		z.hp = Zed.KINDS[0].hp * float(world.director.value("common_health"))
	else:
		z.hp = Zed.KINDS[kind].hp * Data.TOUGH[world.level_no]
		if kind >= Zed.CARL:
			z.hp *= 0.55 + 0.2 * world.headcount()
	z.hp_full = z.hp
	z.asleep = rest != &""
	z.hunts = not z.asleep
	z.rest = rest if rest != &"" else &"idle0"
	z.state = Zed.IDLE if z.asleep else Zed.CHASE
	z.clip = z.rest if z.asleep else _run_clip(z)
	z.next_think = _clock + randf() * 0.3
	if kind > Zed.COMMON:
		Specials.begin(self, z)
	return z


## Host: quietly taken away, to come back somewhere else.
func recycle(z: Zed) -> void:
	if z.mem.has("has"):
		world.let_go(z.mem.has)
	_gone[z.id] = _clock
	all.erase(z.id)
	_store(z)


func _store(z: Zed) -> void:
	z.visible = false
	z.blaze(false)
	_spare.append(z)


func clear() -> void:
	for id: int in all.keys():
		recycle(all[id])


func _run_clip(z: Zed) -> StringName:
	match z.kind:
		Zed.COMMON:
			return &"crawl" if z.crawls else &"burn" if z.burn > 0.0 else [&"run0", &"run1", &"run2", &"run3"][z.look % 4]
		Zed.PRETENDER, Zed.WATCHMAN:
			return &"jog"
		Zed.CARL:
			return &"carl_run"
		Zed.FRY:
			return &"carry"
		Zed.PLATES:
			return &"plates"
		Zed.DEACON:
			return &"bell_walk"
		Zed.CART:
			return &"cart"
	return &"walk2"

# --- Every step (host) ------------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if frozen:
		return
	_clock += delta
	_tick += 1
	_ways = 0
	_grid.clear()
	for id: int in all:
		var z: Zed = all[id]
		var c := Vector2i(floori(z.at.x / CELL), floori(z.at.z / CELL))
		if _grid.has(c):
			_grid[c].append(z)
		else:
			_grid[c] = [z]
	for i in range(lures.size() - 1, -1, -1):
		lures[i].left -= delta
		if lures[i].left <= 0.0:
			lures.remove_at(i)
	for id: int in all.keys():
		var z: Zed = all.get(id)
		if z == null:
			continue
		var d := world.nearest_gap(z.at)
		var every := 1 if d < 22.0 or z.state == Zed.LINK or z.kind != Zed.COMMON else 2 if d < 45.0 else 4
		if (_tick + id) % every != 0:
			continue
		var dt := delta * every
		z.since += dt
		z.quick = maxf(z.quick - dt, 0.0)
		if z.burn > 0.0:
			_burns(z, dt)
			if not z.alive():
				continue
		if z.state == Zed.STAGGER:
			z.vel = z.vel.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * dt))
			_step(z, dt)
			if z.since >= z.hold:
				_wake(z)
		elif z.state == Zed.FLOORED:
			_on_the_floor(z, dt)
		elif z.state == Zed.LINK:
			_cross(z, dt)
		elif z.state == Zed.BASH:
			_bash(z)
		elif z.kind != Zed.COMMON:
			Specials.think(self, z, dt)
		else:
			_common(z, dt)
		z.to = z.at
		z.to_yaw = z.yaw
	_send += delta
	if _send >= SEND_EVERY:
		_send = 0.0
		Net.push_horde(pack())
	if _tick % 120 == 0:
		for id: int in _gone.keys():
			if _clock - _gone[id] > 20.0:
				_gone.erase(id)


func _common(z: Zed, dt: float) -> void:
	match z.state:
		Zed.IDLE, Zed.WANDER:
			_rests(z, dt)
		Zed.ALERT:
			var p := world.person(z.prey)
			_face(z, p.at if p else z.mark, 7.0, dt)
			z.vel = Vector3.ZERO
			if z.since > z.hold:
				_wake(z)
		Zed.CHASE, Zed.ATTACK:
			_chases(z, dt)


## Hasn't noticed anybody yet.
func _rests(z: Zed, dt: float) -> void:
	if _clock >= z.next_think:
		z.next_think = _clock + randf_range(0.2, 0.3)
		for p: Survivor in world.people.values():
			if p.in_play() and p.ignored <= 0.0 and _notices(z, p):
				alert(z, p.pid)
				return
		if z.state == Zed.IDLE and z.rest in [&"idle0", &"idle1"] and randf() < 0.012:
			var a := randf() * TAU
			z.mark = nav.near(z.home + Vector3(cos(a), 0, sin(a)) * randf_range(1.5, 5.0))
			if absf(z.mark.y - z.at.y) < 0.6 and world.clear(z.at + Vector3.UP * 0.6, z.mark + Vector3.UP * 0.6):
				z.state = Zed.WANDER
				z.since = 0.0
				z.clip = [&"walk0", &"walk1", &"walk2"][z.look % 3]
	if z.state == Zed.WANDER:
		if _walk(z, z.mark, ZedClips.PACE[z.clip], dt) or z.since > 7.0:
			z.state = Zed.IDLE
			z.clip = z.rest
			z.vel = Vector3.ZERO


func _notices(z: Zed, p: Survivor) -> bool:
	var to := p.at - z.at
	var d := to.length()
	if absf(to.y) > 4.5 or d > 22.0:
		return false
	var k: float = world.director.value("senses")
	var behind := to.normalized().dot(-Vector3(sin(z.yaw), 0, cos(z.yaw))) < 0.2
	var busy := z.rest in [&"feed", &"lie", &"sit"]
	var far := (5.0 if behind else 17.0) * k
	if p.low:
		far = (1.5 if behind else 6.0) * k
	if busy:
		far *= 0.55
	return d < far and world.clear(z.at + Vector3(0, 1.5, 0), p.chest())


## Has seen or heard somebody: looks up, then comes. Those next to it come too, a moment later each.
func alert(z: Zed, pid: int, pass_on := true) -> void:
	if not z.asleep or not z.alive():
		return
	z.asleep = false
	z.prey = pid
	z.since = 0.0
	z.vel = Vector3.ZERO
	if z.kind != Zed.COMMON:
		return
	z.hold = randf_range(0.25, 0.7)
	if z.rest in [&"lie", &"sit", &"feed"]:
		z.state = Zed.FLOORED
		z.hold = 0.0
		z.act(&"up_b" if z.rest != &"feed" else &"up_f")
	else:
		z.state = Zed.ALERT
		z.act(&"both")
	world.voice("zombie_alert", z.at + Vector3(0, 1.6, 0), 1)
	if pass_on:
		for o: Zed in around(z.at, 6.5):
			if o.asleep and o != z and o.kind == Zed.COMMON:
				get_tree().create_timer(randf_range(0.2, 0.9)).timeout.connect(func() -> void:
					if all.get(o.id) == o:
						alert(o, pid, false))


## A noise wakes whoever is close enough to it.
func noise(at: Vector3, far: float, pid: int) -> void:
	for id: int in all:
		var z: Zed = all[id]
		if z.asleep and z.kind == Zed.COMMON and z.at.distance_squared_to(at) < far * far and absf(z.at.y - at.y) < 5.0:
			if randf() < 0.6:
				alert(z, pid, false)


func _wake(z: Zed) -> void:
	z.asleep = false
	z.since = 0.0
	z.state = Zed.CHASE
	z.next_way = 0.0
	if z.kind != Zed.COMMON:
		z.clip = _run_clip(z)
		return
	z.clip = _run_clip(z)


func around(at: Vector3, far: float) -> Array:
	var out := []
	for id: int in all:
		var z: Zed = all[id]
		if z.at.distance_squared_to(at) < far * far:
			out.append(z)
	return out

# --- After somebody -------------------------------------------------------------------------------------------------------------------------

## Who it goes for. They like whoever is close, and spread out over those who stand together.
func choose(z: Zed, far := 90.0) -> Survivor:
	var best: Survivor
	var low := INF
	for p: Survivor in world.people.values():
		if not p.in_play() or p.ignored > 0.0:
			continue
		var d := z.at.distance_to(p.at) + absf(z.at.y - p.at.y) * 1.5
		if d > far:
			continue
		d += fposmod(z.id * 0.618 + p.pid * 0.37, 1.0) * 7.0
		if p.pid == z.prey:
			d -= 3.0
		if p.wanted > 0.0:
			d -= 30.0
		if p.state != Survivor.UP:
			d += 4.0
		if d < low:
			low = d
			best = p
	return best


func _chases(z: Zed, dt: float) -> void:
	if _clock >= z.next_think:
		z.next_think = _clock + randf_range(0.5, 0.9)
		var p := choose(z)
		z.prey = p.pid if p else 0
	var prey := world.person(z.prey)
	var run: float = Zed.KINDS[z.kind].run * z.swift * (1.25 if z.quick > 0.0 else 1.0)
	if z.crawls:
		run = 1.1
	# Something louder than people.
	if z.state == Zed.CHASE:
		for l: Dictionary in lures:
			if z.at.distance_squared_to(l.at) < 24.0 * 24.0:
				if z.at.distance_to(l.at) > 1.5 + 0.3 * (z.id % 4):
					z.clip = _run_clip(z)
					_walk(z, l.at, run, dt)
				else:
					z.vel = Vector3.ZERO
					_face(z, l.at, 8.0, dt)
					if z.clip != &"bash":
						z.act(&"bash")
				return
	if prey == null or not prey.in_play():
		z.vel = Vector3.ZERO
		if z.clip not in [&"idle0", &"idle1", &"idle2", &"crawl"]:
			z.clip = [&"idle0", &"idle1", &"idle2"][z.look % 3]
		return
	var gap := prey.at - z.at
	var flat := Vector2(gap.x, gap.z).length()
	if z.state == Zed.ATTACK:
		var long: float = ZedClips.CLIPS[z.clip][0] if z.clip != &"crawl" else 0.9
		_face(z, prey.at, 9.0, dt)
		if flat > 0.95 and z.since < long * 0.55:                       # it doesn't stop running to hit
			_go(z, gap, run * 0.8, dt)
		else:
			_go(z, Vector3.ZERO, 0.0, dt)
		if not z.struck and z.since > long * 0.45:
			z.struck = true
			if flat < 1.75 and absf(gap.y) < 1.5 and not prey.ignored > 0.0 and world.clear(z.at + Vector3(0, 1.2, 0), prey.chest()):
				world.hurt(prey.pid, Data.BITE[world.level_no], z.at, z.id)
		if z.since >= long:
			z.since = 0.0
			z.state = Zed.CHASE
			z.next_hit = _clock + randf_range(0.1, 0.45)
			z.clip = _run_clip(z)
		return
	if flat < 1.35 and absf(gap.y) < 1.4:
		_face(z, prey.at, 9.0, dt)
		if _clock >= z.next_hit:
			z.state = Zed.ATTACK
			z.since = 0.0
			z.struck = false
			if not z.crawls:
				z.act([&"swipe_r", &"swipe_l", &"swipe_r", &"both"][randi() % 4] if z.gone & (Zed.LOST_ARM_L | Zed.LOST_ARM_R) == 0 else &"swipe_l" if z.gone & Zed.LOST_ARM_R else &"swipe_r")
			if randf() < 0.3:
				world.voice("zombie_attack", z.at + Vector3(0, 1.5, 0), 1)
			return
		if flat < 0.9:
			_go(z, Vector3.ZERO, 0.0, dt)
			if not z.crawls and z.vel.length() < 0.5:
				z.clip = &"idle2"
			return
	z.clip = _run_clip(z)
	# Round them, not all in one line.
	var goal := prey.at
	if flat < 7.0 and flat > 1.2:
		var a := fposmod(z.id * 2.399, TAU)
		goal += Vector3(cos(a), 0, sin(a)) * minf(flat * 0.22, 0.95)
	_walk(z, goal, run, dt)
	# Nobody sees it and it gets nowhere: the Director may have it back.
	z.stuck = z.stuck + dt if z.vel.length() < run * 0.25 else maxf(z.stuck - dt * 2.0, 0.0)
	if z.stuck > 1.6:
		z.next_way = 0.0


## Along the way to a place; true when there. Straight, if nothing is between.
func _walk(z: Zed, goal: Vector3, pace: float, dt: float) -> bool:
	var gap := goal - z.at
	var flat := Vector2(gap.x, gap.z).length()
	if flat < 0.5 and absf(gap.y) < 1.0:
		_go(z, Vector3.ZERO, 0.0, dt)
		return true
	if flat < 8.0 and absf(gap.y) < 0.55 and (_tick + z.id) % 6 == 0:
		z.mem.open = world.clear(z.at + Vector3(0, 0.55, 0), goal + Vector3(0, 0.55, 0), 3) and nav.blocked(z.at, goal).is_empty()
	if flat < 8.0 and absf(gap.y) < 0.55 and z.mem.get("open", false):
		z.way = []
		z.next_way = 0.0
		_go(z, gap, pace, dt)
		_bumps(z, gap)
		return false
	if _clock >= z.next_way and _ways < 5:
		_ways += 1
		z.way = nav.way(z.at, goal)
		z.step = 0
		if z.way.size() > 1 and z.way[0][1].is_empty():
			z.step = 1
		z.next_way = _clock + clampf(flat * 0.035, 0.5, 2.2) + randf() * 0.3
		if not z.way.is_empty() and z.at.y - (z.way[0][0] as Vector3).y > 0.9:             # on top of something: off it
			_enter(z, z.way[0][0], Nav.DROP)
			return false
	if z.step >= z.way.size():
		if gap.y > 0.65 and gap.y < 3.7 and flat < 2.8 and z.state == Zed.CHASE and not z.crawls and z.kind != Zed.CARL:
			var on := goal - Vector3(gap.x, 0, gap.z).limit_length(0.45)                     # it stands on a car: up after it
			if flat < 0.9 or not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(on + Vector3(0, 0.6, 0), on - Vector3(0, 0.5, 0), Build.WALLS | Build.THINGS)).is_empty():
				_enter(z, on, Nav.CLIMB)
				return false
		_go(z, gap if z.way.is_empty() else Vector3.ZERO, pace, dt)
		return false
	var here: Vector3 = z.way[z.step][0]
	var to := here - z.at
	var close := Vector2(to.x, to.z).length()
	if close < (0.45 if z.way[z.step][1].is_empty() else 0.6) and absf(to.y) < 1.6:
		var l: Dictionary = z.way[z.step][1]
		if not l.is_empty() and z.step + 1 < z.way.size():
			_enter(z, z.way[z.step + 1][0], l.kind)
			z.step += 2
			return false
		z.step += 1
		if z.step < z.way.size():
			to = z.way[z.step][0] - z.at
	_go(z, to, pace, dt)
	_bumps(z, to)
	return false


## Doors and boards between it and where it wants to go.
func _bumps(z: Zed, way: Vector3) -> void:
	if (_tick + z.id) % 4 != 0 or nav.barriers.is_empty():
		return
	var flat := Vector3(way.x, 0, way.z).normalized()
	var w := nav.blocked(z.at, z.at + flat * 0.95)
	if not w.is_empty():
		if z.kind >= Zed.CARL or z.kind == Zed.CART:
			world.break_barrier(w.id, flat)
			return
		z.wall = w
		z.state = Zed.BASH
		z.since = 0.0
		z.struck = false
		z.vel = Vector3.ZERO
		z.act(&"bash" if not z.crawls else &"crawl")


func _bash(z: Zed) -> void:
	if not nav.barriers.has(z.wall.get("id", -1)) or z.since > 6.0 and randf() < 0.02:
		_wake(z)
		return
	z.vel = Vector3.ZERO
	var mid: Vector3 = (z.wall.a + z.wall.b) * 0.5
	z.yaw = lerp_angle(z.yaw, atan2(z.at.x - mid.x, z.at.z - mid.z), 0.15)
	var u := fposmod(z.since, 0.7)
	if u < 0.35:
		z.struck = false
	elif not z.struck:
		z.struck = true
		world.hit_barrier(z.wall.id, 9.0 if z.kind == Zed.COMMON else 30.0, z.at)


## Into a climb, a jump over something or a drop.
func _enter(z: Zed, to: Vector3, kind: int) -> void:
	z.state = Zed.LINK
	z.since = 0.0
	var up := to.y - z.at.y
	z.link = {"from": z.at, "to": to, "kind": kind, "long": 0.55}
	match kind:
		Nav.CLIMB:
			z.link.long = clampf(0.5 + absf(up) * 0.3, 0.6, 2.4)
			z.act(&"climb")
		Nav.DROP:
			z.link.long = clampf(0.3 + sqrt(maxf(-up, 0.2) * 0.14), 0.4, 1.3)
			z.act(&"drop")
		Nav.VAULT:
			z.act(&"vault")
		_:
			z.link.long = z.at.distance_to(to) / (Zed.KINDS[z.kind].run * z.swift)
	if z.crawls:
		z.clip = &"crawl"
	z.link.long /= 1.0 + 0.3 * (z.swift - 1.0)


func _cross(z: Zed, dt: float) -> void:
	var l := z.link
	var u := clampf(z.since / l.long, 0.0, 1.0)
	var a: Vector3 = l.from
	var b: Vector3 = l.to
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	if flat.length_squared() > 0.01:
		z.yaw = lerp_angle(z.yaw, atan2(-flat.x, -flat.z), 1.0 - exp(-12.0 * dt))
	var p := a.lerp(b, u)
	match l.kind:
		Nav.CLIMB:                                          # up first, then over
			var up := smoothstep(0.0, 0.78, u)
			var over := smoothstep(0.66, 1.0, u)
			p = Vector3(lerpf(a.x, b.x, 0.25 * up + 0.75 * over), lerpf(a.y, b.y + 0.1 * sin(u * PI), up), lerpf(a.z, b.z, 0.25 * up + 0.75 * over))
		Nav.VAULT:
			p.y += sin(u * PI) * 0.75
		Nav.DROP:
			var out := smoothstep(0.0, 0.4, u)
			p = Vector3(lerpf(a.x, b.x, out), a.y + 0.25 * sin(minf(u * 3.0, 1.0) * PI) if u < 0.25 else lerpf(a.y, b.y, pow((u - 0.25) / 0.75, 2.0)), lerpf(a.z, b.z, out))
	z.vel = (p - z.at) / maxf(dt, 0.001)
	z.at = p
	if u >= 1.0:
		z.vel = flat.normalized() * 1.5
		z.at = b
		if z.asleep:
			z.state = Zed.IDLE
			z.clip = z.rest
		else:
			z.state = Zed.ACT if z.mem.has("link_back") else Zed.CHASE
			z.since = 0.0
			z.clip = _run_clip(z)


func _face(z: Zed, at: Vector3, quick: float, dt: float) -> void:
	var d := at - z.at
	if d.x * d.x + d.z * d.z > 0.01:
		z.yaw = lerp_angle(z.yaw, atan2(-d.x, -d.z), 1.0 - exp(-quick * dt))


## One step towards somewhere, past the others and along walls.
func _go(z: Zed, way: Vector3, pace: float, dt: float) -> void:
	var flat := Vector3(way.x, 0, way.z)
	var want := flat.normalized() * pace if flat.length_squared() > 0.0001 else Vector3.ZERO
	if z.hold > 0.0 and z.state in [Zed.CHASE, Zed.ATTACK]:             # a bullet has slowed it down
		z.hold -= dt
		want *= 0.45
	var c := Vector2i(floori(z.at.x / CELL), floori(z.at.z / CELL))
	var wide: float = Zed.KINDS[z.kind].wide
	var push := Vector3.ZERO
	for x in range(-1, 2):
		for y in range(-1, 2):
			for o: Zed in _grid.get(c + Vector2i(x, y), []):
				if o == z or absf(o.at.y - z.at.y) > 1.2:
					continue
				var by := Vector3(z.at.x - o.at.x, 0, z.at.z - o.at.z)
				var need: float = wide + Zed.KINDS[o.kind].wide + 0.06
				var d := by.length()
				if d < need:
					var k := (need - d) / need
					push += (by / d if d > 0.01 else Vector3(cos(z.id), 0, sin(z.id))) * k * (0.25 if z.kind != Zed.COMMON and o.kind == Zed.COMMON else 1.0)
	want += push * (4.0 + pace * 0.6)
	z.vel = z.vel.lerp(Vector3(want.x, 0, want.z), 1.0 - exp(-9.0 * dt))
	z.vel.y = 0.0
	_step(z, dt)
	if want.length_squared() > 0.3 and pace > 0.0 and z.state != Zed.ATTACK:
		var v := flat.normalized().lerp(z.vel.normalized(), 0.35)
		z.yaw = lerp_angle(z.yaw, atan2(-v.x, -v.z), 1.0 - exp(-9.0 * dt))


## What its speed makes of it: stops at walls, slides along them, stands on the ground.
func _step(z: Zed, dt: float) -> void:
	var space := get_world_3d().direct_space_state
	var wide: float = Zed.KINDS[z.kind].wide
	var v := Vector3(z.vel.x, 0, z.vel.z)
	var pace := v.length()
	if pace > 0.05:
		var q := PhysicsRayQueryParameters3D.create(z.at + Vector3(0, 0.55, 0), z.at + Vector3(0, 0.55, 0) + v / pace * (wide + pace * dt + 0.05), Build.WALLS | Build.THINGS)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			n.y = 0.0
			if n.length_squared() > 0.01:
				n = n.normalized()
				v -= n * minf(v.dot(n), 0.0)
				var inside := wide - ((z.at + Vector3(0, 0.55, 0)) - (hit.position as Vector3)).length()
				if inside > 0.0:
					z.at += n * minf(inside, 2.0 * dt)
				q.to = q.from + v.normalized() * (wide + 0.05)
				if v.length_squared() > 0.01 and not space.intersect_ray(q).is_empty():
					v = Vector3.ZERO
			z.vel = v
	var next := z.at + v * dt
	var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(next + Vector3(0, 0.75, 0), next - Vector3(0, 1.5, 0), Build.WALLS | Build.THINGS))
	if g.is_empty():
		if z.state in [Zed.STAGGER, Zed.FLOORED]:                # knocked off something
			fell(z, v)
			return
		var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(z.at + Vector3(0, 0.75, 0), z.at - Vector3(0, 1.5, 0), Build.WALLS | Build.THINGS))
		z.vel = Vector3.ZERO
		if under.is_empty():                                       # hangs in the air: down
			z.at.y -= 6.0 * dt
			if z.at.y < -20.0:
				recycle(z)
		else:
			z.next_way = minf(z.next_way, _clock + 0.2)
		return
	var y: float = g.position.y
	if y > z.at.y + 0.55:
		z.vel = Vector3.ZERO
		z.next_way = minf(z.next_way, _clock + 0.2)
		return
	next.y = lerpf(z.at.y, y, 1.0 - exp(-16.0 * dt)) if absf(y - z.at.y) < 0.7 else maxf(z.at.y - 9.0 * dt, y)
	z.at = next


## Over an edge.
func fell(z: Zed, v: Vector3) -> void:
	var from := z.at + v.normalized() * 0.6
	var g := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 30, 0), Build.WALLS | Build.THINGS))
	var deep: float = z.at.y - (g.position.y if not g.is_empty() else z.at.y - 30.0)
	if deep > 4.5 or z.kind == Zed.COMMON and deep > 3.0:
		kill(z, v.normalized(), 1.4, Zed.TORSO, z.last_by)
		return
	z.link = {"from": z.at, "to": g.position, "kind": Nav.DROP, "long": 0.3 + sqrt(maxf(deep, 0.1) * 0.14)}
	z.state = Zed.LINK
	z.since = 0.0
	z.act(&"drop")


func _on_the_floor(z: Zed, dt: float) -> void:
	z.vel = z.vel.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * dt))
	_step(z, dt)
	if z.clip not in [&"up_b", &"up_f"]:
		if z.since > z.hold:
			z.since = 0.0
			z.act(&"up_f" if z.clip == &"fall_f" else &"up_b")
	elif z.since > ZedClips.CLIPS[z.clip][0]:
		_wake(z)


func _burns(z: Zed, dt: float) -> void:
	z.burn -= dt
	z.hp -= 26.0 * dt if z.kind == Zed.COMMON else 34.0 * dt
	if z.kind == Zed.COMMON and z.state == Zed.CHASE:
		z.clip = _run_clip(z)
	if z.hp <= 0.0:
		kill(z, Vector3.ZERO, 0.5, Zed.TORSO, z.burn_by, &"fire")
	elif z.burn <= 0.0:
		Net.tell("fire", [z.id, false])


func ignite(z: Zed, secs: float, by: int) -> void:
	if z.burn <= 0.0:
		Net.tell("fire", [z.id, true])
	z.burn = maxf(z.burn, secs)
	z.burn_by = by
	if z.asleep:
		alert(z, by)

# --- Being hit (host) ---------------------------------------------------------------------------------------------------------------------------

## `push`: 0.3 a scratch, 1 staggers, 2 knocks over.
func wound(z: Zed, damage: float, part: int, way: Vector3, push: float, by: int, gun: StringName) -> void:
	if not z.alive():
		return
	z.last_by = by
	var small := z.kind == Zed.COMMON
	if part == Zed.ARMOR:
		damage *= 0.04
	elif part == Zed.HEAD:
		damage *= 3.0 if small else 1.8
	elif part in [Zed.ARM, Zed.LEG]:
		damage *= 0.75
	if not small:
		damage = Specials.struck(self, z, damage, part, way, push, by)
		if not z.alive():
			return
	z.hp -= damage
	if z.asleep:
		alert(z, by)
	world.director.dealt(by, damage, z)
	var sharp := gun in [&"machete", &"axe"]
	if z.hp <= 0.0:
		if small and (part == Zed.HEAD and damage > 70.0 or sharp and part == Zed.HEAD):
			Net.tell("lost", [z.id, Zed.LOST_HEAD])
		elif small and sharp and part == Zed.ARM:
			Net.tell("lost", [z.id, Zed.LOST_ARM_R])
		kill(z, way, push, part, by, gun)
		return
	if not small:
		return
	if part == Zed.LEG and z.hp < z.hp_full * 0.5 and not z.crawls and randf() < 0.55:
		Net.tell("lost", [z.id, Zed.LOST_LEG])
		z.crawls = true
		z.state = Zed.FLOORED
		z.since = 0.0
		z.hold = 0.5
		z.act(&"fall_f")
		z.clip = &"crawl"
		_wake(z)
		return
	if part == Zed.ARM and damage > 18.0 and randf() < 0.35:
		Net.tell("lost", [z.id, Zed.LOST_ARM_L if randf() < 0.5 else Zed.LOST_ARM_R])
	_reel(z, way, push, part)


func _reel(z: Zed, way: Vector3, push: float, part: int) -> void:
	if z.state == Zed.LINK:
		if push >= 1.0:
			fell(z, way)
		return
	if z.state == Zed.FLOORED and z.clip not in [&"up_b", &"up_f"] or z.crawls:
		return
	var flat := Vector3(way.x, 0, way.z).normalized()
	var force := push + randf_range(-0.15, 0.25)
	if force >= 1.75:
		floor_(z, flat, 1.0)
	elif force >= 0.85 or part == Zed.LEG and force > 0.45:
		z.state = Zed.STAGGER
		z.since = 0.0
		z.vel = flat * 2.6 * push
		var ahead := -Vector3(sin(z.yaw), 0, cos(z.yaw))
		var name := &"stag_leg" if part == Zed.LEG else &"stag_b" if part == Zed.HEAD or flat.dot(ahead) < -0.6 and randf() < 0.6 else &"stag_r" if randf() < 0.5 else &"stag_l"
		z.hold = ZedClips.CLIPS[name][0] * 0.9
		z.act(name)
	else:                                                         # breaks its stride
		z.hold = 0.22
		if z.state == Zed.CHASE:
			z.vel = z.vel * 0.55 + flat * 1.5 * clampf(push, 0.4, 1.0)


## Off its feet.
func floor_(z: Zed, flat: Vector3, hard: float) -> void:
	if not z.alive() or z.crawls or z.state == Zed.LINK:
		return
	if z.mem.has("has"):
		world.let_go(z.mem.has)
	z.asleep = false
	z.state = Zed.FLOORED
	z.since = 0.0
	z.hold = randf_range(1.2, 1.9)
	z.vel = flat * 4.6 * hard
	if flat.length_squared() > 0.1:
		z.yaw = atan2(flat.x, flat.z)
	z.act([&"fall_b", &"fall_s"][randi() % 2] if hard < 1.5 else &"thrown")


func kill(z: Zed, way: Vector3, hard: float, part: int, by: int, gun: StringName = &"") -> void:
	if not z.alive() or not all.has(z.id):
		return
	if z.mem.has("has"):
		world.let_go(z.mem.has)
	if z.kind != Zed.COMMON:
		Specials.end(self, z, by)
	Net.tell("dead", [z.id, way, hard, part, by, gun, z.at, z.yaw])
	world.director.died(z, by)


## Everywhere.
func died(id: int, way: Vector3, hard: float, part: int, at: Vector3, yaw: float) -> Zed:
	var z: Zed = all.get(id)
	_gone[id] = _clock if not Net.guest else Time.get_ticks_msec() * 0.001
	if z == null:
		return null
	all.erase(id)
	_seen.erase(id)
	if Net.guest:
		z.position = at
		z.rotation.y = yaw
	z.die(way, hard, part)
	fallen.append(z)
	return z


## Shoves everything in front. Returns how many.
func shove(from: Vector3, way: Vector3, far: float, wide: float, by: int, hard := 1.0) -> int:
	var n := 0
	for id: int in all.keys():
		var z: Zed = all[id]
		var d := z.at - from
		d.y = 0.0
		if absf(z.at.y - from.y) > 1.6 or d.length() > far + Zed.KINDS[z.kind].wide or d.length() > 0.5 and d.normalized().dot(way) < wide:
			continue
		n += 1
		var flat := (d.normalized() + way).normalized()
		if z.kind != Zed.COMMON:
			Specials.shoved(self, z, flat, by)
		elif z.crawls:
			z.vel = flat * 3.0
		else:
			z.hp -= 4.0
			z.last_by = by
			if z.asleep:
				alert(z, by)
			floor_(z, flat, 0.75 * hard)
			z.hold = randf_range(0.5, 1.0)
	return n


## Somebody has pulled a friend out of its hands.
func pulled_off(z: Zed, way: Vector3, by: int) -> void:
	Specials.shoved(self, z, way, by)
	if z.mem.has("has"):
		Specials.let_go(self, z)


func blast(at: Vector3, far: float, damage: float, by: int, gun: StringName = &"blast") -> void:
	for id: int in all.keys():
		var z: Zed = all.get(id)
		if z == null:
			continue
		var d := z.at + Vector3(0, 0.9, 0) - at
		if d.length() > far or not world.clear(at + Vector3(0, 0.4, 0), z.at + Vector3(0, 1.1, 0)):
			continue
		var k := 1.0 - 0.6 * d.length() / far
		var flat := Vector3(d.x, 0, d.z).normalized()
		wound(z, damage * k, Zed.TORSO, flat, 2.4 * k + 0.4, by, gun)
		if z.alive() and z.kind != Zed.COMMON:
			Specials.shoved(self, z, flat, by)

# --- Where a shot goes (everybody) ---------------------------------------------------------------------------------------------------------------

## What a line goes into, nearest first: [[distance, part, Zed], ...]
func probe(from: Vector3, way: Vector3, far: float, thick := 0.0) -> Array:
	var out := []
	for id: int in all:
		var z: Zed = all[id]
		var c := z.position - from
		var along := c.dot(way)
		if along < -2.0 or along > far + 2.0 or (c - way * along).length_squared() > 9.0:
			continue
		if z.kind == Zed.TOW and z.phase == 3:                       # the cable can be cut
			var v := world.person(Specials.caught(self, z))
			if v:
				var n := Geometry3D.get_closest_points_between_segments(from, from + way * far, z.joint(People.HAND_R), v.chest())
				if n[0].distance_to(n[1]) < 0.16 and n[1].distance_to(z.position) > 1.2:
					out.append([from.distance_to(n[0]), Zed.WEAK, z])
					continue
		var h := z.probe(from, way, far, thick)
		if not h.is_empty():
			out.append([h[0], h[1], z])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out

# --- Drawing, and sending ---------------------------------------------------------------------------------------------------------------------------

func frame(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	for id: int in all:
		var z: Zed = all[id]
		z.frame(delta, eye, cam == null or cam.is_position_in_frustum(z.position + Vector3(0, 1, 0)))
		if z.kind != Zed.COMMON:
			Specials.frame(self, z, delta)
	for i in range(fallen.size() - 1, -1, -1):
		var z := fallen[i]
		z.frame(delta, eye, true)
		if z.dead_for > 12.0 or fallen.size() > 30 and i < fallen.size() - 30 and z.dead_for > 2.0:
			fallen.remove_at(i)
			_store(z)
	if Net.guest:
		var now := Time.get_ticks_msec() * 0.001
		for id: int in all.keys():
			if now - _seen.get(id, now) > 0.8:
				_store(all[id])
				all.erase(id)
				_seen.erase(id)


func pack() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(all.size() * BYTES)
	var i := 0
	var names := ZedClips.CLIPS.keys()
	for id: int in all:
		var z: Zed = all[id]
		b.encode_u16(i, id)
		b.encode_u8(i + 2, z.kind * 20 + z.look % 20 if z.kind < 12 else 0)
		b.encode_s16(i + 3, int(z.at.x * 64.0))
		b.encode_s16(i + 5, int(z.at.y * 64.0))
		b.encode_s16(i + 7, int(z.at.z * 64.0))
		b.encode_u8(i + 9, int(fposmod(z.yaw, TAU) / TAU * 255.0))
		b.encode_u8(i + 10, _index(names, z.clip))
		b.encode_u8(i + 11, z.beat | z.phase << 3 | (128 if z.ablaze else 0))
		b.encode_u8(i + 12, z.gone)
		b.encode_s32(i + 13, z.mem.get("has", 0))
		i += BYTES
	return b


var _places := {}

func _index(names: Array, clip: StringName) -> int:
	if _places.is_empty():
		for i in names.size():
			_places[names[i]] = i
	return _places[clip]


## Guests: what the host says.
func take(b: PackedByteArray) -> void:
	var names := ZedClips.CLIPS.keys()
	var now := Time.get_ticks_msec() * 0.001
	for i in range(0, b.size() - BYTES + 1, BYTES):
		var id := b.decode_u16(i)
		if _gone.has(id):
			if now - _gone[id] < 15.0:
				continue
			_gone.erase(id)
		var kl := b.decode_u8(i + 2)
		var at := Vector3(b.decode_s16(i + 3), b.decode_s16(i + 5), b.decode_s16(i + 7)) / 64.0
		var yaw := b.decode_u8(i + 9) / 255.0 * TAU
		var z: Zed = all.get(id)
		if z == null or z.kind != kl / 20 or z.look % 20 != kl % 20:
			if z:
				_store(z)
			z = _take(id, kl / 20, kl % 20, at, yaw)
		_seen[id] = now
		z.vel = (at - z.to) / 0.07 if z.to.distance_squared_to(at) < 4.0 else Vector3.ZERO
		z.to = at
		z.to_yaw = yaw
		z.at = at
		z.clip = names[mini(b.decode_u8(i + 10), names.size() - 1)]
		var f := b.decode_u8(i + 11)
		z.beat = f & 7
		z.phase = f >> 3 & 15
		if (f & 128 > 0) != z.ablaze:
			z.blaze(f & 128 > 0)
		var gone := b.decode_u8(i + 12)
		for k: int in [Zed.LOST_HEAD, Zed.LOST_ARM_L, Zed.LOST_ARM_R, Zed.LOST_LEG]:
			if gone & k and not z.gone & k:
				z.lose(k)
		var has := b.decode_s32(i + 13)
		if has != 0:
			z.mem.has = has
		else:
			z.mem.erase("has")
