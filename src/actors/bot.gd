## Plays a Player at the host: a teammate when there are too few people, or a whole team in the tests. It sees what a player
## could see, turns its aim at a human pace, and gets nothing for free.
class_name Bot
extends RefCounted

const PRESETS := {
	&"rick": [{"primary": "lever", "secondary": "sixer", "medical": "medkit", "gadget": "lure"}, {"primary": "deputy", "secondary": "sixer", "medical": "pills", "gadget": "lure"}, {"primary": "pump", "secondary": "machete", "medical": "shot", "gadget": "wire"}],
	&"affy": [{"primary": "pump", "secondary": "pipe", "medical": "medkit", "gadget": "boards"}, {"primary": "stitcher", "secondary": "nine", "medical": "pills", "gadget": "turret"}, {"primary": "potato", "secondary": "pipe", "medical": "medkit", "gadget": "ammobag"}],
	&"moist": [{"primary": "baler", "secondary": "nine", "medical": "medkit", "gadget": "ammobag"}, {"primary": "yardsale", "secondary": "axe", "medical": "pills", "gadget": "lure"}, {"primary": "pump", "secondary": "nine", "medical": "shot", "gadget": "turret"}],
	&"bd": [{"primary": "rattler", "secondary": "machete", "medical": "shot", "gadget": "wire"}, {"primary": "goodbye", "secondary": "nine", "medical": "pills", "gadget": "wire"}, {"primary": "threepiece", "secondary": "machete", "medical": "medkit", "gadget": "lure"}],
	&"bunny": [{"primary": "yardsale", "secondary": "pipe", "medical": "medkit", "gadget": "lure"}, {"primary": "pump", "secondary": "axe", "medical": "pills", "gadget": "boards"}, {"primary": "stitcher", "secondary": "nine", "medical": "shot", "gadget": "lure"}],
	&"tdog": [{"primary": "stitcher", "secondary": "axe", "medical": "medkit", "gadget": "ammobag"}, {"primary": "deputy", "secondary": "nine", "medical": "medkit", "gadget": "boards"}, {"primary": "baler", "secondary": "pipe", "medical": "pills", "gadget": "turret"}],
	&"lapper": [{"primary": "deputy", "secondary": "nine", "medical": "medkit", "gadget": "turret"}, {"primary": "goodbye", "secondary": "sixer", "medical": "pills", "gadget": "wire"}, {"primary": "rattler", "secondary": "nine", "medical": "paddles", "gadget": "turret"}],
}

var p: Player
var w: World
var me: Survivor
# What the Player reads:
var move := Vector3.ZERO
var sprint := false
var fire := false
var aim := false
# How it plays:
var skill := 0.55                     ## 0 can't hit a barn .. 1 hardly misses
var lead := false                     ## goes for the map's goals by itself (tests)
var style := ""                       ## "idle": stays where it is; "runaway": doesn't wait for anybody
var pace := 1.0                       ## tests: how fast the one in front goes on

var _way: Array = []
var _i := 0
var _again := 0.0
var _think := 0.0
var _foe: Zed
var _foe_since := 0.0
var _wander := Vector2.ZERO
var _stuck := 0.0
var _last := Vector3.ZERO
var _goal := Vector3.INF
var _near := 2.5
var _thing: Thing
var _job := ""                        ## "help", "thing", "follow", "flee", "heal"
var _mate: Survivor
var _burst := 0.0
var _rest := 0.0
var _lost := 0.0
var _said_done := 0.0
var jumps := 0
var _thing_was := 0
var _since := 0.0
var _worked := 0.0
var _freeing := 0.0                   ## how long a friend has been held
var _free_think := 0.0
var _free_at := Vector3.ZERO
var _skip := {}                       ## things it couldn't get to -> until when


static func loadout(who: StringName) -> Dictionary:
	return PRESETS[who][0]


func setup(player: Player) -> void:
	p = player
	w = p.world
	me = w.people[p.pid]


