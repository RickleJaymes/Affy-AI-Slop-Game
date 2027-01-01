## All of the dead in a zone. The host moves them over the maze's squares, lets them see and hear, and brings new ones in out of
## sight. Everybody else gets where they are twelve times a second.
class_name Horde
extends Node3D

const ROWS_BEDS := 6
const MOST := [15, 16, 19, 20, 24]
const RESPAWN := Vector2(70.0, 120.0)
const EVERY := 1.0 / 12.0
const SIGHT := 15.0

var world: World
var plan: MazePlan
var all := {}                        ## id -> Dead
var _next_id := 1
var _send := 0.0
var _slots: Array[float] = []        ## seconds until each missing one is back
var _seen := {}                      ## id -> seconds shown through walls
var _rng := RandomNumberGenerator.new()
var dukes: Dead
var frozen := false                  ## tests
var _path_budget := 0
var _clock := 0.0


func setup(w: World) -> void:
	world = w
	plan = w.plan
	_rng.randomize()
	if not Net.guest:
		if world.local:
			world.local.settle(self)
		while up_count() < target_count():
			if spawn_somewhere(14.0) == null:
				break


func target_count() -> int:
	return int((MOST[plan.zone] + world.heat * 3) * (0.82 + 0.18 * Net.headcount()) * (world.director.crowd() if world.director else 1.0))


func pick_kind() -> int:
	var hard: float = plan.zone * 0.05 + world.heat * 0.05 + (0.1 if world.st.get("hour", false) else 0.0)
	var r := _rng.randf()
	if r < 0.07 + hard * 0.8:
		return 3
	if r < 0.17 + hard * 1.2 + (0.08 if plan.zone == 2 else 0.0) and (plan.zone > 0 or world.heat > 0):
		return 2
	if r < 0.42 + hard:
		return 1
	return 0


## Somewhere nobody is and nobody looks.
func spawn_somewhere(away: float, kind := -1) -> Dead:
	for i in 60:
		var c := _rng.randi() % (plan.size * plan.size)
		var room := plan.room_of(c)
		if room >= 0 and plan.rooms[room].kind in ["gate", "vault", "lantern"]:
			continue
		var at := plan.middle(c) + Vector3(_rng.randf_range(-1.3, 1.3), 0, _rng.randf_range(-1.3, 1.3))
		if plan.tiles.is_point_solid(plan.tile(at)) or at.distance_to(plan.gate) < 13.0 or plan.safe.has(plan.tile(at)) or room >= 0 and plan.rooms[room].kind == "secret":
			continue
		var fine := true
		for p: Dictionary in world.people():
			var d := at.distance_to(p.at)
			if d < away or d < 45.0 and plan.clear(p.at, at, true):
				fine = false
		if fine:
			return spawn(at, pick_kind() if kind < 0 else kind)
	return null


func spawn(at: Vector3, kind: int) -> Dead:
	var d := _make(_next_id, kind, 20 + _rng.randi() % 10 if kind == 2 and plan.zone == 2 else _rng.randi() % 20, at)     # dressed like a mannequin
	_next_id = _next_id % 60000 + 1
	d.home = plan.cell_at(at)
	d.hp *= 1.0 + plan.zone * 0.12 + world.heat * 0.1 if kind != 4 else 1.0
	d.rotation.y = _rng.randf() * TAU
	d.next_think = _rng.randf()
	if kind == 2:
		d.state = Dead.STILL
	if kind == 4:
		dukes = d
	return d


func _make(id: int, kind: int, look: int, at: Vector3) -> Dead:
	var d := Dead.new()
	add_child(d)
	d.setup(id, kind, look, at)
	all[id] = d
	return d


func up_count() -> int:
	var n := 0
	for d: Dead in all.values():
		n += int(d.state != Dead.DOWN and d.kind != 4)
	return n

# --- Every frame ----------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var eye := world.eye()
	for id: int in all.keys():
		var d: Dead = all[id]
		var near := d.position.distance_to(eye)
		var seen := near < 7.0 or near < 60.0 and (int(Engine.get_process_frames() + id) % 9 != 0 and d.visible or plan.clear(eye, d.position, true))
		var through := _seen.has(id)
		d.visible = seen or through or near < 45.0
		d.show_frame(delta, eye, seen)
		if d.state == Dead.DOWN and d.since > 9.5:
			all.erase(id)
			d.queue_free()
	for id: int in _seen.keys():
		_seen[id] -= delta
		if _seen[id] <= 0.0:
			_seen.erase(id)


func _physics_process(delta: float) -> void:
	if Net.guest or frozen:
		return
	_path_budget = 5
	_clock += delta
	var folk := world.people()
	for d: Dead in all.values():
		if d.state != Dead.DOWN:
			_live(d, delta, folk)
	_keep_apart()
	_refill(delta)
	_send -= delta
	if _send <= 0.0 and Net.active:
		_send = EVERY
		Net.push_horde(pack())


