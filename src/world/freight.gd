## What happens in The Freight, on top of what happens anywhere (local.gd). What there is stands in depot.gd.
## Kept in World.st besides: surge (0 the power hasn't been touched, 1 it's happening, 2 done: the wall hangs from the crane) and
## boxes (those that have been opened).
class_name Freight
extends Local

const LAST := 34.0                       ## seconds, from the last breaker to the crane being done
const FIRST_LAMP := 6.4
const EACH := 2.3
const STEAM := Vector2(11.0, 4.4)        ## a vent blows every so often, for so long
const HEAR := {"loot": "Nothing. Not a sound.", "quiet": "Nothing. Not a sound.", "scratch": "Fingernails. Slow ones.", "knock": "Three knocks. A pause. Three knocks.\n\"Hello? Is it our stop?\"", "page": "Paper, moving. Nobody's in there to move it."}

var depot: Depot
var surge_t := -99.0
var _order: Array = []                   ## the lamps round the yard, farthest first
var _yardman_at := -1
var _taken_down := false
var _seen_lit := {}                      ## lamps that came on for somebody on the way home
var _back := -1.0                        ## seconds since the power came back
var _back_order: Array = []
var _train := -1.0                       ## seconds since it came
var _blowing := {}
var _steps := {}
var _look := 0.0
var _rang := -9.0
var _two := 0.0
var _weight := 0
var _needle := 0.0
var _turned := 0.0                       ## how far the bags look at one
var _groan := 6.0
var _rattle := 0.0


static func more(plan_: MazePlan, run: Dictionary) -> Dictionary:
	# Which page is in the box that has one; none left means there's something useful in it.
	var left := Lore.of("riders").filter(func(k: String) -> bool: return k not in run.get("lore", []))
	return {"surge": 0, "boxes": {}, "rider": left[plan_.rng.seed % left.size()] if not left.is_empty() else ""}


func _ready_up() -> void:
	depot = site
	for l: Array in world.maze.street_lamps:
		depot.add_lamp(l[0], l[1], l[2], Props.get_mesh("lamp", 0), Props.get_mesh("lamp", 1))


func hidden() -> String:
	return "siding"


func catch_up() -> void:
	super()
	if int(Game.run.clears[1]) > 0:
		depot.grate.mesh = Props.get_mesh("culvert", 1)
	if "galoshes" in Game.run.gear:
		_gear_gone()
	for i: int in st.boxes:
		depot.open_box(i, true)
	if st.found.has("siding") or st.night:
		world.maze.open_extra("siding", true, true)
	if st.found.has("bay"):
		_bay_open(true)
	if st.night:
		mood.night = 1.0
		_all_lamps(false)
	if int(st.surge) == 2:
		_open_wall(true)
	elif int(st.surge) == 1 and surge_t < -50.0:           # whoever comes in the middle of it sees the end of it
		_order = _by_distance(plan.room_middle(plan.place("yard")))
		surge_t = LAST - 8.0
	_home(false)


func settle(h: Horde) -> void:
	super(h)
	for d: Dead in h.all.values():
		if d.penned:                                       # this one is up, and listening
			d.bed = false
			d.state = Dead.IDLE
			d.body.fall = 0.0
			d.rotation.y = PI * 0.8

# --- Asked of the host ----------------------------------------------------------------------------------------------------------------------------------------

func ask(peer: int, what: String, a: Array) -> void:
	match what:
		"box":
			var i: int = a[0]
			if st.boxes.has(i) or i < 0 or i >= plan.boxes.size():
				return
			if a[1]:
				Net.tell_to(peer, "hear", [i])
			else:
				_open(peer, i)
		"culvert":
			_way_on(peer, depot.way_out.position, "The grate won't move. It'll open for whoever brings this hour home.", "culvert")
		"galoshes":
			_find_gear(peer, "galoshes")
		_:
			super(peer, what, a)


