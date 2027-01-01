## Watches the living and decides what comes next: when the dead come, how many, from where, and when it lets up.
## Modelled on the idea that fear needs breaks. All its numbers are in director.cfg. Runs at the host only.
class_name Director
extends Node

enum {BUILD, PEAK, FADE, RELAX}
const PHASES: Array[String] = ["BUILD UP", "PEAK", "FADE", "RELAX"]
const SECTIONS: Array[String] = ["chill", "rough", "brutal", "nopulse"]

static var _numbers := {}                 ## section -> {key -> value}

var world: World
var phase := BUILD
var phase_time := 0.0
var clock := 0.0
var on := false                           ## somebody has left the safe room
var next_horde := 60.0
var next_special := 40.0
var peak_left := 0.0
var relax_left := 0.0
var relax_from := 0.0                     ## how far the team was when it began
var pending := 0                          ## still to come of the horde under way
var pending_wait := 0.0
var spots: Array = []                     ## where it comes from
var lead := 0.0                           ## how far the first one is
var tail := 0.0
var form := 0.0                           ## -1 struggling .. 1 untouchable
var idle := 0.0
var event := {}                           ## a fight that belongs to the map, see begin_event()
var bosses: Array = []                    ## [{"along", "kind", "at", "yaw", "done"}]
var log: Array = []                       ## [time, phase] for tests
var hordes := 0
var alarms := 0                         ## breaks cut short by a car alarm
var spawned := 0
var in_view := 0                          ## tests: how often something came where somebody could see it
var too_close := 0
var music := -1
var _values := {}
var _wander_wait := 0.0
var _last_special := -1
var _cells := {}
var _form_hurt := 0.0                     ## health lost lately, fading
var _form_kills := 0.0
var _used := {}                           ## wander places that have been filled
var _stocked := {}
var _hides: Array = []                    ## [{"at", "along"}]
var _roams: Array = []
var _fight := 0.0
var scripted := false                     ## tests: nothing happens by itself


static func numbers() -> Dictionary:
	if _numbers.is_empty():
		for path: String in ["res://src/core/director.cfg", OS.get_executable_path().get_base_dir().path_join("director.cfg"), "user://director.cfg"]:
			var f := ConfigFile.new()
			if FileAccess.file_exists(path) and f.load(path) == OK:
				for s in f.get_sections():
					if not _numbers.has(s):
						_numbers[s] = {}
					for k in f.get_section_keys(s):
						_numbers[s][k] = f.get_value(s, k)
	return _numbers


func setup(w: World) -> void:
	world = w
	refit()
	_hides = world.level.hides
	_roams = world.level.roams
	next_horde = randf_range(value("first_horde_min"), value("first_horde_max"))
	next_special = randf_range(value("special_every_min"), value("special_every_max"))
	_place_bosses()


## Difficulty or the number of players has changed.
func refit() -> void:
	var n := numbers()
	_values = n.get("all", {}).duplicate()
	_values.merge(n.get(SECTIONS[world.level_no], {}), true)
	if world.headcount() <= 1:
		_values.merge(n.get("alone", {}), true)


func value(key: String) -> float:
	return float(_values.get(key, 0.0))


func set_value(key: String, v: float) -> void:
	_values[key] = v


## How much more of everything for more people.
func crowd() -> float:
	return [0.62, 0.62, 0.78, 0.9, 1.0, 1.12, 1.24, 1.36, 1.48][clampi(world.headcount(), 0, 8)]


func most_alive() -> int:
	return int(value("alive_most") * lerpf(0.7, 1.0, minf((world.headcount() - 1) / 3.0, 1.0)) + value("alive_per_player") * maxi(world.headcount() - 4, 0))


func stress() -> float:
	var s := 0.0
	for p: Survivor in world.people.values():
		if p.in_play():
			s = maxf(s, p.stress)
	return s

# --- What it is told ---------------------------------------------------------------------------------------------------------------------------

func hurt(p: Survivor, damage: float) -> void:
	p.stress = minf(p.stress + damage * value("stress_per_damage"), 1.0)
	p.fought = 0.0
	p.last_hurt = clock
	_form_hurt += damage


func downed(p: Survivor) -> void:
	p.stress = minf(p.stress + value("stress_down"), 1.0)
	_form_hurt += 60.0


