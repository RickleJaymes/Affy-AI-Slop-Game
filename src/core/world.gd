## One level with everybody in it. Players ask (on_ask, at the host), the host decides and tells (on_tell, everywhere).
class_name World
extends Node3D

const TEAM := 4                          ## the computer fills up to this many

var map: StringName = &"base"
var level_no := 1                        ## how hard: index into Data.LEVELS
var serial := 0
var seed_ := 0
var level: Level
var nav := Nav.new()
var horde: Horde
var director: Director
var pieces: Pieces
var shots: Shots
var hud: Hud
var people := {}                         ## pid -> Survivor; below zero: the computer plays
var mine := {}                           ## pid -> Player: who is run on this computer
var friends := {}                        ## pid -> Friend
var player: Player                       ## whoever sits here
var st := {}                             ## what has happened; kept in step everywhere, sent to whoever joins
var over := false
var caught_up := true
var frozen := false
var friendly := false                    ## bullets hurt friends whatever the difficulty says
var fan_hit := {}
var helped := {}                         ## pid -> seconds: somebody is helping that one
var clock := 0.0
var _help_wait := 0.0
var _lost_for := 0.0
var _said := {}
var _say_wait := 0.0
var _voices: Array[int] = []
var _next := 20000
var _revealed := 0.0
var _mystats := false


func build(l: Dictionary) -> void:
	map = l.map
	serial = l.serial
	seed_ = l.seed
	level_no = l.hard
	friendly = Game.run.get("friendly", false)
	st = {"items": {}, "gadgets": {}, "doors": {}, "spent": {}, "score": {}, "scrap": {}, "notes": {}, "secrets": {}, "eggs": [], "level": {}, "shut": {}, "start": 0}
	hud = Hud.new()
	hud.world = self
	add_child(hud)
	pieces = Pieces.new()
	pieces.setup(self)
	add_child(pieces)
	shots = Shots.new()
	add_child(shots)
	level = Level.of(map)
	level.name = "Level"
	add_child(level)
	level.setup(self)
	horde = Horde.new()
	horde.name = "Horde"
	horde.world = self
	horde.nav = nav
	add_child(horde)
	director = Director.new()
	add_child(director)
	director.setup(self)
	if not Net.guest:
		for i: int in level.scraps.size():
			st.scrap[i] = false
	caught_up = not Net.guest
	_match_roster()
	Net.changed.connect(_match_roster)
	hud.start()
	level.begin()


func fight() -> bool:
	return map != &"base"


func _exit_tree() -> void:
	nav.close()
	Sound.music(0)

# --- Who is here ------------------------------------------------------------------------------------------------------------------------------

func headcount() -> int:
	return maxi(people.size(), 1)


func person(pid: int) -> Survivor:
	return people.get(pid)


func name_of(pid: int) -> String:
	if pid < 0:
		return Data.CAST[people[pid].who].name if people.has(pid) else "Somebody"
	return Net.name_of(pid)


func color_of(pid: int) -> Color:
	return Data.CAST[people[pid].who].color if people.has(pid) else Color.WHITE


func any_up() -> Survivor:
	for p: Survivor in people.values():
		if p.is_up():
			return p
	for p: Survivor in people.values():
		if p.in_play():
			return p
	return null


func bonus(who: StringName) -> bool:
	for p: Survivor in people.values():
		if p.who == who:
			return true
	return false


func _match_roster() -> void:
	var want := {}
	if Net.active:
		for id: int in Net.roster:
			if Net.roster[id].in_game or id == Net.my_id():
				want[id] = Net.roster[id].character if id != Net.my_id() else Game.character
	else:
		want[1] = Game.character
	if fight():
		var bots: Array = Game.run.get("bots", [])
		for i in bots.size():
			if want.size() < Net.MOST:
				want[-1 - i] = StringName(bots[i])
	for pid: int in people.keys():
		if not want.has(pid):
			_remove(pid)
	for pid: int in want:
		if not people.has(pid):
			_add(pid, want[pid])
		elif people[pid].who != want[pid]:
			people[pid].who = want[pid]
			people[pid].most = Data.CAST[want[pid]].health
			if friends.has(pid):
				(friends[pid] as Friend).dress(want[pid])
			elif mine.has(pid):
				(mine[pid] as Player).become(want[pid])
		if friends.has(pid) and Net.roster.has(pid):
			(friends[pid] as Friend).body.wear(Net.roster[pid].get("hat", ""))
	if director and director.world:
		director.refit()
	if level:
		level.people_changed()


## Host: fills the place of somebody who left, if there are to be computer teammates at all.
func _stand_in() -> void:
	var bots: Array = Game.run.get("bots", [])
	if people.size() >= TEAM or bots.size() >= int(Game.profile.bots):
		return
	var taken := people.values().map(func(p: Survivor) -> StringName: return p.who)
	for id: StringName in Data.ORDER:
		if id not in taken:
			Game.run.bots = bots + [id]
			Game.update()
			_match_roster()
			return


func _add(pid: int, who: StringName) -> void:
	var p := Survivor.new()
	p.pid = pid
	p.who = who
	p.most = Data.CAST[who].health
	p.hp = p.most
	people[pid] = p
	var n := people.size() - 1
	p.at = level.start + level.start_step * float(n % 4) + level.start_row * float(n / 4)
	if fight() and st.start:                                   # the map is under way: next to somebody who is up
		var up := any_up()
		for o: Survivor in people.values():
			if o != p and o.is_up() and (up == p or up == null or o.pid > 0 and up.pid < 0):
				up = o
		if up and up != p:
			p.at = up.at + Vector3(0.4, 0.1, 0.4)
	p.along = level.along(p.at, 0.0)
	if pid == Net.my_id() or pid < 0 and not Net.guest:
		var l := Player.new()
		add_child(l)
		l.setup(self, pid, who, p.at, level.start_yaw, Bot.new() if pid < 0 else null)
		if l.brain:
			(l.brain as Bot).setup(l)
		mine[pid] = l
		p.node = l
		l.body.wear(Game.hat_of(who) if pid > 0 else "")
		if fight():
			l.outfit(Game.loadout(who) if pid > 0 else Bot.loadout(who))
		else:
			l.outfit(Game.loadout(who))
		if fight() and Game.level().get("carry", false) and Game.packs.has(who):
			l.unpack(Game.packs[who])
		if pid > 0:
			player = l
			l.hit_something.connect(hud.hit)
			l.hurt_by.connect(hud.hurt)
	else:
		var f := Friend.new()
		add_child(f)
		f.setup(self, p)
		friends[pid] = f
		p.node = f
		if Net.roster.has(pid):
			f.body.wear(Net.roster[pid].get("hat", ""))


func _remove(pid: int) -> void:
	if not Net.guest and people[pid].held_by != 0:
		let_go(pid)
	if not Net.guest:
		level.gone(pid)
		for m: Dictionary in level.mounts:
			if m.by == pid:
				Net.tell("mount", [m.id, 0])
	people.erase(pid)
	for d: Dictionary in [mine, friends]:
		if d.has(pid):
			(d[pid] as Node).queue_free()
			d.erase(pid)