func _open(peer: int, i: int) -> void:
	var b := plan.boxes[i]
	var kind: String = b.kind
	if kind == "page" and st.rider == "":
		kind = "loot"
	var rider: String = st.rider                             # gone from there as soon as everybody has been told
	Net.tell("box", [i, kind, peer])
	world.count("opened")
	world.horde.noise(b.at, 12.0, peer)
	match kind:
		"loot":
			var luck := (plan.rng.seed + i) % 3
			Net.tell_to(peer, "got", [{"scrap": 24, "bandage": 1} if luck == 0 else {"scrap": 18, "ammo": 3} if luck == 1 else {"scrap": 34, "bottle": 1}])
		"page":
			Net.tell_to(peer, "got", [{"scrap": 8}])
			Net.tell("page", [-1, rider, peer])
			_learn(rider)
		_:
			var out: Vector3 = b.at + Basis(Vector3.UP, b.yaw) * Vector3(0, 0, -1.35)
			var d := world.horde.spawn(out, {"knock": 2, "scratch": 0, "quiet": 3}[kind])
			d.rotation.y = b.yaw
			d.hold = 0.9                                       # the doors swing first: time for one step back
			d.set_state(Dead.STAGGER)
			d.prey = peer
			d.aware = 1.0


## A step on steel that was heard.
func rang(at: Vector3) -> void:
	if world.st.clock - _rang < 2.0 or not plan.on_steel(at):
		return
	_rang = world.st.clock
	world.count("rang")
	Net.tell("rang", [at])


func drowned() -> bool:
	return _train > 1.5 and _train < 12.5


func ready_to_slip() -> bool:
	return int(st.surge) != 1 and _train < 0.0 and super()


func events() -> Array:
	return ["train", "herd", "train", "watch", "scream", "herd"]


func happen(what: String, r: RandomNumberGenerator) -> bool:
	if int(st.surge) == 1:
		return false
	if what == "train":
		if _train >= 0.0:
			return false
		Net.tell("train", [])
		return true
	return super(what, r)

# --- Told to everybody ------------------------------------------------------------------------------------------------------------------------------------------------

func told(what: String, a: Array) -> void:
	match what:
		"surge":
			st.surge = 1
			_order = a[0]
			surge_t = 0.0
			_yardman_at = -1
			Sound.at("power_dies", depot.crane.position + Vector3(0, 4, 0), 7.0, 26.0, 1.0, 0.0)
			say("surge")
		"lifted":
			st.surge = 2
			surge_t = -99.0
			mood.out = false
			_all_lamps(true)
			_open_wall(false)
			world.hint("The crane has taken a wall out of the switchyard, to the north")
			say("lifted")
		"box":
			st.boxes[a[0]] = true
			if a[1] == "page":
				st.rider = ""
			depot.open_box(a[0], false)
			var at: Vector3 = plan.boxes[a[0]].at
			Sound.at("container_open", at + Vector3(0, 1.2, 0), 3.0, 7.0, 0.8)
			Fx.burst(world, at + Vector3(0, 1.0, 0), Color(0.5, 0.46, 0.4), 14, 1.6, 0.12, 1.0)
			if a[1] in ["loot", "page"]:
				say("box_" + a[1], 40.0)
			else:
				Sound.at("zombie_groan_1", at + Vector3(0, 1.6, 0), 4.0, 7.0, 1.1)
				if a[2] == Net.my_id():
					world.player.cam.shake(0.7)
				say("box_dead", 20.0)
		"hear":
			var kind: String = plan.boxes[a[0]].kind
			var at: Vector3 = plan.boxes[a[0]].at + Vector3(0, 1.2, 0)
			if kind == "knock":
				Sound.at("box_knock", at, 1.0, 4.0)
			elif kind == "scratch":
				Sound.at("box_scratch", at, 1.0, 4.0)
			world.hint(HEAR[kind])
		"rang":
			Fx.burst(world, a[0] + Vector3(0, 0.1, 0), Color(0.55, 0.5, 0.45), 5, 1.2, 0.05, 0.5)
			if world.player.position.distance_to(a[0]) < 20.0:
				say("plate")
		"found":
			st.found[a[0]] = true
			if a[0] == "bay":
				_bay_open(false)
			say(a[0])
		"weight":
			_weight = a[0]
			depot.weight.text = str(a[0])
			Sound.at("structure_hit_metal", depot.scale_at, -8.0, 4.0, 0.6)
		"gear":
			_gear_gone()
			world.player.refit()
			world.hud.big(Data.GEAR[a[0]][0], Data.GEAR[a[0]][1], 5.0)
			Sound.ui("reward", -4.0)
		"train":
			_train = 0.0
			Sound.ui("train_pass", -1.0)
			say("train", 200.0)
		"bags":
			_turned = 0.001
			if world.player.position.distance_to(plan.room_middle(plan.place("cold"))) < 16.0:
				say("cold")
		_:
			super(what, a)


