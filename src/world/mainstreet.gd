## What happens on Main Street, on top of what happens anywhere (local.gd). What there is stands in street.gd.
## Kept in World.st besides: open (0 the shops are shut, 1 the bell is ringing, 2 done: one shop leads through), bought (cashiers who
## gave a receipt), shut (cashiers somebody has upset), dummy (how far the mannequin has been dragged into the picture), juke.
class_name MainStreet
extends Local

const STRIKES := 6
const FIRST := 2.0
const EACH := 1.9
const ALL_UP := FIRST + STRIKES * EACH + 0.4       ## the last stroke, a breath, and then every one of them
const LAST := ALL_UP + 4.0
const PRICES := [8, 14, 12]
const SELLS := ["Buy a bottle", "Buy a bandage", "Buy a taco"]
const WHAT := ["Throw it. Zombies go look", "Heals you later", "Heals you 40 right now"]

var street: Street
var open_t := -99.0
var _order: Array = []                   ## the shops, farthest first
var _out: Array[Dead] = []               ## host: who waits behind the shutters
var _clerks := {}                        ## host: which stand -> Dead
var _caged: Dead                         ## host: the one in the window
var _moved := 0.0                        ## seconds nobody has looked at it
var _stare := 0.0
var _turned := {}
var _photo := -99.0
var _flash := 0.0
var _look := 0.0
var _song: Node
var _strike_at := 0.0


static func more() -> Dictionary:
	return {"open": 0, "bought": {}, "shut": {}, "dummy": 0, "juke": 0}


func _ready_up() -> void:
	street = site
	_stock(false)


func hidden() -> String:
	return "lost"


func catch_up() -> void:
	super()
	if int(Game.run.clears[2]) > 0:
		street.cover.mesh = Props.get_mesh("manhole", 1)
	if "flour" in Game.run.gear:
		_gear_gone()
	if st.found.has("lost") or st.night:
		world.maze.open_extra("lost", true, true)
	if st.found.has("store"):
		_store_open(true)
	_dummy_to(int(st.dummy), true)
	for i in street.clerk_things.size():
		_stand_shown(i)
	if int(st.open) == 2:
		_all_open()
	elif int(st.open) == 1 and open_t < -50.0:           # whoever comes in the middle of it sees the end of it
		_order = range(street.shutters.size())
		open_t = ALL_UP - 0.5
	if st.night:
		mood.night = 1.0
	_tune()
	_home(false)


## Host: the one in the window is a Pretender, and so are a few that stand with the mannequins. And the cashiers are at work.
func settle(h: Horde) -> void:
	super(h)
	for d: Dead in h.all.values():
		if d.penned:
			h.all.erase(d.id)
			d.queue_free()
	_caged = h.spawn(plan.beds[0], 2)
	_caged.penned = true
	_caged.rotation.y = PI
	var used := {}
	for doll in plan.dolls:
		if used.has(doll.cell) or used.size() >= 4 or plan.middle(doll.cell).distance_to(plan.gate) < 20.0:
			continue
		used[doll.cell] = true
		var mid := plan.middle(doll.cell)
		var at: Vector3 = doll.at.lerp(mid, 0.35) + (mid - doll.at).normalized().rotated(Vector3.UP, PI / 2) * 0.9
		var t := plan.free_near(at)
		h.spawn(Vector3(t.x + 0.5, 0, t.y + 0.5), 2).rotation.y = doll.yaw
	h.spawn(plan.origin("hall") + Vector3(16.4, 0, 15.4), 2).rotation.y = 0.5
	for i in plan.clerks.size():
		if st.shut.has(i):
			continue
		var c := plan.clerks[i]
		var d := h.spawn(c.at + Basis(Vector3.UP, c.yaw) * Vector3(0, 0, 1.0), 1)
		d.rotation.y = c.yaw
		d.penned = true
		_clerks[i] = d

# --- Asked of the host ----------------------------------------------------------------------------------------------------------------------------------------

func ask(peer: int, what: String, a: Array) -> void:
	match what:
		"buy":
			_sell(peer, int(a[0]), int(a[1]))
		"photo":
			if _photo < 0.0 and not st.found.has("store"):
				Net.tell("photo", [])
		"dummy":
			if int(st.dummy) < 3:
				Net.tell("dummy", [int(st.dummy) + 1])
				world.horde.noise(street.dummy.position, 5.0, peer)
		"juke":
			Net.tell("juke", [(int(st.juke) + 1) % (Yard.SONGS.size() + 1)])
		"manhole":
			_way_on(peer, street.way_out.position, "Locked. Beat this zone once to open it.", "manhole")
		"flour":
			_find_gear(peer, "flour")
		_:
			super(peer, what, a)


