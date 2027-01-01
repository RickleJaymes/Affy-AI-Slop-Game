## What the special ones do. Each has a thing it does, a warning before it, and a way to stop it.
## Zed.phase is what everybody else sees and hears of it; Zed.mem is what it remembers; mem.has = who it has got hold of.
class_name Specials


static func begin(h: Horde, z: Zed) -> void:
	z.mem = {"wait": h._clock + 1.0}
	match z.kind:
		Zed.PRETENDER:
			z.clip = &"stand"
			z.state = Zed.ACT
		Zed.WATCHMAN:
			z.clip = &"watch"
			z.state = Zed.ACT
			z.mem.turn = z.yaw
			z.mem.anger = 0.0
		Zed.CARL:
			z.clip = &"carl_idle"
			z.state = Zed.ACT
			z.mem.slam = h._clock + 6.0
			z.mem.soft = 0.0
		Zed.PLATES:
			z.mem.plates = 1400.0
			z.state = Zed.ACT
		Zed.DEACON:
			z.mem.rings = 0
			z.mem.bell = 90.0
			z.state = Zed.ACT
		_:
			z.state = Zed.ACT


static func caught(_h: Horde, z: Zed) -> int:
	return z.mem.get("has", 0)


## Whoever is furthest from the others, and not too far from it.
static func _loner(h: Horde, z: Zed, far := 45.0) -> Survivor:
	var best: Survivor
	var low := INF
	for p: Survivor in h.world.people.values():
		if not p.free() or p.ignored > 0.0:
			continue
		var d := z.at.distance_to(p.at)
		if d > far:
			continue
		var alone := 0.0
		for o: Survivor in h.world.people.values():
			if o != p and o.is_up():
				alone = maxf(alone, 14.0 - o.at.distance_to(p.at)) if alone > 0.0 else 14.0 - o.at.distance_to(p.at)
		d += maxf(alone, 0.0) * 0.8 + (10.0 if p.who == &"bd" else 0.0) - (6.0 if p.pid == z.prey else 0.0) - (30.0 if p.wanted > 0.0 else 0.0)
		if d < low:
			low = d
			best = p
	return best


static func _sees(h: Horde, z: Zed, p: Survivor) -> bool:
	return h.world.clear(z.at + Vector3(0, 1.5 * z.size, 0), p.chest())


static func think(h: Horde, z: Zed, dt: float) -> void:
	var now := h._clock
	if z.state in [Zed.CHASE, Zed.ATTACK, Zed.IDLE, Zed.ALERT, Zed.WANDER]:
		z.state = Zed.ACT
	if z.mem.has("has"):
		var p := h.world.person(z.mem.has)
		if p == null or p.state in [Survivor.DEAD, Survivor.WAITING] or p.held_by != z.id:
			let_go(h, z)
			return
	match z.kind:
		Zed.TOW: _tow(h, z, dt, now)
		Zed.FRY: _fry(h, z, dt, now)
		Zed.CART: _cart(h, z, dt, now)
		Zed.DEACON: _deacon(h, z, dt, now)
		Zed.PLATES: _plates(h, z, dt, now)
		Zed.PRETENDER: _pretender(h, z, dt, now)
		Zed.CARL: _carl(h, z, dt, now)
		Zed.WATCHMAN: _watchman(h, z, dt, now)


static func _enter(z: Zed, phase: int, clip: StringName) -> void:
	z.phase = phase
	z.since = 0.0
	z.struck = false
	z.act(clip)


static func let_go(h: Horde, z: Zed) -> void:
	if z.mem.has("has"):
		h.world.let_go(z.mem.has)
		z.mem.erase("has")
	_enter(z, 0, h._run_clip(z))
	z.mem.wait = h._clock + 6.0


## A plain blow for whoever gets too close.
static func _slap(h: Horde, z: Zed, p: Survivor, dt: float, damage: float, clip := &"both", far := 1.7, push := 0.0) -> bool:
	if z.mem.has("slap"):
		h._face(z, p.at, 5.0, dt)
		h._go(z, Vector3.ZERO, 0.0, dt)
		var long: float = ZedClips.CLIPS[clip][0]
		if not z.struck and z.since > long * 0.55:
			z.struck = true
			for o: Survivor in h.world.people.values():
				var d := o.at - z.at
				if o.in_play() and absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < far + 0.45 and (Vector3(d.x, 0, d.z).normalized().dot(-Vector3(sin(z.yaw), 0, cos(z.yaw))) > 0.35 or d.length() < 0.8):
					h.world.hurt(o.pid, damage * Data.SPECIAL_BITE[h.world.level_no], z.at, z.id, Vector3(d.x, 0.25, d.z).normalized() * push)
		if z.since > long:
			z.mem.erase("slap")
			z.mem.slapped = h._clock + 0.8
			z.clip = h._run_clip(z)
		return true
	var gap := p.at - z.at
	if Vector2(gap.x, gap.z).length() < far and absf(gap.y) < 1.5 and h._clock > z.mem.get("slapped", 0.0):
		z.mem.slap = true
		z.since = 0.0
		z.struck = false
		z.act(clip)
		return true
	return false

