## One level, the Yard or a zone, with everybody in it. The host's on_ask decides, on_tell makes it so for all.
class_name World
extends Node3D

const SHIFT_EVERY := [170.0, 155.0, 150.0, 140.0, 125.0]
const PUSH_EVERY := 1.0 / 15.0

const MAPS := [2, 3, 2, 1, 1, 1]           ## goes up when a zone is laid out anew: visits left unfinished there start over
var zone := 0
var heat := 0
var serial := 0
var seed_ := 0
var plan: MazePlan
var maze: Maze
var yard: Yard
var horde: Horde
var player: Player
var friends := {}                      ## peer -> Friend
var hud: Hud
var over := false
var caught_up := true
## What has happened here. Kept in the save, sent to whoever comes later.
var st := {}
var plates: Array[Dictionary] = []     ## {edge, until, node}
var platters := {}                     ## id -> {node, left}
var bags := {}                         ## id -> Thing
var next_walls := []                   ## edges the coming shift will move
var _shift := 0.0                      ## host: until the next one
var _warned := false
var _push := 0.0
var _said := {}
var _save := 0.0
var _heard := {}
static var _tips := {}               ## what has been explained since the game was started
var _alarm := 0.0
var _count_down := -1.0
var _owed := {}                        ## host: whose pockets haven't been emptied yet
var local: Local                      ## what happens in a zone made by hand; null elsewhere
var rows: Rows                        ## the same, in The Rows
var freight: Freight                  ## and in The Freight
var street: MainStreet                ## and on Main Street
var director: Director
var _show_map := {}                    ## cells everybody has walked


func build(p: Dictionary) -> void:
	zone = p.zone
	heat = p.heat
	serial = p.serial
	seed_ = p.seed
	hud = Hud.new()
	hud.world = self
	add_child(hud)
	st = {"seed": seed_, "phase": 0, "vault": false, "hour": false, "solved": [false, false, false], "riddles": [], "taken": {}, "read": {}, "lanterns": {}, "bags": {}, "cells": {}, "clock": 0.0,
			"count": {"shots": 0, "wrong": 0, "downs": 0, "kills": 0, "boxes": 0, "quiet": 0, "shifts": 0, "deaths": 0}, "map": MAPS[zone], "dare": hash([seed_, 5]) % Data.dares(zone).size(), "met": {}}
	if zone == Game.YARD:
		yard = Yard.new()
		yard.world = self
		add_child(yard)
		yard.build(self)
	else:
		plan = MazePlan.make(zone, seed_)
		maze = Maze.new()
		add_child(maze)
		maze.build(plan)
		for r in plan.riddles:
			st.riddles.append(Riddles.fresh(r))
		maze.show_pieces(st.solved)
		if maze.site:
			st.merge(Local.fresh(plan, Game.run))
	_add_player()
	if plan:
		if maze.site:
			local = Local.of(zone)
			rows = local as Rows
			freight = local as Freight
			street = local as MainStreet
			add_child(local)
			local.setup(self)
			director = Director.new()
			add_child(director)
			director.setup(self)
		var kept: Dictionary = Game.run.get("visit", {}).get(zone, {})
		if maze.site and int(kept.get("map", 1)) != MAPS[zone]:  # left behind in an older layout, which is gone
			kept = {}
		if not Net.guest and not kept.is_empty():
			kept = kept.duplicate(true)
			if not kept.get("hour", false):
				kept.night = false                              # nobody comes back in the middle of that
			catch_up(kept)
		elif local:
			local.catch_up()
		_shift = SHIFT_EVERY[zone]
	caught_up = not Net.guest or zone == Game.YARD
	if plan:
		horde = Horde.new()
		horde.name = "Horde"
		add_child(horde)
		horde.setup(self)
		var life := Life.new()
		add_child(life)
		life.setup(self)
	Net.changed.connect(_match_roster)
	Game.run_changed.connect(_on_run)
	_match_roster()
	hud.start()


func _add_player() -> void:
	if player:
		player.queue_free()
		remove_child(player)
	player = Player.new()
	add_child(player)
	var i := Data.ORDER.find(Game.character)
	if zone == Game.YARD:
		player.setup(self, Game.character, Yard.START + Vector3(-1.8 + i * 1.2, 0.1, 0), 0.0)
	else:
		player.setup(self, Game.character, plan.gate + Vector3(-1.5 + i, 0.1, 0.6), 0.0)
		player.stock()
	player.hurt_by.connect(hud.hurt)


func start_story() -> void:
	if Net.guest:
		return
	if zone == Game.YARD:
		var n: int = Game.run.hours.count(true)
		if not Game.told("opening"):
			Game.run.told["opening"] = true
			Net.tell("talk", [Lines.OPENING])
		else:
			for z in 5:
				if Game.run.hours[z] and not Game.told("back%d" % z):
					Game.run.told["back%d" % z] = true
					if not Lines.BACK[z].is_empty():
						Net.tell("talk", [Lines.BACK[z]])
		if n == 5 and Game.run.ending == "":
			Net.tell("finale", [])
		Game.update()
	elif st.clock < 5.0:
		if not Game.told("enter%d" % zone):
			Game.run.told["enter%d" % zone] = true
			Net.tell("talk", [Lines.ENTER[zone]])
			Game.update()

# --- Asked by others -----------------------------------------------------------------------------------------------------------------------

func eye() -> Vector3:
	return player.cam.global_position if player and player.cam.is_inside_tree() else Vector3.ZERO