func think(delta: float) -> void:
	move = Vector3.ZERO
	sprint = false
	fire = false
	aim = false
	if p.state in [Survivor.DEAD, Survivor.WAITING] or w.frozen:
		return
	_again -= delta
	_think -= delta
	_burst -= delta
	_rest -= delta
	if _think <= 0.0:
		_think = randf_range(0.14, 0.24)
		_look_round()
		if p.state == Survivor.UP and p.held_by == 0:
			_decide()
	_shoot(delta)
	if p.state == Survivor.HANG or p.held_by > 0:
		return
	if p.state == Survivor.DOWN:
		if p.can_save_self() and p.healing() < 0.0:
			p.start_heal()
		return
	_step(delta)
	_mind_self()

# --- What is there ------------------------------------------------------------------------------------------------------------------------------

func _look_round() -> void:
	var best: Zed
	var low := INF
	var eye := p.eyes()
	var held := Arsenal.is_gun(p.held())
	for id: int in w.horde.all:
		var z: Zed = w.horde.all[id]
		var d := z.at.distance_to(p.position)
		if d > 34.0:
			continue
		if z.kind == Zed.WATCHMAN and z.phase < 2 or z.kind == Zed.CARL and z.phase == 0:
			continue                                                       # lets sleeping dogs lie
		if z.asleep and (d > 11.0 or _job == "follow" and d > 7.0) and not lead:
			continue
		if z.kind == Zed.PRETENDER and z.phase == 0 and d > 12.0:
			continue
		var v := d
		if z.mem.has("has"):
			v -= 30.0
		elif z.kind != Zed.COMMON:
			v -= 7.0
		if z.asleep:
			v += 12.0
		if z.state == Zed.FLOORED:
			v += 4.0
		if z == _foe:
			v -= 3.0 if not z.mem.has("has") else 0.0
		if z.prey == p.pid:
			v -= 2.0
		if v < low and w.clear(eye, z.middle()):
			low = v
			best = z
	if best != _foe:
		_foe = best
		_foe_since = 0.0
	if not held and _foe and _foe.at.distance_to(p.position) > 5.0 and p.spare + p.mag[0] > 0:
		p.swap(0)


func _shoot(delta: float) -> void:
	var z := _foe
	if z == null or not is_instance_valid(z) or not z.alive() or not w.horde.all.has(z.id):
		_foe = null
		if move.length() > 0.1:
			_turn(atan2(-move.x, -move.z), -0.03, 5.0, delta)
		return
	_foe_since += delta
	var from := p.eyes()
	var d := z.at.distance_to(p.position)
	# Where it points: the body of it, the head for those who can; sways as a hand does.
	_wander = _wander.lerp(Vector2(randfn(0, 1), randfn(0, 1)) * lerpf(0.085, 0.012, skill), 1.0 - exp(-4.0 * delta))
	var at := z.middle()
	if skill > 0.5 and d < 22.0 and z.kind == Zed.COMMON:
		at = z.joint(People.HEAD) + Vector3(0, 0.1, 0)
	match z.kind:
		Zed.FRY:
			if z.phase == 1:
				at = z.joint(People.HEAD) + Vector3(0, 0.75, 0)
		Zed.TOW:
			if z.phase == 3 and z.mem.has("has") and w.people.has(z.mem.has):
				if not w.clear(from, at):                                      # only the cable shows
					at = w.people[z.mem.has].chest().lerp(z.joint(People.HAND_R), 0.35)
		Zed.CARL:
			at = z.joint(People.CHEST) + z.global_basis.z * 0.5
	at += z.vel * 0.05
	var way := (at - from).normalized()
	var yaw := atan2(-way.x, -way.z) + _wander.x
	var pitch := asin(clampf(way.y, -1.0, 1.0)) + _wander.y
	_turn(yaw, pitch, lerpf(5.0, 13.0, skill), delta)
	var off := p.look_way().angle_to(way)
	aim = d > 9.0 and Arsenal.is_gun(p.held())
	if p.held_by > 0:
		return
	if _foe_since < lerpf(0.5, 0.16, skill):
		return
	var close_up := not Arsenal.is_gun(p.held())
	var size := atan2(0.32 * z.size, maxf(d, 0.5)) + 0.02
	if z.kind == Zed.WATCHMAN and z.phase < 2:
		return
	var holds := z.mem.has("has")                                           # whoever it has got is always in the line: shoot anyway
	if off < size * lerpf(3.0, 1.35, skill) * (1.5 if holds else 1.0) and (d < 2.4 if close_up else holds or _friend_clear(from, way, d)):
		if _rest <= 0.0:
			fire = true
			if _burst <= 0.0:
				_burst = randf_range(0.5, 1.4)
				_rest = randf_range(0.1, 0.3) if d > 8.0 else 0.0
	if d < 2.1 and p.state == Survivor.UP:
		var n := 0
		for o: Zed in w.horde.around(p.position, 2.2):
			if o.state != Zed.FLOORED:
				n += 1
		if n >= (2 if skill > 0.4 else 3) and p.shoves_left() > 1 and randf() < 4.0 * delta * (0.5 + skill):
			p.shove()
	if p.wait <= 0.0 and (w.horde.around(p.position, 7.0).size() > 5 or p.health() < 40.0) and w.fight() and randf() < delta:
		p.use_ability()