# --- Repo Man: 0 comes closer, 1 swings the hook, 2 throws, 3 pulls, 4 has somebody at his feet -------------------------------------------------

static func _tow(h: Horde, z: Zed, dt: float, now: float) -> void:
	var run: float = Zed.KINDS[Zed.TOW].run * z.swift
	match z.phase:
		0:
			var p := _loner(h, z)
			if p == null:
				h._go(z, Vector3.ZERO, 0.0, dt)
				z.clip = &"idle0"
				return
			z.prey = p.pid
			var d := z.at.distance_to(p.at)
			if d < 16.0 and d > 3.0 and now > z.mem.wait and absf(p.at.y - z.at.y) < 7.0 and _sees(h, z, p):
				_enter(z, 1, &"tow_wind")
				return
			if _slap(h, z, p, dt, 8.0):
				return
			if now < z.mem.wait and d < 9.0:                     # keeps away until the hook is back
				z.clip = &"walk2"
				h._walk(z, h.nav.near(z.at + (z.at - p.at).normalized() * 5.0), run * 0.7, dt)
			else:
				z.clip = &"run2" if d > 12.0 else &"walk2"
				h._walk(z, p.at, run if d > 12.0 else run * 0.5, dt)
		1:
			var p := h.world.person(z.prey)
			h._go(z, Vector3.ZERO, 0.0, dt)
			if p == null or not p.free():
				_enter(z, 0, &"walk2")
				return
			h._face(z, p.at, 6.0, dt)
			if z.since > 1.1:
				z.mem.aim = p.at + p.vel * 0.12
				_enter(z, 2, &"tow_throw")
		2:
			h._go(z, Vector3.ZERO, 0.0, dt)
			if z.since > 0.3 and not z.struck:
				z.struck = true
				var p := h.world.person(z.prey)
				# Where it was thrown, not where they are: a step to the side is enough.
				if p and p.free() and p.at.distance_to(z.mem.aim) < 1.25 and z.at.distance_to(p.at) < 18.0 and _sees(h, z, p) and not h.world.dodging(p.pid):
					z.mem.has = p.pid
					z.mem.cable = 55.0
					h.world.grab(p.pid, z.id)
					_enter(z, 3, &"tow_pull")
					return
			if z.since > 0.8:
				_enter(z, 0, &"walk2")
				z.mem.wait = now + 4.0
		3, 4:
			var p := h.world.person(z.mem.get("has", 0))
			h._go(z, Vector3.ZERO, 0.0, dt)
			if p == null:
				return
			h._face(z, p.at, 8.0, dt)
			z.mem.bite = z.mem.get("bite", 0.0) + dt
			if z.at.distance_to(p.at) < 1.9 and z.phase == 3:
				_enter(z, 4, &"maul")
			if z.mem.bite > 0.5:
				z.mem.bite = 0.0
				h.world.hurt(p.pid, (2.0 if z.phase == 3 else 7.0) * Data.SPECIAL_BITE[h.world.level_no], z.at, z.id)

# --- Fry Cook: 0 comes closer, 1 has the vat over his head ---------------------------------------------------------------------------------------

static func _fry(h: Horde, z: Zed, dt: float, now: float) -> void:
	var run: float = Zed.KINDS[Zed.FRY].run * z.swift
	if z.phase == 1:
		h._go(z, Vector3.ZERO, 0.0, dt)
		var p := h.world.person(z.prey)
		if p and z.since < 1.1:
			h._face(z, p.at, 4.0, dt)
			z.mem.aim = p.at + p.vel * 0.45
		if z.since > 1.2 and not z.struck:
			z.struck = true
			var to: Vector3 = z.mem.aim
			var d := to - z.at
			d.y = 0.0
			if d.length() > 13.0:
				to = z.at + d.normalized() * 13.0
			h.world.grease(z.at + Vector3(0, 2.4, 0), to)
		if z.since > 1.5:
			_enter(z, 0, &"carry")
			z.mem.wait = now + 7.0
		return
	var p := _loner(h, z)
	if p == null:
		h._go(z, Vector3.ZERO, 0.0, dt)
		z.clip = &"carry_idle"
		return
	z.prey = p.pid
	var d := z.at.distance_to(p.at)
	if _slap(h, z, p, dt, 12.0, &"ram", 1.9, 5.0):
		return
	if d < 12.5 and d > 2.6 and now > z.mem.wait and absf(p.at.y - z.at.y) < 5.0 and _sees(h, z, p):
		_enter(z, 1, &"heave")
		return
	z.clip = &"carry"
	h._walk(z, p.at, run, dt)