## Everybody the dead could care about.
func people() -> Array:
	var out := []
	if player and player.is_inside_tree():
		out.append({"id": Net.my_id(), "at": player.position, "look": player.flat_way(), "seen": player.seen, "hidden": player.hidden(), "low": player.is_low(), "state": player.state, "torch": player.torch_on(), "hp": player.hp / player.hp_most, "safe": is_safe(player.position)})
	for id: int in friends:
		var f: Friend = friends[id]
		if f.heard:
			out.append({"id": id, "at": f.position, "look": f.look, "seen": f.seen, "hidden": f.hidden, "low": f.is_low(), "state": f.state, "torch": f.torch_on(), "hp": f.health, "safe": is_safe(f.position)})
	return out


func is_safe(at: Vector3) -> bool:
	return plan != null and plan.safe.has(plan.tile(at))


func nearest_person(at: Vector3) -> Vector3:
	var best := Vector3(999, 0, 999)
	for p: Dictionary in people():
		if at.distance_to(p.at) < at.distance_to(best):
			best = p.at
	return best


func others_up() -> bool:
	for f: Friend in friends.values():
		if f.heard and f.state == Player.UP:
			return true
	return false


func played() -> Array:
	var out := [Game.character]
	for id: int in Net.roster:
		if id != Net.my_id():
			out.append(Net.roster[id].character)
	return out


func dark() -> bool:
	return maze != null and (maze.look.get("dark", false) or st.get("night", false))


func wet() -> bool:
	return maze != null and maze.look.has("water")


func receive(got: Dictionary) -> void:
	_receive(got)


## What is to be done now: {text, name, at}; no `at` as long as the puzzles aren't solved.
func objective() -> Dictionary:
	if plan == null:
		return {}
	if st.hour:
		return {"text": "Run to the gate and get out!", "name": "GATE", "at": plan.gate}
	if st.vault:
		return {"text": "Grab the clock in the vault", "name": "CLOCK", "at": maze.hour_thing.global_position}
	var n: int = st.solved.count(true)
	if n == 3:
		return {"text": "Vault unlocked. Go open it!", "name": "VAULT", "at": maze.vault_thing.global_position}
	return {"text": "Solve 3 puzzles to open the vault  (%d of 3 done)" % n}


func count(what: String) -> void:
	_count(what)


func step_sound() -> String:
	var s: String = maze.look.steps if maze else "dirt"
	if plan and plan.indoors.get(plan.tile(player.position), "") in ["house", "office", "bar", "hall"]:
		return "wood"
	if plan and plan.on_steel(player.position):
		return "metal"
	return s


func speaking() -> String:
	return hud.speaking() if hud else ""


func hint(text: String) -> void:
	hud.note(text)


## How something works, the first time it happens to somebody.
func tip(what: String, text: String) -> void:
	if not Settings.get_value("show_hints") or _tips.has(what):
		return
	_tips[what] = true
	hud.tip(text)


func safe_spot(at: Vector3) -> Vector3:
	if plan == null:
		return Yard.START
	var t := plan.free_near(at)
	return Vector3(t.x + 0.5, 0.1, t.y + 0.5)


## Where whoever died comes back: the last lantern somebody lit, or the gate.
func wake_up_at() -> Vector3:
	var best := plan.gate
	for i: int in st.lanterns:
		best = maze.lanterns[i].at
	var a := randf() * TAU                              # beside the lantern, not in it
	var spot := Vector3.ZERO
	for i in 12:                                        # whichever side is free
		spot = safe_spot(best + Vector3(cos(a + i), 0, sin(a + i)) * 1.6)
		if spot.distance_to(best) < 2.6 and plan.clear(best + Vector3(cos(a + i), 0, sin(a + i)), spot):
			break
	return spot


## Nobody picks up what doesn't fit.
func wants(t: Thing) -> bool:
	if t.what != "take":
		return true
	var kind: String = plan.loot[t.args[0]].kind
	if kind == "ammo" and not player.has_gun:
		return false
	return kind == "scrap" or player.items[kind] < player.most(kind)


## The corridor the old man could board up at this point; -1 = none.
func plate_edge(at: Vector3) -> int:
	if plan == null:
		return -1
	var best := -1
	var best_d := 3.6
	var c := plan.cell_at(at)
	for n in plan.neighbours(c):
		var e := plan.edge(c, n)
		if plan.open[e] and plan.room_of(c) != plan.room_of(n) or plan.open[e] and plan.room_of(c) < 0:
			var d := (plan.edge_at(e) - at).length()
			if d < best_d and not plates.any(func(p: Dictionary) -> bool: return p.edge == e):
				best_d = d
				best = e
	return best

# --- Time ------------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_push -= delta
	if _push <= 0.0 and Net.active and player:
		_push = PUSH_EVERY
		Net.push(player.pack())
	if plan == null:
		return
	_walked()
	for i in range(plates.size() - 1, -1, -1):
		plates[i].left -= delta
		if plates[i].left <= 0.0:
			_drop_plate(i)
	if over:
		return
	st.clock += delta
	_notice(delta)
	if Net.guest:
		return
	_shift -= delta
	var warn := 25.0 if Game.yard("tower") > 1 else 15.0
	if not _warned and _shift < warn and not maze.shifting():
		_warned = true
		Net.tell("warn", [warn])
	if _shift <= 0.0:
		_warned = false
		_shift = SHIFT_EVERY[zone] * (0.32 if st.hour else 1.0)
		Net.tell("shift", [int(st.phase) + 1])
	_save += delta
	if _save > 45.0:
		_save = 0.0
		Game.save()
	if _count_down >= 0.0:
		_count_down -= delta
		if _count_down < 0.0:
			_leave_zone()