func _refill(delta: float) -> void:
	if world.director and world.director.resting():         # nobody new while they catch their breath
		return
	var want := target_count()
	var missing := want - up_count() - _slots.size()
	for i in missing:
		_slots.append(_rng.randf_range(RESPAWN.x, RESPAWN.y) * (0.6 if world.st.get("hour", false) else 1.0))
	for i in range(_slots.size() - 1, -1, -1):
		_slots[i] -= delta
		if _slots[i] <= 0.0:
			_slots.remove_at(i)
			spawn_somewhere(22.0)

# --- What one of them does -----------------------------------------------------------------------------------------------------------------

func _go(d: Dead, s: int) -> void:
	d.mad = false
	if d.state != s:
		d.set_state(s)


func _live(d: Dead, delta: float, folk: Array) -> void:
	var stats: Array = Dead.STATS[d.kind]
	d.next_think -= delta
	if d.doomed:
		return
	match d.state:
		Dead.SLEEP:
			if d.next_think <= 0.0:
				d.next_think = 0.25
				_sleeps(d, folk)
			return
		Dead.RISE:
			if d.since > Dead.RISING:
				_go(d, Dead.CHASE if d.prey > 0 else Dead.IDLE)
				d.lost = 0.0
			return
		Dead.WINDUP:
			var p := _person(folk, d.prey)
			if not p.is_empty():
				_face(d, p.at, delta * (7.0 if d.since < d.windup() * 0.5 else 2.0))
			var close: bool = not p.is_empty() and d.position.distance_to(p.at) < 0.95      # up to somebody, not into them
			if d.since > d.windup() * 0.35 and d.since < d.windup() and not close:
				_push(d, -d.basis.z * stats[3] * delta)
			if d.since > d.windup():
				d.pause = 0.9
				if d.chain > 0 and not p.is_empty() and d.position.distance_to(p.at) < 3.2:       # and again, before one has caught one's breath
					d.chain -= 1
					d.pause = 0.24
				else:
					d.chain = 0
				_go(d, Dead.RECOVER)
			return
		Dead.GRAB:
			var p := _person(folk, d.prey)
			if not p.is_empty():
				_face(d, p.at, delta * 5.0)
				if d.since > Dead.GRAB_TIME * 0.45 and d.position.distance_to(p.at) > 0.85:
					_push(d, -d.basis.z * 2.3 * delta)
			if d.since > Dead.GRAB_TIME + 0.25:                       # got nobody, and stands there with its arms out
				d.pause = 1.3
				_go(d, Dead.RECOVER)
			return
		Dead.GRIP:
			var p := _person(folk, d.prey)
			if p.is_empty() or p.state != Player.UP or d.since > 7.0 or d.position.distance_to(p.at) > 2.2:
				d.pause = 1.0
				_go(d, Dead.RECOVER)
			else:
				_face(d, p.at, delta * 9.0)
			return
		Dead.CHARGE:
			_charge(d, delta, folk)
			return
		Dead.FLOOR:
			if d.since > Dead.FLOORED:
				_go(d, Dead.RISE)
			return
		Dead.RECOVER, Dead.STAGGER:
			if d.state == Dead.STAGGER and d.since < 0.25:
				_push(d, d.goal * delta)
			if d.since > (d.hold if d.state == Dead.STAGGER else d.pause * (0.7 if d.kind == 3 else 1.0)):
				_go(d, Dead.WINDUP if d.state == Dead.RECOVER and d.pause < 0.3 else Dead.CHASE)
			return
	if d.next_think <= 0.0:
		d.next_think = _rng.randf_range(0.18, 0.3)
		_sense(d, folk)
	match d.state:
		Dead.IDLE:
			if d.since > 5.0 + d.id % 7 and not (d.since < 25.0 and _stalked(d, folk)):
				_stroll(d)
		Dead.WANDER:
			if not _walk(d, stats[1], delta) or d.since > 60.0:
				_go(d, Dead.IDLE)
		Dead.LOOK:
			# It walks there once, then stands and stares at the place. Being nudged by the others doesn't start it off again.
			if d.stood < 0.0:
				if not _walk(d, stats[1] * 1.5, delta) or d.since > 25.0:
					d.stood = 0.0
			else:
				d.stood += delta
				if d.stood < 2.0:
					_turn_slowly(d, d.heard, 1.6 * delta)
				if d.stood > 9.0 + d.id % 5 and not (d.stood < 25.0 and _stalked(d, folk)):
					_go_home(d)
		Dead.FEED:                                             # back turned, mouth full
			pass
		Dead.STILL:
			_pretend(d, delta, folk)
		Dead.CHASE:
			_chase(d, delta, folk)


func _person(folk: Array, id: int) -> Dictionary:
	for p: Dictionary in folk:
		if p.id == id:
			return p
	return {}


