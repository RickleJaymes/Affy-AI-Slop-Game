## Tries every single thing once and says whether it did what it should.
## godot --headless --fixed-fps 60 --path . res://tools/feature_test.tscn -- part=guns|powers|gadgets|specials|bosses|body|saves|crowd|flow|rescue|mates|perks|growth|campaign   (without: all)
extends Node

## A player with a hand up its back.
class Puppet extends RefCounted:
	var p: Player
	var move := Vector3.ZERO
	var sprint := false
	var fire := false
	var aim := false
	var at: Variant = null                       ## looks there: Vector3 or Zed
	var part := Vector3(0, 1.2, 0)
	var skill := 1.0
	var style := ""
	var lead := false
	func think(_d: float) -> void:
		if at is Zed and not is_instance_valid(at):
			at = null
		if at != null:
			var d: Vector3 = ((at as Zed).at + part * (at as Zed).size if at is Zed else at as Vector3) - p.eyes()
			p.yaw = atan2(-d.x, -d.z)
			p.pitch = atan2(d.y, Vector2(d.x, d.z).length())

var w: World
var p: Player
var b: Puppet
var bad := 0
var done := 0
var _map := &"detour"                            ## map=: where part=rescue takes place
const PARTS := ["guns", "powers", "gadgets", "specials", "bosses", "body", "saves", "crowd", "flow", "rescue", "mates", "perks", "growth", "campaign"]


func _enter_tree() -> void:
	Game.testing = true


func ok(what: String, fine: bool, more: Variant = "") -> void:
	done += 1
	if not fine:
		bad += 1
	print("%s %s %s" % ["ok  " if fine else "FAIL", what, "" if fine else "-> " + str(more)])


func secs(s: float) -> void:
	for i in int(s * 60.0):
		await get_tree().physics_frame


func until(f: Callable, most := 10.0) -> bool:
	var t := 0.0
	while not f.call():
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if t > most:
			return false
	return true


func _ready() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			only = a.trim_prefix("part=")
		if a.begins_with("map="):
			_map = StringName(a.trim_prefix("map="))
	for part: String in PARTS:
		if only in ["", part]:
			print("-- ", part)
			await call("_" + part)
	print("%s: %d of %d" % ["ALL GOOD" if bad == 0 and done > 0 else "SOMETHING IS WRONG", done - bad, done])
	get_tree().quit(0 if bad == 0 and done > 0 else 1)


func open(who: StringName = &"rick", bots: Array = [], map := &"proving") -> void:
	if w:
		w.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Game.character = who
	Game.run = {"hard": 1, "friendly": false, "bots": bots}
	w = World.new()
	add_child(w)
	Game.world = w
	w.build({"map": map, "seed": 5, "hard": 1, "serial": 1})
	w.director.scripted = true
	p = w.player
	b = Puppet.new()
	b.p = p
	p.brain = b
	await secs(0.5)
	w.horde.clear()


func fresh(at := Vector3(0, 0.05, 10)) -> void:
	w.horde.clear()
	if p.state != Survivor.UP:
		p.come_back(at, 1.0)
	p.hp = p.most
	p.temp = 0.0
	p.downs = 0
	p.position = at
	p.velocity = Vector3.ZERO
	p.slot = 0
	p._stop_all()
	p._dress()
	p._safe = 0.0
	p.since_hurt = 9.0
	p.god = false
	b.at = null
	b.fire = false
	b.aim = false
	b.move = Vector3.ZERO
	await secs(0.2)


func _guns() -> void:
	await open()
	p.god = true
	for g: StringName in Arsenal.PRIMARIES + Arsenal.SECONDARIES:
		await fresh()
		p.god = true
		var gun := Arsenal.is_gun(g)
		p.take(g, 1)
		p.slot = 0 if g in Arsenal.PRIMARIES else 1
		p._dress()
		var z := w.horde.spawn(Zed.COMMON, p.position + Vector3(0, 0, -9.0 if gun else -1.7), PI)
		z.asleep = true
		z.hp = 50.0
		await secs(0.6)
		b.at = z
		b.aim = gun
		await secs(0.3)
		var rounds := p.rounds() if gun else 0
		var t := 0.0
		while z.alive() and w.horde.all.has(z.id) and t < 6.0:
			b.fire = not b.fire if not Arsenal.of(g).get("auto", false) and gun else true
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if g == &"potato":
				b.fire = false
				await secs(0.6)
				t += 0.6
		b.fire = false
		var used := rounds - p.rounds() if gun else 0
		await secs(0.5)
		var fine := not w.horde.all.has(z.id)
		if gun:
			p.reload()
			fine = await until(func() -> bool: return p.rounds() == int(p.gun().mag), 9.0) and fine
		ok("%-13s kills in %.1f s%s" % [Arsenal.title(g), t, " with %d rounds, and loads again" % used if gun else ""], fine and t < 4.0, [w.horde.all.has(z.id), t, p.rounds() if gun else "", p.spare])
	# Shoving: pushes them over, and tires.
	await fresh()
	p.take(&"deputy", 1)
	var n := 0
	for i in 8:
		var before := p._shove
		p.shove()
		n += 1 if p._shove > before else 0
		await secs(0.5)
	ok("shoving tires after a few", n >= 3 and n < 8, n)
	await fresh()
	p.tired = 0.0
	for i in 5:
		w.horde.spawn(Zed.COMMON, p.position + Vector3(-1.0 + i * 0.5, 0, -1.3), PI).asleep = true
	await secs(0.1)
	b.at = p.position + Vector3(0, 1.5, -5)
	await secs(0.1)
	p.shove()
	await secs(0.2)
	ok("one shove floors a group", w.horde.all.values().filter(func(z: Zed) -> bool: return z.state == Zed.FLOORED).size() >= 4, w.horde.all.values().map(func(z: Zed) -> int: return z.state))
	# The gun that stands there.
	await fresh(Vector3(14, 0.05, 4.6))
	p.god = true
	Net.ask("mount", [1, 0])
	await secs(0.2)
	var c := w.horde.spawn(Zed.COMMON, Vector3(14, 0, -7), 0.0)
	c.asleep = true
	b.at = c
	b.fire = true
	ok("the mounted gun shoots", not p.mount.is_empty() and await until(func() -> bool: return not w.horde.all.has(c.id), 4.0), p.mount)
	b.at = Vector3(14, 1.3, -30)
	ok("and gets hot", await until(func() -> bool: return p._too_hot, 20.0), p.gun_heat)
	b.fire = false
	p.leave_mount()
	await secs(0.2)
	ok("and lets go", p.mount.is_empty() and w.level.mounts[0].by == 0)