func _walked() -> void:
	for p: Dictionary in people():
		var c := plan.cell_at(p.at)
		if not st.cells.has(c):
			st.cells[c] = true
			var room := plan.room_of(c)
			if room >= 0:                                   # a room is seen as a whole
				for k in plan.size * plan.size:
					if plan.room_of(k) == room:
						st.cells[k] = true
	if Game.character == &"old_man":
		var c := plan.cell_at(player.position)
		for n in plan.neighbours(c):
			if plan.open[plan.edge(c, n)] and not st.cells.has(n) and plan.room_of(n) < 0:
				st.cells[n] = true
				for m in plan.neighbours(n):
					if plan.open[plan.edge(n, m)] and plan.room_of(m) < 0:
						st.cells[m] = true


## Small remarks when one meets something for the first time, or it gets tight.
func _notice(delta: float) -> void:
	_alarm -= delta
	if _alarm > 0.0 or horde == null or not player.is_up():
		return
	_alarm = 0.5
	var after := 0
	for d: Dead in horde.all.values():
		if not d.is_up():
			continue
		var dist := d.position.distance_to(player.position)
		if d.state == Dead.CHASE and dist < 14.0:
			after += 1
		if dist < 11.0 and d.visible and plan.clear(player.position, d.position, true) and player.look_way().dot((d.position - player.position).normalized()) > 0.6:
			var what: String = ["", "dont_know", "pretender", "warm", "dukes"][d.kind]
			if what != "" and not (what == "dont_know" and d.turned):
				say_once(what)
	if after >= 3:
		say_once("pack", 90.0)
	if player.hp < player.hp_most * 0.3:
		say_once("low", 60.0, String(Game.character))


## `again`: seconds until it may be said once more; 0 = never in this zone.
func say_once(what: String, again := 0.0, by := "") -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _heard.has(what) and (again == 0.0 or now - _heard[what] < again):
		return
	_heard[what] = now
	var line := Lines.pick(what)
	if by != "":
		for l: Array in Lines.SAY[what]:
			if l[0] == by:
				line = l
	hud.talk([line])