## Each picture: what a Player here knows of itself goes into what everybody reads.
func local(p: Player) -> void:
	var s: Survivor = people.get(p.pid)
	if s:
		_read(s, p.position, p.velocity, p.yaw, p.pitch, p.low(), p.hp, p.temp, p.held(), p.downs, clampf((p.spare + p.mag[0]) / maxf(p.most_spare(), 1.0), 0.0, 1.0), p.kit.get("medical", &""), p.kit.get("gadget", &"") if p.gadgets > 0 else &"")
		s.traits = p.traits


func _read(s: Survivor, at: Vector3, vel: Vector3, yaw: float, pitch: float, low: bool, hp: float, temp: float, gun: StringName, downs: int, ammo: float, medical: StringName, gadget: StringName) -> void:
	s.at = at
	s.vel = vel
	s.yaw = yaw
	s.pitch = pitch
	s.low = low
	s.hp = hp + temp
	s.temp = temp
	s.gun = gun
	s.downs = downs
	s.ammo = ammo
	s.medical = medical
	s.gadget = gadget


func on_push(sender: int, a: Array) -> void:
	if a.size() < 21 or not a[0] is int or a[0] != sender and not (sender == 1 and a[0] < 0) or not people.has(a[0]) or mine.has(a[0]):
		return
	var s: Survivor = people[a[0]]
	_read(s, a[1], a[2], a[4], a[5], a[6] & 8 != 0, a[7], a[8], a[9], a[16], a[17], a[14], a[15])
	if a.size() > 21 and a[21] is int and a[21] != s.get_meta("mask", 0):
		s.set_meta("mask", a[21])
		s.traits = Growth.unpacked(a[21])
	(friends[a[0]] as Friend).take(a)

# --- Every step ---------------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if frozen:
		return
	clock += delta
	for pid: int in helped.keys():
		helped[pid] -= delta
		if helped[pid] <= 0.0:
			helped.erase(pid)
	_say_wait -= delta
	_help_wait -= delta
	if _revealed > 0.0:
		_revealed -= delta
		for id: int in horde.all:
			(horde.all[id] as Zed).highlight(0.3)
	pieces.tick(delta)
	level.tick(delta)
	if Net.guest or not caught_up:
		return
	for p: Survivor in people.values():
		p.ignored = maxf(p.ignored - delta, 0.0)
		p.wanted = maxf(p.wanted - delta, 0.0)
		p.dead_for = p.dead_for + delta if p.state in [Survivor.DEAD, Survivor.WAITING] else 0.0
	if not fight():
		horde.tick(delta)
		return
	horde.tick(delta)
	if over:
		return
	director.tick(delta)
	_secrets()
	_waiting_rooms()
	_is_it_over(delta)


func _process(delta: float) -> void:
	horde.frame(delta)
	_answer(delta)


## The dead turn up further on, shut in somewhere.
func _waiting_rooms() -> void:
	if Engine.get_physics_frames() % 30 != 0:
		return
	for p: Survivor in people.values():
		if p.state != Survivor.DEAD or p.dead_for < 18.0:
			continue
		var best := -1
		var low := INF
		for i in level.closets.size():
			var c: Dictionary = level.closets[i]
			if st.shut.has(i) or c.along < director.lead + 9.0 or seen(c.at) or nearest_gap(c.at) < 12.0:
				continue
			if c.along < low:
				low = c.along
				best = i
		if best >= 0:
			Net.tell("shut_in", [p.pid, best])


func _is_it_over(delta: float) -> void:
	var left := false
	for p: Survivor in people.values():
		if p.is_up() and (p.held_by == 0 or people.size() == 1 or mine.has(p.pid) and mine[p.pid].brain == null and _alone(p.pid)):
			left = true
		elif p.state == Survivor.DOWN and people.size() == 1 and p.medical != &"":      # can still get up by oneself
			left = true
	_lost_for = 0.0 if left else _lost_for + delta
	if _lost_for > 2.5:
		finish(false)


## Nobody is left who could help.
func _alone(pid: int) -> bool:
	for p: Survivor in people.values():
		if p.pid != pid and p.is_up() and p.held_by == 0:
			return false
	return true


## Host: the map is over one way or the other.
func finish(won: bool) -> void:
	if over:
		return
	for pid: int in people:
		to(pid, "stats", [])
	over = true
	await get_tree().create_timer(0.6).timeout
	if is_inside_tree():
		var names := {}
		for pid: int in people:
			names[pid] = [name_of(pid), people[pid].who]
		Net.tell("over", [won, st.score, clampf(director.lead / maxf(level.length, 1.0), 0.0, 1.0), clock, names])


func score(pid: int, what: String, much: float) -> void:
	if not st.score.has(pid):
		st.score[pid] = {}
	st.score[pid][what] = st.score[pid].get(what, 0.0) + much


func left_safe_room() -> void:
	Net.tell("left_room", [])
	_warn()


## Somebody has paid for the antenna.
func _warn() -> void:
	await get_tree().create_timer(9.0).timeout
	if not is_inside_tree() or not people.values().any(func(p: Survivor) -> bool: return p.traits.has(&"antenna")):
		return
	var big := director.bosses.any(func(b: Dictionary) -> bool: return b.kind != 0 and not b.done)
	hush(4.0)
	Net.tell("line", [&"lapper", "Antenna's got one fat dot ahead of you. That ain't a dot. That's a problem." if big else "Antenna's clean. Nothing big out there. Plenty of small."])


func quiet_now() -> void:
	banter("relax", 0)

# --- Questions -------------------------------------------------------------------------------------------------------------------------------------

func clear(a: Vector3, b: Vector3, mask := 1) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask)).is_empty()


func nearest_gap(at: Vector3) -> float:
	var low := INF
	for p: Survivor in people.values():
		if p.in_play():
			low = minf(low, p.at.distance_to(at))
	return low if low < INF else 99.0


## Could anybody see something that stands there?
func seen(at: Vector3) -> bool:
	for p: Survivor in people.values():
		if not p.in_play():
			continue
		var eye := p.at + Vector3(0, 1.7, 0) - p.look() * 0.3
		for up: float in [1.7, 0.3]:
			var d := at + Vector3(0, up, 0) - eye
			var far := d.length()
			if far > 85.0 or far > 3.0 and d.normalized().dot(p.look()) < 0.42:
				continue
			if clear(eye, at + Vector3(0, up, 0)):
				return true
	return false


func standing_near(at: Vector3, far: float) -> int:
	var n := 0
	for p: Survivor in people.values():
		if p.in_play() and p.at.distance_to(at) < far:
			n += 1
	return n


func dodging(pid: int) -> bool:
	if mine.has(pid):
		return (mine[pid] as Player).dodges()
	return friends.has(pid) and (friends[pid] as Friend).safe()


func friend_in_line(pid: int, from: Vector3, way: Vector3, far: float) -> Survivor:
	var best: Survivor
	var low := far
	for p: Survivor in people.values():
		if p.pid == pid or not p.in_play():
			continue
		var n := Geometry3D.get_closest_points_between_segments(from, from + way * far, p.at + Vector3(0, 0.2, 0), p.eyes())
		var d := from.distance_to(n[0])
		if n[0].distance_to(n[1]) < 0.28 and d < low and d > 0.6:
			low = d
			best = p
	return best


func instant_death() -> bool:
	return false


func bottom(at: Vector3) -> float:
	return level.bottom_at(at)