# --- Aisle Nine: 0 looks for a straight line, 1 rears up, 2 runs, 3 has hit a wall ------------------------------------------------------------------

static func _cart(h: Horde, z: Zed, dt: float, now: float) -> void:
	var run: float = Zed.KINDS[Zed.CART].run * minf(z.swift, 1.15)
	match z.phase:
		0:
			var p := _loner(h, z)
			if p == null:
				h._go(z, Vector3.ZERO, 0.0, dt)
				z.clip = &"cart_idle"
				return
			z.prey = p.pid
			var gap := p.at - z.at
			var d := gap.length()
			if d < 21.0 and d > 4.5 and now > z.mem.wait and absf(gap.y) < 0.9 and h.world.clear(z.at + Vector3(0, 0.5, 0), p.at + Vector3(0, 0.5, 0), 3):
				_enter(z, 1, &"cart_rear")
				return
			if _slap(h, z, p, dt, 8.0):
				return
			z.clip = &"walk1"
			if now < z.mem.wait and d < 7.0:
				h._walk(z, h.nav.near(z.at - gap.normalized() * 6.0), 3.0, dt)
			else:
				h._walk(z, p.at, 3.2, dt)
		1:
			h._go(z, Vector3.ZERO, 0.0, dt)
			var p := h.world.person(z.prey)
			if p:
				h._face(z, p.at, 7.0, dt)
			if z.since > 1.1:
				z.mem.way = -Vector3(sin(z.yaw), 0, cos(z.yaw))
				z.mem.met = {}
				_enter(z, 2, &"cart")
		2:
			var way: Vector3 = z.mem.way
			var p := h.world.person(z.prey)
			if p and z.since < 0.6:                                 # hardly turns
				var to := (p.at - z.at) * Vector3(1, 0, 1)
				way = way.slerp(to.normalized(), 0.55 * dt).normalized() if way.dot(to.normalized()) > 0.3 else way
				z.mem.way = way
			var before := z.at
			z.vel = way * run
			z.yaw = atan2(-way.x, -way.z)
			h._bumps(z, way)
			h._step(z, dt)
			for o: Survivor in h.world.people.values():
				if o.in_play() and o.held_by == 0 and not z.mem.met.has(o.pid) and absf(o.at.y - z.at.y) < 1.3:
					var d := o.at - (z.at + way * 0.9)
					if Vector2(d.x, d.z).length() < 1.05 and not h.world.dodging(o.pid):
						z.mem.met[o.pid] = true
						h.world.hurt(o.pid, 20.0 * Data.SPECIAL_BITE[h.world.level_no], z.at, z.id, (way + way.cross(Vector3.UP) * signf(d.dot(way.cross(Vector3.UP))) * 0.45).normalized() * 9.5 + Vector3(0, 3.0, 0), true)
			for o: Zed in h.around(z.at + way * 0.8, 1.2):
				if o != z and o.kind == Zed.COMMON:
					h.floor_(o, (way + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))).normalized(), 1.5)
			if z.at.distance_to(before) < run * dt * 0.35 and z.since > 0.1:
				_enter(z, 3, &"dazed")
				Net.tell("thud", [z.at + way * 0.8, 1.0])
			elif z.since > 2.6:
				_enter(z, 0, &"walk1")
				z.mem.wait = now + 3.0
		3:
			h._go(z, Vector3.ZERO, 0.0, dt)
			if z.since > 2.2:
				_enter(z, 0, &"walk1")
				z.mem.wait = now + 3.5

# --- Deacon: 0 looks for a place to ring from, 1 rings, 2 has no bell any more ------------------------------------------------------------------------