## The same for lines that belong to one zone.
func say_line(what: String, lines: Array, again := 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _heard.has(what) and (again == 0.0 or now - _heard[what] < again):
		return
	_heard[what] = now
	hud.talk([lines.pick_random()])

# --- Host: somebody wants something -----------------------------------------------------------------------------------------------------------------------

func _count(what: String, much := 1) -> void:
	st.count[what] = int(st.count.get(what, 0)) + much


func on_ask(peer: int, what: String, a: Array) -> void:
	match what:
		"act":
			Net.tell("act", [peer] + a)
		"point":
			Net.tell("point", [peer, a[0]])
		"banked":
			if _owed.has(peer):
				_owed.erase(peer)
				Game.run.scrap += clampi(a[0], 0, 400)
				Game.update()
		"talk", "mirror", "radio", "build", "learn", "wear", "start", "ending", "switch":
			if yard:
				_ask_yard(peer, what, a)
		_:
			if plan and not over:
				_ask_zone(peer, what, a)


func _ask_yard(peer: int, what: String, a: Array) -> void:
	match what:
		"talk":
			Net.tell("chat", [a[0]])
		"mirror":
			Net.tell_to(peer, "mirror")
		"radio":
			Net.tell("radio", [(yard.song + 1) % (Yard.SONGS.size() + 1)])
		"build":
			var level := Game.yard(a[0])
			var info: Array = Data.YARD[a[0]]
			if level >= info.size() - 1:
				return
			var price: int = info[level + 1][0]
			if Game.run.scrap < price:
				Net.tell_to(peer, "note", ["Needs %d scrap. You have %d." % [price, Game.run.scrap]])
				return
			Game.run.scrap -= price
			Game.run.yard[a[0]] = level + 1
			Game.update()
			Net.tell("built", [a[0], level + 1])
		"wear":
			var hat: String = a[1]
			if Data.CAST.has(a[0]) and (hat == "" or Data.HATS.has(hat) and Lore.has_all(Data.HATS[hat][1], Game.run.lore)):
				Game.run.wear[a[0]] = hat
				Game.update()
		"learn":
			var who: StringName = a[0]
			var t: String = a[1]
			if not Data.CAST.has(who) or not (t in Data.COMMON or t in Data.OWN[who]) or Game.traits(who).has(t) or Game.nerve_left(who) < Data.TRAITS[t][2]:
				return
			if not Game.run.traits.has(who):
				Game.run.traits[who] = []
			Game.run.traits[who].append(t)
			Game.update()
		"start":
			if a[0] > Game.reached():
				Net.tell_to(peer, "note", ["Locked. Beat %s first." % Data.ZONES[Game.reached()]])
			elif not _everybody_near(Yard.GATES[a[0]], 11.0):
				Net.tell("note", ["%s wants to enter %s. All players go to the gate." % [Net.name_of(peer), Data.ZONES[a[0]]]])
			else:
				Game.travel.call_deferred(a[0])
		"ending":
			if Game.run.ending == "" and Game.run.hours.count(true) == 5 and Lines.ENDINGS.has(a[0]):
				Game.run.ending = a[0]
				Game.update()
				Net.tell("ending", [a[0]])


func _everybody_near(at: Vector3, reach: float) -> bool:
	return people().all(func(p: Dictionary) -> bool: return p.at.distance_to(at) < reach or p.state != Player.UP)


func _ask_zone(peer: int, what: String, a: Array) -> void:
	match what:
		"noise":
			if freight and a[1] > 6.0:
				freight.rang(a[0])
			if not (is_safe(a[0]) or local and local.drowned()) or a[1] >= 40.0:               # behind that door only a shot is heard
				horde.noise(a[0], a[1], peer)
		"part":
			var i: int = a[0]
			var state: Dictionary = st.riddles[i]
			var result := Riddles.use(plan.riddles[i], state, a[1])
			Net.tell("part", [i, a[1], state, result])
			var at := plan.room_middle(plan.room("puzzle", i))
			horde.noise(at, 7.0)
			if result == "wrong":
				_count("wrong")
				horde.rally(at, 34.0)
				horde.spawn_somewhere(16.0)
			elif result == "done":
				st.solved[i] = true
				Game.run.nerve += 1
				Net.tell("solved", [st.solved, i])
				Game.update()
				if zone == 3 and st.solved.count(true) == 1:
					_bring_dukes()
		"read":
			if not st.read.has(a[0]):
				st.read[a[0]] = true
			Net.tell("read", [a[0], peer])
		"take":
			_take(peer, a[0])
		"lantern":
			if not st.lanterns.has(a[0]):
				st.lanterns[a[0]] = true
				Net.tell("lantern", [a[0]])
		"vault":
			if st.solved.count(true) < 3:
				Net.tell_to(peer, "note", ["Vault locked. Solve %d more puzzle%s." % [3 - st.solved.count(true), "" if st.solved.count(true) == 2 else "s"]])
			elif not st.vault:
				st.vault = true
				Net.tell("vault")
				horde.noise(plan.edge_at(plan.vault_edge), 30.0)
		"hour":
			if st.vault and not st.hour:
				st.hour = true
				Net.tell("hour", [peer])
				_shift = 9.0
				_warned = true
				horde.rally(plan.room_middle(plan.room("vault")), 60.0)
				for i in 3 + Net.headcount() + heat:
					horde.spawn_somewhere(15.0, 3 if i % 3 == 0 else 0)
				if zone == 4:
					_bring_dukes()
		"gate":
			_ask_gate(peer)
		"hit":
			var d: Dead = horde.all.get(a[0])
			if d and d.is_up():
				var how: String = a[3]
				horde.hurt(a[0], clampf(a[1], 0.0, 1000.0), a[2], how, peer)
				if d.state == Dead.DOWN:
					_count("kills")
		"finish":
			if horde.finish(a[0], peer):
				_count("kills")
				horde.noise(horde.all[a[0]].position, 5.0, peer)
		"caught":
			horde.caught(a[0], peer)
		"broke":
			horde.broke(a[0], peer)
		"quiet":
			var d: Dead = horde.all.get(a[0])
			if d and d.is_up() and d.open_to_quiet(0.8):
				if d.state in [Dead.SLEEP, Dead.FEED]:
					d.doomed = true
				else:
					d.set_state(Dead.IDLE)
					d.since = -9.0
				d.next_think = 9.0                                # too late to notice anything
				var silent: bool = a[1]
				get_tree().create_timer(0.42 if silent else 0.8).timeout.connect(func() -> void:
					if is_instance_valid(d) and d.is_up():
						horde.hurt(d.id, 999.0, -d.basis.z, "quiet", peer)
						_count("kills")
						_count("quiet")
						if not silent:
							horde.noise(d.position, 3.0, peer))
		"fire":
			_count("shots")
			Net.tell("fire", [peer, a[0], a[1]])
			horde.noise(a[0], a[2] if a.size() > 2 else 45.0, peer)
		"bottle":
			Net.tell("bottle", [peer, a[0], a[1]])
		"ability":
			_ability(peer, a)
		"eat":
			if platters.has(a[0]) and platters[a[0]].left > 0:
				Net.tell("eat", [a[0], peer])
		"down":
			_count("downs")
			Net.tell("downed", [peer])
		"up":
			pass
		"help":
			Net.tell_to(a[0], "get_up")
		"died":
			_count("deaths")
			Game.run.deaths += 1
			if local:
				var id: StringName = Game.character if peer == Net.my_id() else Net.roster[peer].character if Net.roster.has(peer) else &"rick"
				Game.run.falls[zone] = String(id)
			if horde:
				get_tree().create_timer(2.5).timeout.connect(horde.drift_off.bind(a[0]))
			if int(a[1]) > 0:
				var id: int = st.bags.size() + 1
				while st.bags.has(id):
					id += 1
				var at := safe_spot(a[0])
				st.bags[id] = [at, int(a[1])]
				Net.tell("bag", [id, at, int(a[1])])
		"bag":
			if st.bags.has(a[0]):
				var much: int = st.bags[a[0]][1]
				st.bags.erase(a[0])
				Net.tell("bag_gone", [a[0], peer, much])
		_:
			if local:
				local.ask(peer, what, a)


func _take(peer: int, i: int) -> void:
	if st.taken.has(i) or i < 0 or i >= plan.loot.size():
		return
	st.taken[i] = true
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_, i])
	var got := {}
	match plan.loot[i].kind:
		"scrap":
			got = {"scrap": r.randi_range(3, 6)}
		"chest":
			got = {"scrap": r.randi_range(9, 16), ["bandage", "ammo", "bottle"][r.randi() % 3]: r.randi_range(1, 2)}
			if director and director.mercy():                       # it watches, and it isn't always unkind
				got = {"scrap": got.scrap, "bandage": 2}
			if got.has("ammo"):
				got.ammo += 2
			_count("boxes")
			horde.noise(plan.loot[i].at, 6.0)
		"ammo":
			got = {"ammo": r.randi_range(2, 3)}
		"mark":
			var id := "%d-%d" % [zone, _mark_number(i)]
			got = {"mark": _mark_number(i)}
			if id not in Game.run.marks:
				Game.run.marks.append(id)
				if Game.run.marks.size() % 5 == 0:
					Game.run.nerve += 1
					Net.tell("note", ["5 chalk messages found. +1 skill point"])
				Game.update()
		var kind:
			got = {kind: 1}
	Net.tell("take", [i, peer, got])


