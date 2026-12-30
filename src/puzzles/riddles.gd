## Every puzzle as plain data and plain rules: how it is made, what one use does to it, when it is solved, and (for the tests)
## how to solve it. The nodes in puzzle.gd only show the state.
## A riddle: {kind, rule, title, notes: [{title, text}], goal, start, parts: [prompt, ...], ...}. A state: {v: Array, done: bool, bad: int}
class_name Riddles

const COLORS := ["Red", "Blue", "Yellow", "Green"]
const HOURS := ["4 PM", "9 PM", "6 AM", "midnight"]
const DIGITS := ["1", "2", "3", "4", "5", "6", "7", "8", "9"]


static func for_zone(zone: int, r: RandomNumberGenerator) -> Array[Dictionary]:
	var kinds: Array = [["scarecrows", "bells", "feed"], ["breakers", "valves", "keypad"], ["clocks", "tacos", "portraits"], ["tanks", "mirrors", "signs"], ["hands", "beams", "liars"]][zone]
	var out: Array[Dictionary] = []
	for k: String in kinds:
		out.append(make(k, r))
	return out


static func make(kind: String, r: RandomNumberGenerator) -> Dictionary:
	var it: Dictionary = (Riddles as GDScript).call("_" + kind, r)
	it.kind = kind
	return it


static func fresh(it: Dictionary) -> Dictionary:
	return {"v": (it.start as Array).duplicate(), "done": false, "bad": 0}


## What using a part does. Returns "" (nothing to say), "wrong" or "done".
static func use(it: Dictionary, s: Dictionary, part: int) -> String:
	if s.done or part < 0 or part >= it.parts.size():
		return ""
	var v: Array = s.v
	match it.rule:
		"turn":
			if part < v.size():
				v[part] = (int(v[part]) + 1) % int(it.steps)
				if it.get("lever", false) or not _same(v, it.goal):
					return ""
			elif not _same(v, it.goal):
				return _wrong(s, null)
		"order":
			v.append(part)
			if v.size() < it.goal.size():
				return ""
			if not _same(v, it.goal):
				return _wrong(s, [])
		"sum":
			if part < v.size():
				v[part] = 1 - int(v[part])
				return ""
			if weight(it, s) != it.goal:
				return _wrong(s, null)
		"flip":
			for lamp: int in it.wires[part]:
				v[lamp] = 1 - int(v[lamp])
			if v.any(func(x: int) -> bool: return x == 0):
				return ""
		"pour":
			if int(s.get("from", -1)) < 0:
				if int(v[part]) > 0:
					s.from = part
				return ""
			var from: int = s.from
			s.from = -1
			if from != part:
				var much := mini(int(v[from]), int(it.room[part]) - int(v[part]))
				v[from] = int(v[from]) - much
				v[part] = int(v[part]) + much
			if int(v[it.goal[0]]) != int(it.goal[1]):
				return ""
		"beam":
			v[part] = 1 - int(v[part])
			if not beam(it, v).hit:
				return ""
		"pick":
			if part != it.goal:
				return _wrong(s, null)
	s.done = true
	return "done"


static func _wrong(s: Dictionary, reset: Variant) -> String:
	s.bad = int(s.bad) + 1
	if reset != null:
		s.v = reset
	return "wrong"


static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if int(a[i]) != int(b[i]):
			return false
	return true


static func weight(it: Dictionary, s: Dictionary) -> int:
	var sum := 0
	for i in it.weights.size():
		sum += int(it.weights[i]) * int(s.v[i])
	return sum


## The parts to use, in order, from the present state.
static func solution(it: Dictionary, s: Dictionary) -> Array[int]:
	var out: Array[int] = []
	match it.rule:
		"turn":
			for i in it.goal.size():
				for k in posmod(int(it.goal[i]) - int(s.v[i]), int(it.steps)):
					out.append(i)
			if it.get("lever", false):
				out.append(it.goal.size())
		"order":
			for i in range(s.v.size(), it.goal.size()):
				out.append(it.goal[i])
		"sum":
			for mask in 1 << it.weights.size():
				var sum := 0
				for i in it.weights.size():
					sum += it.weights[i] if mask & (1 << i) else 0
				if sum == it.goal:
					for i in it.weights.size():
						if int(s.v[i]) != int(mask & (1 << i) != 0):
							out.append(i)
					break
			out.append(it.weights.size())
		"flip":
			for mask in 1 << it.wires.size():
				var v: Array = s.v.duplicate()
				for i in it.wires.size():
					if mask & (1 << i):
						for lamp: int in it.wires[i]:
							v[lamp] = 1 - int(v[lamp])
				if not v.has(0):
					for i in it.wires.size():
						if mask & (1 << i):
							out.append(i)
					break
		"pour":
			out.assign(_pour_way(it.room, s.v, it.goal[0], it.goal[1]))
		"beam":
			for i in it.goal.size():
				if int(s.v[i]) != int(it.goal[i]):
					out.append(i)
		"pick":
			out.append(it.goal)
	return out