func on_solved(i: int) -> void:
	if Net.guest:
		return
	if plan.riddles[i].kind == "keypad":
		await get_tree().create_timer(2.6).timeout
		if is_inside_tree() and not world.over:
			Net.tell("bags", [])
	if plan.riddles[i].kind != "breakers" or int(st.surge) > 0:
		return
	await get_tree().create_timer(2.6).timeout
	if is_inside_tree() and not world.over and int(st.surge) == 0:
		if world.st.night and not world.st.hour:               # one failure at a time
			Net.tell("slip", [false])
		Net.tell("surge", [_by_distance(world.nearest_person(plan.room_middle(plan.place("yard"))))])


func _by_distance(from: Vector3) -> Array:
	var out := range(depot.flood_at.size())
	out.sort_custom(func(a: int, b: int) -> bool: return depot.flood_at[a].distance_to(from) > depot.flood_at[b].distance_to(from))
	return out


## The power goes, and stays away for a while; then it comes back one lamp at a time.
func _slip(on: bool) -> void:
	super(on)
	if on:
		_back = -1.0
		_all_lamps(false)
		world.maze.open_extra("siding", true)
		Sound.at("power_dies", world.player.position + Vector3(0, 5, 0), 0.0, 14.0)
		if not st.hour:
			world.hud.big("9:00 PM", "The power's gone. So is the light.", 4.0)
			say("slip", 30.0)
	else:
		if not st.found.has("siding"):
			world.maze.open_extra("siding", false)
		_back = 0.0
		_back_order = range(depot.lamps.size())
		var here := world.player.position
		_back_order.sort_custom(func(a: int, b: int) -> bool: return depot.lamps[a].at.distance_to(here) > depot.lamps[b].at.distance_to(here))
		say("dawn", 30.0)

# --- How things look ------------------------------------------------------------------------------------------------------------------------------------------------------

func _lamp(i: int, on: bool, loud := false) -> void:
	var l := depot.lamps[i]
	if l.on == on:
		return
	l.on = on
	(l.light as Light3D).visible = on
	(l.model as MeshInstance3D).mesh = l.lit if on else l.dark
	if loud:
		Sound.at("lamp_on" if on else "lamp_out", l.at + Vector3(0, 5, 0), 2.0, 11.0)


func _all_lamps(on: bool) -> void:
	for i in depot.lamps.size():
		_lamp(i, on)
	for l in depot.cold_lights:
		l.visible = on


func _gear_gone() -> void:
	depot.gear_thing.visible = false
	depot.gear_thing.enabled = false