## Somebody creeps up close behind it. It stays as it is then: whoever got this far has earned it.
func _stalked(d: Dead, folk: Array) -> bool:
	for p: Dictionary in folk:
		var to: Vector3 = p.at - d.position
		if p.low and to.length() < 4.5 and (-d.basis.z).dot(to.normalized()) < 0.2:
			return true
	return false


## Lies there until somebody treads next to it, makes a real noise, or holds a light in its face. Sneaking past is safe.
func _sleeps(d: Dead, folk: Array) -> void:
	for p: Dictionary in folk:
		if p.hidden or p.state != Player.UP:
			continue
		var to: Vector3 = d.position - p.at
		var dist := to.length()
		if not p.low and dist < 2.3 and plan.clear(p.at, d.position, true):
			rise(d, p.id)
			return
		if p.torch and dist < 7.5 and (p.look as Vector3).dot(to.normalized()) > 0.96 and plan.sight(p.at, d.position):
			d.lit += 0.25
			if d.lit > 1.6:
				rise(d, p.id)
				return
	d.lit = maxf(d.lit - 0.08, 0.0)


func rise(d: Dead, by := 0) -> void:
	if d.state != Dead.SLEEP:
		return
	d.prey = by
	d.aware = 1.0 if by > 0 else 0.0
	if by > 0:
		world.count("woken")
	_go(d, Dead.RISE)


## Eyes. They only see what is in front of them, however close; what is behind them they have to hear.
## Don't-Knows have both eyes and ears and use neither.
func _sense(d: Dead, folk: Array) -> void:
	var best := {}
	var best_d := 1e9
	var sees := false
	for p: Dictionary in folk:
		if p.hidden or p.safe:
			continue
		var dist := d.position.distance_to(p.at)
		if d.kind == 1 and not d.turned:
			if dist < 0.8 and not p.low:                                  # walked into: now it knows
				wake(d, p.id)
			continue
		var reach: float = SIGHT * p.seen * (1.25 if d.state == Dead.CHASE else 1.0) * (1.25 if d.kind in [3, 4] else 1.0) * (1.3 if p.torch and world.dark() else 1.0) * (0.45 if d.state == Dead.FEED else 1.0)
		if dist > reach:
			continue
		var ahead := (-d.basis.z).dot((p.at - d.position).normalized())
		if d.state != Dead.CHASE and ahead < (0.4 if p.low else 0.2):
			continue
		if not plan.sight(d.position, p.at):
			continue
		sees = true
		if dist < best_d:
			best_d = dist
			best = p
	if d.kind == 2 and d.state == Dead.STILL:
		return
	if sees:
		var gain := lerpf(0.55, 0.12, clampf(best_d / SIGHT, 0.0, 1.0)) * float(best.seen)
		d.aware += gain if best_d > 3.0 else 0.5 if best.low else 1.0
		d.lost = 0.0
		if d.aware >= 1.0 or d.state == Dead.CHASE:
			if d.state != Dead.CHASE:
				call_out(d, 13.0)
			d.prey = best.id
			_go(d, Dead.CHASE)
		elif d.aware > 0.35 and d.state in [Dead.IDLE, Dead.WANDER, Dead.FEED]:
			_listen(d, best.at, 10.0)
	else:
		d.aware = maxf(d.aware - 0.05, 0.0)


## One that found somebody brings the ones close by along.
func call_out(d: Dead, reach: float) -> void:
	for o: Dead in all.values():
		if o != d and o.is_up() and o.kind in [0, 3] and o.state in [Dead.IDLE, Dead.WANDER] and o.position.distance_to(d.position) < reach and plan.clear(o.position, d.position, true):
			_listen(o, d.position, 7.0)


func wake(d: Dead, by: int) -> void:
	if d.kind == 1 and not d.turned:
		d.turned = true
		Sound.at("wail", d.position + Vector3(0, 1.6, 0), 0.0, 8.0)
		noise(d.position, 14.0, by)
	d.aware = 1.0
	if d.state == Dead.SLEEP:
		rise(d, by)
		return
	if by > 0:
		d.prey = by
		if d.state not in [Dead.WINDUP, Dead.STAGGER, Dead.GRAB, Dead.GRIP, Dead.CHARGE, Dead.FLOOR]:
			_go(d, Dead.CHASE)
	d.lost = 0.0