# --- The Rows ---------------------------------------------------------------------------------------------------------

const SIDES := ["windmill", "silo", "church", "gate"]

static func _scarecrows(r: RandomNumberGenerator) -> Dictionary:
	var sides := _mix([0, 1, 2, 3], r)          # what stands north, east, south, west of the field
	var goal := []
	for i in 4:
		goal.append(r.randi() % 4)
	if goal.count(goal[0]) == 4:
		goal[1] = (goal[0] + 1) % 4
	var say := func(i: int) -> String:
		var way := SIDES[sides[goal[i]]] as String
		var back := SIDES[sides[(goal[i] + 2) % 4]] as String
		return [COLORS[i] + " can't take his eyes off the " + way + ".", COLORS[i] + " turned his back on the " + back + " and never forgave it.", "I set " + COLORS[i].to_lower() + " lookin' dead at the " + way + "."][r.randi() % 3]
	return {"rule": "turn", "steps": 4, "title": "Four men in a field", "goal": goal, "start": _off(goal, 4, r), "sides": sides,
		"parts": ["Turn the red one", "Turn the blue one", "Turn the yellow one", "Turn the green one"],
		"notes": [{"title": "Farmhand's note", "text": "They move when I ain't looking so I wrote down how they GO.\n\n" + say.call(0) + "\n" + say.call(1)},
			{"title": "Back of a seed packet", "text": "The other two.\n\n" + say.call(2) + "\n" + say.call(3) + "\n\nGet all four right and the ground lets go of what it's holding."}]}


static func _bells(r: RandomNumberGenerator) -> Dictionary:
	var goal := _mix([0, 1, 2, 3], r)
	var facts := _facts(goal, COLORS, r)
	var half := ceili(facts.size() / 2.0)
	return {"rule": "order", "title": "Supper bells", "goal": goal, "start": [],
		"parts": ["Ring the red bell", "Ring the blue bell", "Ring the yellow bell", "Ring the green bell"],
		"notes": [{"title": "Hymn sheet, page 1", "text": "Four bells, each one rung once.\n\n" + "\n".join(facts.slice(0, half))},
			{"title": "Hymn sheet, page 2", "text": "\n".join(facts.slice(half)) + "\n\nRing it wrong and it ain't supper that comes."}]}


static func _feed(r: RandomNumberGenerator) -> Dictionary:
	var w := {"cow": r.randi_range(6, 8), "hog": r.randi_range(3, 5), "goat": 2}
	var n := {"cow": r.randi_range(1, 2), "hog": r.randi_range(1, 2), "goat": r.randi_range(1, 3)}
	var goal: int = w.cow * n.cow + w.hog * n.hog + w.goat * n.goat
	# Five sacks; two or three of them make the sum.
	var a := r.randi_range(3, goal - 5)
	var b := goal - a
	var weights := [a, b]
	if b > 7:
		weights = [a, r.randi_range(2, b - 3)]
		weights.append(b - weights[1])
	while weights.size() < 5:
		weights.append(r.randi_range(2, 13))
	weights = _mix(weights, r)
	return {"rule": "sum", "title": "The feed scale", "goal": goal, "weights": weights, "start": [0, 0, 0, 0, 0],
		"parts": weights.map(func(x: int) -> String: return "Move the %d lb sack" % x) + ["Pull the scale lever"],
		"notes": [{"title": "Feed ledger", "text": "What they get, each, every night:\n\nCow   %d lb\nHog   %d lb\nGoat   %d lb" % [w.cow, w.hog, w.goat]},
			{"title": "Chalkboard from the barn", "text": "STILL STANDIN' TONIGHT\n\nCows: %d\nHogs: %d\nGoats: %d\n\nWeigh it all out at once. Exact. The scale knows." % [n.cow, n.hog, n.goat]}]}

# --- The Freight --------------------------------------------------------------------------------------------------------