func _friend_clear(from: Vector3, way: Vector3, d: float) -> bool:
	return w.friend_in_line(p.pid, from, way, d) == null


func _turn(yaw: float, pitch: float, quick: float, delta: float) -> void:
	p.yaw = lerp_angle(p.yaw, yaw, 1.0 - exp(-quick * delta))
	p.pitch = lerpf(p.pitch, pitch, 1.0 - exp(-quick * delta))

# --- What to do ------------------------------------------------------------------------------------------------------------------------------------

func _leader() -> Survivor:
	var best: Survivor
	var top := -INF
	for o: Survivor in w.people.values():
		if o == me or not o.in_play():
			continue
		var v := o.along + (1000.0 if o.pid > 0 else 0.0) + (500.0 if w.mine.has(o.pid) and w.mine[o.pid].brain and w.mine[o.pid].brain.lead else 0.0)
		if v > top:
			top = v
			best = o
	return best


func _decide() -> void:
	_mate = null
	_thing = null
	_job = "follow"
	var boss := _leader()
	var engaged := w.horde.around(p.position, 9.0).filter(func(z: Zed) -> bool: return not z.asleep and z.state != Zed.FLOORED).size()
	# Somebody needs a hand.
	if _free_somebody():
		return
	_freeing = 0.0
	var low := INF
	for o: Survivor in w.people.values():
		if o == me:
			continue
		var d := o.at.distance_to(p.position)
		if o.state in [Survivor.DOWN, Survivor.HANG] and o.held_by == 0 and d < low and d < 45.0 and not _somebody_closer(o, d):
			if engaged > 3 and d > 3.0 and skill < 0.9:
				continue
			low = d
			_mate = o
	if _mate:
		_job = "help"
		_go(_mate.at if _mate.state == Survivor.DOWN else w.nav.near(_mate.at + Vector3(0, 1.9, 0)), 1.3)
		return
	for i: int in w.level._closet_nodes:
		var t: Thing = w.level._closet_nodes[i].thing
		if t.enabled and t.global_position.distance_to(p.position) < (60.0 if lead else 22.0):
			_use(t)
			return
	var meet := w.level.gather()
	var going: bool = boss != null and not lead and not meet.is_empty() and ((meet.in as AABB).has_point(boss.at + Vector3(0, 0.3, 0)) or (meet.in as AABB).grow(6.0).has_point(boss.at))
	for t: Thing in meet.get("up", []):                       # missed the truck
		if p.position.y < 1.5 and t.global_position.distance_to(p.position) < 40.0 and (_thing not in meet.up or _thing == t):
			_use(t)
			return
	if engaged < 3 and not going and _wants():
		return
	if style == "idle":
		_go(p.position, 9.0)
		return
	if lead or boss == null or boss.pid < 0 and not _led():
		var g := w.level.goal()
		if g.get("thing") and is_instance_valid(g.thing) and g.thing.enabled:
			_use(g.thing)
			return
		if style != "runaway" and not w.level.goal().get("rush", false):                                   # waits for the others, and until it's quiet enough
			var far := 0.0
			for o: Survivor in w.people.values():
				if o != me and o.in_play():
					far = maxf(far, o.at.distance_to(p.position))
			if far > 16.0 or engaged > int(4 * pace) + 1:
				_go(p.position, 9.0)
				return
		_go(g.at, g.get("near", 1.0))
		return
	var n := absi(p.pid) + 1
	var a := n * 2.3
	if going:
		_go(w.nav.near(meet.at + Vector3(cos(a), 0, sin(a)) * 1.6), 1.0)                          # everybody in
		sprint = p.position.distance_to(meet.at) > 6.0
		return
	var behind := Vector3(sin(boss.yaw), 0, cos(boss.yaw)).rotated(Vector3.UP, 0.75 * (1 if n % 2 else -1))
	var spot := w.nav.near(boss.at + behind * (1.8 + 0.8 * (n % 3)) + Vector3(cos(a), 0, sin(a)) * 0.4)
	if absf(spot.y - boss.at.y) > 1.5 or spot.distance_to(boss.at) > 6.0:
		spot = boss.at
	_go(spot, 1.6 if boss.vel.length() > 1.0 else 3.2)
	if p.position.distance_to(boss.at) > 11.0:
		sprint = true