## Something was heard at `at`; walls swallow half of it.
func noise(at: Vector3, reach: float, by := 0) -> void:
	if Net.guest:
		return
	for d: Dead in all.values():
		if not d.is_up() or d.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER, Dead.STAGGER, Dead.STILL, Dead.GRAB, Dead.GRIP, Dead.CHARGE, Dead.FLOOR]:
			continue
		if d.kind == 1 and not d.turned and reach < 30.0:
			continue
		var dist := d.position.distance_to(at)
		if d.state in [Dead.SLEEP, Dead.RISE]:                     # it takes a sprint, a bottle or worse
			if d.state == Dead.SLEEP and reach > 8.0 and dist < reach * 0.45 and plan.clear(d.position, at, true):
				rise(d, by)
			continue
		if d.state == Dead.FEED and dist > reach * 0.6:
			continue
		if d.state == Dead.LOOK and reach < d.loud * 0.5 and dist > 3.0:      # busy with something louder
			continue
		if dist > reach or dist > reach * 0.55 and not d.penned and not plan.clear(d.position, at, true):
			continue
		d.aware = maxf(d.aware, 0.3)
		_listen(d, at, reach)


## Goes to see what that was. Each has its own spot around the place, so they don't fight over one.
func _listen(d: Dead, at: Vector3, loud: float) -> void:
	d.heard = at
	d.loud = loud
	d.stood = -1.0
	d.goal = at
	if loud > 15.0 and d.position.distance_to(at) > 2.0:
		var spot := at + Vector3(1.3, 0, 0).rotated(Vector3.UP, d.id * 2.4)
		if not _solid(spot) and plan.clear(at, spot, true):
			d.goal = spot
	d.way.clear()
	if d.state == Dead.LOOK:
		d.since = 0.0
	else:
		_go(d, Dead.LOOK)


## The ones after somebody who isn't right in front of them let themselves be called away.
func lure(at: Vector3, reach: float) -> void:
	if Net.guest:
		return
	for d: Dead in all.values():
		if d.state == Dead.CHASE and d.kind != 4 and d.position.distance_to(at) < reach:
			var p := _person(world.people(), d.prey)
			if p.is_empty() or d.position.distance_to(p.at) > 4.5:
				d.aware = 0.3
				_listen(d, at, reach)


## Told to go home: they stand there and don't know where that is.
func hush(at: Vector3, reach: float, secs: float) -> void:
	for d: Dead in all.values():
		if d.is_up() and d.kind != 4 and d.state not in [Dead.SLEEP, Dead.RISE] and (d.kind != 1 or d.turned) and d.position.distance_to(at) < reach:
			d.goal = Vector3.ZERO
			d.set_state(Dead.IDLE)
			_go(d, Dead.STAGGER)
			d.hold = secs
	for d: Dead in all.values():                            # the ones further off come to see
		if d.is_up() and d.state in [Dead.IDLE, Dead.WANDER] and d.kind != 1 and d.position.distance_to(at) < reach + 14.0:
			_listen(d, at, 16.0)


## Everything with ears on the way to one place: alarms, Showtime, the hour being taken.
func rally(at: Vector3, reach: float, prey := 0) -> void:
	for d: Dead in all.values():
		if d.is_up() and d.position.distance_to(at) < reach and d.state not in [Dead.WINDUP, Dead.STAGGER, Dead.RECOVER, Dead.SLEEP, Dead.RISE, Dead.GRAB, Dead.GRIP, Dead.CHARGE, Dead.FLOOR]:
			if prey > 0:
				wake(d, prey)
			elif d.kind != 1 or d.turned:
				d.aware = 0.6
				if d.state != Dead.CHASE:
					_listen(d, at, reach)


func _stroll(d: Dead) -> void:
	if d.penned:
		return
	var c := plan.cell_at(d.position)
	var near: Array[int] = []
	for n in plan.neighbours(c):
		if plan.open[plan.edge(c, n)] and not plan.safe.has(plan.tile(plan.middle(n))):
			near.append(n)
	if near.is_empty():
		d.since = 0.0
		return
	var onward := near.filter(func(n: int) -> bool: return (-d.basis.z).dot((plan.middle(n) - d.position).normalized()) > -0.3)
	if onward.is_empty() and d.since < 20.0:                # a dead end: it stares at the wall for a good while before it comes back
		return
	if not onward.is_empty():
		near.assign(onward)
	var to := near[_rng.randi() % near.size()]
	if d.kind == 4:                                         # he walks his rounds towards company
		var folk := world.people()
		if not folk.is_empty():
			var way := plan.path(c, plan.cell_at(folk[_rng.randi() % folk.size()].at))
			if way.size() > 2:
				to = way[mini(3, way.size() - 1)]
	d.goal = plan.middle(to) + Vector3(_rng.randf_range(-1.2, 1.2), 0, _rng.randf_range(-1.2, 1.2))
	d.way.clear()
	_go(d, Dead.WANDER)


