## What happens in The Rows. The host decides, `told` shows it to everybody; what there is stands in places.gd.
## Kept in World.st: night, slips, mow (0 not yet, 1 running, 2 through the wall), found, lies, home (how often the house has changed), pages.
class_name Rows
extends Node3D

const HOUSE_STEPS := 5
const HOLD_CRANK := 9.0

var world: World
var plan: MazePlan
var places: Places
var mood: Mood
var st: Dictionary:
	get: return world.st
var mow_t := -99.0                      ## seconds into the harvest; below zero it's only starting up
var watcher: Body
var _rng := RandomNumberGenerator.new()
var _engine: AudioStreamPlayer3D
var _shift_noise := 0.0
var _crank := [-99.0, -99.0]            ## host: when each was last turned
var _crank_show := [0.0, 0.0]
var _rises: Array = []                  ## host: [seconds left, Dead, up?]
var _been_home := false
var _away := 0.0
var _bang := 0.0
var _bangs := 0
var _door := 0.0
var _shake := 0.0
var _watch_left := 0.0
var _watch_seen := false
var _dark := 0.0
var _tick := 0.0
var _hog := 3.0
var _hogs_quiet := false
var _rustle := {}
var _look := 0.0
var _omen := -1.0


func setup(w: World) -> void:
	world = w
	plan = w.plan
	places = w.maze.rows
	_rng.randomize()
	mood = Mood.new()
	add_child(mood)
	mood.setup(w)
	_engine = AudioStreamPlayer3D.new()
	var s := (Sound.stream("harvester_run") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_engine.stream = s
	_engine.unit_size = 9.0
	_engine.max_distance = 130.0
	_engine.bus = Sound.EFFECTS
	places.harvester.add_child(_engine)


## Host, a new visit: which pages lie where, and who died here last.
static func fresh(plan_: MazePlan, run: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = plan_.rng.seed + 77
	var pages := []
	var pick := 0
	var ours := RowsLore.of("us").filter(func(k: String) -> bool: return k not in run.get("lore", []))
	for i in range(ours.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var keep: String = ours[i]
		ours[i] = ours[j]
		ours[j] = keep
	if "us-4" in ours:                                             # the white suit has its own note on it
		ours.erase("us-4")
		ours.push_front("us-4")
	for p in plan_.pages:
		var id := ""
		if p.set == "us":
			id = ours.pop_front() if not ours.is_empty() else ""
		else:
			id = "pickards-%d" % pick
			pick += 1
			if id in run.get("lore", []):
				id = ""
		pages.append(id)
	return {"night": false, "slips": 0, "mow": 0, "found": {}, "lies": {}, "home": 0, "pages": pages, "fall": run.get("falls", {}).get(0, "")}


## Everybody: how it stands, all at once.
func catch_up() -> void:
	if int(Game.run.clears[0]) > 0:
		places.cellar.mesh = Props.get_mesh("cellar", 1)
	for i in places.page_things.size():
		_page_shown(i, st.pages[i] != "")
	for i in places.lie_things.size():
		if st.lies.has(i):
			_lie_gone(i)
	_fall_shown(st.fall != "")
	if "corn_knife" in Game.run.gear:
		_knife_gone()
	for name: String in st.found:
		if name == "night":
			world.maze.open_extra("night", true, true)
		elif name == "silo":
			_silo_open(true)
	if st.night:
		world.maze.open_extra("night", true, true)
		mood.night = 1.0
	if int(st.mow) == 2:
		world.maze.open_extra("mow", true, true)
		places.start_harvest()
		places.end_harvest()
		_hole()
	elif int(st.mow) == 1 and mow_t < -50.0:
		_start_mow()
	_home(false)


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

# --- Asked of the host -----------------------------------------------------------------------------------------------------------------------------------

func ask(peer: int, what: String, a: Array) -> void:
	match what:
		"page":
			var i: int = a[0]
			if i >= 0 and i < st.pages.size() and st.pages[i] != "":
				var id: String = st.pages[i]
				Net.tell("page", [i, id, peer])
				_learn(id)
		"lie":
			var i: int = a[0]
			if st.lies.has(i) or i < 0 or i >= plan.lies.size():
				return
			var low: bool = a[1]
			Net.tell("lie", [i, low, peer])
			_learn("polite-%d" % i)
			if low:
				Net.tell_to(peer, "got", [{"scrap": 12}])
				return
			world.count("fooled")
			var at := plan.lies[i].at as Vector3
			await get_tree().create_timer(2.2).timeout
			if is_inside_tree() and not world.over:
				Net.tell("scream", [at + Vector3(_rng.randf_range(-22, 22), 0, _rng.randf_range(-22, 22))])
				world.horde.rally(at, 32.0)
				for k in 2:
					var d := world.horde.spawn_somewhere(17.0, 0)
					if d:
						world.horde._listen(d, at, 30.0)
		"crank":
			_turn_crank(int(a[0]))
		"fall":
			if st.fall != "":
				Net.tell("fall", [st.fall, peer])
				Net.tell_to(peer, "got", [{"scrap": 14, "bandage": 1}])
				Game.run.falls.erase(0)
		"cellar":
			if int(Game.run.clears[0]) == 0:
				Net.tell_to(peer, "note", ["Barred from below. It'll open for whoever brings this hour home."])
			elif not world._everybody_near(places.cellar.position, 9.0):
				Net.tell("note", ["%s is at the storm cellar. Everybody there, and it goes down to The Freight." % Net.name_of(peer)])
			else:
				world._leave_zone(1)
		"knife":
			if "corn_knife" not in Game.run.gear:
				Game.run.gear.append("corn_knife")
				Game.update()
				Net.tell("knife", [peer])


## A page for the collection. Whole sets pay.
func _learn(id: String) -> void:
	if id in Game.run.lore:
		return
	Game.run.lore.append(id)
	var set_ := id.get_slice("-", 0)
	if RowsLore.has_all(set_, Game.run.lore):
		Game.run.nerve += 1
		Net.tell("set", [set_])
	Game.update()


func _turn_crank(i: int) -> void:
	if st.found.has("silo") or i < 0 or i > 1:
		return
	_crank[i] = st.clock
	world.horde.noise(places.crank_things[i].position, 11.0)
	if st.clock - _crank[1 - i] < HOLD_CRANK:
		Net.tell("found", ["silo"])
	else:
		Net.tell("crank", [i])


func ready_to_slip() -> bool:
	return int(st.mow) != 1 and world.people().any(func(p: Dictionary) -> bool: return p.state == Player.UP)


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

# --- Told to everybody --------------------------------------------------------------------------------------------------------------------------------------------

func say(what: String, again := 0.0) -> void:
	world.say_line("rows_" + what, RowsLore.SAY[what], again)


func told(what: String, a: Array) -> void:
	match what:
		"omen":
			mood.hush = 5.2
			_omen = 4.6
			Sound.ui("hour_slips", -3.0)
		"slip":
			_slip(a[0])
		"mow":
			st.mow = 1
			_start_mow()
		"mown":
			st.mow = 2
			world.maze.open_extra("mow", true, true)
			places.end_harvest()
			mow_t = -99.0
			_engine.stop()
			_hole()
			var at := places.harvester.position
			Sound.at("structure_break", at, 6.0, 16.0, 0.6)
			Sound.at("explosion", at, 0.0, 16.0, 0.7)
			Fx.burst(world, at + Vector3(0, 2.5, -2.5), Color(0.5, 0.48, 0.44), 40, 7.0, 0.3, 1.4)
			Fx.dust(world, world.maze._edge_xf(plan.extra.mow))
			world.player.cam.shake(clampf(26.0 / maxf(at.distance_to(world.player.position), 1.0), 0.0, 1.4))
			world.hint("The combine went through the north wall of the field")
			say("harvested")
		"found":
			st.found[a[0]] = true
			if a[0] == "silo":
				_silo_open(false)
				say("silo")
			else:
				say("night")
		"crank":
			_crank_show[a[0]] = HOLD_CRANK
			Sound.at("ratchet", places.cranks[a[0]].global_position, 0.0, 6.0)
			world.hint("It slowly turns back. The other one, quick.")
		"page":
			var mine: bool = a[2] == Net.my_id()
			st.pages[a[0]] = ""
			_page_shown(a[0], false)
			if mine:
				world.hud.read_page(RowsLore.PAGES[a[1]][0], RowsLore.PAGES[a[1]][1])
			else:
				world.hint("%s found a page. It's in the notebook." % Net.name_of(a[2]))
			if a[1] == "us-4":
				say("try40")
		"set":
			world.hud.big(RowsLore.SETS[a[0]], "All of it.  +1 nerve.  " + RowsLore.REWARD[a[0]], 6.0)
			Sound.ui("reward", -4.0)
		"lie":
			st.lies[a[0]] = true
			_lie_gone(a[0])
			if a[1]:
				Sound.at("cloth_rip", plan.lies[a[0]].at, -6.0, 3.0)
				say("rubbed", 5.0)
			else:
				if a[2] == Net.my_id():
					world.hud.talk([["scrappy", RowsLore.PAGES["polite-%d" % a[0]][1]]], true)
				say("fooled", 5.0)
		"got":
			world.receive(a[0])
		"fall":
			var who: String = st.fall
			st.fall = ""
			_fall_shown(false)
			if a[1] == Net.my_id() and RowsLore.FALLS.has(who):
				world.hud.read_page("Where %s went down last time" % Data.CAST[StringName(who)].name, RowsLore.FALLS[who])
		"knife":
			_knife_gone()
			world.player.refit()
			world.hud.big("Corn knife", "Dell's. Everybody gets one like it from now on.", 5.0)
			Sound.ui("reward", -4.0)
		"scream":
			Sound.at("scream_far", a[0] + Vector3(0, 3, 0), 5.0, 14.0, _rng.randf_range(0.8, 1.05))
		"groans":
			for i in 3:
				get_tree().create_timer(i * 0.9).timeout.connect(func() -> void: Sound.at("zombie_groan_%d" % (i + 1), a[0], 2.0, 9.0, 0.85))
		"dark":
			_dark = a[0]
			Sound.at("lamp_out", places.barn_lights[0].global_position, 0.0, 8.0)
			Sound.at("lamp_out", places.clock_at, 0.0, 6.0)
		"watch":
			_unwatch()
			_watch_left = 24.0
			_watch_seen = false
			watcher = Body.new()
			add_child(watcher)
			watcher.setup(People.dead(&"pretender", 3), true, 0.5)
			watcher.wear("straw")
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
			Sound.at("door_bang", places.door_at + Vector3(0, 1.3, -1.5), 2.0, 9.0)
			if world.player.position.distance_to(places.door_at) < 12.0:
				world.player.cam.shake(0.35)
			say("bang", 120.0)


func on_solved(i: int) -> void:
	if Net.guest or plan.riddles[i].kind != "scarecrows" or int(st.mow) > 0:
		return
	await get_tree().create_timer(3.4).timeout
	if is_inside_tree() and not world.over and int(st.mow) == 0:
		Net.tell("mow", [])


## The hour is out of the vault: it isn't four o'clock any more, and it won't be again.
func on_hour() -> void:
	mood.hush = 2.0
	_slip(true)


func _slip(on: bool) -> void:
	st.night = on
	if on:
		st.slips += 1
		world.maze.open_extra("night", true)
		Sound.ui("vanish", -8.0, 0.5)
		if not st.hour:
			world.hud.big("4:00 PM", "Stay low. They count who's standing.", 4.0)
			say("slip", 30.0)
	else:
		if not st.found.has("night"):
			world.maze.open_extra("night", false)
		say("dawn", 30.0)
	if Net.guest:
		return
	_rises.clear()
	for d: Dead in world.horde.all.values():
		if d.bed and not d.penned and d.is_up():
			_rises.append([_rng.randf_range(0.5, 7.0) if on else _rng.randf_range(0.5, 6.0), d, on])


func _start_mow() -> void:
	mow_t = -4.2
	places.start_harvest()
	Sound.at("harvester_start", places.harvester.position + Vector3(0, 2, 0), 8.0, 22.0, 1.0, 0.0)
	world.hint("Something in the corn has started up. The clearing is safe.")
	say("harvest")

# --- How things look --------------------------------------------------------------------------------------------------------------------------------------------------

func _page_shown(i: int, on: bool) -> void:
	places.page_things[i].visible = on
	places.page_things[i].enabled = on


func _lie_gone(i: int) -> void:
	places.lie_things[i].enabled = false
	(places.lie_things[i].get_child(0) as MeshInstance3D).set_instance_shader_parameter("tint", Color(0.5, 0.5, 0.5))


func _fall_shown(on: bool) -> void:
	places.fall_thing.visible = on
	places.fall_thing.enabled = on


func _knife_gone() -> void:
	places.knife_thing.visible = false
	places.knife_thing.enabled = false


func _silo_open(at_once: bool) -> void:
	world.maze.open_extra("silo", true, true)
	for t in places.crank_things:
		t.enabled = false
	if at_once:
		places.silo_door.visible = false
		return
	Sound.at("gate_open", places.silo_door.position, 4.0, 10.0)
	var t := create_tween()
	t.tween_property(places.silo_door, "position:y", -12.6, 4.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(places.silo_door.hide)


## What's left of the wall, along both sides of the hole.
func _hole() -> void:
	var xf := world.maze._edge_xf(plan.extra.mow)
	for p: Vector2 in [Vector2(-2.2, 0.8), Vector2(2.3, -0.4), Vector2(2.2, 1.0), Vector2(-2.3, -1.0)]:
		Build.prop(self, "rubble", 0, xf * Vector3(p.x, 0, p.y), p.x * 3.0, 1.0, false)


## The house, a little different every time somebody has been away from it.
func _home(speak: bool) -> void:
	var n := int(st.home)
	var o := plan.origin("house")
	places.table.mesh = Props.get_mesh("supper", mini(n, 5))
	places.guest.visible = n in [2, 3]
	if n == 2:
		places.guest.position = o + Vector3(8.6, 0, 16.9)
		places.guest.rotation.y = -0.6
	elif n == 3:
		places.guest.position = o + Vector3(9.7, 0, 14.4)
		places.guest.rotation.y = -0.75
	places.fifth.visible = n == 4
	if speak:
		_been_home = false

# --- Every frame --------------------------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_omen -= delta
	if _mowing():
		_mow(delta)
	_show(delta)
	if Net.guest or world.over:
		return
	if _omen > -1.0 and _omen <= 0.0 and not st.night:
		_omen = -99.0
		Net.tell("slip", [true])
	_wake_and_lie(delta)
	_mind_house(delta)
	_mind_watcher(delta)
	if (st.night or st.found.has("night")) and not st.found.has("night"):
		var r: Rect2i = plan.place("night").rect
		for p: Dictionary in world.people():
			if r.has_point(plan.xy(plan.cell_at(p.at))):
				Net.tell("found", ["night"])
				break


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


func _mowing() -> bool:
	return mow_t > -50.0


## The harvester goes its way, the same for everybody. Each computer minds its own player, the host minds the dead.
func _mow(delta: float) -> void:
	var before := mow_t
	mow_t += delta
	var h := places.harvester
	if mow_t < 0.0:
		h.rotation.z = sin(mow_t * 60.0) * 0.006
		return
	if before < 0.0:
		_engine.play()
	var t := minf(mow_t, places.mow_time())
	places.put_harvester(t, 1.0 - exp(-5.0 * delta))
	places.cut_until(t)
	places.reel.rotation.x -= delta * 7.0
	h.rotation.z = sin(mow_t * 41.0) * 0.006
	var inv := h.global_transform.affine_inverse()
	var p := world.player
	var l := inv * p.position
	if absf(l.x) < 2.35 and l.z > -4.1 and l.z < 2.8 and p.position.y < 2.0:
		var side := h.global_basis.x * (1.0 if l.x >= 0 else -1.0)
		if l.z < -1.2:
			p.hurt(58.0, h.position)
			p.cam.shake(1.0)
		p.velocity = side * 9.0 + Vector3(0, 1.5, 0)
	if Engine.get_process_frames() % 3 == 0:
		Fx.burst(world, h.global_transform * Vector3(_rng.randf_range(-2, 2), 1.0, -3.4), Color(0.72, 0.62, 0.3), 5, 4.0, 0.12, 0.8)
	if Net.guest:
		return
	for d: Dead in world.horde.all.values():
		var q := inv * d.position
		if d.is_up() and absf(q.x) < 2.3 and q.z > -4.0 and q.z < 1.0:
			world.horde.hurt(d.id, 9999.0, -h.global_basis.z, "shot", 0)
	_shift_noise -= delta
	if _shift_noise <= 0.0:
		_shift_noise = 1.5
		world.horde.noise(h.position, 30.0)
	if mow_t >= places.mow_time():
		Net.tell("mown", [])


## Host: when they come back, something in there is different. And when one of the dead saw them go in, it knocks.
func _mind_house(delta: float) -> void:
	var folk := world.people()
	var inside := folk.any(func(p: Dictionary) -> bool: return p.safe and p.state == Player.UP)
	var near := folk.any(func(p: Dictionary) -> bool: return p.at.distance_to(places.door_at) < 19.0)
	if inside and not _been_home:
		_been_home = true
		world.count("house")
	_away = 0.0 if near else _away + delta
	if _been_home and _away > 16.0 and int(st.home) < HOUSE_STEPS:
		Net.tell("home", [int(st.home) + 1])
	_bang -= delta
	if not inside:
		_bangs = 0
		return
	if _bang <= 0.0 and _bangs < 6:
		for d: Dead in world.horde.all.values():
			if d.is_up() and d.state == Dead.LOOK and d.position.distance_to(places.door_at) < 3.2 and d.heard.distance_to(places.door_at) < 1.0:
				_bang = _rng.randf_range(1.1, 2.6)
				_bangs += 1
				Net.tell("bang", [])
				if _bangs == 6:                                            # nobody's home, it decides
					for o: Dead in world.horde.all.values():
						if o.state == Dead.LOOK and o.position.distance_to(places.door_at) < 6.0:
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


func _show(delta: float) -> void:
	var me := world.player
	var here := me.position
	var headless := DisplayServer.get_name() == "headless"
	# The door swings open for people, and stays shut on everything else.
	var want := 0.0
	for p: Dictionary in world.people():
		if p.at.distance_to(places.door.position + Vector3(0.97, 0, 0)) < 2.3:
			want = 1.0
	if want > 0.5 and _door < 0.02:
		Sound.at("door", places.door.position, -6.0, 4.0)
	_door = move_toward(_door, want, delta * 3.2)
	_shake = maxf(_shake - delta, 0.0)
	places.door.rotation.y = smoothstep(0.0, 1.0, _door) * 1.75 + sin(_shake * 70.0) * _shake * 0.12
	for i in 2:
		_crank_show[i] = maxf(_crank_show[i] - delta, 0.0)
		places.cranks[i].rotation.x = -_crank_show[i] * 0.9
	for i in places.lie_things.size():
		var t := places.lie_things[i]
		if t.enabled:
			t.prompt = "Rub it out" if me.is_low() else "Read Scrappy's mark"
			t.hold = 0.9 if me.is_low() else 0.0
			t.args[1] = me.is_low()
	# The clock, the hogs: both know before anybody else does.
	var still := mood.hush > 0.0 or bool(st.night)
	_tick -= delta
	if _tick <= 0.0 and not still:
		_tick = 1.0
		if here.distance_to(places.clock_at) < 16.0:
			Sound.at("tick", places.clock_at, -9.0, 3.0, 1.0, 0.01)
	_hog -= delta
	if _hog <= 0.0:
		_hog = _rng.randf_range(1.6, 4.5)
		var pen := places.hogs[0].global_position
		if here.distance_to(pen) < 34.0:
			var up := still
			for d: Dead in world.horde.all.values():
				up = up or d.is_up() and d.state not in [Dead.SLEEP, Dead.FEED] and d.position.distance_to(pen) < 15.0
			if up and not _hogs_quiet and here.distance_to(pen) < 14.0:
				say("hush", 150.0)
			_hogs_quiet = up
			if not up:
				Sound.at("hog_%d" % (_rng.randi() % 3 + 1), places.hogs.pick_random().global_position, -4.0, 5.0)
	# Lamps: they flicker in a power cut and before the hour slips.
	_dark = maxf(_dark - delta, 0.0)
	var lamp := 1.0
	if _dark > 0.0:
		lamp = 0.0 if fmod(_dark, 4.0) > 0.4 else 0.5
	elif mood.hush > 0.0:
		lamp = 0.15 if sin(mood.hush * 31.0) * sin(mood.hush * 12.0) > 0.1 else 1.0
	for l in places.barn_lights:
		l.light_energy = 3.0 * lamp
	places.home_light.light_energy = 2.6 * maxf(lamp, 0.35)             # never quite dark in there
	places.mill_lamp.light_energy = 1.8 + 1.4 * mood.night
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_remark()
	if watcher and not headless:
		watcher.animate(delta)
	if headless:
		return
	# Who leans on the corn, and what is heard of it.
	var list: Array[Vector4] = []
	for p: Dictionary in world.people():
		if p.at.distance_to(here) < 45.0:
			list.append(Vector4(p.at.x, 1.0, p.at.z, 0.25))
	for d: Dead in world.horde.all.values():
		if list.size() >= 12:
			break
		var far := d.position.distance_to(here)
		if d.is_up() and far < 45.0 and plan.corn.has(plan.tile(d.position)):
			var moves := d.state in [Dead.WANDER, Dead.LOOK, Dead.CHASE, Dead.RISE, Dead.WINDUP]
			list.append(Vector4(d.position.x, 1.35 if moves else 0.8, d.position.z, 1.0 if moves else 0.0))
			if moves and far < 24.0:
				_rustle[d.id] = _rustle.get(d.id, 0.0) - delta
				if _rustle[d.id] <= 0.0:
					_rustle[d.id] = _rng.randf_range(0.7, 1.2)
					Sound.at("corn_rustle", d.position + Vector3(0, 1, 0), -4.0, 5.5)
	if plan.corn.has(plan.tile(here)) and Vector2(me.velocity.x, me.velocity.z).length() > 0.8:
		_rustle[-1] = _rustle.get(-1, 0.0) - delta
		if _rustle[-1] <= 0.0:
			_rustle[-1] = 0.55
			Sound.at("corn_rustle", here + Vector3(0, 1, 0), -16.0 if me.is_low() else -9.0, 3.0, 1.15)
	while list.size() < 12:
		list.append(Vector4.ZERO)
	places.corn_look.set_shader_parameter("movers", list)


## What anybody would say on seeing it for the first time.
func _remark() -> void:
	var me := world.player
	if not me.is_up():
		return
	if plan.safe.has(plan.tile(me.position)):
		say("home%d" % int(st.home) if int(st.home) > 0 else "house")
		return
	for d: Dead in world.horde.all.values():
		var far := d.position.distance_to(me.position)
		if far < 10.0 and d.state in [Dead.SLEEP, Dead.FEED] and me.look_way().dot((d.position - me.position).normalized()) > 0.7 and plan.sight(me.position, d.position):
			say("sleeper" if d.state == Dead.SLEEP else "feeding")