func grabbed(p: Survivor) -> void:
	p.stress = minf(p.stress + value("stress_grabbed"), 1.0)
	p.fought = 0.0


func died(z: Zed, by: int) -> void:
	world.died(z, by)
	_form_kills += 1.0
	for p: Survivor in world.people.values():
		if p.in_play():
			var d := p.at.distance_to(z.at)
			if d < value("stress_kill_far"):
				p.stress = minf(p.stress + value("stress_kill_near") * (1.0 - d / value("stress_kill_far")), 1.0)


func dealt(_by: int, _damage: float, _z: Zed) -> void:
	pass


## Somebody has rung for them.
func called(at: Vector3) -> void:
	if phase in [FADE, RELAX] and event.is_empty():                  # nobody new in a break; the bell still drives who is there
		return
	send_horde(int(randf_range(8, 14) * crowd()), at)


## Somebody has set off something loud. One's own fault: it ends a break, but never adds to a fight that is being let run out.
func alarm(at: Vector3) -> void:
	if phase in [PEAK, FADE] and event.is_empty():
		return
	if phase == RELAX:
		alarms += 1
		_enter(BUILD)
	send_horde(int(randf_range(12, 18) * crowd()), at)


func boss_woke(_z: Zed) -> void:
	_set_music(3)
	_fight = 4.0

# --- Every step ---------------------------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	clock += delta
	phase_time += delta
	_measure(delta)
	_stress(delta)
	if not on:
		if lead > world.level.leave_at and not scripted:
			on = true
			phase_time = 0.0
			log.append([clock, phase])
			world.left_safe_room()
		return
	if scripted:
		return
	_stock()
	_loop(delta)
	_send(delta)
	_wanderers(delta)
	_specials(delta)
	_bosses()
	_event(delta)
	_recycle()
	_music(delta)


func _measure(delta: float) -> void:
	var up := 0
	var most := 0.0
	var least := INF
	for p: Survivor in world.people.values():
		if p.state in [Survivor.DEAD, Survivor.WAITING]:
			continue
		var a := world.level.along(p.at, p.along)
		p.along = a
		most = maxf(most, a)
		least = minf(least, a)
		up += 1
		var c := Vector3i((p.at / 6.0).floor())
		if not _cells.has(c):                                  # looking round is not standing round
			_cells[c] = true
			idle = maxf(idle - 9.0, 0.0)
	if up > 0:
		if most > lead + 2.0:
			idle = 0.0
		lead = maxf(lead - delta * 3.0, most)
		tail = least
	idle += delta if event.is_empty() else -delta
	idle = maxf(idle, 0.0)
	# How they are doing.
	_form_hurt *= exp(-delta / 50.0)
	_form_kills *= exp(-delta / 50.0)
	var health := 0.0
	var ammo := 0.0
	var n := 0
	var bad := 0.0
	for p: Survivor in world.people.values():
		n += 1
		health += clampf(p.hp / p.most, 0.0, 1.0) if p.state == Survivor.UP else 0.0
		ammo += p.ammo
		if p.state != Survivor.UP:
			bad += 1.0
	if n > 0:
		var h := health / n
		var want := clampf((h - 0.62) * 1.9 + (ammo / n - 0.4) * 0.5 - _form_hurt / (55.0 * n) + minf(_form_kills / (18.0 * n), 0.35) - bad / n * 0.8, -1.0, 1.0)
		form = lerpf(form, want, 1.0 - exp(-delta / 6.0))


## 1 = normal; higher for a strong team.
func push() -> float:
	return 1.0 + (form * value("strong_pushes") if form > 0.0 else form * value("struggling_eases"))


func _stress(delta: float) -> void:
	for p: Survivor in world.people.values():
		p.fought += delta
		if not p.in_play():
			p.stress = 0.0 if p.state != Survivor.DOWN else p.stress
			continue
		var on_him := 0
		for z: Zed in world.horde.around(p.at, 7.0):
			if not z.asleep and (z.prey == p.pid or z.at.distance_to(p.at) < 2.5) and z.state != Zed.FLOORED:
				on_him += 1
		if on_him > 0:                                                  # a team that never gets hit gets tired of it too
			p.fought = 0.0
			p.stress = minf(p.stress + delta * minf(on_him, 6) * value("stress_hunted"), 1.0)
		if p.held_by > 0 or p.state != Survivor.UP:
			p.fought = 0.0
		if p.fought > value("stress_waits"):
			p.stress = maxf(p.stress - delta / value("stress_falls_in"), 0.0)