static func _flip(r: RandomNumberGenerator, n: int) -> Dictionary:
	while true:
		var wires := []
		for i in n:
			var set_ := [i]
			for k in n:
				if k != i and r.randf() < 0.33:
					set_.append(k)
			set_.sort()
			wires.append(set_)
		var v := []
		v.resize(n)
		v.fill(1)
		var pressed := 0
		for i in n:
			if r.randf() < 0.6:
				pressed += 1
				for lamp: int in wires[i]:
					v[lamp] = 1 - v[lamp]
		var it := {"rule": "flip", "wires": wires, "start": v}
		if v.count(0) > 1 and pressed > 1 and solution(it, {"v": v}).size() >= 2:
			return it
	return {}


static func _wire_text(wires: Array, from: int, to: int) -> String:
	var out := []
	for i in range(from, to):
		out.append("Breaker %d:  lamps %s" % [i + 1, ", ".join(wires[i].map(func(x: int) -> String: return str(x + 1)))])
	return "\n".join(out)


static func _breakers(r: RandomNumberGenerator) -> Dictionary:
	var it := _flip(r, 5)
	it.merge({"title": "Yard power", "parts": ["Throw breaker 1", "Throw breaker 2", "Throw breaker 3", "Throw breaker 4", "Throw breaker 5"],
		"notes": [{"title": "Wiring card, front", "text": "Each breaker flips more than one lamp. On goes off, off goes on.\n\n" + _wire_text(it.wires, 0, 3)},
			{"title": "Wiring card, back", "text": _wire_text(it.wires, 3, 5) + "\n\nAll five green or the crane don't move. Whoever wired this hates us."}]})
	return it


static func _valves(r: RandomNumberGenerator) -> Dictionary:
	var red := r.randi_range(1, 3)
	var up := r.randi_range(1, 2)
	var goal := [red, red + up, red * 2 + up]
	return {"rule": "turn", "steps": 10, "lever": true, "title": "Tank pressure", "goal": goal, "start": _off(goal, 10, r),
		"parts": ["Open the red valve", "Open the blue valve", "Open the yellow valve", "Pull the release"],
		"notes": [{"title": "Tag off the red tank", "text": "RED TANK\nHold at %d. Not %d. Not \"about\" %d.\n\nBlue runs %d over red." % [goal[0] * 10, goal[0] * 10 + 10, goal[0] * 10, up * 10]},
			{"title": "Shift note", "text": "Yellow takes whatever red and blue take, put together. Dale did it by feel. We buried Dale in a coffee can.\n\nSet all three, THEN pull the release."}]}


static func _keypad(r: RandomNumberGenerator) -> Dictionary:
	var goods := _mix(["beans", "boots", "batteries", "beer", "bibles", "blankets"], r)
	var bays := _mix([0, 1, 2, 3, 4, 5, 6, 7, 8], r)
	var lines := []
	for i in 6:
		lines.append("%s:  bay %d" % [(goods[i] as String).capitalize(), bays[i] + 1])
	var pick := _mix([0, 1, 2, 3, 4, 5], r).slice(0, 4)
	return {"rule": "order", "title": "The locked box", "goal": pick.map(func(i: int) -> int: return bays[i]), "start": [],
		"parts": DIGITS.map(func(d: String) -> String: return "Press " + d),
		"notes": [{"title": "Manifest", "text": "\n".join(lines)},
			{"title": "Scrappy's chalk, on a crate", "text": "Box wants four bays, in the order I got hungry, cold and scared:\n\n%s, %s, %s, %s." % pick.map(func(i: int) -> String: return goods[i])}]}

# --- Main Street ----------------------------------------------------------------------------------------------------------

static func _clocks(r: RandomNumberGenerator) -> Dictionary:
	var bank := r.randi_range(1, 12)
	var a := r.randi_range(2, 5)
	var b := r.randi_range(1, 4)
	var barber := posmod(bank + a, 12)
	var diner := posmod(barber - b, 12)
	if diner == bank % 12:
		b += 1
		diner = posmod(barber - b, 12)
	var goal := [bank % 12, barber, diner]
	return {"rule": "turn", "steps": 12, "title": "Three wrong clocks", "goal": goal, "start": _off(goal, 12, r),
		"parts": ["Wind the bank clock", "Wind the barber clock", "Wind the diner clock"],
		"notes": [{"title": "Bank notice", "text": "This branch closed at %d o'clock on the last day, and it stays closed at %d o'clock.\n\nThe barber across the street held out %d hours longer than us." % [bank, bank, a]},
			{"title": "Diner napkin", "text": "Barber quit. We'd been shut %d hour%s by then. No pie since.\n\nPut every clock back to when its door closed. They hate being wrong." % [b, "" if b == 1 else "s"]}]}