## Something has hold of a friend. Nothing matters more: shoots it from wherever it can be seen, and keeps closing in on it
## or on the friend meanwhile, whichever there is a way to. Up close it shoves, or pulls the friend loose.
func _free_somebody() -> bool:
	var o: Survivor
	var low := 60.0
	for q: Survivor in w.people.values():
		if q != me and q.held_by > 0 and w.horde.all.has(q.held_by) and q.at.distance_to(p.position) < low:
			low = q.at.distance_to(p.position)
			o = q
	if o == null:
		return false
	var z: Zed = w.horde.all[o.held_by]
	_job = "free"
	_freeing += 0.19
	sprint = true
	if p.healing() >= 0.0:
		p._stop_all()
	if z.at.distance_to(p.position) < 2.7 and absf(z.at.y - p.position.y) < 1.5 and p.shoves_left() > 0:
		p.yaw = atan2(p.position.x - z.at.x, p.position.z - z.at.z)
		p.shove()
		return true
	if low < 2.1:
		_mate = o
		_go(p.position, 1.0)
		return true
	# To it if one can get there, else to the friend: whoever is pulled ends up at its feet anyway.
	if _free_think < w.clock:
		_free_think = w.clock + 0.8
		_free_at = o.at
		for to: Vector3 in [z.at, o.at]:
			var way := w.nav.way(p.position, to, true)
			if not way.is_empty() and (way[-1][0] as Vector3).distance_to(to) < 2.0:
				_free_at = to
				break
	_go(_free_at, 1.2)
	# Can't get there and can't see it: nobody is left hanging because of a fence.
	if _freeing > 4.0 and not w.clear(p.eyes(), z.middle()) and not _watched(p.position):
		for k in 16:
			var a := k * PI / 4
			var mid := o.at if k < 8 else z.at
			var at := w.nav.near(mid + Vector3(cos(a), 0, sin(a)) * 2.0)
			if at.distance_to(mid) < 3.0 and absf(at.y - mid.y) < 1.5 and not _watched(at):
				_put(at)
				_freeing = 0.0
				break
	return true


## Does a human look at that place?
func _watched(at: Vector3) -> bool:
	for o: Survivor in w.people.values():
		if o.pid < 0 or not o.in_play():
			continue
		var d := at + Vector3(0, 1.0, 0) - o.eyes()
		if d.length() < 2.0 or d.normalized().dot(o.look()) > 0.35 and w.clear(o.eyes(), at + Vector3(0, 1.0, 0)):
			return true
	return false


func _put(at: Vector3) -> void:
	p.position = at + Vector3(0, 0.1, 0)
	p._top = at.y
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	_way = []


func _led() -> bool:
	return w.people.values().any(func(o: Survivor) -> bool: return o != me and w.mine.has(o.pid) and w.mine[o.pid].brain and w.mine[o.pid].brain.lead and o.in_play())


func _somebody_closer(o: Survivor, d: float) -> bool:
	for q: Survivor in w.people.values():
		if q != me and q != o and q.pid < 0 and q.able() and q.at.distance_to(o.at) < d - 0.5:
			return true
	return false