func _enter(to: int) -> void:
	phase = to
	phase_time = 0.0
	log.append([clock, to])
	match to:
		PEAK:
			peak_left = randf_range(value("peak_min"), value("peak_max"))
		FADE:
			pending = 0
		RELAX:
			relax_left = randf_range(value("relax_min"), value("relax_max"))
			relax_from = lead
			world.quiet_now()
		BUILD:
			next_horde = _gap() * (0.55 if log.size() > 2 else 1.0)
			next_special = randf_range(value("special_every_min"), value("special_every_max")) * 0.6


func _gap() -> float:
	return randf_range(value("horde_every_min"), value("horde_every_max")) / push()


## How many are on them right now.
func engaged() -> int:
	var n := 0
	for id: int in world.horde.all:
		var z: Zed = world.horde.all[id]
		if not z.asleep and world.nearest_gap(z.at) < 30.0 and not (z.kind in [Zed.PRETENDER, Zed.WATCHMAN] and z.phase < 1) and not (z.kind == Zed.CARL and z.phase == 0):
			n += 1 if z.kind == Zed.COMMON else 3
	return n


func _loop(delta: float) -> void:
	var s := stress()
	match phase:
		BUILD:
			if s >= value("peak_at") and event.is_empty():
				_enter(PEAK)
				return
			if event.is_empty():
				next_horde -= delta * (value("idle_speed") if idle > value("idle_after") else 1.0)
				if next_horde <= 0.0:
					next_horde = _gap()
					send_horde(int(randf_range(value("horde_min"), value("horde_max")) * crowd() * push()))
		PEAK:
			peak_left -= delta
			if peak_left <= 0.0:
				_enter(FADE)
		FADE:
			if not event.is_empty():
				_enter(BUILD)
				return
			if s < value("fade_below") and engaged() <= int(value("fade_left")) and phase_time > 2.0 or phase_time > value("fade_most"):
				_enter(RELAX)
		RELAX:
			relax_left -= delta
			if relax_left <= 0.0 and (s < value("fade_below") or relax_left < -15.0) or lead - relax_from > value("relax_push") or not event.is_empty():
				_enter(BUILD)

# --- Hordes ------------------------------------------------------------------------------------------------------------------------------------------

func send_horde(many: int, near := Vector3.INF, warn := true) -> void:
	hordes += 1
	pending += maxi(many, 3)
	spots = _from_where(near)
	pending_wait = value("horde_warning") if warn else 0.0
	_fight = 8.0
	if warn:
		world.horde_comes(spots[0] if not spots.is_empty() else world.level.start)


func _send(delta: float) -> void:
	if pending <= 0:
		return
	pending_wait -= delta
	if pending_wait > 0.0:
		return
	pending_wait = randf_range(0.22, 0.5)
	var room := most_alive() - world.horde.count()
	if room <= 0:
		_make_room(4)
		return
	if spots.is_empty() or randf() < 0.06 or not spots.any(func(p: Vector3) -> bool: return good(p)):
		spots = _from_where(Vector3.INF)
		if spots.is_empty():
			pending_wait = 1.0
			return
	for i in mini(mini(randi_range(1, 3), pending), room):
		var at: Vector3 = spots[randi() % spots.size()]
		if not good(at):
			continue
		_spawn(Zed.COMMON, at)
		pending -= 1