static func _deacon(h: Horde, z: Zed, dt: float, now: float) -> void:
	var run: float = Zed.KINDS[Zed.DEACON].run * z.swift
	var p := _loner(h, z, 60.0)
	if p == null:
		h._go(z, Vector3.ZERO, 0.0, dt)
		return
	z.prey = p.pid
	var d := z.at.distance_to(p.at)
	match z.phase:
		0:
			if d < 20.0 and now > z.mem.wait and _sees(h, z, p):
				_enter(z, 1, &"ring")
				z.mem.rings = 0
				return
			z.clip = &"bell_walk"
			h._walk(z, p.at, run, dt)
		1:
			h._go(z, Vector3.ZERO, 0.0, dt)
			h._face(z, p.at, 3.0, dt)
			if z.since > 0.72 and not z.struck:
				z.struck = true
				z.mem.rings += 1
				Net.tell("bell", [z.at + Vector3(0, 1.6, 0), z.mem.rings])
				for o: Zed in h.around(z.at, 16.0):
					if o.kind == Zed.COMMON:
						o.quick = 7.0
						h.alert(o, p.pid)
				if z.mem.rings == 3:
					h.world.director.called(z.at)
			if z.since > 1.35:
				if z.mem.rings >= 3:
					_enter(z, 0, &"bell_walk")
					z.mem.wait = now + 16.0
				else:
					z.since = 0.0
					z.struck = false
		2:
			if _slap(h, z, p, dt, 11.0):
				return
			z.clip = &"run3"
			h._walk(z, p.at, 4.6 * z.swift, dt)

# --- Steel Plate Steve: 0 walks, 1 has lost the plates --------------------------------------------------------------------------------------------------

static func _plates(h: Horde, z: Zed, dt: float, _now: float) -> void:
	var p := h.choose(z)
	if p == null:
		h._go(z, Vector3.ZERO, 0.0, dt)
		z.clip = &"plates_idle"
		return
	z.prey = p.pid
	if _slap(h, z, p, dt, 15.0, &"ram", 2.1, 7.5):
		return
	var yaw := z.yaw
	z.clip = &"plates" if z.phase == 0 else &"run0"
	h._walk(z, p.at, (2.5 if z.phase == 0 else 5.0) * z.swift, dt)
	if z.phase == 0:                                                   # turns like a truck
		z.yaw = rotate_toward(yaw, z.yaw, 1.15 * dt)

# --- Pretender: 0 stands there, 1 runs, 2 jumps, 3 is on top of somebody -----------------------------------------------------------------------------------

static func _pretender(h: Horde, z: Zed, dt: float, now: float) -> void:
	var run: float = Zed.KINDS[Zed.PRETENDER].run * minf(z.swift, 1.1)
	match z.phase:
		0:
			h._go(z, Vector3.ZERO, 0.0, dt)
			z.clip = &"stand"
			var p := _loner(h, z, 30.0)
			if p == null:
				return
			var d := z.at.distance_to(p.at)
			if d < 14.0 and _sees(h, z, p):
				h._face(z, p.at, 1.2, dt)
				z.mem.near = z.mem.get("near", 0.0) + dt * (3.0 if d < 5.0 else 1.0)
				if z.mem.near > 2.6:
					_enter(z, 1, &"jog")
			elif d < 30.0 and z.since > 25.0:                          # nobody came: it does
				_enter(z, 1, &"jog")
		1:
			var p := _loner(h, z, 60.0)
			if p == null:
				h._go(z, Vector3.ZERO, 0.0, dt)
				z.clip = &"stand"
				return
			z.prey = p.pid
			z.clip = &"jog"
			var d := z.at.distance_to(p.at)
			if d < 4.4 and now > z.mem.wait and _sees(h, z, p) and absf(p.at.y - z.at.y) < 1.2:
				z.mem.way = ((p.at + p.vel * 0.2 - z.at) * Vector3(1, 0, 1)).normalized()
				_enter(z, 2, &"pounce")
				return
			if d < 2.0 and now < z.mem.wait:
				_slap(h, z, p, dt, 7.0)
				return
			h._walk(z, p.at, run, dt)
		2:
			z.vel = z.mem.way * 9.5
			z.yaw = atan2(-z.vel.x, -z.vel.z)
			h._step(z, dt)
			for p: Survivor in h.world.people.values():
				if p.free() and z.at.distance_to(p.at) < 1.05 and not h.world.dodging(p.pid):
					z.mem.has = p.pid
					h.world.grab(p.pid, z.id)
					_enter(z, 3, &"maul")
					return
			if z.since > 0.5:
				_enter(z, 1, &"jog")
				z.mem.wait = now + 2.5
		3:
			var p := h.world.person(z.mem.get("has", 0))
			if p == null:
				return
			z.at = z.at.lerp(p.at + Vector3(sin(z.yaw), 0, cos(z.yaw)) * 0.35, 1.0 - exp(-10.0 * dt))
			z.mem.bite = z.mem.get("bite", 0.0) + dt
			if z.mem.bite > 0.5:
				z.mem.bite = 0.0
				h.world.hurt(p.pid, 5.0 * Data.SPECIAL_BITE[h.world.level_no], z.at, z.id)