func _sell(peer: int, i: int, has: int) -> void:
	if i < 0 or i >= PRICES.size() or st.shut.has(i):
		return
	if has < PRICES[i]:
		Net.tell_to(peer, "note", ["Costs %d scrap. You have %d." % [PRICES[i], has]])
		return
	var page := "gum-%d" % i
	world.count("bought")
	Net.tell("sold", [i, peer])
	if not st.bought.has(i) and page not in Game.run.lore:
		Net.tell("page", [-1, page, peer])
		_learn(page)
	Net.tell("bought", [i])


func ready_to_slip() -> bool:
	return int(st.open) != 1 and super()


func events() -> Array:
	return ["stare", "herd", "watch", "stare", "scream", "herd"]


func happen(what: String, r: RandomNumberGenerator) -> bool:
	if int(st.open) == 1:
		return false
	if what == "stare":
		Net.tell("stare", [])
		return true
	return super(what, r)


func on_solved(i: int) -> void:
	if Net.guest or plan.riddles[i].kind != "clocks" or int(st.open) > 0:
		return
	await get_tree().create_timer(2.6).timeout
	if is_inside_tree() and not world.over and int(st.open) == 0:
		if st.night and not st.hour:                            # one thing at a time
			Net.tell("slip", [false])
		var from := world.nearest_person(street.tower_at)
		var order := range(plan.shops.size())
		order.sort_custom(func(a: int, b: int) -> bool: return plan.shops[a].at.distance_to(from) > plan.shops[b].at.distance_to(from))
		Net.tell("open", [order])

# --- Told to everybody ------------------------------------------------------------------------------------------------------------------------------------------------

func told(what: String, a: Array) -> void:
	match what:
		"open":
			st.open = 1
			_order = a[0]
			open_t = 0.0
			mood.hush = 2.0
		"opened":
			st.open = 2
			open_t = -99.0
			_all_open()
			world.hint("Shortcut open, north side")
			say("opened")
		"sold":
			Sound.at("till", plan.clerks[a[0]].at + Vector3(0, 1.1, 0), 0.0, 6.0)
			if a[1] == Net.my_id():
				world.player.pocket = maxi(world.player.pocket - PRICES[a[0]], 0)
				if a[0] == 2:
					world.player.mend(40.0)
					world.hint("That was a good taco. +40 health")
					say("ate")
				else:
					world.receive({["bottle", "bandage"][a[0]]: 1})
					say("bought")
		"bought":
			st.bought[a[0]] = true
		"shut":
			st.shut[a[0]] = true
			_stand_shown(a[0])
			if a[1]:
				say("pissed", 20.0)
		"photo":
			_photo = 5.0
			world.hint("Photo in 5 seconds. Stand on the marks!")
		"flash":
			_photo = -99.0
			_flash = 0.35
			street.photo.text = "1 PERSON. NEED 2" if a[0] == 1 else "NOBODY IN IT" if a[0] == 0 else "%d PEOPLE. THANKS!" % (a[0] + 1)
			if a[0] < 2 and world.player.position.distance_to(street.photo_at) < 12.0:
				world.hint("The photo needs 2 people on the marks. It got %d." % a[0])
				say("alone", 30.0)
		"dummy":
			st.dummy = a[0]
			_dummy_to(a[0], false)
		"juke":
			st.juke = a[0]
			_tune()
			if a[0] > 0:
				say("juke")
		"stare":
			_stare = 24.0
			_turned.clear()
		"found":
			st.found[a[0]] = true
			if a[0] == "store":
				_store_open(false)
			if a[0] in ["store", "lost"]:
				say(a[0])
		"gear":
			_gear_gone()
			world.hud.big(Data.GEAR[a[0]][0], Data.GEAR[a[0]][1], 5.0)
			Sound.ui("reward", -4.0)
		_:
			super(what, a)


## A minute before six: dark, and the shop that isn't there has its lights on.
func _slip(on: bool) -> void:
	super(on)
	if on:
		world.maze.open_extra("lost", true)
		Sound.at("tower_bell", street.tower_at + Vector3(0, 18, 0), 0.0, 40.0, 0.6, 0.0)
		if not st.hour:
			world.hud.big("5:59 AM", "It's dark. Zombies on the ground are getting up.", 4.0)
			say("slip", 30.0)
	else:
		if not st.found.has("lost"):
			world.maze.open_extra("lost", false)
		say("dawn", 30.0)

# --- How things look ------------------------------------------------------------------------------------------------------------------------------------------------------