## Two or three places: mostly behind them, some ahead, some to the side.
func _from_where(near: Vector3) -> Array:
	var r := randf()
	var want := -1 if r < value("from_behind") else 1 if r < value("from_behind") + value("from_ahead") else 0
	var middle := (lead + tail) * 0.5
	var list := []
	for h: Dictionary in _hides:
		if not good(h.at):
			continue
		var by: float = h.along - middle
		var score := randf() * 16.0 + world.nearest_gap(h.at) * 0.25
		if near != Vector3.INF:
			score += (h.at as Vector3).distance_to(near) * 0.8
		elif want == -1 and by > -6.0 or want == 1 and by < 8.0 or want == 0 and absf(by) > 14.0:
			score += 40.0
		list.append([score, h.at])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if list.is_empty():                                         # nowhere to hide: behind any corner then
		for i in 30:
			var p: Survivor = world.any_up()
			if p == null:
				return []
			var a := randf() * TAU
			var at := world.nav.near(p.at + Vector3(cos(a), 0, sin(a)) * randf_range(value("spawn_gap") + 3.0, 38.0))
			if good(at) and absf(at.y - p.at.y) < 9.0:
				return [at]
		return []
	var first: Vector3 = list[0][1]
	var out := [first]
	for l: Array in list.slice(1, 7):
		if out.size() < 3 and (l[1] as Vector3).distance_to(first) < 26.0 and l[0] < list[0][0] + 24.0:
			out.append(l[1])
	return out


## Nobody sees it, nobody stands next to it, and it isn't the other end of the world.
func good(at: Vector3, far := 0.0) -> bool:
	var near := INF
	for p: Survivor in world.people.values():
		if not p.in_play():
			continue
		var d := p.at.distance_to(at)
		near = minf(near, d)
		if d < value("spawn_gap"):
			return false
	if near > (far if far > 0.0 else value("spawn_far")):
		return false
	return not world.seen(at)


func _spawn(kind: int, at: Vector3, rest := &"") -> Zed:
	var a := randf() * TAU
	var p := at + Vector3(cos(a), 0, sin(a)) * randf() * 0.7
	var z := world.horde.spawn(kind, p, randf() * TAU if rest != &"" else _towards(at), rest)
	spawned += 1
	if world.seen(at):
		in_view += 1
	if world.nearest_gap(at) < value("spawn_gap") - 1.5:
		too_close += 1
	return z


func _towards(at: Vector3) -> float:
	var p := world.any_up()
	return atan2(at.x - p.at.x, at.z - p.at.z) if p else 0.0


## Those who stand about somewhere nobody looks make place for those who come running.
func _make_room(many: int) -> void:
	for id: int in world.horde.all.keys():
		if many <= 0:
			return
		var z: Zed = world.horde.all[id]
		if z.kind == Zed.COMMON and z.asleep and world.nearest_gap(z.at) > 22.0 and not world.seen(z.at):
			world.horde.recycle(z)
			many -= 1

# --- Those who stand about ---------------------------------------------------------------------------------------------------------------------------------

func _wanderers(delta: float) -> void:
	_wander_wait -= delta
	if _wander_wait > 0.0:
		return
	_wander_wait = 0.4
	if phase in [PEAK, FADE] or phase == RELAX and stress() > value("relax_calm"):
		return
	var standing := 0
	for id: int in world.horde.all:
		if (world.horde.all[id] as Zed).asleep:
			standing += 1
	var room := mini(int(value("wander_most")) - standing, most_alive() - world.horde.count())
	if room <= 0:
		return
	for i in _roams.size():
		var r: Dictionary = _roams[i]
		if _used.has(i) or r.along > lead + value("ahead") or r.along < tail - 8.0:
			continue
		if world.nearest_gap(r.at) < value("spawn_gap") + 2.0:
			_used[i] = true                                         # they were quicker: it stays empty
			continue
		if world.seen(r.at):
			continue
		_used[i] = true
		var many := int(round(r.many * value("wander_density") * lerpf(0.75, 1.15, clampf(world.headcount() / 5.0, 0.0, 1.0)) * randf_range(0.5, 1.35)))
		for k in mini(many, room):
			var a := randf() * TAU
			var at := world.nav.near(r.at + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * r.wide)
			if absf(at.y - r.at.y) > 1.2 or world.seen(at):
				continue
			var rest: StringName = r.rest if r.rest != &"" else [&"idle0", &"idle0", &"idle1", &"idle2", &"idle2", &"feed", &"sit", &"lie"][randi() % 8]
			_spawn(Zed.COMMON, at, rest)
			room -= 1
		return