# --- Big Carl: 0 hasn't noticed, 1 after somebody (the back shows), 2 hits, 3 comes down with both fists, 4 on his knees, 5 roars -------------------------------

static func _carl(h: Horde, z: Zed, dt: float, now: float) -> void:
	var run: float = Zed.KINDS[Zed.CARL].run * minf(z.swift, 1.08)
	match z.phase:
		0:
			h._go(z, Vector3.ZERO, 0.0, dt)
			z.clip = &"carl_idle"
			var p := h.choose(z, 26.0)
			if p and (z.hp < z.hp_full or _sees(h, z, p)):
				z.prey = p.pid
				_enter(z, 5, &"carl_roar")
				Net.tell("carl", [z.at])
				h.world.director.boss_woke(z)
		5:
			h._go(z, Vector3.ZERO, 0.0, dt)
			if z.since > 1.6:
				_enter(z, 1, &"carl_run")
		1:
			if now > z.mem.get("pick", 0.0) or h.world.person(z.prey) == null or not h.world.person(z.prey).in_play():
				z.mem.pick = now + 8.0
				var worst := 0.0
				var who := h.choose(z)
				for pid: int in z.mem.get("hurt", {}):
					var o := h.world.person(pid)
					if o and o.is_up() and z.mem.hurt[pid] > worst and z.at.distance_to(o.at) < 30.0:
						worst = z.mem.hurt[pid]
						who = o
				z.mem.hurt = {}
				if who == null:
					h._go(z, Vector3.ZERO, 0.0, dt)
					z.clip = &"carl_idle"
					return
				z.prey = who.pid
			var p := h.world.person(z.prey)
			var gap := p.at - z.at
			var flat := Vector2(gap.x, gap.z).length()
			if flat < 2.7 and absf(gap.y) < 2.2:
				if now > z.mem.slam and h.world.standing_near(z.at, 6.5) > 1 or now > z.mem.slam + 8.0:
					_enter(z, 3, &"carl_slam")
				else:
					_enter(z, 2, &"carl_punch")
				return
			z.clip = &"carl_run"
			# Long chases tire him, and he can't be led round a table for ever.
			h._walk(z, p.at, run * (1.0 if flat > 7.0 else 0.92), dt)
			for o: Zed in h.around(z.at, 1.7):
				if o.kind == Zed.COMMON and o.state != Zed.FLOORED:
					h.floor_(o, (o.at - z.at).normalized(), 1.6)
			if z.vel.length() < run * 0.2:
				z.mem.jam = z.mem.get("jam", 0.0) + dt
				if z.mem.jam > 2.0:
					z.mem.jam = 0.0
					_enter(z, 3, &"carl_slam")
			else:
				z.mem.jam = 0.0
		2:
			var p := h.world.person(z.prey)
			h._go(z, Vector3.ZERO, 0.0, dt)
			if p and z.since < 0.36:
				h._face(z, p.at, 8.0, dt)
			if z.since > 0.47 and not z.struck:
				z.struck = true
				var ahead := -Vector3(sin(z.yaw), 0, cos(z.yaw))
				for o: Survivor in h.world.people.values():
					var d := o.at - z.at
					if o.in_play() and absf(d.y) < 2.2 and Vector2(d.x, d.z).length() < 3.2 and Vector3(d.x, 0, d.z).normalized().dot(ahead) > 0.3 and not h.world.dodging(o.pid):
						h.world.hurt(o.pid, 26.0 * Data.SPECIAL_BITE[h.world.level_no], z.at, z.id, (ahead + Vector3(0, 0.35, 0)) * 12.0, true)
			if z.since > 1.05:
				_enter(z, 1, &"carl_run")
		3:
			h._go(z, Vector3.ZERO, 0.0, dt)
			if z.since > 1.05 and not z.struck:
				z.struck = true
				var at := z.at - Vector3(sin(z.yaw), 0, cos(z.yaw)) * 1.3
				Net.tell("slam", [at])
				for o: Survivor in h.world.people.values():
					var d := o.at - at
					if o.in_play() and absf(d.y) < 1.1 and Vector2(d.x, d.z).length() < 5.5:
						h.world.hurt(o.pid, 20.0 * Data.SPECIAL_BITE[h.world.level_no], at, z.id, (Vector3(d.x, 0, d.z).normalized() + Vector3(0, 0.5, 0)) * 8.0, true)
				for o: Zed in h.around(at, 4.5):
					if o.kind == Zed.COMMON:
						h.floor_(o, (o.at - at).normalized(), 1.6)
				for id: int in h.nav.barriers.keys():
					if (h.nav.barriers[id].a as Vector3).distance_to(at) < 5.0 and h.nav.barriers[id].hp < 90000.0:
						h.world.break_barrier(id, (h.nav.barriers[id].a - at).normalized())
			if z.since > 1.6:
				z.mem.slam = now + 9.0
				_enter(z, 1, &"carl_run")
		4:
			h._go(z, Vector3.ZERO, 0.0, dt)
			if z.since > 3.0:
				z.mem.soft = 0.0
				_enter(z, 5, &"carl_roar")