## Pretenders stand like people. They only move when nobody looks.
func _pretend(d: Dead, delta: float, folk: Array) -> void:
	if d.penned:
		return
	var near := {}
	var best := 24.0
	for p: Dictionary in folk:
		if p.hidden or p.safe:
			continue
		var to: Vector3 = d.position - p.at
		var dist := to.length()
		if dist < 30.0 and (p.look as Vector3).dot(to.normalized()) > 0.45 and plan.clear(p.at, d.position, true):
			if dist < 1.9:
				break
			return
		if dist < best:
			best = dist
			near = p
	if near.is_empty():
		if d.position.distance_to(plan.middle(d.home)) > 2.0:
			pass
		return
	d.prey = near.id
	if best < 1.7:
		_go(d, Dead.WINDUP)
		return
	if best > 14.0 and not plan.clear(d.position, near.at, true):
		return
	d.goal = near.at
	_walk(d, Dead.STATS[2][2], delta, true)


## Nobody left to go after: back to where it belongs, so no place fills up with them.
func _go_home(d: Dead) -> void:
	d.aware = 0.0
	if d.kind == 2:
		_go(d, Dead.STILL)
		return
	if d.penned:
		_go(d, Dead.SLEEP if d.bed else Dead.IDLE)
		return
	d.goal = plan.middle(d.home)
	d.way.clear()
	_go(d, Dead.WANDER)


## Whoever killed somebody doesn't stay to do it again: they leave while nobody is there to see it, and turn up elsewhere later.
func drift_off(at: Vector3) -> void:
	for p: Dictionary in world.people():
		if p.state != Player.DEAD and (p.at as Vector3).distance_to(at) < 32.0:
			return
	for d: Dead in all.values():
		if d.is_up() and d.kind != 4 and d.position.distance_to(at) < 15.0:
			all.erase(d.id)
			d.queue_free()


func _chase(d: Dead, delta: float, folk: Array) -> void:
	var p := _person(folk, d.prey)
	if p.is_empty() or p.hidden:
		_go_home(d)
		return
	if p.safe:                                               # behind a door. It goes and stands at the door.
		d.aware = 0.3
		_listen(d, world.local.site.door_at, 6.0)
		return
	if d.penned:                                             # through the fence, as far as the arms go
		_face(d, p.at, delta * 4.0)
		if d.position.distance_to(p.at) > 9.0 or d.lost > 5.0:
			_go(d, Dead.SLEEP if d.bed else Dead.IDLE)
		return
	d.lost += delta
	if d.lost > (7.0 if d.kind != 4 else 14.0):              # hasn't seen anybody for a while: the last place it knew
		d.aware = 0.3
		_listen(d, p.at, 6.0)
		return
	var dist := d.position.distance_to(p.at)
	if dist < 1.75 and plan.clear(d.position, p.at, true):
		_attack(d)
		return
	if d.kind == 3 and dist > 3.2 and dist < 8.0 and _clock > d.next_charge and plan.clear(d.position, p.at, true) and _free_line(d.position, p.at):
		d.next_charge = _clock + 8.0
		_go(d, Dead.CHARGE)
		return
	# Not every one walks up into the blow: now and then one throws itself at somebody from further off.
	if dist < 2.5 and _clock > d.next_lunge and plan.clear(d.position, p.at, true):
		var first := d.next_lunge == 0.0
		d.next_lunge = _clock + _rng.randf_range(1.6, 3.6)
		if not first or _rng.randf() < 0.5:
			_attack(d)
			return
	d.goal = _place_for(d, p, dist)
	var pace: float = Dead.STATS[d.kind][2] * (1.0 + minf(world.heat * 0.04, 0.2))
	if not _walk(d, pace, delta, true) and dist < 2.7 and d.since > 1.0 and plan.clear(d.position, p.at, true):
		_go(d, Dead.WINDUP)                                # something low stands between: it reaches over


## Close enough. What it does depends on what it is. Never more than two at once on the same person; the others crowd.
func _attack(d: Dead) -> void:
	var busy := 0
	var held := false
	for o: Dead in all.values():
		if o.prey == d.prey and o.state in [Dead.WINDUP, Dead.GRAB, Dead.GRIP, Dead.CHARGE]:
			busy += 1
			held = held or o.state in [Dead.GRAB, Dead.GRIP]
	if busy >= 2:
		return
	if d.kind in [0, 1, 4] and not held and _clock > d.next_grab and _rng.randf() < [0.34, 0.5, 0.0, 0.0, 0.25][d.kind]:
		d.next_grab = _clock + 6.0
		_go(d, Dead.GRAB)
		return
	d.chain = int(_rng.randf() < [0.35, 0.3, 0.45, 0.6, 0.5][d.kind])
	_go(d, Dead.WINDUP)


## The closest one comes straight on. The others go round: left, right, and behind.
func _place_for(d: Dead, p: Dictionary, dist: float) -> Vector3:
	if dist > 6.5 or d.kind == 4:
		return p.at
	var rank := 0
	for o: Dead in all.values():
		if o != d and o.prey == d.prey and o.is_up() and o.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER, Dead.STAGGER, Dead.GRAB, Dead.GRIP]:
			var l := o.position.distance_to(p.at)
			rank += int(l < dist - 0.05 or absf(l - dist) <= 0.05 and o.id < d.id)
	if rank == 0:
		return p.at
	var turn: float = [0.0, 1.9, -1.9, PI][mini(rank, 3)]
	var spot: Vector3 = p.at + (p.look as Vector3).rotated(Vector3.UP, turn) * 1.5
	# There already, or no way round: in it goes.
	if d.position.distance_to(spot) < 0.9 or _solid(spot) or not plan.clear(p.at, spot) or not plan.clear(d.position, spot):
		return p.at
	return spot