func drag_at(at: Vector3) -> float:
	return level.drag(at) * pieces.drag(at)


func step_sound(at: Vector3) -> String:
	return level.step_sound(at)


func soft_landing(at: Vector3) -> bool:
	return level.soft(at)


func meant_drop(at: Vector3) -> bool:
	return level.meant(at)


func dark_enough() -> bool:
	return level.dark


func doorway_near(at: Vector3, way: Vector3) -> int:
	var best := -1
	var low := 2.4
	for i in level.openings.size():
		var o: Array = level.openings[i]
		var mid: Vector3 = (o[0] + o[1]) * 0.5
		var d := mid - at
		if absf(d.y) < 1.2 and Vector2(d.x, d.z).length() < low and (Vector3(d.x, 0, d.z).normalized().dot(way) > 0.2 or d.length() < 0.7) and not st.gadgets.values().any(func(g: Array) -> bool: return g[0] == &"boards" and g[4] == i):
			low = Vector2(d.x, d.z).length()
			best = i
	return best


func watchable(n: int) -> Survivor:
	var list := people.values().filter(func(p: Survivor) -> bool: return p.in_play() and p.pid != Net.my_id())
	return list[posmod(n, list.size())] if not list.is_empty() else null

# --- Asked by a player here (always with who it is for first) -----------------------------------------------------------------------------------------------

func on_ask(peer: int, what: String, args: Array) -> void:
	if args.is_empty() or not args[0] is int:
		return
	var pid: int = args[0]
	if pid != peer and not (peer == 1 and pid < 0) or not people.has(pid):
		return
	var p: Survivor = people[pid]
	match what:
		"hits":
			_hits(p, args[1], args[2], args[3])
		"shove":
			p.ignored = 0.0
			var n := horde.shove(args[1], args[2], minf(args[3], 3.2), -1.1 if args.size() > 4 and (people.size() == 1 or p.traits.has(&"payback")) else 0.1, pid, (1.5 if p.who == &"bunny" else 1.0) * (1.6 if p.traits.has(&"doorman") else 1.0))
			pieces.shoved(args[1], args[2], args[3], pid)
			if n > 0:
				Net.tell("shoved", [args[1] + args[2]])
		"state":
			_state(p, args[1])
		"help":
			_help(p, args[1], args[2])
		"helping":
			if people.has(args[1]):
				to(args[1], "helped", [])
		"friendly":
			if pid > 0 and people.has(args[1]) and fight():
				var k: float = maxf(Data.FRIENDLY[level_no], 0.3 if friendly else 0.0)
				score(pid, "friendly", args[2] * k)
				hurt(args[1], minf(args[2], 260.0) * k, p.at, 0)
				if randf() < 0.3:
					banter("friendly", args[1])
		"shot_at":
			if args[1] is String or args[1] is StringName:
				level.on_shot(args[1], pid)
			else:
				pieces.shot(args[1], args[2], pid, args[3])
		"lob":
			_lob(pid, args[1], args[2], args[3])
		"reloads":
			banter("reload", pid)
		"seen":
			p.ignored = 0.0
		"ignored":
			p.ignored = maxf(p.ignored, minf(args[1], 3.0))
		"take":
			pieces.taken(p, args[1], args[2], args[3])
		"share":
			_share(p, args[1])
		"shared":                                                 # a friend had no room for it
			drop_item(args[1], p.at, 0.0, args[2])
		"pile":
			to(pid, "ammo", [1.0])
		"door":
			if st.doors.get(args[1], 2) < 2 and p.able():
				Net.tell("door", [args[1], 1 - st.doors[args[1]], p.at])
		"gadget":
			_gadget(p, args[1], args[2], args[3], args[4])
		"unboard":
			if pieces.gadgets.has(args[1]):
				Net.tell("dropped", [args[1]])
				drop_item(&"boards", p.at, 0.0, 1)
		"bag":
			_bag(p, args[1])
		"eat":
			if pieces.gadgets.has(args[1]):
				var cook: Survivor = people.get(pieces.gadgets[args[1]].by)
				Net.tell("dropped", [args[1]])
				to(pid, "mend", [30.0, cook != null and cook.traits.has(&"spicy")])
		"ability":
			_ability(p, args[1], args[2], args[3])
		"patch":
			if people.has(args[1]):
				to(args[1], "patched", [args.size() > 2 and args[2] == true])
				score(pid, "healed", 1)
				banter("heal_friend", args[1])
		"healed":
			pass
		"let_out":
			_let_out(p, args[1])
		"mount":
			if args[1] is int and args[1] < level.mounts.size() and level.mounts[args[1]].by == 0 and p.able():
				Net.tell("mount", [args[1], pid])
		"unmount":
			if args[1] is int and args[1] < level.mounts.size() and level.mounts[args[1]].by == pid:
				Net.tell("mount", [args[1], 0])
		"break_free":
			if p.held_by > 0 and _alone(pid):
				var z: Zed = horde.all.get(p.held_by)
				if z:
					horde.shove(p.at, (z.at - p.at).normalized(), 30.0, 0.9, pid)
				let_go(pid)
		"point":
			Net.tell("point", [pid, args[1], args[2], args[3]])
		"scrap":
			if st.scrap.get(args[1], true) == false:
				Net.tell("scrap", [args[1], pid])
				banter("scrap", pid)
		"read":
			Net.tell("read", [args[1], pid])
		"mystats":
			for k: String in args[1]:
				score(pid, k, args[1][k])
		"again":
			if pid == 1 and over:
				Game.travel(map, Game.level().get("carry", false))
		"next":
			if pid == 1 and over and won and Game.next_map(map) != &"":
				Game.travel(Game.next_map(map), true)
		"home":
			if pid == 1:
				Game.travel(&"base")
		_:
			level.on_ask(p, what, args)


func to(pid: int, what: String, args: Array) -> void:
	if pid < 0:
		if mine.has(pid):
			_to_me(mine[pid], what, args)
	else:
		Net.tell_to(pid, "me", [what] + args)


## Something only one of them needs to know, at the computer that runs that one.
func _to_me(p: Player, what: String, a: Array) -> void:
	match what:
		"hurt":
			p.hurt(a[0], a[1], a[2], a[3], a[4])
		"up":
			p.get_up()
			if people[p.pid].node == p and p.brain == null:
				hud.note("You're up")
		"pulled":
			p.pulled_up()
		"helped":
			helped[p.pid] = 0.6
		"back":
			p.come_back(a[0], a[1], a[2])
		"give":
			p.take(a[0], a[1])
			Sound.at("item_pickup", p.position + Vector3.UP, -6.0, 3.0)
		"gift":
			_gift(p, a[0], a[1], a[2])
		"ammo":
			p.fill(a[0])
			Sound.at("mag_in", p.position + Vector3.UP, -5.0, 3.0)
		"mend":
			p.mend(a[0])
			if a.size() > 1 and a[1]:
				p.rush = maxf(p.rush, 8.0)
			Sound.at("use_eat", p.position + Vector3.UP, -5.0, 3.0)
		"patched":
			p.take_medicine(&"medkit", a.size() > 0 and a[0])
			p.downs = 0
		"round":
			if p.slot == 0 and p.mag[0] < p.most_rounds(0):
				p.mag[0] += 1
			elif p.slot == 1 and Arsenal.is_gun(p.kit.secondary) and p.mag[1] < int(Arsenal.GUNS[p.kit.secondary].mag):
				p.mag[1] += 1
		"carry":
			p.take_case(a[0])
		"carried":
			p.cased = &""
			p._dress()
		"kill":
			p.scored(a[0], a.size() > 1 and a[1])
			if p.brain == null:
				hud.hit(5 if a[0] else 2)
		"note":
			if p.brain == null:
				hud_note(a[0])
		"stats":
			Net.ask("mystats", [p.pid, p.stats])
		"put":
			p.position = a[0]
			p.velocity = Vector3.ZERO
			p.reset_physics_interpolation()