# --- Night Watchman: 0 looks about, 1 has seen something, 2 is after it, 3 hits, 4 has had enough --------------------------------------------------------------------

const BEAM := 13.0

static func _watchman(h: Horde, z: Zed, dt: float, _now: float) -> void:
	match z.phase:
		0, 1:
			h._go(z, Vector3.ZERO, 0.0, dt)
			z.clip = &"watch"
			var most := 0.0
			var who: Survivor
			var sweep := sin(fposmod(z.since, 7.0) / 7.0 * TAU) * 0.55
			var ahead := -Vector3(sin(z.yaw + sweep), 0, cos(z.yaw + sweep)) if z.phase == 0 else -Vector3(sin(z.yaw), 0, cos(z.yaw))
			for p: Survivor in h.world.people.values():
				if not p.in_play() or p.ignored > 0.0:
					continue
				var d := p.at - z.at
				var flat := Vector2(d.x, d.z).length()
				if absf(d.y) > 2.5 or flat > BEAM:
					continue
				var k := 0.0
				if flat < 1.5:
					k = 1.6
				elif Vector3(d.x, 0, d.z).normalized().dot(ahead) > cos(deg_to_rad(18.0)) and _sees(h, z, p):
					k = lerpf(0.95, 0.4, flat / BEAM) * (0.6 if p.low else 1.0)
				elif flat < 5.0 and p.vel.length() > 4.5:                # runs past him
					k = 0.35
				if k > most:
					most = k
					who = p
			if who:
				z.mem.anger += most * dt
				z.prey = who.pid
				if z.phase == 0 and z.mem.anger > 0.35:
					z.phase = 1
					Net.tell("uneasy", [z.at])
				if z.phase == 1:
					z.yaw = lerp_angle(z.yaw, atan2(z.at.x - who.at.x, z.at.z - who.at.z), 1.0 - exp(-3.0 * dt))
				if z.mem.anger > 1.25:
					_enrage(h, z, who.pid)
			else:
				z.mem.anger = maxf(z.mem.anger - dt * 0.3, 0.0)
				if z.phase == 1 and z.mem.anger <= 0.0:
					z.phase = 0
					z.since = 0.0
		2:
			var p := h.world.person(z.prey)
			if p == null or p.state != Survivor.UP:
				_enter(z, 4, &"watch_walk")
				return
			z.clip = &"run1"
			if z.at.distance_to(p.at) < 1.5 and absf(p.at.y - z.at.y) < 1.4:
				_enter(z, 3, &"swipe_r")
				return
			h._walk(z, p.at, Zed.KINDS[Zed.WATCHMAN].run * minf(z.swift, 1.08), dt)
		3:
			var p := h.world.person(z.prey)
			h._go(z, Vector3.ZERO, 0.0, dt)
			if p:
				h._face(z, p.at, 9.0, dt)
			if z.since > 0.28 and not z.struck:
				z.struck = true
				if p and z.at.distance_to(p.at) < 2.1:
					h.world.hurt(p.pid, 38.0 * Data.SPECIAL_BITE[h.world.level_no], z.at, z.id, (p.at - z.at).normalized() * 4.0)
			if z.since > 0.62:
				_enter(z, 2, &"run1")
		4:                                                              # walks off, and is gone when nobody looks
			var p := h.choose(z, 40.0)
			z.clip = &"watch_walk"
			if p:
				h._walk(z, h.nav.near(z.at + (z.at - p.at).normalized() * 12.0), 1.3, dt)
			if z.since > 6.0 and (p == null or not _sees(h, z, p)):
				h.recycle(z)


static func _enrage(h: Horde, z: Zed, pid: int) -> void:
	if z.phase >= 2:
		return
	z.prey = pid
	_enter(z, 2, &"run1")
	Net.tell("angry", [z.at, pid])
	h.world.director.boss_woke(z)

# --- Being hit ------------------------------------------------------------------------------------------------------------------------------------