## Something close by that it could use.
func _wants() -> bool:
	var need_ammo := me.ammo < 0.45
	for id: int in w.pieces.items:
		var t: Thing = w.pieces.items[id]
		var d := t.global_position.distance_to(p.position)
		if d > 9.0 or absf(t.global_position.y - p.position.y) > 1.6:
			continue
		var k := w.pieces.kind_of(id)
		if k == &"rounds" and me.ammo < 0.6 or Arsenal.MEDICAL.has(k) and k != &"paddles" and p.kit.medical == &"" and _human_has() or Arsenal.GADGETS.has(k) and p.kit.gadget == &"" and _human_has():
			if _reach(t):
				if w.clock - _since > 9.0:
					_skip[t.get_instance_id()] = w.clock + 30.0
					_thing_was = 0
					continue
				_use(t)
				return true
	if need_ammo:
		for n in w.get_tree().get_nodes_in_group("piles"):
			var t := n as Thing
			if t.enabled and t.global_position.distance_to(p.position) < 24.0 and _reach(t) and w.clock - _since < 20.0:
				_use(t)
				return true
	return false


## The people who sit there get first pick.
func _human_has() -> bool:
	for o: Survivor in w.people.values():
		if o.pid > 0 and o.in_play() and (o.medical == &"" or o.gadget == &"") and o.at.distance_to(p.position) < 25.0 and not (w.mine.has(o.pid) and w.mine[o.pid].brain):
			return false
	return true


## False when there is no way to it just now.
func _reach(t: Thing) -> bool:
	var id := t.get_instance_id()
	if _skip.get(id, 0.0) > w.clock:
		return false
	if _thing_was == id:
		return true
	var way := w.nav.way(p.position, t.global_position, true)
	var last: Vector3 = way[-1][0] if not way.is_empty() else p.position
	if Vector2(last.x - t.global_position.x, last.z - t.global_position.z).length() > 1.5 or absf(last.y - t.global_position.y) > 1.7 or w.nav.length(way) > 26.0:
		_skip[id] = w.clock + 8.0
		return false
	_thing_was = id
	_since = w.clock
	return true


func _use(t: Thing) -> void:
	_job = "thing"
	_thing = t
	_go(t.global_position, minf(t.reach - 0.5, 1.5))


func _mind_self() -> void:
	if not p.is_free() or p.healing() >= 0.0:
		return
	var near := w.horde.around(p.position, 7.0).filter(func(z: Zed) -> bool: return not z.asleep).size()
	if p.health() < (45.0 if p.kit.medical != &"medkit" else 38.0) and p.can_heal() and near < 2:
		p.start_heal()
	elif near == 0 and Arsenal.is_gun(p.held()) and p.rounds() < int(p.gun().mag) * 0.6:
		p.reload()
	elif near == 0 and p.slot == 1 and p.spare + p.mag[0] > 20:
		p.swap(0)
	elif near > 9 and p.gadgets > 0 and p.kit.gadget in [&"lure", &"turret"] and randf() < 0.004:
		p.use_gadget()
	elif near > 7 and p.kit.medical == &"shot" and randf() < 0.004:
		p.start_heal()
	for i in range(w.pieces.pools.size()):                               # out of the fire
		var q: Dictionary = w.pieces.pools[i]
		if Vector2(q.at.x - p.position.x, q.at.z - p.position.z).length() < q.wide + 0.5 and absf(q.at.y - p.position.y) < 1.0:
			move = (p.position - q.at) * Vector3(1, 0, 1)
			move = move.normalized() if move.length() > 0.1 else Vector3.RIGHT
			sprint = false

# --- Getting there ---------------------------------------------------------------------------------------------------------------------------------------

func _go(at: Vector3, near: float) -> void:
	if at.distance_to(_goal) > 1.5 or _again <= 0.0:
		_goal = at
		_again = randf_range(0.7, 1.1)
		if p.position.distance_to(at) > near:
			_way = w.nav.way(p.position, at, true)
			_i = 1 if _way.size() > 1 else 0
		else:
			_way = []
	_near = near