## Nobody of its own kind stands in the way of a charge.
func _free_line(from: Vector3, to: Vector3) -> bool:
	var way := (to - from).normalized()
	for o: Dead in all.values():
		var at := o.position - from
		var along := at.dot(way)
		if o.is_up() and along > 0.5 and along < from.distance_to(to) and (at - way * along).length() < 0.8:
			return false
	return true


## Roars, turning to whoever it wants, then runs straight on. Into a wall it knocks itself silly.
func _charge(d: Dead, delta: float, folk: Array) -> void:
	if d.since < Dead.ROAR:
		var p := _person(folk, d.prey)
		if not p.is_empty() and d.since < Dead.ROAR - 0.12:
			_face(d, p.at, delta * 8.0)
		return
	if d.since > Dead.ROAR + Dead.RUSH:
		d.pause = 1.5
		_go(d, Dead.RECOVER)
		return
	var step := -d.basis.z * 7.6 * delta
	if _solid(d.position + step * 2.0) or not plan.clear(d.position, d.position + step * 2.0):
		d.goal = -step / delta * 0.25
		_go(d, Dead.STAGGER)
		d.hold = 2.6
		Net.tell("thud", [d.position])
		return
	_push(d, step)


## Somebody's own computer says that it has them. The host decides whether that can be.
func caught(id: int, by: int) -> void:
	var d: Dead = all.get(id)
	if d == null:
		return
	if d.state == Dead.GRAB or d.state == Dead.RECOVER and d.since < 0.6:
		d.prey = by
		_go(d, Dead.GRIP)
	Net.tell("gripped", [id, d.prey if d.state == Dead.GRIP else 0])       # two can't be held by the same one


## They tore themselves loose: it stumbles back.
func broke(id: int, by: int) -> void:
	var d: Dead = all.get(id)
	if d and d.state in [Dead.GRIP, Dead.GRAB, Dead.RECOVER] and d.prey == by:
		d.goal = d.basis.z * 4.0
		_go(d, Dead.STAGGER)
		d.hold = 1.5


## The last of one that lies there and would get up again.
func finish(id: int, by: int) -> bool:
	var d: Dead = all.get(id)
	if d == null or not (d.state == Dead.FLOOR or d.state == Dead.RISE and d.rose):
		return false
	Net.tell("struck", [id, -d.basis.z, "heavy", true, by])
	return true


## The closest one on the floor within reach.
func on_floor(at: Vector3, way: Vector3) -> Dead:
	var best: Dead
	var near := 2.0
	for d: Dead in all.values():
		var to := (d.position - at) * Vector3(1, 0, 1)
		if d.state == Dead.FLOOR and to.length() < near and (to.length() < 0.8 or way.dot(to.normalized()) > 0.1):
			near = to.length()
			best = d
	return best


## Along the squares to `goal`. False when there.
func _walk(d: Dead, pace: float, delta: float, follow := false) -> bool:
	var to := d.goal
	var flat := Vector2(to.x - d.position.x, to.z - d.position.z)
	if flat.length() < 0.6:
		return false
	var straight := flat.length() < 9.0 and plan.clear(d.position, to)
	if not straight:
		if d.way.is_empty() or follow and d.slot_time <= 0.0:
			if _path_budget > 0:
				_path_budget -= 1
				d.slot_time = 0.7
				d.way = plan.walk(d.position, to, true)
				if d.way.size() > 1:
					d.way.remove_at(0)
		d.slot_time -= delta
		while not d.way.is_empty() and Vector2(d.position.x, d.position.z).distance_to(d.way[0]) < 0.55:
			d.way.remove_at(0)
		if d.way.is_empty():
			return false
		to = Vector3(d.way[0].x, 0, d.way[0].y)
	else:
		d.way.clear()
	if d.state in [Dead.WANDER, Dead.LOOK]:                  # nothing on its mind: it comes round slowly, and only then gets going
		var off := _turn_slowly(d, to, (1.3 if d.state == Dead.WANDER else 2.0) * delta)
		pace *= clampf(cos(off), 0.1, 1.0)
	else:
		_face(d, to, delta * 5.0)
	d.speed = lerpf(d.speed, pace, 1.0 - exp(-5.0 * delta))
	var step := (to - d.position) * Vector3(1, 0, 1)
	_push(d, step.normalized() * minf(d.speed * delta, step.length()))
	return true