## What lies in the shops is for afterwards.
func _stock(on: bool) -> void:
	for i in plan.loot.size():
		if plan.loot[i].has("shop") and world.maze.pickups.has(i) and is_instance_valid(world.maze.pickups[i]):
			var t: Thing = world.maze.pickups[i]
			t.visible = on
			t.enabled = on and not st.taken.has(i)


func _all_open() -> void:
	for i in street.shutters.size():
		street.lift(i, 1.0)
	street.lift_arcade(1.0)
	world.maze.open_extra("arcade", true, true)
	_stock(true)


func _gear_gone() -> void:
	street.gear_thing.visible = false
	street.gear_thing.enabled = false


func _store_open(at_once: bool) -> void:
	world.maze.open_extra("store", true, true)
	street.camera_thing.enabled = false
	street.dummy_thing.enabled = false
	if at_once:
		street.store_door.visible = false
		return
	Sound.at("gate_open", street.store_door.position, 4.0, 10.0)
	var t := create_tween()
	t.tween_interval(0.9)
	t.tween_property(street.store_door, "position:y", -12.6, 4.0).set_trans(Tween.TRANS_SINE)
	t.tween_callback(street.store_door.hide)


func _dummy_to(n: int, at_once: bool) -> void:
	street.dummy_thing.enabled = n < 3 and not st.found.has("store")
	street.dummy_thing.prompt = "Drag the mannequin" if n == 0 else "Drag it more (%d of 3)" % n
	if at_once:
		street.dummy.position = street.dummy_way[n]
		return
	Sound.at("squeak", street.dummy.position, -4.0, 5.0, 0.7)
	create_tween().tween_property(street.dummy, "position", street.dummy_way[n], 0.5).set_trans(Tween.TRANS_SINE)


func _stand_shown(i: int) -> void:
	street.clerk_things[i].enabled = not st.shut.has(i)
	street.clerk_signs[i].text = "CLOSED" if st.shut.has(i) else Street.STANDS[i]


## Bunny's jukebox: her own songs, heard in her bar and nowhere else, and only when somebody wants them.
func _tune() -> void:
	if is_instance_valid(_song):
		_song.queue_free()
	_song = null
	if int(st.juke) > 0:
		_song = Sound.loop(Yard.SONGS[int(st.juke) - 1], street.juke, -7.0, Sound.MUSIC, 4.0)


## The bar pours, then it writes things down, then it has guests.
func _home(speak: bool) -> void:
	var n := int(st.home)
	var crew := world.played()
	crew.sort()
	for i in street.glasses.size():
		street.glasses[i].visible = n >= 1 and i < maxi(crew.size(), 2)
	if n < 2:
		street.tab.text = "WHO OWES ME\nTHE MAYOR   212\nJERRY   40\nTHE JUDGE   9"
	elif n < 5:
		street.tab.text = "WHO OWES ME\n" + "\n".join(crew.slice(0, 3).map(func(id: StringName) -> String: return "%s   %d" % [(Data.CAST[id].name as String).to_upper(), 48 * (n - 1)]))
	else:
		street.tab.text = "LAST CALL"
	for g in street.regulars:
		g.queue_free()
	street.regulars.clear()
	var o := plan.origin("bar")
	if n >= 3:                                                  # behind the counter, where somebody ought to be
		street.regulars.append(_guest(People.doll(3), o + Vector3(13.6, 0.07, 5.5), PI))
	if n >= 4:
		for i in mini(maxi(crew.size(), 1), 4):
			street.regulars.append(_guest(People.doll_of(crew[i]), o + Vector3([12.5, 14.7, 11.6, 15.5][i], 0.07, 5.5), PI))
	if n == 5:
		for g in street.regulars:
			var to := o + Vector3(12, 0, 11) - g.position
			g.rotation.y = atan2(-to.x, -to.z)
	for i in street.stools.size():
		street.stools[i].position.z = o.z + (7.75 if n < 1 or i % 2 else 8.15)
	if speak:
		_been_home = false