func _powers() -> void:
	for who: StringName in Data.CAST:
		await open(who, [&"rick"] if who != &"rick" else [&"affy"])
		await fresh()
		p.god = true
		var mate: Player = w.mine[-1]
		mate.god = true
		mate.brain = Puppet.new()
		mate.brain.p = mate
		mate.position = p.position + Vector3(1.5, 0, 0.5)
		var zs: Array = []
		for i in 6:
			var z := w.horde.spawn(Zed.COMMON, p.position + Vector3(-2.5 + i, 0, -4.5), 0.0)
			zs.append(z)
		await secs(0.1)
		b.at = p.position + Vector3(0, 1.3, -8)
		mate.hp = 30.0
		p.use_ability()
		await secs(0.4)
		var fine := false
		var more: Variant = ""
		match who:
			&"rick":
				await secs(1.4)
				more = zs.filter(func(z: Zed) -> bool: return not w.horde.all.has(z.id)).size()
				fine = more >= 5
			&"affy":
				fine = w.pieces.gadgets.values().any(func(g: Dictionary) -> bool: return g.kind == &"decoy")
				await secs(1.5)
				fine = fine and not w.horde.lures.is_empty()
			&"moist":
				fine = w.people[1].wanted > 6.0 and p.show_time > 6.0
				await secs(0.6)
				fine = fine and zs.all(func(z: Zed) -> bool: return z.prey == 1)
				more = zs.map(func(z: Zed) -> int: return z.prey)
			&"bd":
				fine = w.people[1].ignored > 10.0
				await secs(0.8)
				fine = fine and zs.all(func(z: Zed) -> bool: return z.prey != 1)
				more = zs.map(func(z: Zed) -> int: return z.prey)
			&"bunny":
				more = zs.map(func(z: Zed) -> int: return z.state)
				fine = zs.filter(func(z: Zed) -> bool: return z.state == Zed.FLOORED).size() >= 5
			&"tdog":
				fine = w.pieces.gadgets.size() == 4
				more = w.pieces.gadgets.size()
				Net.ask("eat", [-1, w.pieces.gadgets.keys()[0]])
				await secs(0.2)
				fine = fine and mate.hp > 50.0
			&"lapper":
				fine = w._revealed > 6.0
		ok("%s: %s" % [Data.CAST[who].name, Data.CAST[who].ability], fine and p.wait > 5.0, [more, p.wait])


func _gadgets() -> void:
	await open()
	for g: StringName in Arsenal.GADGETS:
		await fresh(Vector3(-18.5, 0.05, -14) if g == &"boards" else Vector3(0, 0.05, 10))
		p.god = true
		p.kit.gadget = g
		p.gadgets = 1
		b.at = Vector3(-18.5, 1.4, -24) if g == &"boards" else p.position + Vector3(0, 1.4, -6)
		if g == &"boards":
			p.position = Vector3(-18.5, 0.05, -18.4)
		await secs(0.2)
		p.use_gadget()
		await secs(0.7)
		var there: int = w.pieces.gadgets.size()
		var fine := there == 1
		var more: Variant = there
		if g in [&"lure", &"turret", &"wire"]:
			for i in 7:
				w.horde.alert(w.horde.spawn(Zed.COMMON, p.position + Vector3(-1.5 + i * 0.5, 0, -14.0), PI), 1)
			fine = await until(func() -> bool: return w.horde.all.size() <= 4, 16.0) and fine
			more = [there, w.horde.all.size()]
		elif g == &"ammobag":
			p.spare = 3
			Net.ask("bag", [1, w.pieces.gadgets.keys()[0]])
			await secs(0.2)
			fine = fine and p.spare > 20
			more = p.spare
		elif g == &"boards":
			var id: int = w.pieces.gadgets.keys()[0] if there else 0
			ok("  blocks the doorway", not w.clear(Vector3(-18.5, 1, -18), Vector3(-18.5, 1, -22), Build.WALLS | Build.THINGS | 255))
			for i in 8:
				w.horde.alert(w.horde.spawn(Zed.COMMON, Vector3(-20 + i * 0.5, 0, -24.0), PI), 1)
			fine = await until(func() -> bool: return not w.pieces.gadgets.has(id), 60.0) and fine
			more = "still stands"
		ok(Arsenal.title(g), fine, more)
		for id: int in w.pieces.gadgets.keys():
			Net.tell("dropped", [id])


func _specials() -> void:
	await open(&"rick", [&"affy"])
	var mate: Player = w.mine[-1]
	var q := Puppet.new()
	q.p = mate
	mate.brain = q
	for kind: int in [Zed.TOW, Zed.FRY, Zed.CART, Zed.DEACON, Zed.PLATES, Zed.PRETENDER]:
		var name: String = Zed.KINDS[kind].name
		# Left alone it does what it's there for, after a warning.
		await fresh(Vector3(0, 0.05, 2))
		mate.god = true
		mate.position = Vector3(20, 0.05, 26)
		w.nav.ready
		p.god = false
		var z := w.horde.spawn(kind, Vector3(0, 0, -11), PI)
		var said := [-1.0]
		var t := [0.0]
		var hurt := func() -> bool:
			t[0] += 1.0 / 60.0
			if z.phase in ([1] if kind in [Zed.TOW, Zed.FRY, Zed.CART, Zed.DEACON, Zed.PRETENDER] else [0]) and said[0] < 0.0:
				said[0] = t[0]
			return p.hp < p.most or kind == Zed.DEACON and w.horde.all.size() > 0 and z.mem.rings >= 3
		var got := await until(hurt, 26.0)
		ok("%s does its thing, %.1f s after the warning" % [name, t[0] - said[0]], got and said[0] >= 0.0 and t[0] - said[0] > 0.25, [got, said[0], t[0], z.phase, z.at])
		# And the way to stop it.
		await secs(1.2)
		var fine := false
		var more: Variant = ""
		match kind:
			Zed.TOW:
				if w.people[1].held_by == 0:
					await until(func() -> bool: return w.people[1].held_by != 0, 15.0)
				more = w.people[1].held_by
				fine = more != 0
				w.horde.wound(z, 30.0, Zed.WEAK, Vector3.FORWARD, 0.3, -1, &"nine")
				w.horde.wound(z, 30.0, Zed.WEAK, Vector3.FORWARD, 0.3, -1, &"nine")
				fine = fine and w.people[1].held_by == 0 and z.alive()
			Zed.FRY:
				await until(func() -> bool: return z.phase == 1, 20.0)
				w.horde.wound(z, 20.0, Zed.WEAK, Vector3.FORWARD, 0.3, 1, &"nine")
				await secs(0.3)
				fine = z.ablaze or not z.alive()
			Zed.CART:                                                            # a wall at one's back
				p.god = true
				p.position = Vector3(-8, 0.05, 28.6)
				z.at = Vector3(-8, 0, 15)
				z.phase = 0
				z.mem.wait = 0.0
				await until(func() -> bool:
					p.position = Vector3(-8, 0.05, 28.6)
					return z.phase == 3, 25.0)
				fine = z.phase == 3
				var hp := z.hp
				w.horde.wound(z, 100.0, Zed.TORSO, Vector3.FORWARD, 0.3, 1, &"nine")
				fine = fine and hp - z.hp > 150.0
				more = [z.phase, hp - z.hp]
			Zed.DEACON:
				w.horde.wound(z, 100.0, Zed.WEAK, Vector3.FORWARD, 0.3, 1, &"nine")
				fine = z.phase == 2
			Zed.PLATES:
				var hp := z.hp
				w.horde.wound(z, 100.0, Zed.ARMOR, Vector3.FORWARD, 0.3, 1, &"nine")
				fine = hp - z.hp < 10.0
				w.horde.wound(z, 140.0, Zed.WEAK, Vector3.FORWARD, 0.3, 1, &"nine")
				await secs(0.2)
				fine = fine and not z.alive()
			Zed.PRETENDER:
				if w.people[1].held_by == 0:
					await until(func() -> bool: return w.people[1].held_by != 0, 20.0)
				fine = w.people[1].held_by == z.id
				p.god = true
				mate.position = p.position + Vector3(0, 0, 1.6)
				q.at = z
				await secs(0.3)
				mate.shove()
				await secs(0.4)
				fine = fine and w.people[1].held_by == 0
				more = [w.people[1].held_by, mate.position, z.at]
		ok("  and its weak spot works", fine, more)
		q.at = null


