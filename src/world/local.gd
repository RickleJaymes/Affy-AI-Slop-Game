## What happens in a hand-made zone. The host decides, `told` shows it to everybody; what there is stands in a Site.
## Here is what all of them share: the hour that slips, pages, whoever died last, the safe house and its door, and what the director
## may ask for. Rows and Freight add their own.
## Kept in World.st: night, slips, found, home (how often the safe house has changed), pages, fall, and what each zone adds.
class_name Local
extends Node3D

const HATS := ["straw", "hardhat", "tophat"]      ## what the one who watches has on, by zone

var world: World
var plan: MazePlan
var site: Site
var mood: Mood
var st: Dictionary:
	get: return world.st
var watcher: Body
var _rng := RandomNumberGenerator.new()
var _rises: Array = []                  ## host: [seconds left, Dead, up?]
var _been_home := false
var _away := 0.0
var _bang := 0.0
var _bangs := 0
var _door := 0.0
var _shake := 0.0
var _watch_left := 0.0
var _watch_seen := false
var _dark := 0.0                        ## seconds of a power cut
var _omen := -1.0


static func of(zone: int) -> Local:
	return [Rows, Freight, MainStreet][zone].new()


## Host, a new visit: what lies where.
static func fresh(plan_: MazePlan, run: Dictionary) -> Dictionary:
	var out := {"night": false, "slips": 0, "found": {}, "home": 0, "pages": _deal(plan_, run), "fall": run.get("falls", {}).get(plan_.zone, "")}
	match plan_.zone:
		0: out.merge(Rows.more())
		1: out.merge(Freight.more(plan_, run))
		2: out.merge(MainStreet.more())
	return out