# --- Shooting ---------------------------------------------------------------------------------------------------------------------------------------------

func _hits(p: Survivor, gun: StringName, hits: Array, way: Vector3) -> void:
	if not p.in_play() or p.state == Survivor.HANG or not fight() and map != &"base":
		return
	p.ignored = 0.0
	var g := Arsenal.of(gun)
	var most: float = float(g.get("damage", 90.0)) * float(g.get("pellets", 1)) * 3.1
	for h: Array in hits:
		var z: Zed = horde.all.get(h[0])
		if z == null:
			continue
		var dmg := clampf(h[2], 0.0, most)
		var asleep := z.asleep
		if asleep and Arsenal.MELEE.has(gun):                              # from behind, before it knows
			dmg *= 3.0
		horde.wound(z, dmg, h[1], way, h[3], p.pid, gun)
		score(p.pid, "damage", dmg)
		if not z.alive():
			var head: bool = h[1] == Zed.HEAD
			to(p.pid, "kill", [head, z.kind != Zed.COMMON])
			if head:
				score(p.pid, "heads", 1)
				if bonus(&"rick"):
					to(p.pid, "round", [])


func died(z: Zed, by: int) -> void:
	level.fell(z, by)
	if people.has(by):
		score(by, "kills" if z.kind == Zed.COMMON else "specials" if z.kind < Zed.CARL else "bosses", 1)
		if z.kind != Zed.COMMON:
			banter("special_down", by)
		elif randf() < 0.012:
			banter("kill", by)


func _lob(pid: int, gun: StringName, from: Vector3, v: Vector3) -> void:
	Net.tell("lob", [from, v])
	var at := from
	var t := 0.0
	while t < 5.0:
		var dt := get_physics_process_delta_time()
		t += dt
		v.y -= 13.0 * dt
		var next := at + v * dt
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, Build.WALLS | Build.THINGS))
		if not hit.is_empty():
			at = hit.position + hit.normal * 0.15
			break
		if not horde.probe(at, (next - at).normalized(), at.distance_to(next), 0.1).is_empty():
			at = next
			break
		at = next
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	blast(at, float(Arsenal.GUNS[gun].blast) if Arsenal.GUNS.has(gun) else 4.0, 260.0, pid)


## Host: a bang. Hurts the dead, and the living less.
func blast(at: Vector3, far: float, damage: float, by: int) -> void:
	Net.tell("blast", [at, far])
	horde.blast(at, far, damage, by)
	for p: Survivor in people.values():
		var d := p.chest().distance_to(at)
		if p.in_play() and d < far * 0.75 and clear(at + Vector3(0, 0.3, 0), p.chest()):
			var k: float = 0.16 if p.pid == by or by == 0 else 0.0 if by < 0 else 0.16 * clampf(Data.FRIENDLY[level_no] * 4.0, 0.1, 1.5)
			hurt(p.pid, damage * k * (1.0 - d / far), at, -1, (p.at - at).normalized() * 3.0)
	horde.noise(at, 32.0, by)
	pieces.shaken(at, far * 0.8, by)


func stepped(at: Vector3, speed: float) -> void:
	if not Net.guest and speed > 5.0 and fight():
		horde.noise(at, 5.5, any_up().pid if any_up() else 1)

# --- Being hurt, held, dead and back ----------------------------------------------------------------------------------------------------------------------------

func hurt(pid: int, damage: float, from: Vector3, zid: int, push := Vector3.ZERO, knock := false) -> void:
	var p: Survivor = people.get(pid)
	if p == null or over or not fight():
		return
	if not (zid > 0 and dodging(pid)):
		director.hurt(p, damage)
		score(pid, "taken", damage)
	to(pid, "hurt", [damage, from, zid, push, knock])


func grab(pid: int, zid: int) -> void:
	people[pid].held_by = zid
	director.grabbed(people[pid])
	Net.tell("grab", [pid, zid])
	banter("grabbed", pid)


func let_go(pid: int) -> void:
	if people.has(pid) and people[pid].held_by != 0:
		Net.tell("free", [pid])


## What the one who plays somebody says about that one's state.
func _state(p: Survivor, s: int) -> void:
	Net.tell("state", [p.pid, s])
	if not fight():
		return
	match s:
		Survivor.DOWN:
			director.downed(p)
			score(p.pid, "downs", 1)
			if p.held_by == 0:
				banter("down", p.pid)
		Survivor.HANG:
			director.grabbed(p)
			banter("hang", p.pid)
		Survivor.DEAD:
			if p.held_by:
				let_go(p.pid)
			score(p.pid, "deaths", 1)
			banter("dead", p.pid)


## Before the host has heard of it: the own picture doesn't wait.
func note_state(p: Player) -> void:
	if people.has(p.pid):
		people[p.pid].state = p.state


func help(pid: int, mate: int) -> void:
	helped[mate] = 0.4
	if _help_wait <= 0.0:
		_help_wait = 0.25
		Net.ask("helping", [pid, mate])


func _help(p: Survivor, who: int, need: String) -> void:
	var m: Survivor = people.get(who)
	if m == null or not p.able():
		return
	match need:
		"up":
			if m.state == Survivor.DOWN:
				to(who, "up", [])
				score(p.pid, "saves", 1)
				banter("revived", who)
				if bonus(&"bd"):
					m.ignored = 3.0
		"free":
			var z: Zed = horde.all.get(m.held_by)
			if z and m.at.distance_to(p.at) < 3.5:
				score(p.pid, "saves", 1)
				horde.pulled_off(z, (z.at - p.at).normalized(), p.pid)
		"pull":
			if m.state == Survivor.HANG:
				to(who, "pulled", [])
				score(p.pid, "saves", 1)
		"jump":
			if m.state == Survivor.DEAD:
				to(who, "back", [m.at, 1.0 if p.traits.has(&"charge") else 0.5, false])
				score(p.pid, "saves", 1)
				Net.tell("zap", [m.at])
				banter("jumped", who)


func _let_out(_p: Survivor, room: int) -> void:
	for pid: int in people:
		if people[pid].shut_in == room and people[pid].state == Survivor.WAITING:
			Net.tell("out", [pid, room])
			to(pid, "back", [level.closets[room].out, 0.5, true])
			score(_p.pid, "saves", 1)
			banter("let_out", pid)
			return

# --- Giving, putting down, abilities --------------------------------------------------------------------------------------------------------------------------------

func drop_item(kind: StringName, at: Vector3, yaw: float, n: int) -> void:
	if kind == &"" or n <= 0:
		return
	_next += 1
	Net.tell("item", [_next, kind, at, yaw, n])