## What is left of the damage, and what else it does.
static func struck(h: Horde, z: Zed, damage: float, part: int, way: Vector3, push: float, by: int) -> float:
	match z.kind:
		Zed.TOW:
			if part == Zed.WEAK and z.phase == 3:
				z.mem.cable -= damage
				if z.mem.cable <= 0.0:
					Net.tell("snap", [z.at + Vector3(0, 1.5, 0), by])
					let_go(h, z)
				return 0.0
			if z.phase == 1 and damage > 60.0:
				_enter(z, 0, &"walk2")
				z.mem.wait = h._clock + 1.5
		Zed.FRY:
			if part == Zed.WEAK:
				if z.phase == 1 and not z.struck:                        # all over himself
					z.struck = true
					Net.tell("spill", [z.at, by])
					h.world.grease(z.at + Vector3(0, 2.0, 0), z.at, true)
					h.ignite(z, 9.0, by)
					z.hp -= 220.0
					return 0.0
				return damage * 0.2
		Zed.CART:
			if z.phase == 3:
				damage *= 1.8
		Zed.DEACON:
			if part == Zed.WEAK and z.phase < 2:
				z.mem.bell -= damage
				Net.tell("clang", [z.at + Vector3(0, 1.3, 0)])
				if z.mem.bell <= 0.0:
					_enter(z, 2, &"run3")
				return damage * 0.3
		Zed.PLATES:
			if part == Zed.ARMOR and z.phase == 0:
				z.mem.plates -= damage / 0.04
				if z.mem.plates <= 0.0:
					_shed(z)
			elif part == Zed.WEAK:
				z.mem.tank = z.mem.get("tank", 130.0) - damage
				if z.mem.tank <= 0.0 and not z.mem.has("gone"):
					z.mem.gone = true
					h.world.blast(z.at + Vector3(0, 1.2, 0), 5.5, 320.0, by)
					if z.alive():
						h.kill(z, way, 2.5, Zed.TORSO, by, &"tank")
				return 0.0
		Zed.PRETENDER:
			if z.phase == 0:
				z.prey = by
				_enter(z, 1, &"jog")
			elif z.phase == 2 and damage > 50.0:
				_enter(z, 1, &"jog")
				z.mem.wait = h._clock + 1.2
		Zed.CARL:
			z.mem.hurt = z.mem.get("hurt", {})
			z.mem.hurt[by] = z.mem.hurt.get(by, 0.0) + damage
			if part == Zed.WEAK and z.phase != 0:
				z.mem.soft += damage
				if z.mem.soft > z.hp_full * 0.2 and z.phase in [1, 2, 3]:
					_enter(z, 4, &"dazed")
					Net.tell("carl_down", [z.at])
				return damage * 1.7
			return damage * (1.2 if z.phase == 4 else 0.3)
		Zed.WATCHMAN:
			if z.phase < 2:
				_enrage(h, z, by)
				return damage * 0.5
	if push >= 2.0 and z.kind in [Zed.TOW, Zed.DEACON, Zed.PRETENDER]:
		_knocked(h, z, way)
	return damage


static func _shed(z: Zed) -> void:
	z.phase = 1


static func _knocked(h: Horde, z: Zed, way: Vector3) -> void:
	if z.mem.has("has"):
		let_go(h, z)
	z.phase = 0 if z.kind != Zed.PRETENDER else 1
	if z.kind == Zed.DEACON and z.mem.bell <= 0.0:
		z.phase = 2
	z.state = Zed.STAGGER
	z.since = 0.0
	z.hold = 0.62
	z.vel = Vector3(way.x, 0, way.z).normalized() * 3.5
	z.act(&"stag_b")
	z.mem.wait = h._clock + 2.0


## A shove. Most of them don't like it.
static func shoved(h: Horde, z: Zed, way: Vector3, by: int) -> void:
	match z.kind:
		Zed.TOW, Zed.DEACON, Zed.PRETENDER:
			_knocked(h, z, way)
			h.world.director.dealt(by, 5.0, z)
		Zed.CART:
			if z.phase == 1:
				_enter(z, 3, &"dazed")
		Zed.FRY:
			if z.phase == 0 and not z.mem.has("slap"):
				z.hold = 0.3
		Zed.WATCHMAN:
			_enrage(h, z, by)


static func end(h: Horde, z: Zed, by: int) -> void:
	match z.kind:
		Zed.FRY:
			h.world.grease(z.at + Vector3(0, 1.0, 0), z.at, z.burn > 0.0)
		Zed.CARL:
			h.world.boss_died(z, by)
		Zed.WATCHMAN:
			h.world.boss_died(z, by)

# --- What is seen and heard of it, everywhere -----------------------------------------------------------------------------------------------------------