func _bosses() -> void:
	await open(&"rick", [&"affy", &"moist"])
	for m: Player in w.mine.values():
		m.god = true
		if m != p:
			m.brain = Puppet.new()
			m.brain.p = m
	await fresh(Vector3(0, 0.05, 6))
	p.god = true
	w.mine[-1].position = Vector3(3, 0.05, 20)
	w.mine[-2].position = Vector3(-3, 0.05, 20)
	var z := w.horde.spawn(Zed.CARL, Vector3(0, 0, -6), PI)
	var hp := z.hp
	ok("Big Carl wakes", await until(func() -> bool: return z.phase == 1, 12.0), z.phase)
	var front := z.hp
	w.horde.wound(z, 100.0, Zed.ARMOR, Vector3(0, 0, -1), 0.3, 1, &"deputy")
	front -= z.hp
	var back := z.hp
	w.horde.wound(z, 100.0, Zed.WEAK, Vector3(0, 0, 1), 0.3, -1, &"deputy")
	back -= z.hp
	ok("  the front shrugs it off, the back doesn't", back > front * 5.0 and front < 20.0, [front, back, hp])
	var knees := false
	for i in 30:
		w.horde.wound(z, 80.0, Zed.WEAK, Vector3(0, 0, 1), 0.3, -1, &"deputy")
		if z.phase == 4:
			knees = true
			break
		await secs(0.05)
	ok("  enough into the back brings him to his knees", knees, [z.phase, z.mem.get("soft")])
	for m: Player in w.mine.values():
		m.god = false
	ok("  and he hits whoever he chases", await until(func() -> bool: return p.hp < 90.0 or w.mine[-1].since_hurt < 1.0 or w.mine[-2].since_hurt < 1.0, 25.0), [z.phase, z.at, p.position])
	p.god = true
	w.horde.wound(z, 99999.0, Zed.WEAK, Vector3.FORWARD, 1.0, 1, &"deputy")
	await secs(0.3)
	ok("  and can be killed", not w.horde.all.has(z.id))
	# The Night Watchman leaves people alone who leave him alone.
	await fresh(Vector3(0, 0.05, 12))
	p.god = false
	w.mine[-1].position = Vector3(4, 0.05, 26)
	w.mine[-2].position = Vector3(-4, 0.05, 26)
	z = w.horde.spawn(Zed.WATCHMAN, Vector3(0, 0, 0), 0.0)          # looks away
	p.position = Vector3(0, 0.05, 7)
	await secs(8.0)
	ok("Night Watchman: nothing happens behind his back", z.phase < 2, z.phase)
	p.position = Vector3(0, 0.05, -6)
	var t := [0.0]
	ok("  the beam wakes him", await until(func() -> bool: t[0] += 1.0 / 60.0; return z.phase >= 2, 12.0), z.phase)
	ok("  but not at once (%.1f s)" % t[0], t[0] > 0.7, t[0])
	ok("  and then he hits hard", await until(func() -> bool: return p.hp <= 65.0 or p.state != Survivor.UP, 10.0), p.hp)


func _body() -> void:
	await open()
	p.god = false
	await fresh()
	# Down, up on one's own, down again, and the third time is the last.
	p.kit.medical = &"pills"
	p.hurt(500.0, Vector3.ZERO, 5)
	ok("down", p.state == Survivor.DOWN and p.downs == 1, [p.state, p.downs])
	await secs(3.5)
	ok("alone and down: not over while something to patch up with is left", not w.over)
	p.start_heal()
	await secs(3.3)
	ok("up by oneself, and the item is gone", p.state == Survivor.UP and p.kit.medical == &"" and p.hp > 30.0, [p.state, p.kit.medical, p.hp])
	await fresh(Vector3(8, 0.05, 8))
	p.slot = 0
	p._safe = 0.0
	p.hurt(500.0, Vector3.ZERO, 5)
	var z := w.horde.spawn(Zed.COMMON, p.position + Vector3(0, 0, -6), PI)
	z.asleep = true
	b.at = z
	var t := 0.0
	while w.horde.all.has(z.id) and t < 5.0:
		b.fire = not b.fire
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok("a pistol still works on the ground", not w.horde.all.has(z.id), p.mag)
	b.fire = false
	# Medicine.
	await open(&"rick", [&"affy"])
	w.mine[-1].brain = Puppet.new()
	w.mine[-1].brain.p = w.mine[-1]
	for m: StringName in [&"medkit", &"pills", &"shot"]:
		await fresh()
		p.hp = 25.0
		p.kit.medical = m
		p.start_heal()
		await secs(float(Arsenal.MEDICAL[m].time) + 0.3)
		ok(Arsenal.title(m), p.health() > (80.0 if m == &"medkit" else 70.0 if m == &"pills" else 44.0) and p.kit.medical == &"" and (m != &"shot" or p.rush > 15.0), [p.health(), p.rush])
	# A ledge.
	await fresh(Vector3(-20, 3.3, -46.9))
	var mate: Player = w.mine[-1]
	mate.position = Vector3(-20, 0.05, 20)
	p.take_medicine(&"medkit")
	# Dead, shut in, let out.
	await fresh(Vector3(0, 0.05, 0))
	p.downs = 2
	p.hurt(500.0, Vector3.ZERO, 5)
	ok("the third time is the last", p.state == Survivor.DEAD, p.state)
	w.people[1].dead_for = 30.0
	w.director.lead = 10.0
	ok("turns up in a closet", await until(func() -> bool: return p.state == Survivor.WAITING, 5.0), p.state)
	Net.ask("let_out", [-1, w.people[1].shut_in])
	await secs(0.3)
	ok("and is let out", p.state == Survivor.UP and p.hp >= 45.0, [p.state, p.hp])
	# The dead come up after one.
	for spot: Array in [["something low", Vector3(6, 1.05, -8)], ["a roof", Vector3(-20, 3.3, -53)]]:
		await fresh(spot[1])
		mate.position = Vector3(24, 0.05, 26)
		mate.god = true
		p.hp = 100.0
		for i in 5:
			w.horde.alert(w.horde.spawn(Zed.COMMON, Vector3(-2 + i, 0, -34.0), 0.0), 1)
		ok("they get at one on %s" % spot[0], await until(func() -> bool: return p.hp < 95.0, 30.0), w.horde.all.values().map(func(q: Zed) -> Vector3: return q.at.round()))
	# Over when nobody is left.
	await fresh()
	mate.god = false
	for m: Player in [p, mate]:
		m.downs = 5
		m.die()
	ok("over when nobody is left", await until(func() -> bool: return w.over, 5.0))
	await secs(3.5)
	ok("and the results come up", w.hud.panel_kind != "", w.hud.panel_kind)