## Director: what lies in a place.
func put_find(i: int, kind: StringName) -> void:
	if kind != &"":
		Net.tell("item", [i, kind, level.finds[i].at, level.finds[i].yaw, int(Arsenal.GADGETS.get(kind, {}).get("count", 1))])


func _share(p: Survivor, kind: StringName) -> void:
	var best: Survivor
	var low := 3.2
	for o: Survivor in people.values():
		if o != p and o.is_up() and o.at.distance_to(p.at) < low and (o.medical == &"" if Arsenal.MEDICAL.has(kind) else o.gadget == &""):
			low = o.at.distance_to(p.at)
			best = o
	if best == null:
		to(p.pid, "give", [kind, 1])
		to(p.pid, "note", ["nobody"])
		return
	to(best.pid, "gift", [kind, 1, p.pid])
	score(p.pid, "gifts", 1)


func _gift(p: Player, kind: StringName, n: int, from: int) -> void:
	p.take(kind, n)
	if p.brain == null:
		hud.note("%s gave you: %s" % [name_of(from), Arsenal.title(kind)])
		Sound.ui("item_pickup", -8.0)


func _gadget(p: Survivor, kind: StringName, at: Vector3, way: Vector3, extra: Variant) -> void:
	if not p.in_play() or kind == &"boards" and (not extra is int or extra < 0 or extra >= level.openings.size()):
		return
	_next += 1
	Net.tell("placed", [_next, kind, at, way, p.pid, extra])


func _bag(p: Survivor, id: int) -> void:
	var g: Dictionary = pieces.gadgets.get(id, {})
	var by: Survivor = people.get(g.get("by", 0))
	var each := 2 if by and by.traits.has(&"bags") else 1
	if g.is_empty() or g.used.get(p.pid, 0) >= each:
		to(p.pid, "note", ["bag"])
		return
	g.used[p.pid] = g.used.get(p.pid, 0) + 1
	to(p.pid, "ammo", [1.0])
	if g.used.size() >= people.size() and g.used.values().min() >= each:
		Net.tell("dropped", [id])


func _ability(p: Survivor, who: StringName, at: Vector3, way: Vector3) -> void:
	if who != p.who or not fight():
		return
	Net.tell("ability", [p.pid, who])
	match who:
		&"affy":
			_next += 1
			Net.tell("placed", [_next, &"decoy", at, way, p.pid, 0])
		&"moist":
			p.wanted = 12.0 if p.traits.has(&"overtime") else 8.0
		&"bd":
			p.ignored = 18.0 if p.traits.has(&"ghost") else 12.0
			if p.traits.has(&"cover"):
				for o: Survivor in people.values():
					if o != p and o.at.distance_to(p.at) < 8.0:
						o.ignored = maxf(o.ignored, 6.0)
		&"bunny":
			horde.shove(p.at, Vector3.FORWARD, 9.0 if p.traits.has(&"wide") else 6.0, -2.0, p.pid, 1.8)
			if p.traits.has(&"chaser"):
				for o: Survivor in people.values():
					if o.is_up() and o.at.distance_to(p.at) < 10.0:
						to(o.pid, "mend", [25.0])
			for o: Survivor in people.values():
				if o.held_by and o.at.distance_to(p.at) < 14.0:
					var z: Zed = horde.all.get(o.held_by)
					if z:
						Specials.shoved(horde, z, (z.at - p.at).normalized(), p.pid)
					let_go(o.pid)
		&"tdog":
			var plates := 6 if p.traits.has(&"platter") else 4
			for i in plates:
				var a := TAU * i / plates + 0.4
				_next += 1
				Net.tell("placed", [_next, &"plate", floor_at(p.at + Vector3(cos(a), 0, sin(a)) * 0.95, p.at), Vector3.FORWARD, p.pid, 0])
		&"lapper":
			Net.tell("reveal", [14.0 if p.traits.has(&"longping") else 8.0])
			if p.traits.has(&"jam"):
				horde.shove(p.at, Vector3.FORWARD, 7.0, -2.0, p.pid, 1.4)


func floor_at(at: Vector3, otherwise := Vector3.INF) -> Vector3:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at - Vector3(0, 6.0, 0), Build.WALLS | Build.THINGS))
	return h.position if not h.is_empty() else otherwise if otherwise != Vector3.INF else at


func grease(from: Vector3, at: Vector3, burning := false) -> void:
	var v := floor_at(at)
	Net.tell("grease", [from, v, burning])
	if burning and from.distance_to(at) > 3.0:
		return
	await get_tree().create_timer(0.1 + from.distance_to(v) * 0.05).timeout
	if is_inside_tree():
		Net.tell("pool", [v, 2.9, 9.0 if not burning else 7.0, burning, 0])


func hit_barrier(id: int, damage: float, at: Vector3) -> void:
	var w: Dictionary = nav.barriers.get(id, {})
	if w.is_empty():
		return
	Net.tell("knock", [id, at])
	if w.hp > 90000.0:
		return
	w.hp -= damage
	if w.hp <= 0.0:
		break_barrier(id, ((w.a + w.b) * 0.5 - at).normalized())


func break_barrier(id: int, way: Vector3) -> void:
	var w: Dictionary = nav.barriers.get(id, {})
	if w.is_empty() or w.hp > 90000.0:
		return
	if id >= 5000:
		Net.tell("smashed", [id - 5000, (w.a + w.b) * 0.5])
	elif id >= 1000:
		Net.tell("door", [id - 1000, 2, (w.a + w.b) * 0.5 - way])
	else:
		level.broken(id)


func boss_died(z: Zed, by: int) -> void:
	Net.tell("boss_down", [z.kind, by])
	banter("boss_down", by)


func horde_comes(at: Vector3) -> void:
	Net.tell("horde", [at])
	banter("horde", 0)


func special_comes(z: Zed) -> void:
	if z and bonus(&"lapper"):
		z.mem.tell_when_near = true

# --- It has happened, everywhere ---------------------------------------------------------------------------------------------------------------------------------------