func _mark_number(i: int) -> int:
	var n := 0
	for k in i:
		n += int(plan.loot[k].kind == "mark")
	return n % 5


func marks_here() -> int:
	var n := 0
	for i: int in st.taken:
		n += int(plan.loot[i].kind == "mark")
	return n


func _ability(peer: int, a: Array) -> void:
	var who: StringName = a[0]
	var at: Vector3 = a[1]
	var has: Array = a[3]
	match who:
		&"moist":
			horde.rally(at, 24.0, peer)
			Net.tell("ability", [peer, who, at, 0.0])
		&"rick", &"bd":                                     # they do it on their own; the others only see it
			Net.tell("ability", [peer, who, at, 0.0])
		&"affy":
			var way: Vector3 = a[2]
			Net.tell("noisemaker", [peer, at + Vector3(0, 1.6, 0) + way * 0.4, way * 11.0 + Vector3(0, 4.5, 0), 16.0 if has.has("loud") else 10.0])
		&"bunny":
			horde.hush(at, 10.0 if has.has("round") else 7.0, 5.0 if has.has("round") else 3.5)
			Net.tell("ability", [peer, who, at, 0.0])
		&"old_man":
			var e := plate_edge(at + (a[2] as Vector3) * 2.4)
			if e >= 0:
				Net.tell("plate", [peer, e, 2 if has.has("spare") else 1, 32.0 if has.has("oak") else 20.0])
		&"lapper":
			Net.tell("ability", [peer, who, at, 1.0 if has.has("stare") else 0.0])
		&"tdog":
			var id := randi() % 1000000
			Net.tell("platter", [id, safe_spot(at + (a[2] as Vector3) * 1.1), 5 if has.has("feast") else 3])


func _bring_dukes() -> void:
	if horde.dukes == null or not is_instance_valid(horde.dukes):
		if horde.spawn_somewhere(22.0, 4):
			Net.tell("said", ["dukes"])


func _ask_gate(peer: int) -> void:
	if not _everybody_near(plan.gate, 9.0):
		if st.hour and _count_down < 0.0:
			_count_down = 20.0
			Net.tell("note", ["%s is at the gate. It closes in 20 seconds!" % Net.name_of(peer)])
		elif not st.hour:
			Net.tell("note", ["%s wants to leave. All players go to the gate." % Net.name_of(peer)])
		return
	_leave_zone()


## Home, or down a way that leads on to another zone.
func _leave_zone(to := Game.YARD) -> void:
	_count_down = -1.0
	for id: int in friends:
		_owed[id] = true
	if not st.hour:                                  # what has been done stays done
		Net.tell("bank")
		over = true
		if not friends.is_empty():                   # their pockets are on the way
			await get_tree().create_timer(0.6).timeout
		Game.run.visit[zone] = snapshot()
		Game.travel(to)
		return
	over = true
	var first: bool = not Game.run.hours[zone]
	var fast: bool = st.clock < Data.PAR[zone]
	var clean := int(st.count.deaths) == 0
	var marks := marks_here() == 5
	var dare: bool = Data.dare_done(zone, st.dare, st.count)
	var scrap := 40 + zone * 15 + heat * 12 + (20 if fast else 0) + (20 if clean else 0) + (20 if marks else 0)
	var nerve := 1 + int(dare) + int(first)
	Game.run.scrap += scrap
	Game.run.nerve += nerve
	Game.run.hours[zone] = true
	Game.run.clears[zone] += 1
	Game.run.medals[zone] = int(Game.run.medals[zone]) | int(fast) | int(clean) << 1 | int(marks) << 2
	if int(Game.run.best[zone]) == 0 or st.clock < Game.run.best[zone]:
		Game.run.best[zone] = int(st.clock)
	Game.run.visit.erase(zone)
	Game.run.tries += 1
	Game.run.kills += int(st.count.kills)
	Net.tell("bank")
	Game.update()
	Net.tell("done", [{"zone": zone, "time": int(st.clock), "fast": fast, "clean": clean, "marks": marks, "dare": dare, "scrap": scrap, "nerve": nerve, "kills": st.count.kills, "deaths": st.count.deaths, "first": first, "to": to}])

# --- Everybody: it happened ---------------------------------------------------------------------------------------------------------------------------------