func _saves() -> void:
	# A maze save stays what it is, whatever this game does.
	var old := "user://run_1.save"
	var was := PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9])
	var there := FileAccess.file_exists(old)
	if there:
		was = FileAccess.get_file_as_bytes(old)
	else:
		var f := FileAccess.open(old, FileAccess.WRITE)
		f.store_buffer(was)
		f.close()
	var keep: Array = []
	for s: String in [Game.SAVE, Game.SAVE + ".bak"]:
		keep.append(FileAccess.get_file_as_bytes(s) if FileAccess.file_exists(s) else PackedByteArray())
	Game.profile = Game.fresh()
	Game.profile.test = true
	Game.bank(120)
	Game.earn(&"affy", 230, true, &"detour", 1)
	var l: Dictionary = Game.loadouts(&"affy")[1]
	l.primary = "potato"
	Game.profile.pick[&"affy"] = 1
	Game.changed()
	Game.load_profile()
	ok("scrap, experience, maps, loadouts come back", Game.profile.scrap == 120 and Game.profile.xp[&"affy"] == 230 and Game.profile.done[&"detour"] == 1 and Game.loadout(&"affy").primary == &"potato", Game.profile)
	ok("levels", Game.level_of(230)[0] == 3, Game.level_of(230))
	Game.profile.test = true
	Game.bank(5)
	var f := FileAccess.open(Game.SAVE, FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	Game.load_profile()
	ok("a broken file falls back to the one before", Game.profile.scrap == 120, Game.profile.scrap)
	for s: String in [Game.SAVE, Game.SAVE + ".bak"]:
		DirAccess.remove_absolute(s)
	Game.load_profile()
	ok("no file: a new start", Game.profile.scrap == 0)
	ok("nonsense in a loadout is put right", Arsenal.fix({"primary": "laser", "secondary": 5 if false else "", "medical": "beer"}) == {"primary": &"deputy", "secondary": &"nine", "medical": &"medkit", "gadget": &"lure", "barrel": &"", "sight": &"", "clip": &""})
	ok("the old maze save is untouched", FileAccess.get_file_as_bytes(old) == was)
	if not there:
		DirAccess.remove_absolute(old)
	for i in 2:
		if not (keep[i] as PackedByteArray).is_empty():
			var k := FileAccess.open([Game.SAVE, Game.SAVE + ".bak"][i], FileAccess.WRITE)
			k.store_buffer(keep[i])
			k.close()
	Game.load_profile()


## More of them at once than the Director ever sends, with eight people.
func _crowd() -> void:
	await open(&"rick", [&"affy", &"moist", &"bd", &"bunny", &"tdog", &"lapper", &"rick"], &"detour")
	for m: Player in w.mine.values():
		m.god = true
	for many: int in [30, 60]:
		w.horde.clear()
		for i in many:
			var h: Vector3 = w.level.hides[i % mini(w.level.hides.size(), 12)]  if w.level.hides[0] is Vector3 else w.level.hides[i % 12].at
			w.horde.alert(w.horde.spawn(Zed.COMMON, w.nav.near(h + Vector3(randf() - 0.5, 0, randf() - 0.5) * 2.0), 0.0), 1)
		await secs(0.5)
		var t0 := Time.get_ticks_usec()
		var frames := 0
		var worst := 0.0
		var last := t0
		while frames < 240:
			for z: Zed in w.horde.all.values():
				z.hp = 50.0
			await get_tree().physics_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			frames += 1
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
		ok("%d at once and 8 people: %.1f ms a step, worst %.1f (without drawing)" % [w.horde.all.size(), ms, worst], ms < 12.0, ms)
	var spare := w.horde._spare.size()
	w.horde.clear()
	ok("bodies are used again", w.horde._spare.size() > spare, [spare, w.horde._spare.size()])


func _button(under: Node, text: String) -> Button:
	for x: Button in under.find_children("*", "Button", true, false):
		if x.is_visible_in_tree() and x.text.strip_edges().trim_prefix("● ").begins_with(text):
			return x
	return null


func _press(text: String) -> bool:
	var x := _button(get_tree().root, text)
	if x == null:
		print("no button '%s', there are: %s" % [text, get_tree().root.find_children("*", "Button", true, false).filter(func(y: Button) -> bool: return y.is_visible_in_tree()).map(func(y: Button) -> String: return y.text)])
		return false
	x.pressed.emit()
	await secs(0.2)
	return true


## From the title to a map and back, only by pressing what is on the screen.
func _flow() -> void:
	if w:
		w.queue_free()
		w = null
		Game.world = null
	Game.profile = Game.fresh()
	var main: Node = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	main.show_menu()
	ok("title", await until(func() -> bool: return _button(main, "Play") != null, 20.0))
	ok("Play", await _press("Play"))
	ok("the Yard", await until(func() -> bool: return Game.world != null and Game.world.map == &"base" and not main._cover.visible, 20.0))
	await secs(0.5)
	# Things there open what they should.
	var kinds := {}
	for t in get_tree().get_nodes_in_group("things"):
		if (t as Thing).what == "open" and (t as Thing).enabled:
			kinds[t.args[0]] = t
	ok("bench, board, mirror and radio are there", ["bench", "board", "mirror", "radio"].all(func(k: String) -> bool: return kinds.has(k)), kinds.keys())
	Game.world.player.use(kinds["mirror"])
	ok("somebody else at the mirror", await _press("Affy") and Game.character == &"affy" and Game.world.player.id == &"affy", Game.character)
	await _press("Done")
	Game.world.player.use(kinds["bench"])
	ok("another gun at the bench", await _press("Hay Baler") and Game.loadout(&"affy").primary == &"baler", Game.loadout(&"affy"))
	await _press("Done")
	Game.world.player.use(kinds["board"])
	ok("how hard", await _press("Chill") and int(Game.run.hard) == 0, Game.run)
	ok("Start", await _press("Start"))
	ok("Detour", await until(func() -> bool: return Game.world != null and Game.world.map == &"detour" and not main._cover.visible, 30.0))
	await secs(0.5)
	ok("with the gun, three friends, and on Chill", Game.world.player.kit.primary == &"baler" and Game.world.people.size() == 4 and Game.world.level_no == 0, [Game.world.player.kit, Game.world.people.size()])
	main.menu.open(true)
	ok("pause and go on", await _press("Resume") and not main.menu.is_open())
	Game.world.finish(true)
	await until(func() -> bool: return Game.world.hud.panel_kind == "results", 6.0)
	ok("results, and paid", Game.world.hud.panel_kind == "results" and int(Game.profile.xp.get(&"affy", 0)) > 100 and Game.profile.done.has(&"detour"), Game.profile.xp)
	ok("home again", await _press("Back to the Yard") and await until(func() -> bool: return Game.world != null and Game.world.map == &"base" and not main._cover.visible, 20.0))
	main.menu.open(true)
	ok("to the title", await _press("Main menu") and await until(func() -> bool: return Game.world == null or _button(main, "Play") != null, 10.0))
	main.queue_free()
	await secs(0.2)


## Hooked at many places of the map: the computer teammates have to get one loose, soon, everywhere.
func _rescue() -> void:
	for back: float in [2.5, 20.0]:
		await open(&"rick", [&"affy", &"bunny", &"tdog"], _map)
		w.st.start = 1
		w.frozen = false
		w.director.on = false
		await _hooked(back)


func _hooked(back: float) -> void:
	var took := []
	var at := 24.0
	var never := 0
	while at < w.level.length - 20.0 and not w.over:
		var here := w.nav.near(_on_route(at))
		at += 13.0
		var from := Vector3.INF
		for k in 40:                                       # a place it could throw from: seen, 9 to 15 m off
			var a := k * 2.4
			var q := w.nav.near(here + Vector3(cos(a), 0, sin(a)) * (9.0 + k % 4 * 2.0))
			if q.distance_to(here) > 8.0 and q.distance_to(here) < 15.5 and w.clear(q + Vector3(0, 1.6, 0), here + Vector3(0, 1.2, 0)):
				from = q
				break
		if from == Vector3.INF:
			continue
		await fresh(here + Vector3(0, 0.05, 0))
		p.god = true
		var i := 0
		for pid: int in w.mine:
			var m: Player = w.mine[pid]
			if m == p:
				continue
			if m.state != Survivor.UP:
				m.come_back(here, 1.0)
			m.god = true
			m.position = w.nav.near((here + (here - from).normalized() * 2.5 if back < 5.0 else _on_route(at - 13.0 - back)) + Vector3(i - 1, 0, (i % 2) * 1.2)) + Vector3(0, 0.05, 0)
			m.velocity = Vector3.ZERO
			m.brain._foe = null
			i += 1
		await secs(0.4)
		var z := w.horde.spawn(Zed.TOW, from, 0.0)
		z.prey = 1
		z.mem.has = 1
		z.mem.cable = 55.0
		w.grab(1, z.id)
		Specials._enter(z, 3, &"tow_pull")
		await secs(0.1)
		var t := 0.0
		while p.held_by > 0 and t < 20.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		if w.over:                                       # everybody was already in the last room
			break
		took.append(t)
		if t >= 20.0:
			never += 1
			print("     over %s, me %.1v, it %.1v, wanted from %.1v" % [w.over, p.position, z.at, from])
			for m: Player in w.mine.values():
				if m != p:
					print("       %s at %.1v %s goal %.1v foe %s rounds %d" % [m.id, m.position, m.brain._job, m.brain._goal, m.brain._foe == z, m.rounds()])
		print("     at %.0f m: %s" % [at - 13.0, "never" if t >= 20.0 else "%.1f s" % t])
	took.sort()
	ok("friends %d m off: gets loose everywhere (%d places)" % [back, took.size()], took.size() > 6 and never == 0, never)
	ok("and soon: half in %.1f s, the longest %.1f s" % [took[took.size() / 2], took[-1]], took[took.size() / 2] < (2.0 if back < 5.0 else 6.0) and took[-1] < 10.0)


func _on_route(far: float) -> Vector3:
	var r := w.level.route
	for i in r.size() - 1:
		var d := r[i].distance_to(r[i + 1])
		if far <= d:
			return r[i].lerp(r[i + 1], far / d)
		far -= d
	return r[-1]


## Nothing a computer teammate does hurts anybody with a pulse, at any difficulty and with friendly fire forced on.
func _mates() -> void:
	await open(&"rick", [&"affy"])
	Game.run.friendly = true
	w.friendly = true
	w.level_no = 3
	w.horde.frozen = true
	var bot: Player
	for m: Player in w.mine.values():
		if m != p:
			bot = m
	await fresh(Vector3(0, 0.05, 6))
	bot.brain = Puppet.new()
	bot.brain.p = bot
	bot.position = Vector3(0, 0.05, 11)
	bot.god = true
	var z := w.horde.spawn(Zed.COMMON, Vector3(0, 0, 1), PI)
	z.hp = 400.0
	bot.brain.at = z
	bot.brain.fire = true
	await secs(3.0)
	ok("bullets through a friend: the friend is fine, the zombie isn't", p.hp == p.most and z.hp < 400.0, [p.hp, z.hp])
	bot.brain.fire = false
	w.blast(p.position + Vector3(1.0, 0.5, 0), 5.0, 260.0, bot.pid)
	await secs(0.3)
	ok("their explosions don't hurt", p.hp == p.most, p.hp)
	Net.tell("pool", [p.position, 3.0, 4.0, true, bot.pid])
	await secs(2.0)
	ok("their fire doesn't burn", p.hp == p.most, p.hp)
	b.at = bot.position
	p.god = false
	w.blast(p.position + Vector3(1.0, 0.5, 0), 5.0, 260.0, 1)
	await secs(0.3)
	ok("one's own explosion still does", p.hp < p.most, p.hp)
	# Pulled loose by hand.
	w.horde.frozen = false
	await fresh(Vector3(0, 0.05, 6))
	p.god = true
	var t := w.horde.spawn(Zed.TOW, Vector3(0, 0, -6), 0.0)
	t.mem.has = bot.pid
	t.mem.cable = 9999.0
	w.grab(bot.pid, t.id)
	Specials._enter(t, 3, &"tow_pull")
	bot.position = Vector3(0, 0.05, 5)
	p.mate = w.people[bot.pid]
	p.mate_need = "free"
	for i in 100:
		p.position = bot.position + Vector3(0, 0, 1.2)
		p.mate = w.people[bot.pid]
		p.mate_need = "free"
		if p.work(1.0 / 60.0) or bot.held_by == 0:
			break
		await get_tree().physics_frame
	await secs(0.2)
	ok("holding the use key pulls a friend loose", bot.held_by == 0, bot.held_by)


func _with(list: Array, who: StringName = &"rick") -> void:
	if p.id != who:
		w.people[p.pid].who = who
		p.become(who)
	p.traits = {}
	for id: StringName in list:
		p.traits[id] = true
	p._once = false
	p._kills = 0
	p.wait = 0.0
	p.show_time = 0.0
	p.rush = 0.0
	await fresh()


func _zed(at: Vector3, kind := Zed.COMMON) -> Zed:
	return w.horde.spawn(kind, at, 0.0, &"")


## Every perk and every thing bought does what its text says.
func _perks() -> void:
	await open()
	p.brain = b
	var seen := {}
	for list: Array in Growth.PERKS.values() + Growth.OWN.values():
		for id: StringName in list:
			seen[id] = true
	ok("every perk has a name and a text, and can be picked", seen.size() == Growth.TEXT.size() and seen.keys().all(func(id: StringName) -> bool: return Growth.TEXT.has(id)), [seen.size(), Growth.TEXT.size()])
	var some := {&"hands": true, &"jam": true, &"antenna": true, &"lures": true}
	ok("they fit into one number and back", Growth.unpacked(Growth.packed(some)) == some and Growth.order().size() < 62, Growth.unpacked(Growth.packed(some)))
	# Once
	await _with([&"pockets", &"lures"])
	p.outfit({"gadget": "lure"})
	ok("Deep Pockets and a third Noisemaker", p.gadgets == 4, p.gadgets)
	await _with([&"press", &"stove"])
	p.outfit({})
	ok("Ammo Press, Hot Breakfast", p.spare == p.most_spare() and p.temp == 30.0, [p.spare, p.temp])
	await _with([])
	p.outfit({})
	ok("without them: less", p.spare < p.most_spare() and p.temp == 0.0)
	await _with([&"slippery"])
	p.dodge(Vector3.RIGHT)
	await secs(0.78)
	p.dodge(Vector3.LEFT)
	ok("Slippery", p._roll >= 0.0)
	await secs(0.8)
	await _with([])
	p.dodge(Vector3.RIGHT)
	await secs(0.78)
	p.dodge(Vector3.LEFT)
	ok("without it: not yet", p._roll < 0.0)
	await _with([])
	p._crouch = true
	var wide := p.spread()
	p.traits = {&"planted": true}
	ok("Planted", p.spread() < wide * 0.75, [p.spread(), wide])
	p._crouch = false
	# On the ground
	await _with([&"lastword", &"stubborn"])
	p.go_down()
	p.mag[1] = 1
	p.reload()
	await secs(1.0)
	ok("Last Word", p.mag[1] == p.most_rounds(1), p.mag)
	var left := p.hp
	await _with([])
	p.go_down()
	await secs(1.0)
	ok("Stubborn", 100.0 - left < (100.0 - p.hp) * 0.75, [left, p.hp])
	p.get_up()
	# Reloads
	var took := []
	for list: Array in [[], [&"topup"]]:
		await _with(list)
		p.outfit({"primary": "deputy"})
		p.mag[0] = 10
		p.reload()
		var t := 0.0
		while p.mag[0] < 30 and t < 5.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		took.append(t)
	ok("Top Up", took[1] < took[0] * 0.78, took)
	await _with([&"fiddle"])
	p.swap(1)
	await secs(0.2)
	ok("Second Fiddle", p.slot == 1 and p._swap < 0.0)
	p.swap(0)
	await secs(0.3)
	# Shoves
	await _with([&"doorman"])
	var z := _zed(p.position + p.flat_way() * 2.75)
	p.shove()
	await secs(0.1)
	ok("Doorman reaches further", z.clip in [&"fall_b", &"fall_s", &"fall_f"] or z.hp < 50.0 and z.state != Zed.IDLE, [z.clip, z.hp])
	await _with([&"cardio"])
	p.tired = 3.0
	await secs(1.0)
	ok("Cardio", p.tired < 1.6, p.tired)
	# Medicine
	await _with([&"gauze"])
	p.hp = 20.0
	p.take_medicine(&"medkit")
	ok("Clean Gauze", p.hp > p.most - 0.1, p.hp)
	await _with([&"cow"])
	p.take_medicine(&"shot")
	ok("Cow Dose", p.rush == 30.0)
	await _with([&"slow"])
	p.temp = 50.0
	await secs(4.0)
	ok("Slow Release", p.temp > 48.8, p.temp)
	await _with([&"secondwind"])
	p.hp = 20.0
	await secs(2.0)
	ok("Second Wind", p.hp > 23.0, p.hp)
	# Kills
	await _with([&"scav", &"hungry", &"encore", &"coolhead"])
	p.outfit({"gadget": "wire"})
	p.gadgets = 1
	p.mag[0] = 3
	p.wait = 30.0
	for i in 24:
		p.scored(false, false)
	ok("Scavenger not before 25", p.gadgets == 1)
	p.scored(true, true)
	ok("Scavenger, Trophy, Encore, Cool Head", p.gadgets == 2 and p.mag[0] == p.most_rounds(0) and absf(p.wait - 21.0) < 0.1, [p.gadgets, p.mag, p.wait])
	# Being hurt
	await _with([&"nottoday"])
	p.hurt(500.0, Vector3.ZERO, 0)
	ok("Not Today", p.state == Survivor.UP and p.hp == 1.0)
	await secs(1.7)
	p.hurt(500.0, Vector3.ZERO, 0)
	ok("only once", p.state == Survivor.DOWN)
	p.traits = {&"grudge": true}
	p.get_up()
	ok("Grudge", p.rush == 8.0)
	await _with([&"payback"])
	var ring := []
	for i in 5:
		ring.append(_zed(p.position + Vector3(cos(TAU * i / 5.0), 0, sin(TAU * i / 5.0)) * 1.8))
	p.held_by = 9999
	await get_tree().physics_frame
	p.freed()
	await secs(0.1)
	ok("Payback", ring.all(func(q: Zed) -> bool: return q.clip in [&"fall_b", &"fall_s", &"fall_f"] or not q.alive()), ring.map(func(q: Zed) -> StringName: return q.clip))
	# Each character's own
	await _with([&"eight"])
	p.use_ability()
	ok("Eight Shot", p._fan == 8)
	p._fan = 0
	await _with([&"overtime", &"seconds"], &"moist")
	p.hp = 50.0
	p.use_ability()
	p.scored(false, false)
	ok("Overtime, Second Helping", p.show_time == 12.0 and p.hp == 53.0 and w.people[1].wanted == 12.0, [p.show_time, p.hp])
	await _with([&"ghost"], &"bd")
	await secs(0.1)
	p.use_ability()
	ok("Long Gone", w.people[1].ignored > 17.5)
	await _with([&"platter", &"spicy"], &"tdog")
	w.pieces.gadgets.clear()
	await secs(0.1)
	p.use_ability()
	await secs(0.1)
	var plates: Array = w.pieces.gadgets.keys().filter(func(i: int) -> bool: return w.pieces.gadgets[i].kind == &"plate")
	ok("Big Order", plates.size() == 6, plates.size())
	Net.ask("eat", [1, plates[0]])
	ok("Spicy", p.rush == 8.0, p.rush)
	await _with([&"wide", &"chaser"], &"bunny")
	await secs(0.1)
	p.hp = 50.0
	z = _zed(p.position + Vector3(7.5, 0, 0))
	p.use_ability()
	await secs(0.1)
	ok("Whole Bar, Chaser", p.hp == 75.0 and z.clip in [&"fall_b", &"fall_s", &"fall_f"], [p.hp, z.clip])
	await _with([&"longping", &"jam"], &"lapper")
	await secs(0.1)
	z = _zed(p.position + Vector3(5.0, 0, 0))
	p.use_ability()
	await secs(0.1)
	ok("Long Ping, Feedback", w._revealed > 13.0 and z.clip in [&"fall_b", &"fall_s", &"fall_f"], [w._revealed, z.clip])
	await _with([&"longtape", &"boom"], &"affy")
	await secs(0.1)
	z = _zed(p.position + p.flat_way() * 9.0)
	var n: int = w.horde.all.size()
	p.use_ability()
	await secs(10.5)
	ok("Long Tape still runs", not w.horde.lures.is_empty())
	p.god = true
	await secs(4.5)
	ok("Goes Out Loud", w.horde.all.size() < n or not is_instance_valid(z) or not z.alive(), w.horde.all.size())
	# What is put down
	await _with([&"thick", &"belt", &"bags"], &"rick")
	await secs(0.1)
	w.pieces.gadgets.clear()
	Net.ask("gadget", [1, &"turret", p.position + Vector3(2, 0, 0), Vector3.FORWARD, 0])
	Net.ask("gadget", [1, &"ammobag", p.position + Vector3(-2, 0, 0), Vector3.FORWARD, 0])
	await secs(0.1)
	var turret := 0
	var bag := 0
	for i: int in w.pieces.gadgets:
		if w.pieces.gadgets[i].kind == &"turret":
			turret = w.pieces.gadgets[i].rounds
		elif w.pieces.gadgets[i].kind == &"ammobag":
			bag = i
	ok("Second Belt", turret >= 430, turret)
	p.spare = 0
	Net.ask("bag", [1, bag])
	var once := p.spare
	p.spare = 0
	Net.ask("bag", [1, bag])
	ok("Double Bag", once > 0 and p.spare == once and not w.pieces.gadgets.has(bag), [once, p.spare])


## Parts, buying, levels, challenges, and that an older save still works.
func _growth() -> void:
	var keep := [FileAccess.get_file_as_bytes(Game.SAVE) if FileAccess.file_exists(Game.SAVE) else PackedByteArray()]
	# 6.1.0 wrote this; everything that is new has to be there afterwards
	var old := {"v": 1, "scrap": 333, "earned": 400, "xp": {&"rick": 700, &"bd": 90}, "loadouts": {&"rick": [{"primary": &"lever", "secondary": &"nine", "medical": &"pills", "gadget": &"wire"}, {}, {}]}, "pick": {}, "done": {&"detour": 1}, "notes": {"detour/1": true}, "secrets": {}, "hats": ["cap"], "wear": {}, "last_boss": -1, "hard": 1, "bots": 3, "friendly": false, "played": 4, "told": {}}
	var f := FileAccess.open(Game.SAVE, FileAccess.WRITE)
	f.store_buffer(var_to_bytes(old))
	f.close()
	Game.load_profile()
	ok("a 6.1.0 save: everything still there", Game.profile.scrap == 333 and Game.loadout(&"rick").primary == &"lever" and Game.profile.hats == ["cap"] and Game.profile.done.has(&"detour") and Game.profile.gear == [] and Game.profile.perks == {}, Game.profile)
	ok("perks for the levels one already has", Game.level_now(&"rick") == 6 and Game.unpicked(&"rick") == 6 and Game.level_now(&"bd") == 1, [Game.level_now(&"rick"), Game.unpicked(&"rick")])
	Game.pick_perk(&"rick", 5, &"eight")
	Game.pick_perk(&"rick", 1, &"pockets")
	Game.pick_perk(&"rick", 9, &"grudge")
	ok("picked; not above one's level; not for others", Game.traits(&"rick") == {&"eight": true, &"pockets": true} and Game.traits(&"bd") == {}, Game.traits(&"rick"))
	ok("a level has an end", Game.level_of(99999)[0] == Growth.MOST)
	# Buying
	ok("bought once", Game.buy(&"dot", 80, "parts") and not Game.buy(&"dot", 80, "parts") and Game.profile.scrap == 253, Game.profile.scrap)
	ok("not without money", not Game.buy(&"press", 900, "gear"))
	Game.loadouts(&"rick")[0].sight = &"dot"
	Game.loadouts(&"rick")[0].clip = &"big"
	ok("only parts one owns", Game.loadout(&"rick").sight == &"dot" and Game.loadout(&"rick").clip == &"")
	await open()
	for id: StringName in Arsenal.PRIMARIES:
		var fine := true
		for part: StringName in Growth.PARTS:
			var g := Growth.fitted(id, [part])
			fine = fine and g != Arsenal.GUNS[id] and g.damage == Arsenal.GUNS[id].damage and Guns.part(id, part) != null
		ok("parts on %s, and no more damage" % Arsenal.title(id), fine)
	var l := Arsenal.fix({"primary": "deputy", "clip": "big", "barrel": "long", "sight": "scope"})
	p.outfit(l)
	ok("Fat Magazine", p.rounds() == 45 and p.body._rig.get_child_count() >= 6, [p.rounds(), p.body._rig.get_child_count()])
	p.mag[0] = 1
	p.reload()
	await secs(3.2)
	ok("and it's filled up", p.rounds() == 45, p.rounds())
	# Challenges
	var had: int = Game.profile.scrap
	ok("challenges add up", Game.count({"heads": 149}).is_empty() and Game.count({"heads": 1}).size() == 1 and Game.profile.scrap == had + 60 and Game.count({"heads": 50}).is_empty())
	ok("and some win a hat", Game.count({"secrets": 4}).size() == 1 and "gnome" in Game.profile.hats)
	for hat: String in Data.HATS:
		p.body.wear(hat)
		ok("hat: " + hat, p.body._hat != null)
	DirAccess.remove_absolute(Game.SAVE)
	if not (keep[0] as PackedByteArray).is_empty():
		f = FileAccess.open(Game.SAVE, FileAccess.WRITE)
		f.store_buffer(keep[0])
		f.close()
	Game.load_profile()


## From the board through all four maps, and home with Doc.
func _campaign() -> void:
	if w:
		w.queue_free()
		w = null
		Game.world = null
	Game.profile = Game.fresh()
	Game.character = &"rick"
	var main: Node = load("res://src/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	main.show_menu()
	await until(func() -> bool: return _button(main, "Play") != null, 20.0)
	await _press("Play")
	var at := func(map: StringName) -> bool: return Game.world != null and Game.world.map == map and not main._cover.visible
	await until(at.bind(&"base"), 20.0)
	await secs(0.3)
	var yard: Base = Game.world.level
	ok("no Doc in the Yard yet", not yard.folk[&"doc"].node.visible and not yard._clinic.visible)
	ok("later maps can't be picked yet", Game.may_start(&"detour") and not Game.may_start(&"main_street") and not Game.may_start(&"clinic"))
	Game.travel(&"detour")
	for i in 4:
		var map: StringName = Data.CAMPAIGNS[0].maps[i]
		ok("here: %s" % map, await until(at.bind(map), 30.0))
		await secs(0.5)
		var me := Game.world.player
		var mates: Array = Game.world.mine.values().filter(func(q: Player) -> bool: return q.brain != null)
		if i == 0:
			me.take(&"baler", 1)
			me.hp = 71.0
			me.spare = 211
			me.kit.medical = &""
			me.kit.gadget = &"wire"
			me.gadgets = 1
			mates[0].take(&"goodbye", 1)
			mates[1].hp = 12.0
			mates[2].die()
		else:
			ok("with what one had", me.kit.primary == &"baler" and me.spare == 211 and me.kit.medical == &"" and me.kit.gadget == &"wire" and me.gadgets == 1 and absf(me.hp - 71.0) < 1.0, [me.kit, me.spare, me.hp, me.gadgets])
			ok("the computer's people too, and the dead are back", mates.size() == 3 and mates.any(func(q: Player) -> bool: return q.kit.primary == &"goodbye") and mates.all(func(q: Player) -> bool: return q.state == Survivor.UP and q.hp >= q.most * 0.5 - 1.0), mates.map(func(q: Player) -> Array: return [q.kit.primary, q.hp, q.state]))
		if i == 1:                                         # dead: again from this safe room, with the same things
			Game.world.finish(false)
			await until(func() -> bool: return Game.world.hud.panel_kind == "results", 6.0)
			var was: int = Game.world.serial
			ok("no going on after losing", _button(main, "Go on: Aisle Nine") == null)
			ok("try again", await _press("Try again"))
			await until(func() -> bool: return Game.world != null and Game.world.serial != was and Game.world.map == map and not main._cover.visible, 30.0)
			await secs(0.5)
			me = Game.world.player
			ok("from the same safe room with the same things", me.kit.primary == &"baler" and me.spare == 211, [me.kit, me.spare])
		if not Game.world.level.secrets.is_empty():
			var room: AABB = Game.world.level.secrets[0][0]
			var had: int = Game.profile.scrap
			var back := me.position
			me.position = room.get_center() - Vector3(0, room.size.y * 0.3, 0)
			ok("a secret room: %s" % Game.world.level.secrets[0][1], await until(func() -> bool: return Game.world.st.secrets.has(0), 2.0) and Game.profile.scrap > had and Game.profile.secrets.size() == i + 1, Game.profile.secrets)
			me.position = back
			me.velocity = Vector3.ZERO
			await secs(0.1)
		else:
			ok("this map has a secret room", false)
		me.hp = 71.0
		me.god = true
		Game.world.finish(true)
		await until(func() -> bool: return Game.world.hud.panel_kind == "results", 6.0)
		if i < 3:
			ok("go on", await _press("Go on: %s" % Data.MAPS[Data.CAMPAIGNS[0].maps[i + 1]].name))
	ok("home with Doc", await _press("Take Doc to the Yard") and await until(at.bind(&"base"), 20.0))
	await secs(1.0)
	yard = Game.world.level
	ok("Doc lives here now", Game.steps() == 1 and yard.folk[&"doc"].node.visible and yard._clinic.visible)
	ok("the gnome hat for four secret rooms", "gnome" in Game.profile.hats, Game.profile.secrets)
	ok("This Old Man has moved on a step", Talk.pick(&"old_man", 0) == Talk.OLD_MAN[1][0] and Talk.pick(&"doc", 0) != "...")
	ok("everybody says something welcome", await until(func() -> bool: return Game.world.hud.talking(), 5.0))
	Game.profile.scrap = 900
	for kind: String in ["clinic", "works", "gadgets"]:
		Game.world.hud.open(kind)
		await get_tree().process_frame
		ok("shop: %s" % kind, await _press({"clinic": "Clean Gauze", "works": "Antenna", "gadgets": "Third Noisemaker"}[kind]))
		await _press("Done")
	ok("bought, and it stands in the Yard", Game.profile.gear.size() == 3 and yard._works[&"antenna"][0].visible and not yard._works[&"stove"][0].visible, Game.profile.gear)
	Game.world.hud.open("perks")
	await get_tree().process_frame
	ok("a perk picked", await _press("Deep Pockets") and Game.perk(&"rick", 1) == &"pockets" and Game.world.player.traits.has(&"pockets"), Game.profile.perks)
	await _press("Done")
	Game.world.hud.open("bench")
	await get_tree().process_frame
	ok("a part bought and put on", await _press("Red Dot   80") and Game.loadout(&"rick").sight == &"dot" and Game.world.player.kit.sight == &"dot", Game.loadout(&"rick"))
	await _press("Done")
	for kind: String in ["marks", "board", "mirror"]:
		Game.world.hud.open(kind)
		await get_tree().process_frame
		ok("page: " + kind, Game.world.hud.panel_kind == kind)
		await _press("Done" if kind != "board" else "Not yet")
	ok("every map can be picked", Data.CAMPAIGNS[0].maps.all(func(m: StringName) -> bool: return Game.may_start(m)))
	main.queue_free()
	await secs(0.2)