static func frame(h: Horde, z: Zed, delta: float) -> void:
	var was: int = z.mem.get("was", -1)
	if was != z.phase:
		z.mem.was = z.phase
		_changed(z, was)
	match z.kind:
		Zed.TOW:
			var c: Node3D = z.gear.get_node("cable")
			var v: Survivor = h.world.person(z.mem.get("has", 0)) if z.phase >= 2 else null
			c.visible = z.phase == 2 or v != null
			if c.visible:
				var from := z.joint(People.HAND_R)
				var to := from - z.global_basis.z * 14.0 * minf(z.anim.current_animation_position / 0.3, 1.0) if v == null else (v.node.position if v.node else v.at) + Vector3(0, 1.0, 0)
				var d := to - from
				if d.length() > 0.1:
					c.global_transform = Transform3D(Body._aim(-d.normalized(), Vector3.FORWARD if absf(d.normalized().z) < 0.9 else Vector3.UP), from).scaled_local(Vector3(1, d.length(), 1))
			var light: OmniLight3D = z.gear.find_child("light", true, false)
			if light:
				light.light_energy = 2.4 if z.phase > 0 else 1.5
		Zed.CART:
			if z.phase == 2:
				_every(z, delta, 0.2, func() -> void: Sound.at("ratchet", z.position, -4.0, 7.0, 1.5))
			elif z.phase == 0 and z.vel.length() > 0.5:
				_every(z, delta, 0.55, func() -> void: Sound.at("ratchet", z.position, -13.0, 5.0, 2.1, 0.2))
		Zed.CARL:
			z.gear.get_node("sore").visible = z.phase in [1, 2, 3, 4]
			if z.phase == 1:
				_every(z, delta, 0.39 / maxf(z.anim.speed_scale, 0.5), func() -> void:
					Sound.at("impact_world", z.position, -4.0, 12.0, 0.42)
					h.world.rumble(z.position, 0.22, 16.0))
		Zed.PLATES:
			if z.phase == 0 and z.vel.length() > 0.4:
				_every(z, delta, 0.65, func() -> void: Sound.at("impact_world", z.position, -12.0, 8.0, 0.7))
			elif z.phase == 1 and not z.gear.get_node("frontplate").has_meta("loose"):
				z.gear.get_node("frontplate").set_meta("loose", true)
				z.gear.get_node("frontplate").visible = false
				Sound.at("impact_world", z.position, 2.0, 12.0, 0.5)
		Zed.WATCHMAN:
			var beam: SpotLight3D = z.gear.find_child("beam", true, false)
			if beam:
				beam.light_color = Color(1.0, 0.95, 0.78) if z.phase == 0 else Color(1.0, 0.75, 0.4) if z.phase == 1 else Color(1.0, 0.2, 0.12)
				beam.light_energy = 5.0 if z.phase != 1 or fposmod(Time.get_ticks_msec() * 0.006, 1.0) < 0.7 else 1.0
				var at := z.joint(People.HAND_R)
				var way := -z.global_basis.z
				if z.phase == 0:
					way = way.rotated(Vector3.UP, sin(z.anim.current_animation_position / 7.0 * TAU) * 0.55)
				beam.global_transform = Transform3D(Basis.looking_at(way + Vector3(0, -0.12, 0)), at + way * 0.25)
			if z.phase < 2:
				_every(z, delta, 3.1, func() -> void: Sound.at("keys", z.position + Vector3(0, 1, 0), -10.0, 5.0, 1.0))


static func _every(z: Zed, delta: float, secs: float, what: Callable) -> void:
	z.mem.beat = z.mem.get("beat", randf() * secs) - delta
	if z.mem.beat <= 0.0:
		z.mem.beat = secs
		what.call()


## The warning.
static func _changed(z: Zed, was: int) -> void:
	var up := z.position + Vector3(0, 1.5, 0)
	match z.kind:
		Zed.TOW:
			if z.phase == 1:
				Sound.at("winch", up, 0.0, 12.0, 1.0)
			elif z.phase == 2:
				Sound.at("melee_swing", up, 2.0, 10.0, 0.6)
			elif z.phase == 3:
				Sound.at("winch", up, 1.0, 14.0, 0.75)
		Zed.FRY:
			if z.phase == 1:
				Sound.at("sizzle", up, 2.0, 12.0, 1.0)
		Zed.CART:
			if z.phase == 1:
				Sound.at("squeak", up, 1.0, 12.0, 1.0)
			elif z.phase == 3 and was == 2:
				Sound.at("impact_world", up, 3.0, 12.0, 0.8)
		Zed.PRETENDER:
			if z.phase == 1 and was == 0:
				Sound.at("sting", up, -4.0, 12.0, 1.0)