func _face(d: Dead, at: Vector3, share: float) -> void:
	var w := at - d.position
	if Vector2(w.x, w.z).length() > 0.05:
		d.rotation.y = lerp_angle(d.rotation.y, atan2(-w.x, -w.z), clampf(share, 0.0, 1.0))


## Turns by no more than `most`; how far it still has to go.
func _turn_slowly(d: Dead, at: Vector3, most: float) -> float:
	var w := at - d.position
	if Vector2(w.x, w.z).length() < 0.05:
		return 0.0
	var want := atan2(-w.x, -w.z)
	d.rotation.y = rotate_toward(d.rotation.y, want, most)
	return absf(angle_difference(d.rotation.y, want))


## Moves it, along walls if need be, never into them.
func _push(d: Dead, by: Vector3) -> void:
	by.y = 0.0
	if _solid(d.position):
		d.position = _out_of(d.position, by)
		return
	for q: Vector3 in [d.position + by, d.position + Vector3(by.x, 0, 0), d.position + Vector3(0, 0, by.z)]:
		if not _solid(q):
			d.position = q
			return


func _solid(p: Vector3) -> bool:
	return plan.tiles.is_point_solid(plan.tile(p)) or plan.safe.has(plan.tile(p))


## A wall came up where it stood.
func _out_of(p: Vector3, by: Vector3) -> Vector3:
	var t := plan.free_near(p)
	return p.move_toward(Vector3(t.x + 0.5, p.y, t.y + 0.5), maxf(by.length(), 0.08))


func _keep_apart() -> void:
	var list := all.values()
	for i in list.size():
		var a: Dead = list[i]
		if not a.is_up():
			continue
		for k in range(i + 1, list.size()):
			var b: Dead = list[k]
			if not b.is_up() or a.penned or b.penned or a.state == Dead.SLEEP or b.state == Dead.SLEEP:
				continue
			var d := b.position - a.position
			if absf(d.x) < 0.75 and absf(d.z) < 0.75:
				var l := maxf(Vector2(d.x, d.z).length(), 0.01)
				if l < 0.75:
					var by := Vector3(d.x, 0, d.z) / l * (0.75 - l) * 0.25
					_push(a, -by)
					_push(b, by)

# --- Being hit (host) ------------------------------------------------------------------------------------------------------------------------

func hurt(id: int, damage: float, way: Vector3, how: String, by: int) -> void:
	var d: Dead = all.get(id)
	if d == null or not d.is_up():
		return
	if d.kind == 4:
		damage = 0.0
	# A Pretender remembers how to fight: arms up. Hit it hard, shove it, shoot it, or get behind it.
	if how == "light" and d.guards() and way.dot(-d.basis.z) < -0.25:
		d.hp = maxf(d.hp - damage * 0.15, 1.0)
		Net.tell("struck", [id, way, "block", false, by])
		wake(d, by)
		if d.state == Dead.CHASE:                                       # and comes straight back at one
			d.chain = 0
			_go(d, Dead.WINDUP)
			d.mad = true
		return
	d.hp -= damage
	var hard := how in ["heavy", "shot", "shove"]
	var dies := d.hp <= 0.0 or how == "quiet" and d.kind != 4
	# Light blows only put it on the floor, once. Whoever doesn't finish it there meets it again.
	if dies and how in ["light", "shove"] and not d.rose and d.kind != 2:
		d.rose = true
		d.hp = Dead.STATS[d.kind][0] * 0.4
		d.prey = by
		Net.tell("struck", [id, way, how, false, by])
		_go(d, Dead.FLOOR)
		Net.tell("floored", [by])
		return
	Net.tell("struck", [id, way, how, dies, by])
	if dies:
		return
	wake(d, by)
	# Every blow counts the same way every time: a light one stops it for a moment, a heavy one for longer, a shove leaves it reeling.
	# Only the warm ones walk through light blows. A reeling one that is hit goes on reeling.
	# Once one is lunging a light blow comes too late: shove it, hit it hard or get out of the way.
	if how == "light" and (d.state == Dead.WINDUP and (d.mad or d.since > d.windup() * 0.35) or d.state == Dead.CHARGE):
		return
	# Two light blows in a row stop it. The third one doesn't, and it swings back.
	if how == "light":
		d.grit = d.grit + 1 if _clock - d.last_hit < 1.7 else 1
		d.last_hit = _clock
		if d.grit >= 3 and d.kind != 4 and not d.penned and d.state not in [Dead.SLEEP, Dead.RISE, Dead.GRIP]:
			d.grit = 0
			d.prey = by
			d.chain = 0
			d.set_state(Dead.IDLE)
			_go(d, Dead.WINDUP)
			d.mad = true
			Net.tell("angry", [by])
			return
	elif how != "quiet":
		d.grit = 0
	if hard and (d.kind != 4 or how == "shot") or how == "light" and d.kind not in [3, 4]:
		var left := d.hold - d.since if d.state == Dead.STAGGER else 0.0
		var long: float = {"light": 0.45, "heavy": 1.2, "shot": 1.0, "shove": 2.4}[how]
		if how == "shove":
			if _clock - d.shoved < 5.0:                              # not over and over again
				long = 1.1
			else:
				d.shoved = _clock
			long *= 0.7 if d.kind == 3 else 1.0
		d.goal = way * (5.5 if how == "shove" else 2.5)
		if d.state not in [Dead.SLEEP, Dead.RISE]:
			d.set_state(Dead.IDLE)
		_go(d, Dead.STAGGER)
		d.hold = maxf(long, left)