func on_tell(what: String, a: Array) -> void:
	match what:
		"act":
			if friends.has(a[0]):
				(friends[a[0]] as Friend).act(a[1], a.slice(2))
		"point":
			hud.point(a[0], a[1])
			Sound.ui("item_pickup", -12.0, 1.4)
		"note":
			hud.note(a[0])
		"talk":
			hud.talk(a[0])
		"came":
			if a[0] != Net.my_id():
				hud.note("%s is here" % a[1])
		"left":
			hud.note("%s left" % a[1])
		"said":
			say_once(a[0], 30.0)
		"chat", "mirror", "radio", "built", "finale", "ending":
			_tell_yard(what, a)
		"bank":
			if player.pocket > 0:
				var much := player.pocket
				player.pocket = 0
				if Net.guest:
					Net.ask("banked", [much])
				else:
					Game.run.scrap += much
		_:
			if plan:
				_tell_zone(what, a)


func _tell_yard(what: String, a: Array) -> void:
	if yard == null:
		return
	match what:
		"chat":
			var stage := mini(Game.run.hours.count(true), Lines.YARD.size() - 1)
			var lines: Array = Lines.yard(String(a[0]), stage)
			var f: Dictionary = yard.folk[StringName(a[0])]
			hud.talk([lines[f.line % lines.size()]], true)
			f.line += 1
		"mirror":
			hud.open_mirror()
		"radio":
			yard.tune(a[0])
		"built":
			yard.refresh()
			player.refit()
			Sound.ui("level_up", -4.0)
			hud.note("%s: %s" % [Data.YARD[a[0]][0], Data.YARD[a[0]][a[1]][1]])
		"finale":
			hud.finale()
		"ending":
			hud.show_ending(a[0])


func _tell_zone(what: String, a: Array) -> void:
	match what:
		"part":
			st.riddles[a[0]] = a[2]
			maze.puzzles[a[0]].apply(a[2], a[1], a[3])
			maze.puzzles[a[0]].pull(a[1])
			if a[3] == "wrong":
				hud.talk([Lines.pick("wrong")])
				player.cam.shake(0.5)
		"solved":
			st.solved = a[0]
			maze.show_pieces(st.solved)
			hud.big("Vault unlocked" if st.solved.count(true) == 3 else "Puzzle solved", "Go to the vault. It's on your map (%s)" % Controls.key_name("map") if st.solved.count(true) == 3 else "%d of 3   +1 skill point" % st.solved.count(true))
			hud.talk([Lines.pick("last_piece" if st.solved.count(true) == 3 else "piece")])
			if local:
				local.on_solved(a[1])
		"read":
			st.read[a[0]] = true
			if a[1] == Net.my_id():
				hud.read(plan.notes[a[0]])
			else:
				hud.note("%s found a clue. It's in your notebook." % Net.name_of(a[1]))
		"take":
			st.taken[a[0]] = true
			maze.taken(a[0])
			if a[1] == Net.my_id():
				_receive(a[2])
			elif a[2].has("mark"):
				hud.talk([["scrappy", Lines.MARKS[zone][a[2].mark]]])
		"lantern":
			st.lanterns[a[0]] = true
			maze.light_lantern(a[0])
			Sound.at("skill_ready", maze.lanterns[a[0]].at, 0.0, 8.0)
			hud.note("Checkpoint. If you die, you come back here.")
			say_once("lantern")
		"vault":
			st.vault = true
			maze.open_vault()
			hud.note("Vault open. Grab the clock!")
		"hour":
			st.hour = true
			_warned = true
			maze.hour_thing.enabled = false
			maze.hour_thing.visible = false
			Sound.ui("dawn_breaks", 0.0)
			player.cam.shake(1.0)
			hud.big("You got the clock", "Run to the gate! It's on your map (%s)" % Controls.key_name("map"))
			hud.talk(Lines.HOUR[zone])
			if local:
				local.on_hour()
		"warn":
			Sound.ui("horn", -10.0, 0.5)
			hud.note("Walls move in %d seconds" % int(a[0]))
			_look_ahead()
		"shift":
			_count("shifts")
			st.phase = a[0]
			next_walls = []
			for i in range(plates.size() - 1, -1, -1):
				_drop_plate(i)
			maze.shift_to(a[0])
			player.cam.shake(0.8)
			say_once("shift", 200.0)
		"struck":
			horde.struck(a[0], a[1], a[2], a[3], a[4] == Net.my_id())
			if a[3] and a[4] == Net.my_id():
				player.killed_one()
				hud.kill()
		"gripped":
			if a[1] != Net.my_id() and player.held_by == a[0]:
				player._let_go()
		"thud":
			Sound.at("structure_hit_metal", a[0] + Vector3(0, 1.2, 0), 3.0, 9.0, 0.5)
			Fx.burst(self, a[0] + Vector3(0, 1.2, 0), Color(0.6, 0.56, 0.5), 14, 3.0, 0.07, 0.5)
		"angry":
			if a[0] == Net.my_id():
				tip("angry", "Two light hits stun a zombie. On the third it swings back.")
		"floored":
			if a[0] == Net.my_id():
				tip("floor", "It's not dead. Press %s to finish it before it gets up." % Controls.key_name("interact"))
		"fire":
			_shot(a[0], a[1], a[2])
		"bottle":
			_bottle(a[1], a[2])
		"noisemaker":
			_noisemaker(a[0], a[1], a[2], a[3])
		"plate":
			_plate(a[0], a[1], a[2], a[3])
		"platter":
			_platter(a[0], a[1], a[2])
		"eat":
			_eat(a[0], a[1])
		"ability":
			_show_ability(a[0], a[1], a[2], a[3])
		"downed":
			if a[0] != Net.my_id():
				hud.note("%s is down" % Net.name_of(a[0]))
				say_once("down", 40.0)
		"get_up":
			player.get_up(0.6 if Game.yard("bunks") > 1 else 0.4)
		"bag":
			st.bags[a[0]] = [a[1], a[2]]
			_bag(a[0], a[1], a[2])
		"bag_gone":
			st.bags.erase(a[0])
			if bags.has(a[0]):
				(bags[a[0]] as Node).queue_free()
				bags.erase(a[0])
			if a[1] == Net.my_id():
				_receive({"scrap": a[2]})
		"done":
			over = true
			hud.results(a[0])
			Sound.ui("reward", 0.0)
		_:
			if local:
				local.told(what, a)