## Which page lies where. What they have already isn't there again. A place names a whole set ("us") and gets any page of it,
## or one page of its own ("pickards-2").
static func _deal(plan_: MazePlan, run: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = plan_.rng.seed + 77
	var have: Array = run.get("lore", [])
	var left := {}
	var out := []
	for p in plan_.pages:
		var name: String = p.set
		if "-" in name:
			out.append("" if name in have else name)
			continue
		if not left.has(name):
			var ids := Lore.of(name).filter(func(k: String) -> bool: return k not in have)
			for i in range(ids.size() - 1, 0, -1):
				var j := r.randi_range(0, i)
				var keep: String = ids[i]
				ids[i] = ids[j]
				ids[j] = keep
			if "us-4" in ids:                                          # the white suit has its own note on it
				ids.erase("us-4")
				ids.push_front("us-4")
			left[name] = ids
		out.append(left[name].pop_front() if not left[name].is_empty() else "")
	return out


func setup(w: World) -> void:
	world = w
	plan = w.plan
	site = w.maze.site
	_rng.randomize()
	mood = Mood.new()
	add_child(mood)
	mood.setup(w)
	_ready_up()


func _ready_up() -> void:
	pass


## Everybody: how it stands, all at once.
func catch_up() -> void:
	for i in site.page_things.size():
		_page_shown(i, st.pages[i] != "")
	_fall_shown(st.fall != "")


## Host: the ones asleep and the ones at their meal.
func settle(h: Horde) -> void:
	for i in plan.beds.size():
		var d := h.spawn(plan.beds[i], 0 if i < 2 else [0, 0, 3, 0][i % 4])
		d.state = Dead.SLEEP
		d.body.fall = 1.0
		d.bed = true
		d.penned = i == 0
	for m in plan.meals:
		var d := h.spawn(m, 0)
		d.rotation.y = 0.0
		d.state = Dead.FEED


## How often the safe house changes.
func steps() -> int:
	return 5


## Something to say, by whoever feels like it.
func say(what: String, again := 0.0) -> void:
	world.say_line("%d_%s" % [plan.zone, what], Lore.say(plan.zone)[what], again)


## So loud that nobody hears anything else.
func drowned() -> bool:
	return false

# --- Asked of the host -----------------------------------------------------------------------------------------------------------------------------------

func ask(peer: int, what: String, a: Array) -> void:
	match what:
		"page":
			var i: int = a[0]
			if i >= 0 and i < st.pages.size() and st.pages[i] != "":
				var id: String = st.pages[i]
				Net.tell("page", [i, id, peer])
				_learn(id)
		"fall":
			if st.fall != "":
				Net.tell("fall", [st.fall, peer])
				Net.tell_to(peer, "got", [{"scrap": 14, "bandage": 1}])
				Game.run.falls.erase(plan.zone)


## A way down, or through, that leads on to the next zone once this one has been beaten.
func _way_on(peer: int, at: Vector3, barred: String, called: String) -> void:
	if int(Game.run.clears[plan.zone]) == 0:
		Net.tell_to(peer, "note", [barred])
	elif not world._everybody_near(at, 9.0):
		Net.tell("note", ["%s is at the %s. All players go there to continue to %s." % [Net.name_of(peer), called, Data.ZONES[plan.zone + 1]]])
	else:
		world._leave_zone(plan.zone + 1)


func _find_gear(peer: int, id: String) -> void:
	if id not in Game.run.gear:
		Game.run.gear.append(id)
		Game.update()
		Net.tell("gear", [id, peer])


func ready_to_slip() -> bool:
	return world.people().any(func(p: Dictionary) -> bool: return p.state == Player.UP)


## What the director may choose from.
func events() -> Array:
	return ["scream", "herd", "dark", "watch", "herd", "watch"]


## The director wants something to happen. False when there's no good place for it.
func happen(what: String, r: RandomNumberGenerator) -> bool:
	var folk := world.people().filter(func(p: Dictionary) -> bool: return p.state == Player.UP and not p.safe)
	if folk.is_empty():
		return false
	var who: Dictionary = folk[r.randi() % folk.size()]
	match what:
		"scream":
			var a := r.randf() * TAU
			Net.tell("scream", [who.at + Vector3(cos(a), 0, sin(a)) * r.randf_range(32, 46)])
			return true
		"dark":
			Net.tell("dark", [r.randf_range(9.0, 16.0)])
			return true
		"herd":
			return _herd(who)
		"watch":
			return _watch(who)
	return false

# --- Told to everybody --------------------------------------------------------------------------------------------------------------------------------------------

func told(what: String, a: Array) -> void:
	match what:
		"omen":
			mood.hush = 5.2
			_omen = 4.6
			Sound.ui("hour_slips", -3.0)
		"slip":
			_slip(a[0])
		"page":
			var mine: bool = a[2] == Net.my_id()
			if a[0] >= 0:
				st.pages[a[0]] = ""
				_page_shown(a[0], false)
			if mine:
				world.hud.read_page(Lore.PAGES[a[1]][0], Lore.PAGES[a[1]][1])
			else:
				world.hint("%s found a page. It's in your notebook." % Net.name_of(a[2]))
			if Lore.say(plan.zone).has(a[1]):
				say(a[1])
		"set":
			world.hud.big(Lore.SETS[a[0]], "All pages found.  +1 skill point.  " + Lore.REWARD[a[0]], 6.0)
			Sound.ui("reward", -4.0)
		"got":
			world.receive(a[0])
		"fall":
			var who: String = st.fall
			st.fall = ""
			_fall_shown(false)
			if a[1] == Net.my_id() and Lore.falls(plan.zone).has(who):
				world.hud.read_page("%s died here last time" % Data.CAST[StringName(who)].name, Lore.falls(plan.zone)[who])
		"scream":
			Sound.at("scream_far", a[0] + Vector3(0, 3, 0), 5.0, 14.0, _rng.randf_range(0.8, 1.05))
		"groans":
			for i in 3:
				get_tree().create_timer(i * 0.9).timeout.connect(func() -> void: Sound.at("zombie_groan_%d" % (i + 1), a[0], 2.0, 9.0, 0.85))
		"dark":
			_dark = a[0]
		"watch":
			_unwatch()
			_watch_left = 24.0
			_watch_seen = false
			watcher = Body.new()
			add_child(watcher)
			watcher.setup(People.dead(&"pretender", 3), true, 0.5)
			watcher.wear(HATS[plan.zone])
			watcher.position = a[0]
			watcher.rotation.y = a[1]
			watcher.animate(0.0)
		"unwatch":
			_unwatch()
			if a[0]:
				say("fifth", 400.0)
		"home":
			st.home = a[0]
			_home(true)
		"bang":
			_shake = 0.35
			Sound.at("door_bang", site.door_at + Vector3(0, 1.3, -1.5), 2.0, 9.0)
			if world.player.position.distance_to(site.door_at) < 12.0:
				world.player.cam.shake(0.35)
			say("bang", 120.0)


func on_solved(_i: int) -> void:
	pass


## The hour is out of the vault: it isn't what it was any more, and it won't be again.
func on_hour() -> void:
	mood.hush = 2.0
	_slip(true)


func _slip(on: bool) -> void:
	st.night = on
	if on:
		st.slips += 1
	if Net.guest:
		return
	_rises.clear()
	for d: Dead in world.horde.all.values():
		if d.bed and not d.penned and d.is_up():
			_rises.append([_rng.randf_range(0.5, 7.0) if on else _rng.randf_range(0.5, 6.0), d, on])


## The safe house, a little different every time somebody has been away from it.
func _home(_speak: bool) -> void:
	pass

# --- Every frame --------------------------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_omen -= delta
	_own(delta)
	_show(delta)
	if Net.guest or world.over:
		return
	if _omen > -1.0 and _omen <= 0.0 and not st.night:
		_omen = -99.0
		Net.tell("slip", [true])
	_wake_and_lie(delta)
	_mind_house(delta)
	_mind_watcher(delta)
	if st.night and not st.found.has(hidden()):
		var r: Rect2i = plan.place(hidden()).rect
		for p: Dictionary in world.people():
			if r.has_point(plan.xy(plan.cell_at(p.at))):
				Net.tell("found", [hidden()])
				break


## The place that is only there in the dark.
func hidden() -> String:
	return "night"


func _own(_delta: float) -> void:
	pass


func _show(_delta: float) -> void:
	pass


## The door swings open for people, and stays shut on everything else.
func _swing(delta: float) -> void:
	var want := 0.0
	for p: Dictionary in world.people():
		if p.at.distance_to(site.door.position + site.door_mid) < 2.3:
			want = 1.0
	if want > 0.5 and _door < 0.02:
		Sound.at("door", site.door.position, -6.0, 4.0)
	_door = move_toward(_door, want, delta * 3.2)
	_shake = maxf(_shake - delta, 0.0)
	site.door.rotation.y = smoothstep(0.0, 1.0, _door) * 1.75 + sin(_shake * 70.0) * _shake * 0.12


func _wake_and_lie(delta: float) -> void:
	for i in range(_rises.size() - 1, -1, -1):
		var e: Array = _rises[i]
		e[0] -= delta
		if e[0] > 0.0:
			continue
		if not is_instance_valid(e[1]) or not (e[1] as Dead).is_up():
			_rises.remove_at(i)
			continue
		var d: Dead = e[1]
		if e[2]:
			world.horde.rise(d)
			_rises.remove_at(i)
		elif d.state in [Dead.IDLE, Dead.WANDER, Dead.LOOK]:             # where it stands, it drops
			d.set_state(Dead.SLEEP)
			_rises.remove_at(i)
		elif d.state == Dead.SLEEP:
			_rises.remove_at(i)
		else:
			e[0] = 3.0                                                 # busy; later


## A page for the collection. Whole sets pay.
func _learn(id: String) -> void:
	if id in Game.run.lore:
		return
	Game.run.lore.append(id)
	var set_ := id.get_slice("-", 0)
	if Lore.has_all(set_, Game.run.lore):
		Game.run.nerve += 1
		Net.tell("set", [set_])
	Game.update()


## Four of them come through together, slowly, close by. Stand still in the corn and they pass.
func _herd(who: Dictionary) -> bool:
	var h := world.horde
	var free := h.all.values().filter(func(d: Dead) -> bool: return d.kind == 0 and not d.bed and d.state in [Dead.IDLE, Dead.WANDER] and d.position.distance_to(who.at) > 20.0 and not plan.clear(d.position, who.at, true))
	if free.size() < 3:
		return false
	var head: Dead = free[_rng.randi() % free.size()]
	free.sort_custom(func(a: Dead, b: Dead) -> bool: return a.position.distance_to(head.position) < b.position.distance_to(head.position))
	var way := plan.path(plan.cell_at(who.at), plan.cell_at(head.position))
	if way.size() < 4:
		return false
	var goal := plan.middle(way[1])
	for d: Dead in free.slice(0, 4):
		h._listen(d, goal, 16.0)
	Net.tell("groans", [head.position])
	return true


## Somebody in a straw hat, at the far end, looking this way.
func _watch(who: Dictionary) -> bool:
	if watcher:
		return false
	for i in 14:
		var way := (who.look as Vector3).rotated(Vector3.UP, _rng.randf_range(-0.45, 0.45))
		var at: Vector3 = who.at + way * _rng.randf_range(17.0, 27.0)
		if at.x < 2 or at.z < 2 or at.x > plan.size * 6 - 2 or at.z > plan.size * 6 - 2:
			continue
		if plan.tiles.is_point_solid(plan.tile(at)) or plan.safe.has(plan.tile(at)) or not plan.sight(who.at, at):
			continue
		if world.people().any(func(p: Dictionary) -> bool: return at.distance_to(p.at) < 13.0):
			continue
		Net.tell("watch", [at, atan2(-(who.at - at).x, -(who.at - at).z)])
		return true
	return false


func _page_shown(i: int, on: bool) -> void:
	site.page_things[i].visible = on
	site.page_things[i].enabled = on


func _fall_shown(on: bool) -> void:
	site.fall_thing.visible = on
	site.fall_thing.enabled = on


## Host: when they come back, something in there is different. And when one of the dead saw them go in, it knocks.
func _mind_house(delta: float) -> void:
	var folk := world.people()
	var inside := folk.any(func(p: Dictionary) -> bool: return p.safe and p.state == Player.UP)
	var near := folk.any(func(p: Dictionary) -> bool: return p.at.distance_to(site.door_at) < 19.0)
	if inside and not _been_home:
		_been_home = true
		world.count("house")
	_away = 0.0 if near else _away + delta
	if _been_home and _away > 16.0 and int(st.home) < steps():
		Net.tell("home", [int(st.home) + 1])
	_bang -= delta
	if not inside:
		_bangs = 0
		return
	if _bang <= 0.0 and _bangs < 6:
		for d: Dead in world.horde.all.values():
			if d.is_up() and d.state == Dead.LOOK and d.position.distance_to(site.door_at) < 3.2 and d.heard.distance_to(site.door_at) < 1.0:
				_bang = _rng.randf_range(1.1, 2.6)
				_bangs += 1
				Net.tell("bang", [])
				if _bangs == 6:                                            # nobody's home, it decides
					for o: Dead in world.horde.all.values():
						if o.state == Dead.LOOK and o.position.distance_to(site.door_at) < 6.0:
							world.horde._go_home(o)
				return


func _mind_watcher(delta: float) -> void:
	if watcher == null:
		return
	_watch_left -= delta
	var looked := false
	var close := false
	for p: Dictionary in world.people():
		var to: Vector3 = watcher.position - p.at
		close = close or to.length() < 11.0
		looked = looked or (p.look as Vector3).dot(to.normalized()) > 0.72 and plan.sight(p.at, watcher.position)
	if looked:
		_watch_seen = true
	if close or _watch_left <= 0.0 or _watch_seen and not looked:
		Net.tell("unwatch", [_watch_seen])


func _unwatch() -> void:
	if watcher:
		Fx.burst(world, watcher.position + Vector3(0, 0.4, 0), Color(0.75, 0.62, 0.3), 10, 1.2, 0.08, 1.0)
		watcher.queue_free()
		watcher = null