func on_tell(what: String, a: Array) -> void:
	match what:
		"me":
			if player:
				_to_me(player, a[0], a.slice(1))
		"dead":
			var z := horde.died(a[0], a[1], a[2], a[3], a[6], a[7])
			if z:
				if z.kind == Zed.COMMON:
					voice("zombie_death", a[6] + Vector3.UP, 0)
				Sound.at("impact_flesh", a[6] + Vector3.UP, -7.0, 5.0)
		"lost":
			if horde.all.has(a[0]):
				(horde.all[a[0]] as Zed).lose(a[1])
		"fire":
			if horde.all.has(a[0]):
				(horde.all[a[0]] as Zed).blaze(a[1])
		"state":
			if people.has(a[0]):
				var p: Survivor = people[a[0]]
				var was := p.state
				if not mine.has(a[0]):                        # who is run here knows better, and sooner
					p.state = a[1]
				if a[1] != Survivor.WAITING:
					p.shut_in = -1
				if a[1] in [Survivor.DOWN, Survivor.DEAD] and was != a[1] and a[0] != Net.my_id():
					hud.note("%s is %s" % [name_of(a[0]), "down" if a[1] == Survivor.DOWN else "dead"], true)
					Sound.ui("dead_air" if a[1] == Survivor.DEAD else "undo", -12.0)
		"grab":
			if people.has(a[0]):
				people[a[0]].held_by = a[1]
				if mine.has(a[0]):
					(mine[a[0]] as Player).grabbed(a[1])
				if a[0] != Net.my_id():
					hud.note("%s got grabbed!" % name_of(a[0]), true)
				if horde.all.has(a[1]):
					(horde.all[a[1]] as Zed).highlight(30.0)
				Sound.at("player_hurt", people[a[0]].at + Vector3.UP, 0.0, 9.0, 1.1)
		"free":
			if people.has(a[0]):
				var z: Zed = horde.all.get(people[a[0]].held_by)
				if z:
					z.marked = minf(z.marked, 0.1)
				people[a[0]].held_by = 0
				if mine.has(a[0]):
					(mine[a[0]] as Player).freed()
		"shut_in":
			st.shut[a[1]] = true
			if people.has(a[0]):
				var p: Survivor = people[a[0]]
				p.state = Survivor.WAITING
				p.shut_in = a[1]
				p.at = level.closets[a[1]].at
				if mine.has(a[0]):
					var l: Player = mine[a[0]]
					l.state = Survivor.WAITING
					l.position = p.at
					l.velocity = Vector3.ZERO
			level.fill_closet(a[1], a[0])
		"out":
			level.open_closet(a[1])
		"item":
			pieces.put(a[0], a[1], a[2], a[3], a[4])
		"gone":
			pieces.take_away(a[0])
			if a[1] != Net.my_id() and people.has(a[1]):
				Sound.at("item_pickup", people[a[1]].at + Vector3.UP, -10.0, 3.0)
		"door":
			pieces.set_door(a[0], a[1], a[2])
		"knock":
			pieces.knock(a[0], a[1])
		"smashed":
			Sound.at("structure_break", a[1] + Vector3.UP, 0.0, 9.0)
			Fx.burst(self, a[1] + Vector3.UP, Color(0.45, 0.33, 0.22), 22, 4.5, 0.13, 0.8)
			pieces.drop(a[0])
		"placed":
			pieces.place(a[0], a[1], a[2], a[3], a[4], a[5])
		"dropped":
			pieces.drop(a[0])
		"twang":
			if pieces.gadgets.has(a[0]):
				Sound.at("bow_shot", pieces.gadgets[a[0]].at, -6.0, 6.0, 1.3)
		"spent":
			pieces.spent(a[0])
		"pool":
			pieces.pool(a[0], a[1], a[2], a[3], a[4])
		"grease":
			_show_grease(a[0], a[1], a[2])
		"blast":
			_show_blast(a[0], a[1])
		"lob":
			_show_lob(a[0], a[1])
		"shoved":
			Sound.at("melee_hit", a[0] + Vector3.UP, -6.0, 5.0, 0.7)
		"ability":
			_show_ability(a[0], a[1])
		"reveal":
			_revealed = a[0]
			hud.reveal(a[0])
		"point":
			hud.point(a[0], a[1], a[2], a[3])
		"mount":
			level.man(a[0], a[1])
			if mine.has(a[1]):
				(mine[a[1]] as Player).take_mount(level.mounts[a[0]])
		"scrap":
			_scrap(a[0], a[1])
		"read":
			level.show_note(a[0], a[1])
		"secret":
			_found(a[0], a[1])
		"zap":
			Sound.at("zap", a[0] + Vector3.UP, 0.0, 8.0)
			Fx.burst(self, a[0] + Vector3.UP, Color(0.8, 0.9, 1.0), 18, 4.0, 0.04, 0.4)
		"music":
			Sound.music(a[0])
		"horde":
			Sound.at("scream_far", a[0] + Vector3(0, 2, 0), -6.0, 26.0, 0.85)
			rumble(eye(), 0.25, 10.0)
			hud.pulse()
		"left_room":
			st.start = 1
			level.left_room()
			banter("go", 0)
		"line":
			hud.say(a[0], a[1])
		"thud":
			Sound.at("impact_world", a[0], 2.0, 11.0, 0.7)
			rumble(a[0], 0.3, 12.0)
			Fx.burst(self, a[0] + Vector3.UP * 0.5, Color(0.55, 0.52, 0.48), 16, 3.0, 0.1, 0.7)
		"bell":
			Sound.at("bell", a[0], 0.0, 22.0, 0.9 + 0.06 * a[1], 0.0)
		"snap":
			Sound.at("wood_snap", a[0], 0.0, 9.0, 1.5)
			Fx.burst(self, a[0], Color(1.0, 0.85, 0.5), 12, 5.0, 0.03, 0.3)
			if a[1] == Net.my_id():
				hud.note("Cut the cable")
		"spill":
			Sound.at("sizzle", a[0], 3.0, 12.0)
			Fx.burst(self, a[0] + Vector3.UP * 2.0, Color(0.8, 0.5, 0.15), 26, 4.0, 0.1, 0.8)
			if a[1] == Net.my_id():
				hud.note("Fried in his own grease")
		"clang":
			Sound.at("bell", a[0], -8.0, 9.0, 1.6)
		"slam":
			Sound.at("slam", a[0], 3.0, 18.0, 0.7)
			rumble(a[0], 0.9, 20.0)
			Fx.burst(self, a[0] + Vector3.UP * 0.2, Color(0.55, 0.52, 0.48), 30, 6.0, 0.16, 0.9)
		"carl":
			Sound.at("train_pass", a[0] + Vector3.UP * 2.0, -2.0, 22.0, 0.55)
			rumble(a[0], 0.7, 40.0)
			hud.banner("BIG CARL", "His back is soft. He shows it to whoever he isn't chasing.")
			banter("carl", 0)
		"carl_down":
			Sound.at("slam", a[0], 2.0, 16.0, 0.5)
			hud.note("He's on his knees. Hit him!", true)
		"uneasy":
			Sound.at("sting", a[0], -10.0, 10.0, 0.8)
		"angry":
			Sound.at("wail", a[0] + Vector3.UP * 2.0, 0.0, 22.0, 1.1)
			hud.banner("NIGHT WATCHMAN", "%s woke him up." % name_of(a[1]))
			banter("watchman", a[1])
		"boss_down":
			hud.banner("%s IS DEAD" % String(Zed.KINDS[a[0]].name).to_upper(), "")
		"came":
			hud.note("%s is here" % a[1])
			if not Net.guest and people.size() > TEAM and not Game.run.get("bots", []).is_empty():
				Game.run.bots = Game.run.bots.slice(0, -1)             # somebody real takes the place
				Game.update()
				_match_roster()
		"left":
			hud.note("%s left" % a[1])
			if not Net.guest and fight() and not over:                  # the computer takes over
				_stand_in.call_deferred()
		"over":
			over = true
			_end(a)
		_:
			level.on_tell(what, a)


## Host: somebody stands in a room nobody was meant to find.
func _secrets() -> void:
	if Engine.get_physics_frames() % 20:
		return
	for i in level.secrets.size():
		if st.secrets.has(i):
			continue
		for p: Survivor in people.values():
			if p.pid > 0 and p.is_up() and (level.secrets[i][0] as AABB).has_point(p.at + Vector3(0, 0.3, 0)):
				Net.tell("secret", [i, p.pid])
				break