func _bay_open(at_once: bool) -> void:
	world.maze.open_extra("bay", true, true)
	if at_once:
		depot.bay_door.visible = false
		return
	Sound.at("gate_open", depot.bay_door.position, 4.0, 10.0)
	var t := create_tween()
	t.tween_property(depot.bay_door, "position:y", -12.6, 4.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(depot.bay_door.hide)


## The wall is up there now, and the way is free.
func _open_wall(_at_once: bool) -> void:
	world.maze.open_extra("lift", true, true)
	depot.hang(plan.extra.lift)
	_taken_down = true


## The departures. It takes an interest in who is reading.
func _home(speak: bool) -> void:
	var n := int(st.home)
	var names := []
	for id: StringName in world.played():
		names.append((Data.CAST[id].name as String).to_upper())
	names.sort()
	names.resize(mini(names.size(), 4))
	var row := func(who: String, how: String) -> String: return "9:00 PM   %s   %s" % [who.rpad(13), how]
	var lines := []
	match n:
		0:
			lines = [row.call("THE ROWS", "ON TIME"), row.call("MAIN STREET", "ON TIME"), row.call("THE DRAINS", "ON TIME"), row.call("THE YARD", "CANCELLED")]
		5:
			lines = ["", row.call("YOU", "ON TIME"), ""]
		_:
			lines = names.map(func(x: String) -> String: return row.call(x, ["", "DELAYED", "ON TIME", "BOARDING", "DEPARTED"][n]))
	depot.board.text = "\n".join(lines)
	for i in depot.cases.size():
		depot.cases[i].visible = n == 4 and i < maxi(names.size(), 2)
	var o := plan.origin("office")
	for i in depot.office_chairs.size():                       # they're turned to the door, sooner or later
		var c := depot.office_chairs[i]
		if n >= 3:
			var to := o + Vector3(12, 0, 11) - c.position
			c.rotation.y = atan2(-to.x, -to.z)
	if speak:
		_been_home = false

# --- Every frame ----------------------------------------------------------------------------------------------------------------------------------------------------------

func _own(delta: float) -> void:
	if surge_t > -50.0:
		_run_surge(delta)
	_move_crane()
	_blow()
	if _train >= 0.0:
		_train += delta
		var near := clampf(minf(_train / 3.0, (14.0 - _train) / 3.5), 0.0, 1.0)
		if world.player.is_up():
			world.player.cam.shake(0.32 * near)
		if _train > 14.0:
			_train = -1.0
	if Net.guest or world.over:
		return
	_weigh(delta)


## Everything goes too bright, then out. In the dark one lamp after another comes back, and somebody stands under each: closer.
## Under the last one there is nobody. Then the crane does what it does.
func _run_surge(delta: float) -> void:
	var before := surge_t
	surge_t += delta
	if surge_t < 1.45:
		for i in depot.lamps.size():
			var l := depot.lamps[i]
			(l.light as Light3D).light_energy = l.energy * (1.0 + surge_t * 1.6) * (0.55 + 0.45 * absf(sin(surge_t * (31.0 + i))))
	elif before < 1.45:
		mood.out = true
		mood.hush = 4.6
		_all_lamps(false)
		for l in depot.lamps:
			(l.light as Light3D).light_energy = l.energy
		if world.player.position.distance_to(depot.crane.position) < 50.0:
			world.player.cam.shake(0.9)
	for k in _order.size():
		var when := FIRST_LAMP + k * EACH
		if before < when and surge_t >= when:
			for i in depot.flood_at.size():
				if i == _order[k]:
					_lamp(i, true, true)
			_yardman(k)
		if before < when + 0.22 and surge_t >= when + 0.22 and k in [2, 4]:            # it blinks, and he has turned his head
			if watcher:
				watcher.rotation.y += 0.5 if k == 2 else -0.3
	var lit_all := FIRST_LAMP + _order.size() * EACH
	if before < lit_all and surge_t >= lit_all:
		mood.out = false
		for i in depot.lamps.size():
			_lamp(i, true)
		for l in depot.cold_lights:
			l.visible = true
		Sound.at("lamp_on", depot.crane.position + Vector3(0, 8, 0), 6.0, 20.0, 0.7)
		Sound.at("crane_groan", depot.crane.position + Vector3(0, 14, 0), 6.0, 24.0, 0.9)
	if before < 24.6 and surge_t >= 24.6:
		Sound.at("structure_break", plan.edge_at(plan.extra.lift) + Vector3(0, 5, 0), 2.0, 16.0, 0.6)
		Fx.dust(world, world.maze._edge_xf(plan.extra.lift))
	if before < 25.0 and surge_t >= 25.0:                    # it lets go of the ground
		world.maze._place(plan.extra.lift, 0.0)
		depot.hang(plan.extra.lift)
		Sound.at("crane_groan", depot.crane.position + Vector3(0, 14, 0), 7.0, 24.0, 0.7)
	if Net.guest:
		return
	if before < 9.0 and surge_t >= 9.0:                       # noise like that brings company
		for k in 2:
			var d := world.horde.spawn_somewhere(24.0, 0)
			if d:
				world.horde._listen(d, plan.room_middle(plan.place("yard")), 30.0)
	if surge_t >= LAST:
		Net.tell("lifted", [])


func _yardman(k: int) -> void:
	_unwatch_quietly()
	if k < 1 or k > _order.size() - 2:
		return
	watcher = Body.new()
	add_child(watcher)
	watcher.setup(People.dead(&"pretender", 5), true, 0.5)
	watcher.wear("hardhat")
	watcher.position = depot.flood_at[_order[k]]
	var to := world.nearest_person(watcher.position) - watcher.position
	watcher.rotation.y = atan2(-to.x, -to.z)
	watcher.animate(0.0)
	_watch_left = 60.0
	_watch_seen = false
	if k == 2 and world.player.position.distance_to(watcher.position) < 32.0:
		say("yardman")


func _unwatch_quietly() -> void:
	if watcher:
		watcher.queue_free()
		watcher = null


func _mind_watcher(delta: float) -> void:
	if surge_t < -50.0:                                        # during the surge he comes and goes with the lamps
		super(delta)


## The arm turns by itself, power or not. By the shared clock, so it hangs over the same place for everybody.
func _move_crane() -> void:
	var t: float = st.clock
	var yaw := sin(t * 0.031) * 1.5 + sin(t * 0.083) * 0.45
	var out := 11.0 + sin(t * 0.047) * 4.5
	var high := 8.5 if not _taken_down else 27.4 - 1.0
	var e: int = plan.extra.lift
	if surge_t > 18.0:
		var to := plan.edge_at(e) - depot.crane.position
		var there := atan2(-to.x, -to.z)
		var far := Vector2(to.x, to.z).length()
		var over := smoothstep(20.2, 23.6, surge_t) * (1.0 - smoothstep(31.0, LAST, surge_t))
		var held := depot.load_ != null
		var grip: float = world.maze.look.tall + 1.75
		high = lerpf(8.5, grip + 1.0, smoothstep(20.2, 21.8, surge_t))
		high = lerpf(high, grip, smoothstep(23.4, 24.6, surge_t))
		if held:
			high = lerpf(grip, 24.8, smoothstep(25.0, 31.5, surge_t))
		yaw = lerp_angle(yaw, there, over)
		out = lerpf(out, far, over)
		if held:                                               # the wall keeps its own way round until it is clear of the others
			depot.load_.rotation.y = -there
	elif depot.load_:
		high = 24.8
		out = maxf(out, 8.0)
	depot.put_crane(yaw, out, high)


## The vents. Everybody works out the same from the clock.
func _blow() -> void:
	for i in depot.vents.size():
		var v := depot.vents[i]
		var on := fmod(float(st.clock) + i * 3.7, STEAM.x) < STEAM.y
		if on == _blowing.get(i, false):
			continue
		_blowing[i] = on
		(v.puff as CPUParticles3D).emitting = on
		for t: Vector2i in v.squares:
			if on:
				plan.steam[t] = true
			else:
				plan.steam.erase(t)
		if on:
			Sound.at("steam", v.at, -3.0, 5.0)


## Host: who is on the scale. It counts whatever stands or lies on it.
func _weigh(delta: float) -> void:
	if st.found.has("bay"):
		return
	var n := 0
	var on := func(p: Vector3) -> bool: return absf(p.x - depot.scale_at.x) < 2.0 and absf(p.z - depot.scale_at.z) < 2.0
	for p: Dictionary in world.people():
		n += int(on.call(p.at))
	var any := n > 0                                           # the dead by themselves don't get in
	for d: Dead in world.horde.all.values():
		if d.is_up() or d.since < 8.0:
			n += int(on.call(d.position))
	if n != _weight:
		_weight = n
		Net.tell("weight", [n])
	_two = _two + delta if n >= 2 and any else 0.0
	if _two > 1.1:
		Net.tell("found", ["bay"])


func _show(delta: float) -> void:
	var me := world.player
	var here := me.position
	_swing(delta)
	_dark = maxf(_dark - delta, 0.0)
	_needle = lerpf(_needle, minf(_weight, 4) * 1.05, 1.0 - exp(-3.0 * delta))
	depot.needle.rotation.z = -_needle
	for i in depot.box_things.size():
		var t := depot.box_things[i]
		if t.enabled:
			t.prompt = "Listen" if me.is_low() else "Break the seal"
			t.hold = 0.5 if me.is_low() else 1.1
			t.args[1] = me.is_low()
	# The power comes back by and by; and on the way home it comes back where somebody walks.
	if _back >= 0.0:
		var was := int(_back / 0.42)
		_back += delta
		for k in range(was, mini(int(_back / 0.42), _back_order.size())):
			_lamp(_back_order[k], true, depot.lamps[_back_order[k]].at.distance_to(here) < 45.0)
		if _back / 0.42 > _back_order.size() + 1:
			_back = -1.0
			for l in depot.cold_lights:
				l.visible = true
	elif st.hour and st.night:
		for i in depot.lamps.size():
			if not _seen_lit.has(i) and world.people().any(func(p: Dictionary) -> bool: return depot.lamps[i].at.distance_to(p.at) < 13.0):
				_seen_lit[i] = true
				_lamp(i, true, true)
	var flick := 1.0
	if mood.hush > 0.0 and surge_t < -50.0 or _train > 2.0 and _train < 12.0:
		flick = 0.25 if sin(Time.get_ticks_msec() * 0.031) * sin(Time.get_ticks_msec() * 0.0127) > 0.15 else 1.0
	depot.office_light.light_energy = 2.6 * maxf(flick, 0.4)
	for l in depot.cold_lights:
		l.light_energy = 2.8 * flick
	if surge_t < -50.0:
		for l in depot.lamps:
			if l.on:
				(l.light as Light3D).light_energy = l.energy * flick
	# Bags: they swing when somebody goes by, and after the box is open they hang the other way.
	if _turned > 0.0:
		_turned = minf(_turned + delta * 0.35, 1.0)
	if here.distance_to(plan.room_middle(plan.place("cold"))) < 30.0:
		var now := Time.get_ticks_msec() * 0.001
		for i in depot.bags.size():
			var b := depot.bags[i]
			var push := clampf(1.6 - Vector2(b.position.x - here.x, b.position.z - here.z).length(), 0.0, 1.0)
			b.rotation.x = lerpf(b.rotation.x, sin(now * 1.1 + i) * 0.03 + push * 0.5 * signf(b.position.z - here.z), 1.0 - exp(-4.0 * delta))
			if _turned > 0.0:
				var to := here - b.position
				b.rotation.y = lerp_angle(b.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-1.6 * delta * _turned))
	_groan -= delta
	if _groan <= 0.0 and surge_t < -50.0:
		_groan = _rng.randf_range(17.0, 34.0)
		if mood.hush <= 0.0 and here.distance_to(depot.crane.position) < 90.0:
			Sound.at("crane_groan", depot.hook.global_position, -3.0, 16.0, 0.85)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_remark()
	if watcher and DisplayServer.get_name() != "headless":
		watcher.animate(delta)
	if DisplayServer.get_name() == "headless":
		return
	# The dead ring on steel, too.
	for d: Dead in world.horde.all.values():
		if d.is_up() and d.state in [Dead.WANDER, Dead.LOOK, Dead.CHASE, Dead.WINDUP] and d.position.distance_to(here) < 24.0 and plan.on_steel(d.position):
			_steps[d.id] = _steps.get(d.id, 0.0) - delta
			if _steps[d.id] <= 0.0 and not d.penned:
				_steps[d.id] = 0.62 if d.state == Dead.CHASE else 1.0
				Sound.at("step_metal_%d" % (_rng.randi() % 4 + 1), d.position, -6.0, 5.0, 0.7)
		if d.penned and d.is_up() and d.state in [Dead.CHASE, Dead.LOOK]:
			_rattle -= delta
			if _rattle <= 0.0 and here.distance_to(d.position) < 18.0:
				_rattle = _rng.randf_range(0.9, 2.4) if d.state == Dead.CHASE else 6.0
				Sound.at("fence_rattle", d.position + Vector3(0, 1.4, 0), -2.0, 5.0)
				if d.state == Dead.CHASE:
					say("caged")


## What anybody would say on seeing it for the first time.
func _remark() -> void:
	var me := world.player
	if not me.is_up():
		return
	if plan.safe.has(plan.tile(me.position)):
		say("home%d" % int(st.home) if int(st.home) > 0 else "house")
		return
	if plan.steam.has(plan.tile(me.position)):
		say("steam")
	if st.clock > 25.0 and int(st.surge) == 0 and me.look_way().dot((depot.hook.global_position - me.position).normalized()) > 0.75:
		say("crane")