func _step(delta: float) -> void:
	var gap := _goal - p.position
	var there := Vector2(gap.x, gap.z).length() < _near and absf(gap.y) < 1.8
	if there or _goal == Vector3.INF:
		_stuck = 0.0
		if _mate:
			var d := (_mate.at - p.position)
			if p.mate == null:
				p.mate = _mate
				p.mate_need = "free" if _mate.held_by > 0 else "up" if _mate.state == Survivor.DOWN else "pull"
			if d.length() > 0.2 and (_foe == null or _foe.at.distance_to(p.position) > 3.0):
				_turn(atan2(-d.x, -d.z), -0.5, 8.0, delta)
			if p.work(delta):
				p.mate = null
			return
		p.mate = null
		if _thing and is_instance_valid(_thing) and _thing.enabled:
			p.target = _thing
			if w.clock > _worked and p.work(delta):
				_worked = w.clock + 1.2
			return
		p._use = 0.0
		if _foe and _foe.at.distance_to(p.position) < 3.2 and _foe.state != Zed.FLOORED and _foe.kind != Zed.COMMON:           # some room
			move = (p.position - _foe.at) * Vector3(1, 0, 1)
			move = move.normalized() * 0.8
		return
	p._use = 0.0
	p.mate = null
	if _way.is_empty():
		move = Vector3(gap.x, 0, gap.z).normalized()
	else:
		while _i < _way.size() - 1:
			var q: Vector3 = _way[_i][0]
			var flat := Vector2(q.x - p.position.x, q.z - p.position.z).length()
			if flat < 0.55 and q.y - p.position.y < 0.8 and p.position.y - q.y < (2.0 if p.is_on_floor() else 0.8):
				_i += 1
			else:
				break
		var next: Vector3 = _way[mini(_i, _way.size() - 1)][0]
		var by: Dictionary = _way[_i - 1][1] if _i > 0 and _i <= _way.size() else {}
		move = ((next - p.position) * Vector3(1, 0, 1))
		move = move.normalized() if move.length() > 0.05 else Vector3.ZERO
		if _i >= _way.size() - 1 and Vector2(next.x - p.position.x, next.z - p.position.z).length() < 0.6:          # the way ends here, on top of something
			move = Vector3(gap.x, 0, gap.z).normalized()
		if not by.is_empty():
			if by.kind == Nav.DROP:
				p._jumped = true                                                   # meant to
				if p.is_on_floor() and _stuck > 0.25:
					p.jump()
			elif by.kind == Nav.VAULT and p.is_on_floor() and p.velocity.length() > 0.5:
				p.yaw = atan2(-move.x, -move.z)
				p.jump()
	var dist := p.position.distance_to(_goal)
	sprint = sprint or dist > 7.0 and (_foe == null or _foe.at.distance_to(p.position) > 14.0 or _job in ["help", "free"])
	if sprint and _foe == null:
		_turn(atan2(-move.x, -move.z), -0.03, 9.0, delta)
	# A shut door, or something else in the way.
	var b := w.nav.blocked(p.position, p.position + move * 1.3)
	if not b.is_empty() and b.id >= 1000 and b.id < 5000 and w.st.doors.get(b.id - 1000, 1) == 0 and _said_done < w.clock:
		_said_done = w.clock + 0.6
		Net.ask("door", [p.pid, b.id - 1000])
	if Vector2(p.position.x - _last.x, p.position.z - _last.z).length() > 0.25 or absf(p.position.y - _last.y) > 1.6:
		_last = p.position
		_stuck = 0.0
	else:
		_stuck += delta
	if _stuck > 0.7:
		move = move.rotated(Vector3.UP, 1.1 * (1 if int(w.clock * 0.8) % 2 else -1))
		if _stuck > 1.2 and fposmod(_stuck, 0.9) < delta * 1.5:
			jumps += 1
			p.jump()
		_again = 0.0
	# Hopelessly behind and nobody is looking: catches up.
	_lost = _lost + delta if _stuck > 3.0 or dist > 45.0 else 0.0
	if _lost > 3.5 and not lead:
		var boss := _leader()
		if boss and (p.position.distance_to(boss.at) > 25.0 or _stuck > 5.0):
			var at := w.nav.near(boss.at + Vector3(sin(boss.yaw), 0, cos(boss.yaw)) * 3.0)
			if at.distance_to(boss.at) < 7.0 and absf(at.y - boss.at.y) < 1.5:
				_put(at)
			_lost = 0.0