## What is left behind is used again further on.
func _recycle() -> void:
	if Engine.get_physics_frames() % 30 != 0:
		return
	for id: int in world.horde.all.keys():
		var z: Zed = world.horde.all.get(id)
		if z == null or z.kind >= Zed.CARL:
			continue
		var gap := world.nearest_gap(z.at)
		if gap < 28.0 and z.stuck < 9.0:
			continue
		if z.stuck > 9.0 and gap > value("spawn_gap") and not world.seen(z.at):                 # it can't get to anybody
			world.horde.recycle(z)
			pending += 1 if z.hunts and phase in [BUILD, PEAK] else 0       # never into a break
			spots = [] if z.hunts else spots
			continue
		var a := world.level.along(z.at, tail)
		if (a < tail - value("behind") and gap > 30.0 or gap > value("spawn_far") + 26.0) and not world.seen(z.at):
			world.horde.recycle(z)

# --- Special ones ---------------------------------------------------------------------------------------------------------------------------------------------------

func _specials(delta: float) -> void:
	if phase != BUILD and event.is_empty() or phase == PEAK:
		return
	var lone := _runaway()
	next_special -= delta * (2.2 if lone else 1.0) * push()
	if next_special > 0.0:
		return
	var most := clampi(int(ceilf(value("specials_alive") * world.headcount() * 0.7)), 1, 5)
	var now := world.horde.specials()
	if now.size() >= most:
		next_special = 4.0
		return
	next_special = randf_range(value("special_every_min"), value("special_every_max")) / sqrt(maxf(world.headcount() * 0.6, 1.0))
	var kinds: Array = world.level.specials.duplicate()
	for z: Zed in now:
		kinds.erase(z.kind)
	if kinds.size() > 1:
		kinds.erase(_last_special)
	if kinds.is_empty():
		return
	if lone:
		for k: int in [Zed.TOW, Zed.PRETENDER]:
			if k in kinds and randf() < 0.6:
				kinds = [k]
	send_special(kinds[randi() % kinds.size()], lone.at if lone else Vector3.INF)


func send_special(kind: int, near := Vector3.INF) -> Zed:
	var best := Vector3.INF
	var low := INF
	for h: Dictionary in _hides:
		if not good(h.at):
			continue
		var score := randf() * 12.0 + absf(world.nearest_gap(h.at) - 24.0) * 0.4 + absf(h.along - lead) * (0.1 if kind != Zed.PRETENDER else 0.02)
		if kind == Zed.PRETENDER and h.along < lead:
			score += 15.0                                             # stands on the way, not behind them
		if near != Vector3.INF:
			score += near.distance_to(h.at) * 0.5
		if score < low:
			low = score
			best = h.at
	if best == Vector3.INF:
		next_special = 3.0
		return null
	_last_special = kind
	var z := _spawn(kind, best)
	world.special_comes(z)
	return z


## Somebody who has left the others, either way.
func _runaway() -> Survivor:
	if world.headcount() < 2:
		return null
	for p: Survivor in world.people.values():
		if not p.is_up():
			continue
		var near := INF
		for o: Survivor in world.people.values():
			if o != p and o.in_play():
				near = minf(near, o.at.distance_to(p.at))
		if near < INF and near > value("runaway"):
			return p
	return null

# --- The big ones -------------------------------------------------------------------------------------------------------------------------------------------------------

## Which of them stands where is settled when the map begins: a big one, a quiet one, or nobody; never the same as last time.
func _place_bosses() -> void:
	var last := int(Game.profile.get("last_boss", -1)) if not Game.testing else -1
	for s: Dictionary in world.level.boss_spots:
		var bag := [Zed.CARL, Zed.WATCHMAN]
		if randf() > value("boss_chance"):
			bag = [0]
		bag.erase(last)
		var k: int = bag[randi() % bag.size()] if not bag.is_empty() else 0
		if s.has("only") and k != 0 and k not in s.only:
			k = s.only[0] if s.only[0] != last else 0
		last = k
		bosses.append({"along": s.along, "at": s.at, "yaw": s.yaw, "kind": k, "done": false})
	if not Game.testing:
		Game.profile.last_boss = last


func _bosses() -> void:
	if phase == PEAK or not event.is_empty():
		return
	for b: Dictionary in bosses:
		if b.done or b.kind == 0 or b.along > lead + 48.0:
			continue
		if b.along < lead + 9.0:
			b.done = true
			continue
		if world.seen(b.at) or world.nearest_gap(b.at) < 20.0:
			continue
		b.done = true
		world.horde.spawn(b.kind, b.at, b.yaw, &"idle0")

# --- Fights that belong to the map ------------------------------------------------------------------------------------------------------------------------------------------