func _found(i: int, by: int) -> void:
	if st.secrets.has(i) or i >= level.secrets.size():
		return
	st.secrets[i] = true
	var key := "%s/%d" % [map, i]
	var n := int(25 * Data.PAY[level_no])
	Game.bank(n)
	if not Game.profile.secrets.has(key):
		Game.profile.secrets[key] = level.secrets[i][1]
		Game.count({"secrets": 1})
	hud.banner("SECRET ROOM", level.secrets[i][1])
	hud.gain(n, by)
	Sound.ui("reward", -10.0)


var won := false

func _end(a: Array) -> void:
	Sound.music(0)
	won = a[0]
	var pay: float = Data.PAY[level_no]
	var xp := int((150.0 if won else 25.0 + 90.0 * a[2]) * pay)
	var before := Game.level_now(Game.character)
	var steps := Game.steps()
	Game.earn(Game.character, xp, won, map, level_no)
	if won:                                             # into the next safe room with what one has on them
		Game.packs.clear()
		for pid: int in mine:
			Game.packs[people[pid].who] = (mine[pid] as Player).packed_up()
	var did := {}
	var mine_: Dictionary = a[1].get(Net.my_id(), {})
	for k: String in ["heads", "specials", "bosses", "saves", "healed", "gifts"]:
		did[k] = int(mine_.get(k, 0))
	if won:
		did.clean = 0 if mine_.get("downs", 0) > 0 else 1
		did.brutal = 1 if level_no >= 2 else 0
		did.closed = 1 if map == Data.CAMPAIGNS[0].maps[-1] else 0
	hud._panels.extra = {"levels": Game.level_now(Game.character) - before, "won": Game.count(did), "steps": Game.steps() > steps}
	Sound.ui("reward" if won else "dead_air", -8.0)
	hud.results(won, a[1], a[2], a[3], a[4], xp)


func _scrap(i: int, by: int) -> void:
	if st.scrap.get(i, false):
		return
	st.scrap[i] = true
	level.take_scrap(i)
	var n := int(level.scraps[i].much * Data.PAY[level_no])
	Game.bank(n)
	hud.gain(n, by)
	Sound.ui("till", -14.0)

# --- What is seen and heard ---------------------------------------------------------------------------------------------------------------------------------------------------

func eye() -> Vector3:
	var c := get_viewport().get_camera_3d()
	return c.global_position if c else Vector3.ZERO


func rumble(at: Vector3, much: float, far: float) -> void:
	if player and player.cam:
		player.cam.shake(much * clampf(1.0 - player.position.distance_to(at) / far, 0.0, 1.0))


## The dead are quiet on purpose: three of them at most, and never the same moment.
func voice(name: String, at: Vector3, prio: int) -> void:
	var now := Time.get_ticks_msec()
	while not _voices.is_empty() and now - _voices[0] > 1500:
		_voices.pop_front()
	if _voices.size() >= (3 if prio > 0 else 2) or not _voices.is_empty() and now - _voices[-1] < 220 or at.distance_to(eye()) > 26.0:
		return
	_voices.append(now)
	Sound.at(name, at, -7.0 - 2.0 * _voices.size(), 5.0, randf_range(0.82, 1.2), 0.0, &"Zombies")


func shot_fx(pid: int, gun: StringName, from: Vector3, ends: PackedVector3Array, remote := false) -> void:
	var g := Arsenal.of(gun)
	if g.is_empty():
		return
	var way := (ends[0] - from).normalized() if not ends.is_empty() else Vector3.UP
	if ends.is_empty() and people.has(pid):
		way = (people[pid] as Survivor).look()
	var own := pid == Net.my_id()
	var heavy := Arsenal.weight(gun)
	_take = (_take + 1 + randi() % 2) % 3                              # never the same one twice in a row
	var bang: String = g.sound + ["", "_2", "_3"][_take]
	if own:
		Sound.ui(bang, lerpf(-9.0, -5.5, heavy), float(g.pitch) * randf_range(0.97, 1.03))
		_echo = 0.11
		_echo_loud = lerpf(-19.0, -11.0, heavy)
	else:
		Sound.at(bang, from, -9.0, 11.0, g.pitch, 0.04)
	var big := lerpf(0.85, 1.7, heavy) * (0.85 if g.get("small", false) else 1.0)
	if gun != &"potato":
		shots.flash(from, way, big, own)
	if from.distance_to(eye()) < 20.0:
		shots.smoke(from, way, heavy)
	for e in ends:
		if ends.size() < 4 or randf() < 0.5:
			shots.streak(from + way * 0.3, e)
	if pid <= -1000:
		pieces.turret_looks(-pid - 1000, way)
	elif friends.has(pid):
		(friends[pid] as Friend).shot()
		if not g.has("cycle") and g.casing >= 0:
			casing(gun, (friends[pid] as Friend).body.port())
	elif mine.has(pid) and not g.has("cycle") and g.casing >= 0:
		casing(gun, (mine[pid] as Player).body.port())
	if remote and pid > -1000:
		for i in mini(ends.size(), 4):
			var d := (ends[i] - from).normalized()
			var near := horde.probe(ends[i] - d * 1.2, d, 1.6, 0.05)
			if not near.is_empty():
				(near[0][2] as Zed).hit(near[0][1], ends[i], d, g.push)
			else:
				var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ends[i] - d * 0.4, ends[i] + d * 0.4, Build.WALLS | Build.THINGS))
				if not h.is_empty():
					impact(h.position, h.normal, h.collider)


var _take := 0
var _echo := 0.0
var _echo_loud := -14.0

## The place answers when the shooting stops: a street, or four walls.
func _answer(delta: float) -> void:
	if _echo > 0.0:
		_echo -= delta
		if _echo <= 0.0 and player:
			var inside := not clear(player.eyes(), player.eyes() + Vector3(0, 7.0, 0))
			Sound.ui("gun_tail_room" if inside else "gun_tail", _echo_loud - (1.0 if inside else 0.0), randf_range(0.94, 1.06))


func casing(gun: StringName, at: Transform3D) -> void:
	var kind := int(Arsenal.of(gun).get("casing", -1))
	if kind >= 0 and at.origin.distance_to(eye()) < 14.0:
		shots.casing(kind, at, floor_at(at.origin - Vector3.UP).y)


func impact(at: Vector3, normal: Vector3, what: Object) -> void:
	shots.hole(at, normal)
	if at.distance_to(eye()) < 40.0:
		shots.chips(at, normal)
		if randf() < 0.5:
			Sound.at("impact_world", at, -16.0, 4.0, 1.3, 0.2)
	if what is Node and (what as Node).has_meta("soft"):
		return


func _show_blast(at: Vector3, far: float) -> void:
	Sound.at("explosion", at, 0.0, 22.0, randf_range(0.92, 1.05))
	rumble(at, 1.1, 26.0)
	Fx.burst(self, at, Color(1.0, 0.62, 0.2), 26, far * 1.9, 0.26, 0.45, Vector3.UP, -3.0)
	Fx.burst(self, at, Color(0.16, 0.14, 0.13), 22, far * 1.1, 0.42, 1.3, Vector3.UP, -1.0)
	var l := Build.lamp_light(self, at + Vector3.UP, Color(1.0, 0.6, 0.3), 5.0, far * 2.6)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.35)
	t.tween_callback(l.queue_free)