const FILLING := ["tortilla", "beef", "beans", "salsa", "cheese", "onion"]

static func _tacos(r: RandomNumberGenerator) -> Dictionary:
	var names := _mix(["Widowmaker", "Sunday Regret", "Big Moist"], r)
	var lines := []
	var recipes := []
	for i in 3:
		var fill := _mix([1, 2, 3, 4, 5], r).slice(0, 4)
		recipes.append([0] + fill)
		lines.append("%s:\n%s" % [names[i], ", ".join(recipes[i].map(func(x: int) -> String: return FILLING[x]))])
	var which := r.randi() % 3
	var out_ := r.randi_range(1, 4)
	var goal: Array = recipes[which].duplicate()
	var gone: int = goal[out_]
	goal.remove_at(out_)
	return {"rule": "order", "title": "Order up", "goal": goal, "start": [], "parts": FILLING.map(func(f: String) -> String: return "Add " + f),
		"notes": [{"title": "Big Moist's menu", "text": "BUILT FROM THE BOTTOM UP. DON'T ASK FOR IT ANY OTHER WAY.\n\n" + "\n\n".join(lines)},
			{"title": "Ticket No. 48", "text": "One %s.\nNO %s. He's allergic. He's dead and he's still allergic.\n\nWindow opens when it's right." % [names[which], (FILLING[gone] as String).to_upper()]}]}


const FOUNDERS := ["Ellis Boone", "Mabel Tharp", "Ida Crowe", "Judge Pickett"]

static func _portraits(r: RandomNumberGenerator) -> Dictionary:
	var goal := _mix([0, 1, 2, 3], r)
	var years := [0, 0, 0, 0]
	var y := r.randi_range(1868, 1880)
	for i in 4:
		years[goal[i]] = y
		y += r.randi_range(3, 11)
	var how := ["kicked by a mule he'd just insulted", "choked on a peach at her own birthday", "went down the well after her hat", "shot by a man he was about to hang"]
	return {"rule": "order", "title": "The founders", "goal": goal, "start": [], "parts": FOUNDERS.map(func(n: String) -> String: return "Press " + n + "'s portrait"),
		"notes": [{"title": "Two headstones, rubbed in pencil", "text": "%s, d. %d\n%s.\n\n%s, d. %d\n%s." % [FOUNDERS[0], years[0], how[0], FOUNDERS[2], years[2], how[2]]},
			{"title": "Two more headstones", "text": "%s, d. %d\n%s.\n\n%s, d. %d\n%s.\n\nUnder it, in chalk: \"they line up in the order they quit breathing. S.\"" % [FOUNDERS[1], years[1], how[1], FOUNDERS[3], years[3], how[3]]}]}

# --- The Drains --------------------------------------------------------------------------------------------------------------

static func _pour_way(room: Array, start: Array, tank: int, much: int) -> Array:
	var line := [[int(start[0]), int(start[1]), int(start[2])]]
	var back := {line[0]: []}
	while not line.is_empty():
		var v: Array = line.pop_front()
		if v[tank] == much and not back[v].is_empty():
			return back[v]
		for a in 3:
			for b in 3:
				var m := mini(v[a], int(room[b]) - v[b])
				if a != b and m > 0:
					var w := v.duplicate()
					w[a] -= m
					w[b] += m
					if not back.has(w):
						back[w] = back[v] + [a, b]
						line.append(w)
	return []


static func _tanks(r: RandomNumberGenerator) -> Dictionary:
	var room := [8, 5, 3]
	var can := []
	for tank in 2:
		for much in range(1, room[tank]):
			var way := _pour_way(room, [8, 0, 0], tank, much)
			if way.size() >= 6 and way.size() <= 14:
				can.append([tank, much])
	var goal: Array = can[r.randi() % can.size()]
	return {"rule": "pour", "title": "Three tanks", "room": room, "goal": goal, "start": [8, 0, 0],
		"parts": ["Open the tank that holds 8", "Open the tank that holds 5", "Open the tank that holds 3"],
		"notes": [{"title": "Pump house card", "text": "Three tanks: 8, 5 and 3. Open one, then another, and the first runs into the second till one's empty or one's full. No stopping halfway.\n\nNothing gets in, nothing gets out. Just like the county."},
			{"title": "Wet page", "text": "The hatch floats on EXACTLY %d in the %s tank.\n\nI did it in my head and then I threw up. S." % [goal[1], ["big", "middle"][goal[0]]]}]}