## {"name", "waves": how many (0 = until it is ended), "size", "gap", "special": chance of one with each wave}
func begin_event(e: Dictionary) -> void:
	event = {"name": "", "waves": 0, "size": 14, "gap": value("event_gap"), "special": 0.5, "wave": 0, "wait": 3.0}
	event.merge(e, true)
	if phase != BUILD:
		_enter(BUILD)
	_set_music(3)


func end_event() -> void:
	event = {}
	pending = 0
	_enter(FADE)


## Waves with a breath in between: the next one waits until most of the last one is down.
func _event(delta: float) -> void:
	if event.is_empty():
		return
	_fight = 6.0
	if pending > 0 or world.horde.hunting() > 7:
		event.wait = maxf(event.wait, event.gap * (1.25 if form < -0.3 else 1.0))
		event.long = event.get("long", 0.0) + delta
		if event.long < 45.0 or pending > 0:
			return
	event.wait -= delta
	if event.wait > 0.0:
		return
	if event.waves > 0 and event.wave >= event.waves:
		end_event()
		return
	event.wave += 1
	event.long = 0.0
	event.wait = event.gap
	send_horde(int(event.size * crowd() * value("event_horde") * push() * randf_range(0.85, 1.15)), Vector3.INF, event.wave > 1)
	if randf() < event.special and world.horde.specials().size() < clampi(world.headcount(), 1, 4):
		var kinds: Array = world.level.specials.filter(func(k: int) -> bool: return k != _last_special and k != Zed.PRETENDER)
		if not kinds.is_empty():
			send_special(kinds[randi() % kinds.size()])

# --- Things to find ---------------------------------------------------------------------------------------------------------------------------------------------------------------

## Fills the places ahead shortly before somebody gets there, so what lies there fits how they are doing.
func _stock() -> void:
	if Engine.get_physics_frames() % 20 != 0:
		return
	for i in world.level.finds.size():
		var f: Dictionary = world.level.finds[i]
		if _stocked.has(i) or f.along > lead + 70.0:
			continue
		_stocked[i] = true
		world.put_find(i, _what_lies(f))


func _what_lies(f: Dictionary) -> StringName:
	var need := 1.0 - form * 0.35
	var tags: Array = f.what
	if not f.get("sure", false) and randf() > value("items") * clampf(0.52 * need + 0.1 * (world.headcount() - 1) * 0.5, 0.2, 0.95):
		return &""
	var bag := []
	for t: String in tags:
		match t:
			"medical":
				if randf() < value("medical") * need * 1.6 or f.get("sure", false):
					bag.append([&"medkit", &"pills", &"pills", &"shot", &"pills", &"medkit" if form < 0.0 else &"shot", &"paddles" if world.headcount() > 1 else &"pills"][randi() % 7])
			"gadget":
				bag.append([&"lure", &"lure", &"boards", &"wire", &"turret", &"ammobag"][randi() % 6])
			"gun":
				bag.append(Arsenal.PRIMARIES[randi() % Arsenal.PRIMARIES.size()])
			"small":
				bag.append(Arsenal.SECONDARIES[randi() % Arsenal.SECONDARIES.size()])
			"ammo":
				bag.append(&"rounds")
	return bag[randi() % bag.size()] if not bag.is_empty() else &""

# --- Music -------------------------------------------------------------------------------------------------------------------------------------------------------------------------

## 0 nothing, 1 something is wrong, 2 they are coming, 3 all of it.
func _music(delta: float) -> void:
	_fight -= delta
	var n := 0
	var s := stress()
	match phase:
		BUILD:
			n = 1 if phase_time > 12.0 or s > 0.25 else 0
			if _fight > 0.0 or engaged() > 6:
				n = 2
			if s > 0.7 and engaged() > 3 or not event.is_empty():
				n = 3
		PEAK:
			n = 3
		FADE:
			n = 2 if engaged() > 3 else 1
		RELAX:
			n = 0
	for z: Zed in world.horde.bosses():
		if z.phase >= (2 if z.kind == Zed.WATCHMAN else 1) and not (z.kind == Zed.WATCHMAN and z.phase == 4):
			n = 3
	_set_music(n)


func _set_music(n: int) -> void:
	if n != music:
		music = n
		Net.tell("music", [n])