func _receive(got: Dictionary) -> void:
	for kind: String in got:
		if kind == "mark":
			hud.talk([["scrappy", Lines.MARKS[zone][got.mark]]], true)
			Sound.ui("note", -6.0)
			continue
		var n: int = got[kind]
		if kind == "scrap":
			if Game.character == &"affy":
				n = roundi(n * (1.67 if Game.has_trait("offcuts") else 1.33))
			player.pocket += n
		else:
			player.items[kind] = mini(player.items[kind] + n, player.most(kind))
		hud.gain(kind, n)
	if not got.has("mark"):
		Sound.ui("item_pickup", -8.0)


## Which walls the next shift will move, for the map.
func _look_ahead() -> void:
	var p := MazePlan.make(zone, seed_, true)
	p.shift_to(st.phase)
	var moves := p.shift_to(int(st.phase) + 1)
	next_walls = moves[0] + moves[1]

# --- What players put into the world ---------------------------------------------------------------------------------------------------------------------------

func _shot(peer: int, from: Vector3, to: Vector3) -> void:
	Sound.at("pistol_shot", from, 2.0, 16.0)
	Fx.burst(self, from, Color(1.0, 0.8, 0.4), 8, 4.0, 0.05, 0.12, (to - from).normalized(), 0.0)
	Fx.burst(self, to, Color(0.7, 0.66, 0.6), 8, 2.5, 0.05, 0.4)
	var flash := Build.lamp_light(self, from, Color(1.0, 0.8, 0.5), 6.0, 12.0)
	get_tree().create_timer(0.05).timeout.connect(flash.queue_free)
	if friends.has(peer):
		(friends[peer] as Friend).body.stagger = 0.3


## Throws a thing. It is returned where it hit something; null when the world went away in the meantime.
func _toss(what: String, from: Vector3, v: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Props.get_mesh(what)
	m.position = from
	add_child(m)
	var pos := from
	var t := 0.0
	while t < 4.0:
		var dt := get_process_delta_time()
		t += dt
		v.y -= 14.0 * dt
		var next := pos + v * dt
		var q := PhysicsRayQueryParameters3D.create(pos, next, Build.WALLS | Build.THINGS)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			pos = hit.position + n * 0.1
			if what == "bottle" or n.y > 0.5:
				m.position = pos
				break
			v = v.bounce(n) * 0.3                          # off a wall, and down
			next = pos
		pos = next
		m.position = pos
		m.rotation += Vector3(9, 4, 2) * dt
		await get_tree().process_frame
		if not is_inside_tree():
			return null
	return m


func _bottle(from: Vector3, v: Vector3) -> void:
	var m: MeshInstance3D = await _toss("bottle", from, v)
	if m == null:
		return
	var pos := m.position
	m.queue_free()
	Sound.at("glass_break", pos, 2.0, 9.0)
	Fx.burst(self, pos, Color(0.4, 0.6, 0.35), 14, 3.0, 0.05, 0.5)
	if horde:
		horde.noise(pos, 19.0)


func _plate(peer: int, e: int, most: int, secs: float) -> void:
	var mine := plates.filter(func(p: Dictionary) -> bool: return p.by == peer)
	if mine.size() >= most:
		_drop_plate(plates.find(mine[0]))
	var n := Node3D.new()
	n.transform = maze._edge_xf(e)
	add_child(n)
	var m := Build.prop(n, "boards", 0, Vector3(0, 0, 0), 0.0, 1.0, false)
	Build.solid(n, Vector3(5.0, 2.7, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 1.35, 0)))
	m.position.y = 2.5
	create_tween().tween_property(m, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sound.at("build_place", n.position + Vector3(0, 1, 0), 4.0, 9.0, 0.7)
	plan._edge_tiles(e, true)
	plates.append({"edge": e, "left": secs, "node": n, "by": peer})
	Fx.dust(self, n.transform)


func _drop_plate(i: int) -> void:
	var p := plates[i]
	plates.remove_at(i)
	plan._edge_tiles(p.edge, plan.open[p.edge] == 0)
	Sound.at("structure_break", p.node.position + Vector3(0, 1, 0), -2.0, 7.0)
	(p.node as Node).queue_free()


func _platter(id: int, at: Vector3, n: int) -> void:
	var t := Thing.make(self, at, "Eat", "eat", [id], 0.35, 2.2)
	t.mark = 0.2
	t.model(Props.get_mesh("platter", n))
	platters[id] = {"node": t, "left": n}
	Sound.at("item_drop", at, 0.0, 5.0)
	hud.note("Food is ready: %d plates" % n)


func _eat(id: int, peer: int) -> void:
	if not platters.has(id):
		return
	var p: Dictionary = platters[id]
	p.left -= 1
	if peer == Net.my_id():
		player.mend(35.0 * player.appetite())
	Sound.at("use_eat", (p.node as Node3D).position, 0.0, 4.0)
	if p.left <= 0:
		(p.node as Node).queue_free()
		platters.erase(id)
	else:
		((p.node as Node).get_child(0) as MeshInstance3D).mesh = Props.get_mesh("platter", p.left)


func _show_ability(peer: int, who: StringName, at: Vector3, more: float) -> void:
	match who:
		&"moist":
			Sound.at("horn", at + Vector3(0, 1.4, 0), -4.0, 9.0, 1.5)
			Fx.burst(self, at + Vector3(0, 1.2, 0), Color(0.96, 0.6, 0.24), 26, 5.0, 0.07, 0.7)
			_done("Game's over", peer)
		&"rick":
			_done("Six Shot", peer)
		&"bd":
			_done("One of them", peer)
		&"bunny":
			Sound.at("bell", at + Vector3(0, 1.4, 0), 2.0, 12.0, 1.3)
			_done("Last call", peer)
		&"lapper":
			Sound.ui("skill_ready", -4.0, 0.7)
			hud.look_twice(at, 45.0 if more > 0.0 else 30.0, 14.0 if more > 0.0 else 8.0)
			_done("Ping", peer)


func _done(what: String, peer: int) -> void:
	hud.note(what if peer == Net.my_id() else "%s: %s" % [Net.name_of(peer), what])


## Affy's gadget: lands somewhere and screams until its battery is empty.
func _noisemaker(peer: int, from: Vector3, v: Vector3, secs: float) -> void:
	_done("Noisemaker", peer)
	var m: MeshInstance3D = await _toss("noisemaker", from, v)
	if m == null:
		return
	m.rotation = Vector3.ZERO
	Fx.burst(self, m.position, Color(0.9, 0.5, 0.2), 8, 2.0, 0.04, 0.4)
	var left := secs
	while left > 0.0:
		Sound.at("decoy_beep", m.position, 3.0, 12.0, 1.0 + 0.12 * (int(left * 2.0) % 2))
		m.scale = Vector3.ONE * 1.25
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.3)
		if horde:
			horde.noise(m.position, 26.0)
			horde.lure(m.position, 26.0)
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
		left -= 0.5
	Sound.at("structure_break", m.position, -8.0, 5.0, 1.6)
	m.queue_free()