## Mirrors on a grid of 5 x 5: "/" is 0, "\" is 1. The beam comes in from the left in row `row`.
static func beam(it: Dictionary, v: Array) -> Dictionary:
	var at := Vector2i(-1, it.row)
	var way := Vector2i.RIGHT
	var line := [at]
	for step in 60:
		at += way
		if at == it.target:
			line.append(at)
			return {"line": line, "hit": true}
		if at.x < 0 or at.y < 0 or at.x > 4 or at.y > 4:
			line.append(at)
			return {"line": line, "hit": false}
		var i: int = it.mirrors.find(at)
		if i >= 0:
			line.append(at)
			way = Vector2i(-way.y, -way.x) if int(v[i]) == 0 else Vector2i(way.y, way.x)
	return {"line": line, "hit": false}


static func _mirrors(r: RandomNumberGenerator) -> Dictionary:
	while true:
		var it := {"rule": "beam", "row": r.randi_range(0, 4), "mirrors": [], "goal": [], "target": Vector2i(9, 9)}
		var at := Vector2i(-1, it.row)
		var way := Vector2i.RIGHT
		var used := {}
		var fine := true
		for turn in 5:
			var run := r.randi_range(1, 4)
			for k in run:
				at += way
				if at.x < 0 or at.y < 0 or at.x > 4 or at.y > 4 or used.has(at):
					fine = false
					break
				used[at] = true
			if not fine:
				break
			if turn == 4:
				it.target = at
				break
			var kind := r.randi() % 2
			it.mirrors.append(at)
			it.goal.append(kind)
			way = Vector2i(-way.y, -way.x) if kind == 0 else Vector2i(way.y, way.x)
		if not fine:
			continue
		for i in 40:                       # two that only confuse
			var p := Vector2i(r.randi() % 5, r.randi() % 5)
			if it.mirrors.size() < 6 and not used.has(p):
				used[p] = true
				it.mirrors.append(p)
				it.goal.append(r.randi() % 2)
		it.start = it.goal.map(func(x: int) -> int: return x if r.randf() < 0.35 else 1 - x)
		if it.mirrors.size() < 6 or not beam(it, it.goal).hit or beam(it, it.start).hit:
			continue
		it.title = "The long light"
		it.parts = it.mirrors.map(func(_m: Vector2i) -> String: return "Turn the mirror")
		it.notes = [{"title": "Maintenance tag", "text": "Lamp still works. Lens on the far side opens the grate if the light lands on it.\n\nEvery mirror has two ways to stand. Not every mirror matters."}]
		return it
	return {}


const SIGNS := ["FISH", "KEY", "EYE", "MOON", "BOOT", "STAR", "SNAKE", "HAND"]

static func _signs(r: RandomNumberGenerator) -> Dictionary:
	var goal := _mix([0, 1, 2, 3, 4, 5, 6, 7], r).slice(0, 4)
	var order := _mix([0, 1, 2, 3], r)
	var tally := ["I", "II", "III", "IIII"]
	var say := func(i: int) -> String: return "%s    %s" % [tally[order[i]], SIGNS[goal[order[i]]]]
	return {"rule": "order", "title": "Eight stones", "goal": goal, "start": [], "parts": SIGNS.map(func(s: String) -> String: return "Press the " + s.to_lower()),
		"notes": [{"title": "Chalk on a pipe", "text": "%s\n%s\n\nCount the lines. S." % [say.call(0), say.call(1)]}, {"title": "Chalk on a grate", "text": "%s\n%s\n\nPush 'em in the order they're counted. Don't lick the walls. S." % [say.call(2), say.call(3)]}]}

# --- The Wall --------------------------------------------------------------------------------------------------------------------

const PLACES := ["THE ROWS", "THE FREIGHT", "MAIN STREET", "THE DRAINS"]

static func _hands(r: RandomNumberGenerator) -> Dictionary:
	var place := _mix([0, 1, 2, 3], r)
	return {"rule": "turn", "steps": 4, "title": "Four hours", "places": place, "goal": place.duplicate(), "start": _off(place, 4, r),
		"parts": place.map(func(p: int) -> String: return "Set the hour of " + (PLACES[p] as String).capitalize()),
		"notes": [{"title": "Letter with no name on it", "text": "Every place you've been was stuck on its own hour. You stood in all four. Put each one back where you found it.\n\nI would help, but I'm the one who took them."},
			{"title": "Scrappy's last chalk", "text": "Corn was gold: 4 PM.\nTrains went red: 9 PM.\nStreet had fog on it: 6 AM.\nWater was black: midnight.\n\nIf you're reading this I'm either rich or in a bag."}]}