func _show_lob(from: Vector3, v: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh("shell", 0)
	m.scale = Vector3.ONE * 2.2
	m.position = from
	add_child(m)
	var t := 0.0
	while t < 5.0:
		var dt := get_process_delta_time()
		t += dt
		v.y -= 13.0 * dt
		var next := m.position + v * dt
		if not clear(m.position, next, 3):
			break
		m.position = next
		await get_tree().process_frame
		if not is_inside_tree():
			return
	m.queue_free()


func _show_grease(from: Vector3, at: Vector3, _burning: bool) -> void:
	var secs := 0.1 + from.distance_to(at) * 0.05
	for i in 5:
		var m := MeshInstance3D.new()
		m.mesh = Gear._flame()
		m.scale = Vector3.ONE * randf_range(0.14, 0.3)
		m.set_instance_shader_parameter("tint", Color(0.8, 0.5, 0.12))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.72, 0.47, 0.1)
		mat.roughness = 0.1
		m.material_override = mat
		add_child(m)
		var off := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.9
		var t := create_tween()
		t.tween_method(func(u: float) -> void: m.position = from.lerp(at + off, u) + Vector3(0, sin(u * PI) * 1.6, 0), 0.0, 1.0, secs + i * 0.03)
		t.tween_callback(m.queue_free)


func _show_ability(pid: int, who: StringName) -> void:
	if not people.has(pid):
		return
	var at: Vector3 = people[pid].at
	if pid != Net.my_id():
		hud.note("%s: %s" % [name_of(pid), Data.CAST[who].ability])
	match who:
		&"bunny":
			Sound.at("slam", at, 0.0, 14.0, 1.1)
			rumble(at, 0.5, 14.0)
			for i in 10:
				var a := TAU * i / 10.0
				Fx.burst(self, at + Vector3(cos(a), 0.2, sin(a)), Color(0.8, 0.7, 0.82), 4, 7.0, 0.1, 0.4, Vector3(cos(a), 0.15, sin(a)))
		&"moist":
			Sound.at("horn", at + Vector3.UP, -6.0, 14.0, 0.8)
		&"bd":
			Sound.at("vanish", at + Vector3.UP, -6.0, 8.0)
		&"lapper":
			Sound.at("tick", at + Vector3.UP, 0.0, 10.0, 0.6)
			Sound.ui("skill_ready", -12.0)
		_:
			Sound.at("skill_ready", at + Vector3.UP, -10.0, 8.0)


func smash(from: Vector3, way: Vector3, far: float, pid: int, damage: float) -> void:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * far, Build.WALLS | Build.THINGS))
	if h.is_empty():
		return
	Sound.at("impact_world", h.position, -8.0, 5.0)
	Fx.burst(self, h.position, Color(0.6, 0.56, 0.5), 5, 2.4, 0.05, 0.35, h.normal)
	if h.collider.has_meta("shot"):
		Net.ask("shot_at", [pid, h.collider.get_meta("shot"), damage, h.position])

# --- Talk, marks, notes ------------------------------------------------------------------------------------------------------------------------------------------------------------

const NOTES := {"out": "No ammo left. Look for an ammo pile.", "doorway": "Stand in front of an open doorway.", "paddles": "Stand next to a dead friend and hold [interact].", "full": "You can't carry any more ammo.",
	"bag": "You already filled up here.", "nobody": "Nobody close who needs it."}

func hud_note(key: String) -> void:
	hud.note(Controls.fill(NOTES.get(key, key)))


## Marks what the middle of the picture points at, for everybody.
func point_at() -> void:
	if player == null or player.cam == null:
		return
	var from := player.cam.global_position
	var way := -player.cam.global_basis.z
	for h: Array in horde.probe(from, way, 70.0, 0.5):
		if clear(from, (h[2] as Zed).middle()):
			Net.ask("point", [player.pid, from + way * h[0], "zed", (h[2] as Zed).id])
			return
	var best: Thing
	var top := 0.985
	for n in get_tree().get_nodes_in_group("things"):
		var t := n as Thing
		var d := t.global_position + Vector3(0, t.mark, 0) - from
		if t.enabled and t.is_visible_in_tree() and d.length() < 30.0 and d.normalized().dot(way) > top and clear(from, t.global_position + Vector3(0, t.mark + 0.1, 0)):
			top = d.normalized().dot(way)
			best = t
	if best:
		var what := Arsenal.title(pieces.kind_of(best.args[0])) if best.what == "take" and pieces.kind_of(best.args[0]) != &"rounds" else "Ammo" if best.what in ["take", "pile", "bag"] else best.prompt
		Net.ask("point", [player.pid, best.global_position + Vector3(0, best.mark, 0), "item", what])
		return
	Net.ask("point", [player.pid, player.cam.target(90.0), "place", ""])


## Host: somebody has something to say about it. Never in the middle of a fight, never twice in a row.
func hush(secs: float) -> void:
	_say_wait = maxf(_say_wait, secs)


func banter(key: String, about: int) -> void:
	if Net.guest or over or frozen:
		return
	var urgent: bool = Lines.URGENT.has(key)
	if _say_wait > 0.0 and not urgent or clock < _said.get(key, -999.0) + Lines.PAUSE.get(key, 45.0):
		return
	if not urgent and fight() and (director.phase in [Director.PEAK] or director.engaged() > 5):
		return
	var line := Lines.find(key, about, people, map)
	if line.is_empty():
		return
	_said[key] = clock
	_say_wait = 9.0 if not urgent else 4.0
	Net.tell("line", line)

# --- Somebody joins ---------------------------------------------------------------------------------------------------------------------------------------------------------------------

func snapshot() -> Dictionary:
	var s := st.duplicate(true)
	s.people = {}
	for pid: int in people:
		s.people[pid] = [people[pid].state, people[pid].held_by, people[pid].shut_in, people[pid].at]
	s.clock = clock
	s.mounts = level.mounts.map(func(m: Dictionary) -> int: return m.by)
	s.music = Sound.playing
	s.over = over
	var up := any_up()
	s.near = up.at if up else level.start
	s.boards = {}
	for id: int in nav.barriers:
		if id >= 5000:
			s.boards[id] = nav.barriers[id].hp
	return s


func catch_up(s: Dictionary) -> void:
	caught_up = true
	clock = s.clock
	for k: String in st:
		st[k] = s[k].duplicate(true) if s[k] is Dictionary else s[k]
	pieces.catch_up()
	level.catch_up()
	for i: int in s.mounts.size():
		level.man(i, s.mounts[i])
	for i: int in st.scrap:
		if st.scrap[i]:
			level.take_scrap(i)
	for pid: int in s.people:
		if people.has(pid) and pid != Net.my_id():
			people[pid].state = s.people[pid][0]
			people[pid].held_by = s.people[pid][1]
			people[pid].shut_in = s.people[pid][2]
			people[pid].at = s.people[pid][3]
			if people[pid].shut_in >= 0 and people[pid].state == Survivor.WAITING:
				level.fill_closet(people[pid].shut_in, pid)
	if player and fight() and st.start:                     # next to somebody who is up
		player.position = s.near + Vector3(0.4, 0.1, 0.4)
		player.reset_physics_interpolation()
		player.cam.reset(player.position, player.yaw)
	Sound.music(s.music)