## Everybody: the blow is seen, and the fall.
func struck(id: int, way: Vector3, how: String, dies: bool, mine := false) -> void:
	var d: Dead = all.get(id)
	if d == null:
		return
	if how == "block":
		Sound.at("structure_hit_metal", d.position + Vector3(0, 1.3, 0), -3.0, 5.0, 0.7)
		d.body.jolt = 0.35
		if mine:
			world.tip("block", "This one blocks. Use a heavy hit or a shove.")
	elif mine and how in ["light", "heavy"]:                  # seen already, the moment it landed
		pass
	elif how != "shove":
		d.hit(way, how != "light")
	else:
		Sound.at("impact_world", d.position + Vector3(0, 1.2, 0), -4.0, 5.0)
	if dies:
		d.set_state(Dead.DOWN)

# --- For the players ----------------------------------------------------------------------------------------------------------------------------

## The ones a blow reaches, closest first.
func in_front(at: Vector3, way: Vector3, reach: float, wide: float) -> Array[Dead]:
	var out: Array[Dead] = []
	for d: Dead in all.values():
		var to := d.position - at
		to.y = 0.0
		var l := to.length()
		if d.is_up() and l < reach + (0.25 if d.kind == 4 else 0.0) and (l < 0.6 or way.dot(to / l) > wide) and plan.clear(at, d.position, true):
			out.append(d)
	out.sort_custom(func(a: Dead, b: Dead) -> bool: return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	return out


## The first one a bullet meets: [Dead, where, head?]
func shot(from: Vector3, way: Vector3, reach: float) -> Array:
	var best := reach
	var out := []
	for d: Dead in all.values():
		if not d.is_up():
			continue
		var k := 1.22 if d.kind == 4 else 1.0
		var head := d.body.head_at()
		var t := _ball(from, way, head, 0.17 * k)
		if t > 0.0 and t < best:
			best = t
			out = [d, from + way * t, true]
		for y: float in [0.45, 0.85, 1.25]:
			t = _ball(from, way, d.position + Vector3(0, y * k, 0), 0.27 * k)
			if t > 0.0 and t < best:
				best = t
				out = [d, from + way * t, false]
	return out


static func _ball(from: Vector3, way: Vector3, c: Vector3, r: float) -> float:
	var to := c - from
	var along := to.dot(way)
	var off := to.length_squared() - along * along
	return along - sqrt(r * r - off) if along > 0.0 and off < r * r else -1.0


func reveal(id: int, time: float) -> void:
	_seen[id] = time


func is_revealed(id: int) -> bool:
	return _seen.has(id)

# --- Over the net ----------------------------------------------------------------------------------------------------------------------------------

func pack() -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u16(all.size())
	for d: Dead in all.values():
		b.put_u16(d.id)
		b.put_u8(d.kind | d.look << 3)
		b.put_u8(d.state | int(d.mad) << 7)
		b.put_16(int(d.position.x * 100.0))
		b.put_16(int(d.position.z * 100.0))
		b.put_8(int(wrapf(d.rotation.y, -PI, PI) / PI * 127.0))
	return b.data_array


func take(data: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var here := {}
	for i in b.get_u16():
		var id := b.get_u16()
		var look := b.get_u8()
		var state := b.get_u8()
		var mad := state & 128 != 0
		state &= 127
		var at := Vector3(b.get_16() / 100.0, 0, b.get_16() / 100.0)
		var yaw := b.get_8() / 127.0 * PI
		here[id] = true
		var d: Dead = all.get(id)
		if d == null:
			d = _make(id, look & 7, look >> 3, at)
			d.rotation.y = yaw
			d.state = state
			if d.kind == 4:
				dukes = d
		if d.state != Dead.DOWN:                    # falling is told on its own and is final
			if mad and not d.mad:                   # a lunge that began anew, in the middle of another maybe
				d.set_state(Dead.IDLE)
			d.mad = mad
			d.set_state(state)
			if d.to.distance_to(at) > 6.0:
				d.position = at
			d.to = at
			d.to_yaw = yaw
	for id: int in all.keys():
		if not here.has(id) and (all[id] as Dead).state != Dead.DOWN:
			(all[id] as Dead).queue_free()
			all.erase(id)