static func _beams(r: RandomNumberGenerator) -> Dictionary:
	var it := _flip(r, 6)
	it.merge({"title": "Six searchlights", "parts": ["Throw switch 1", "Throw switch 2", "Throw switch 3", "Throw switch 4", "Throw switch 5", "Throw switch 6"],
		"notes": [{"title": "Guard post card", "text": "Lights on the wall. A switch flips every light it's wired to.\n\n" + _wire_text(it.wires, 0, 3).replace("Breaker", "Switch").replace("lamps", "lights")},
			{"title": "Guard post card, torn half", "text": _wire_text(it.wires, 3, 6).replace("Breaker", "Switch").replace("lamps", "lights") + "\n\nAll six on. It hates being looked at."}]})
	return it


## Four levers, four signs, exactly one sign tells the truth, and that one is the lever to pull.
static func _liars(r: RandomNumberGenerator) -> Dictionary:
	while true:
		var signs := []
		for i in 4:
			var o := (i + r.randi_range(1, 3)) % 4
			signs.append([["is", o], ["not", o], ["not", i], ["lies", o]][r.randi() % 4])
		# "is o" = the safe one is o; "not o" = it isn't; "lies o" = o's sign is a lie. The safe lever is the one whose sign alone is true.
		var fits := []
		for safe in 4:
			var good := true
			for i in 4:
				var told: bool = signs[i][1] == safe if signs[i][0] == "is" else signs[i][1] != safe
				if told != (i == safe):
					good = false
			if good:
				fits.append(safe)
		if fits.size() != 1:
			continue
		var text := []
		for i in 4:
			var o: String = (COLORS[signs[i][1]] as String).to_lower()
			text.append({"is": "Pull the %s one." % o, "not": "Not the %s one." % o, "lies": "The %s sign lies." % o}[signs[i][0]] if signs[i][1] != i else "Don't pull me.")
		return {"rule": "pick", "title": "Three liars", "goal": fits[0], "start": [], "says": text,
			"parts": ["Pull the red lever", "Pull the blue lever", "Pull the yellow lever", "Pull the green lever"],
			"notes": [{"title": "Stencil on the concrete", "text": "FOUR LEVERS. FOUR SIGNS.\nTHREE SIGNS LIE.\n\nThe lever under the only honest sign is the one that won't kill you."}]}
	return {}

# --- Helpers ----------------------------------------------------------------------------------------------------------------------

static func _mix(a: Array, r: RandomNumberGenerator) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var swap: Variant = out[i]
		out[i] = out[j]
		out[j] = swap
	return out


## A start that is wrong everywhere.
static func _off(goal: Array, steps: int, r: RandomNumberGenerator) -> Array:
	return goal.map(func(g: int) -> int: return (g + r.randi_range(1, steps - 1)) % steps)


## Sentences that leave one order only.
static func _facts(goal: Array, names: Array, r: RandomNumberGenerator) -> Array:
	var all := []
	for i in 4:
		var n: String = names[goal[i]]
		if i > 0:
			all.append([n + " never goes first.", func(o: Array) -> bool: return o[0] != goal[i]])
			all.append(["%s comes right on the heels of %s." % [n, (names[goal[i - 1]] as String).to_lower()], func(o: Array) -> bool: return o.find(goal[i]) == o.find(goal[i - 1]) + 1])
		if i < 3:
			all.append([n + " is never last.", func(o: Array) -> bool: return o[3] != goal[i]])
		for k in range(i + 1, 4):
			all.append(["%s before %s." % [n, (names[goal[k]] as String).to_lower()], func(o: Array) -> bool: return o.find(goal[i]) < o.find(goal[k])])
	all = _mix(all, r)
	var left := []
	for a in 4: for b in 4: for c in 4: for d in 4:
		if a != b and a != c and a != d and b != c and b != d and c != d:
			left.append([a, b, c, d])
	var out := []
	for f: Array in all:
		var next := left.filter(f[1])
		if next.size() < left.size():
			left = next
			out.append(f[0])
		if left.size() == 1 and out.size() >= 2:
			break
	return out