func _guest(mesh: Mesh, at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	street.add_child(n)
	for m: Mesh in [mesh, Props.get_mesh("doll_stand")]:
		var i := MeshInstance3D.new()
		i.mesh = m
		n.add_child(i)
	return n

# --- Every frame ----------------------------------------------------------------------------------------------------------------------------------------------------------

func _own(delta: float) -> void:
	if open_t > -50.0:
		_run_opening(delta)
	if _photo > -50.0:
		_run_photo(delta)
	if Net.guest or world.over:
		return
	_mind_window(delta)
	_mind_clerks()


## The tower strikes six. With every stroke a few more shutters jump a hand's width, and there are feet under them. After the sixth,
## a breath; then every shop on Main Street opens at once, and whoever works there comes out.
func _run_opening(delta: float) -> void:
	var before := open_t
	open_t += delta
	var top := street.tower_at + Vector3(0, 18, 0)
	for k in STRIKES:
		var when := FIRST + k * EACH
		if before < when and open_t >= when:
			_strike_at = open_t
			Sound.at("tower_bell", top, 8.0, 60.0, 1.0, 0.0)
			if world.player.position.distance_to(street.tower_at) < 45.0:
				world.player.cam.shake(0.25)
			if k == 0:
				say("bell")
			for n in range(_order.size() * k / STRIKES, _order.size() * (k + 1) / STRIKES):
				var i: int = _order[n]
				if int(i) < plan.shops.size() and plan.shops[i].at.distance_to(world.player.position) < 40.0:
					Sound.at("door_bang", plan.shops[i].at + Vector3(0, 1, 0), -8.0, 5.0, 1.5)
	for n in _order.size():
		var since := open_t - FIRST - int(float(n) * STRIKES / _order.size()) * EACH
		street.lift(_order[n], maxf(clampf(since * 9.0, 0.0, 1.0) * (0.085 + 0.02 * absf(sin(open_t * 23.0 + n)) * float(since < 0.6)), smoothstep(ALL_UP, ALL_UP + 2.0, open_t + 0.05 * (n % 4))))
	street.lift_arcade(maxf(0.085 * float(open_t > FIRST), smoothstep(ALL_UP, ALL_UP + 2.0, open_t)))
	street.tower_light.light_energy = 3.0 * exp(-2.0 * maxf(open_t - _strike_at, 0.0)) if _strike_at > 0.0 else 0.0
	if before < ALL_UP and open_t >= ALL_UP:
		var heard := 0
		var near := range(plan.shops.size())
		near.sort_custom(func(a: int, b: int) -> bool: return plan.shops[a].at.distance_to(world.player.position) < plan.shops[b].at.distance_to(world.player.position))
		for i: int in near.slice(0, 5):
			heard += 1
			Sound.at("shutter_up", plan.shops[i].at + Vector3(0, 2, 0), 2.0 - heard, 9.0, 0.9 + 0.05 * heard)
		_stock(true)
		say("shops")
	if Net.guest:
		return
	if before < FIRST + EACH and open_t >= FIRST + EACH:          # they have been standing there all night
		_out.clear()
		for s in plan.shops:
			if s.what == "dead":
				var d := world.horde.spawn(s.at + s.out * 1.15, [0, 1, 0, 3][_out.size() % 4])
				d.rotation.y = atan2(-s.out.x, -s.out.z)
				d.goal = Vector3.ZERO
				d.set_state(Dead.STAGGER)
				d.hold = ALL_UP + 1.6 - open_t
				_out.append(d)
	if before < ALL_UP + 2.2 and open_t >= ALL_UP + 2.2:          # to work
		for d in _out:
			if is_instance_valid(d) and d.is_up() and d.kind != 1 and d.state in [Dead.IDLE, Dead.WANDER, Dead.LOOK, Dead.CHASE] and d.prey == 0:
				d.set_state(Dead.IDLE)
				world.horde._listen(d, plan.room_middle(plan.place("square")), 30.0)
	if open_t >= LAST:
		Net.tell("opened", [])


## Five, four, three. Whoever stands on the marks is in it.
func _run_photo(delta: float) -> void:
	var before := _photo
	_photo -= delta
	if int(before) != int(_photo) and _photo > 0.0:
		Sound.at("decoy_beep", street.camera_thing.position + Vector3(0, 1.5, 0), -6.0, 5.0)
	if before > 1.5 and _photo <= 1.5:
		Sound.at("photo", street.camera_thing.position + Vector3(0, 1.5, 0), 0.0, 7.0, 1.0, 0.0)
	street.photo.text = str(ceili(maxf(_photo, 0.0)))
	if _photo > 0.0:
		return
	if Net.guest:
		if _photo < -4.0:
			_photo = -99.0
		return
	var n := 0
	for p: Dictionary in world.people():
		n += int(in_picture(p.at))
	for d: Dead in world.horde.all.values():
		n += int(d.is_up() and in_picture(d.position))
	if int(st.dummy) == 3:
		n += 1
	Net.tell("flash", [n])
	if n >= 2:
		Net.tell("found", ["store"])


func in_picture(at: Vector3) -> bool:
	var q := street.photo_turn.inverse() * (at - street.photo_at)
	return absf(q.x) < 1.85 and absf(q.z) < 1.15


## The one by the gate. Nobody has ever seen it move.
func _mind_window(delta: float) -> void:
	if not is_instance_valid(_caged) or not _caged.is_up() or _caged.state != Dead.STILL:
		return
	var near := {}
	var best := 15.0
	for p: Dictionary in world.people():
		var to: Vector3 = _caged.position - p.at
		if to.length() < 30.0 and (p.look as Vector3).dot(to.normalized()) > 0.35 and plan.clear(p.at, _caged.position, true):
			_moved = 0.0
			return
		if to.length() < best:
			best = to.length()
			near = p
	if near.is_empty():
		return
	_moved += delta
	if _moved < 0.5:
		return
	var way: Vector3 = ((near.at - street.glass_at) * Vector3(1, 0, 1)).normalized()
	_caged.position = street.glass_at + Vector3(clampf(way.x * 1.25, -0.95, 0.95), 0, clampf(way.z * 1.25, -0.25, 0.95))
	_caged.rotation.y = atan2(-way.x, -way.z)


## Whoever hits a cashier has told him. He comes out from behind there, and the stand is shut for good.
func _mind_clerks() -> void:
	for i: int in _clerks.keys():
		var d: Dead = _clerks[i] if is_instance_valid(_clerks[i]) else null
		if d and d.is_up() and not d.turned:
			continue
		if d:
			d.penned = false
		_clerks.erase(i)
		world.count("cashier")
		Net.tell("shut", [i, true])


func _show(delta: float) -> void:
	var me := world.player
	var here := me.position
	_swing(delta)
	_dark = maxf(_dark - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	street.bulb.light_energy = _flash * 11.0
	street.bar_light.light_energy = 2.6 * (1.0 if mood.hush <= 0.0 else 0.5)
	for i in street.clerk_things.size():
		var t := street.clerk_things[i]
		if t.enabled:
			t.prompt = "%s  (%d scrap)" % [SELLS[i], PRICES[i]]
			t.sub = WHAT[i] if me.pocket >= PRICES[i] else "You have %d scrap" % me.pocket
			t.args[0] = i
			if t.args.size() < 2:
				t.args.append(0)
			t.args[1] = me.pocket
	# It has been six for a week; now and then it tries.
	var now := Time.get_ticks_msec() * 0.001
	if open_t > -50.0 and open_t < FIRST:
		street.set_clock(6.0 + (FIRST - open_t) * (FIRST - open_t) * 3.0)
	elif st.hour:
		street.set_clock(6.0 - fmod(now * 0.5, 12.0))
	elif st.night:
		street.set_clock(5.983)
	else:
		street.set_clock(6.0 - 0.006 * maxf(sin(now * 2.1), 0.0) * float(fmod(now, 9.0) < 1.5))
	if _stare > 0.0:
		_stare -= delta
		_turn_dolls()
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_remark()
	if watcher and DisplayServer.get_name() != "headless":
		watcher.animate(delta)


## Those one isn't looking at turn round to one. Everybody sees their own.
func _turn_dolls() -> void:
	var me := world.player
	var look := me.look_way() * Vector3(1, 0, 1)
	look = look.normalized()
	for i in street.dolls.size():
		var d := street.dolls[i]
		var at := d.global_position
		var to := (at - me.position) * Vector3(1, 0, 1)
		var far := to.length()
		if far > 26.0:
			continue
		var seen := look.dot(to.normalized()) > 0.35 and plan.clear(me.position, at, true)
		if not seen and far > 1.5:
			d.global_rotation.y = atan2(to.x, to.z)
			_turned[i] = true
		elif seen and far < 12.0 and _turned.has(i):
			say("stare", 200.0)


## What anybody would say on seeing it for the first time.
func _remark() -> void:
	var me := world.player
	if not me.is_up():
		return
	var at := me.position
	if plan.safe.has(plan.tile(at)):
		say("home%d" % int(st.home) if int(st.home) > 0 else "house")
		return
	if at.distance_to(street.glass_at) < 8.0 and st.clock > 6.0:
		say("window")
	if st.clock > 24.0 and int(st.open) == 0 and me.look_way().dot((street.tower_at + Vector3(0, 16, 0) - at).normalized()) > 0.75:
		say("tower")
	for i in plan.clerks.size():
		if not st.shut.has(i) and at.distance_to(plan.clerks[i].at) < 4.5:
			say("clerk")
	if plan.indoors.get(plan.tile(at), "") == "hall" and at.distance_to(plan.origin("hall") + Vector3(7.4, 0, 5)) < 8.0:
		say("hall")
	if st.clock > 40.0:
		for d in plan.dolls:
			if at.distance_to(d.at) < 6.0:
				say("doll")
				break