## Somebody who keeps everybody quiet is close by, or is the one at this keyboard.
func lapper_near() -> bool:
	if Game.character == &"lapper":
		return true
	for f: Friend in friends.values():
		if f.id == &"lapper" and f.state == Player.UP and f.position.distance_to(player.position) < 20.0:
			return true
	return false


func _bag(id: int, at: Vector3, much: int) -> void:
	var t := Thing.make(self, at, "Pick up your scrap (%d)" % much, "bag", [id], 0.3, 2.2)
	t.mark = 0.3
	t.model(Props.get_mesh("bag"))
	Build.lamp_light(t, Vector3(0, 0.8, 0), Color(1.0, 0.6, 0.25), 1.2, 4.0)
	bags[id] = t


func after_death() -> void:
	hud.black(true)
	say_after_death()
	await get_tree().create_timer(4.2).timeout
	if not is_inside_tree() or over:
		return
	player.come_back(wake_up_at())
	hud.black(false)


func say_after_death() -> void:
	_heard.erase("died")
	say_once("died")

# --- Coming and going --------------------------------------------------------------------------------------------------------------------------------------------

func snapshot() -> Dictionary:
	return st.duplicate(true)


## Everything that has happened here so far, all at once.
func catch_up(s: Dictionary) -> void:
	caught_up = true
	if plan == null:
		return
	var clean := st
	st = s.duplicate(true)
	clean.merge(st, true)
	st = clean
	if int(st.phase) > plan.phase:
		maze.shift_to(st.phase, true)
	for i in plan.riddles.size():
		maze.puzzles[i].apply(st.riddles[i])
	maze.show_pieces(st.solved)
	for i: int in st.taken:
		maze.taken(i)
	for i: int in st.lanterns:
		maze.light_lantern(i)
	if st.vault:
		maze.open_vault(true)
	if st.hour:
		maze.hour_thing.enabled = false
		maze.hour_thing.visible = false
	if local:
		local.catch_up()
	for id: int in st.bags:
		if not bags.has(id):
			_bag(id, st.bags[id][0], st.bags[id][1])
	if player and Net.guest and st.clock > 20.0:           # whoever comes later starts where the others would wake up
		player.position = wake_up_at()
		player.reset_physics_interpolation()
		player.cam.reset(player.position, 0.0)


func _match_roster() -> void:
	for id: int in friends.keys():
		if not Net.roster.has(id) or not Net.roster[id].in_game:
			(friends[id] as Node).queue_free()
			friends.erase(id)
	for id: int in Net.roster:
		if id != Net.my_id() and Net.roster[id].in_game and not friends.has(id):
			var f := Friend.new()
			add_child(f)
			f.setup(self, id, Net.roster[id].character)
			friends[id] = f
	if yard:
		yard.refresh()


func on_push(peer: int, s: Array) -> void:
	if friends.has(peer):
		(friends[peer] as Friend).take(s)


func _on_run() -> void:
	if yard:
		yard.refresh()
	if player:
		player.refit()


## In the Yard one can become somebody else.
func become(id: StringName) -> void:
	if yard == null or id == Game.character:
		return
	var at := player.position
	var yaw := player.cam.yaw
	Game.set_character(id)
	_add_player()
	player.position = at
	player.reset_physics_interpolation()
	player.cam.reset(at, yaw)
	yard.refresh()
