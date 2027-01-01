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

# --- What the screen says about it -----------------------------------------------------------------------------------------

const TASKS := {"scarecrows": "Turn all 4 to face the right way", "bells": "Ring all 4 in the right order", "feed": "Put the right weight on the scale, then pull the lever",
	"breakers": "Get all 5 lamps green", "valves": "Set all 3 valves, then pull the lever", "keypad": "Enter the 4-number code", "clocks": "Set all 3 clocks to the right time",
	"tacos": "Make the taco on the order", "portraits": "Press them in the order they died", "tanks": "Get the right amount of water in the right tank", "mirrors": "Turn the mirrors so the light hits the yellow ball",
	"signs": "Press 4 stones in the right order", "hands": "Set all 4 clocks to the right time", "beams": "Get all 6 lights on", "liars": "Pull the lever with the true sign"}


## How far it is, in a few words. "" when there's nothing to count.
static func progress(it: Dictionary, s: Dictionary) -> String:
	match it.rule:
		"order":
			return "%d of %d done" % [s.v.size(), it.goal.size()]
		"flip":
			return "%d of %d on" % [s.v.filter(func(x: Variant) -> bool: return int(x) == 1).size(), s.v.size()]
		"sum":
			return "%d lb on the scale" % weight(it, s)
		"pour":
			return "Pouring from: %s" % (it.parts[int(s.get("from", -1))] as String).to_lower() if int(s.get("from", -1)) >= 0 else ""
	return ""


## How one part of it stands now.
static func now(it: Dictionary, s: Dictionary, part: int) -> String:
	if part >= s.v.size() and it.rule not in ["order", "pick"]:
		return ""
	match it.kind:
		"scarecrows":
			return "Faces the " + SIDES[it.sides[int(s.v[part])]]
		"valves":
			return "Now at %d" % (int(s.v[part]) * 10)
		"clocks":
			return "Now at %d o'clock" % (12 if int(s.v[part]) == 0 else int(s.v[part]))
		"hands":
			return "Now at " + HOURS[int(s.v[part])]
		"feed":
			return "On the scale" if int(s.v[part]) == 1 else "Off the scale"
		"tanks":
			return "%d of %d full" % [s.v[part], it.room[part]]
	return ""


## The colour a part has in the world, if it has one.
static func color(it: Dictionary, part: int) -> Color:
	if it.kind in ["scarecrows", "bells", "liars", "valves"] and part < (3 if it.kind == "valves" else 4):
		return [Color(0.93, 0.25, 0.18), Color(0.25, 0.5, 0.95), Color(0.98, 0.82, 0.2), Color(0.35, 0.8, 0.35)][part]
	return Color.TRANSPARENT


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
		return [COLORS[i].to_upper() + " faces the " + way.to_upper() + ".", COLORS[i].to_upper() + " faces AWAY from the " + back.to_upper() + "."][r.randi() % 2]
	return {"rule": "turn", "steps": 4, "title": "Scarecrows", "goal": goal, "start": _off(goal, 4, r), "sides": sides,
		"parts": ["Turn red scarecrow", "Turn blue scarecrow", "Turn yellow scarecrow", "Turn green scarecrow"],
		"notes": [{"title": "Scarecrows, 1 of 2", "text": "How they stand:\n\n" + say.call(0) + "\n" + say.call(1)},
			{"title": "Scarecrows, 2 of 2", "text": "The other two:\n\n" + say.call(2) + "\n" + say.call(3)}]}


static func _bells(r: RandomNumberGenerator) -> Dictionary:
	var goal := _mix([0, 1, 2, 3], r)
	var facts := _facts(goal, COLORS, r)
	var half := ceili(facts.size() / 2.0)
	return {"rule": "order", "title": "Bells", "goal": goal, "start": [],
		"parts": ["Ring red bell", "Ring blue bell", "Ring yellow bell", "Ring green bell"],
		"notes": [{"title": "Bells, 1 of 2", "text": "Ring each bell once, in the right order.\n\n" + "\n".join(facts.slice(0, half))},
			{"title": "Bells, 2 of 2", "text": "\n".join(facts.slice(half)) + "\n\nGet it wrong and the dead hear it."}]}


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
	return {"rule": "sum", "title": "Feed scale", "goal": goal, "weights": weights, "start": [0, 0, 0, 0, 0],
		"parts": weights.map(func(x: int) -> String: return "Move %d lb sack" % x) + ["Pull the lever"],
		"notes": [{"title": "Feed, 1 of 2", "text": "What ONE animal eats:\n\nCow:  %d lb\nHog:  %d lb\nGoat:  %d lb" % [w.cow, w.hog, w.goat]},
			{"title": "Feed, 2 of 2", "text": "Animals to feed:\n\nCows:  %d\nHogs:  %d\nGoats:  %d\n\nPut feed for ALL of them on the scale. Then pull the lever." % [n.cow, n.hog, n.goat]}]}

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
		out.append("Breaker %d flips lamps %s" % [i + 1, ", ".join(wires[i].map(func(x: int) -> String: return str(x + 1)))])
	return "\n".join(out)


static func _breakers(r: RandomNumberGenerator) -> Dictionary:
	var it := _flip(r, 5)
	it.merge({"title": "Power", "parts": ["Flip breaker 1", "Flip breaker 2", "Flip breaker 3", "Flip breaker 4", "Flip breaker 5"],
		"notes": [{"title": "Breakers, 1 of 2", "text": "Get all 5 lamps green.\nA breaker turns its lamps on or off.\n\n" + _wire_text(it.wires, 0, 3)},
			{"title": "Breakers, 2 of 2", "text": _wire_text(it.wires, 3, 5)}]})
	return it


static func _valves(r: RandomNumberGenerator) -> Dictionary:
	var red := r.randi_range(1, 3)
	var up := r.randi_range(1, 2)
	var goal := [red, red + up, red * 2 + up]
	return {"rule": "turn", "steps": 10, "lever": true, "title": "Tank valves", "goal": goal, "start": _off(goal, 10, r),
		"parts": ["Turn red valve", "Turn blue valve", "Turn yellow valve", "Pull the lever"],
		"notes": [{"title": "Valves, 1 of 2", "text": "RED = %d\n\nBLUE = red + %d" % [goal[0] * 10, up * 10]},
			{"title": "Valves, 2 of 2", "text": "YELLOW = red + blue\n\nSet all three. Then pull the lever."}]}


static func _keypad(r: RandomNumberGenerator) -> Dictionary:
	var goods := _mix(["beans", "boots", "batteries", "beer", "bibles", "blankets"], r)
	var bays := _mix([0, 1, 2, 3, 4, 5, 6, 7, 8], r)
	var lines := []
	for i in 6:
		lines.append("%s = %d" % [(goods[i] as String).capitalize(), bays[i] + 1])
	var pick := _mix([0, 1, 2, 3, 4, 5], r).slice(0, 4)
	return {"rule": "order", "title": "Keypad", "goal": pick.map(func(i: int) -> int: return bays[i]), "start": [],
		"parts": DIGITS.map(func(d: String) -> String: return "Press " + d),
		"notes": [{"title": "Keypad, 1 of 2", "text": "Every item has a number:\n\n" + "\n".join(lines)},
			{"title": "Keypad, 2 of 2", "text": "The code, in this order:\n\n1. %s\n2. %s\n3. %s\n4. %s" % pick.map(func(i: int) -> String: return goods[i])}]}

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
	return {"rule": "turn", "steps": 12, "title": "Clocks", "goal": goal, "start": _off(goal, 12, r),
		"parts": ["Turn bank clock", "Turn barber clock", "Turn diner clock"],
		"notes": [{"title": "Clocks, 1 of 2", "text": "Set each clock to when the place closed.\n\nThe BANK closed at %d o'clock.\n\nThe BARBER closed %d hours AFTER the bank." % [bank, a]},
			{"title": "Clocks, 2 of 2", "text": "The DINER closed %d hour%s BEFORE the barber." % [b, "" if b == 1 else "s"]}]}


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
	return {"rule": "order", "title": "Taco order", "goal": goal, "start": [], "parts": FILLING.map(func(f: String) -> String: return "Add " + f),
		"notes": [{"title": "Tacos, 1 of 2", "text": "BIG MOIST'S MENU\nAdd things in this order:\n\n" + "\n\n".join(lines)},
			{"title": "Tacos, 2 of 2", "text": "ORDER:\n\nOne %s.\nNO %s." % [names[which], (FILLING[gone] as String).to_upper()]}]}


const FOUNDERS := ["Ellis Boone", "Mabel Tharp", "Ida Crowe", "Judge Pickett"]

static func _portraits(r: RandomNumberGenerator) -> Dictionary:
	var goal := _mix([0, 1, 2, 3], r)
	var years := [0, 0, 0, 0]
	var y := r.randi_range(1868, 1880)
	for i in 4:
		years[goal[i]] = y
		y += r.randi_range(3, 11)
	var how := ["Kicked by a mule", "Choked on a peach", "Fell down a well", "Shot"]
	return {"rule": "order", "title": "Founders", "goal": goal, "start": [], "parts": FOUNDERS.map(func(n: String) -> String: return "Press " + n),
		"notes": [{"title": "Founders, 1 of 2", "text": "%s died in %d.\n%s.\n\n%s died in %d.\n%s." % [FOUNDERS[0], years[0], how[0], FOUNDERS[2], years[2], how[2]]},
			{"title": "Founders, 2 of 2", "text": "%s died in %d.\n%s.\n\n%s died in %d.\n%s.\n\nPress them in the order they died, oldest first." % [FOUNDERS[1], years[1], how[1], FOUNDERS[3], years[3], how[3]]}]}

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
	return {"rule": "pour", "title": "Water tanks", "room": room, "goal": goal, "start": [8, 0, 0],
		"parts": ["Big tank", "Middle tank", "Small tank"],
		"notes": [{"title": "Tanks, 1 of 2", "text": "Pick one tank, then another.\nThe first one pours into the second until it's empty or the other is full."},
			{"title": "Tanks, 2 of 2", "text": "Get exactly %d in the %s tank." % [goal[1], ["big", "middle"][goal[0]]]}]}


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
		it.title = "Mirrors"
		it.parts = it.mirrors.map(func(_m: Vector2i) -> String: return "Turn the mirror")
		it.notes = [{"title": "Mirrors", "text": "Turn the mirrors so the light hits the yellow ball.\n\nYou don't need all of them."}]
		return it
	return {}


const SIGNS := ["FISH", "KEY", "EYE", "MOON", "BOOT", "STAR", "SNAKE", "HAND"]

static func _signs(r: RandomNumberGenerator) -> Dictionary:
	var goal := _mix([0, 1, 2, 3, 4, 5, 6, 7], r).slice(0, 4)
	var order := _mix([0, 1, 2, 3], r)
	var say := func(i: int) -> String: return "%d = %s" % [order[i] + 1, SIGNS[goal[order[i]]]]
	return {"rule": "order", "title": "Stones", "goal": goal, "start": [], "parts": SIGNS.map(func(s: String) -> String: return "Press the " + s.to_lower()),
		"notes": [{"title": "Stones, 1 of 2", "text": "Press four stones in order.\n\n%s\n%s" % [say.call(0), say.call(1)]}, {"title": "Stones, 2 of 2", "text": "%s\n%s" % [say.call(2), say.call(3)]}]}

# --- The Wall --------------------------------------------------------------------------------------------------------------------

const PLACES := ["THE ROWS", "THE FREIGHT", "MAIN STREET", "THE DRAINS"]

static func _hands(r: RandomNumberGenerator) -> Dictionary:
	var place := _mix([0, 1, 2, 3], r)
	return {"rule": "turn", "steps": 4, "title": "Four clocks", "places": place, "goal": place.duplicate(), "start": _off(place, 4, r),
		"parts": place.map(func(p: int) -> String: return "Turn clock: " + (PLACES[p] as String).capitalize()),
		"notes": [{"title": "Four clocks, 1 of 2", "text": "Every place was stuck at one time.\nSet each clock to the time of its place."},
			{"title": "Four clocks, 2 of 2", "text": "The Rows = 4 PM\nThe Freight = 9 PM\nMain Street = 6 AM\nThe Drains = midnight"}]}


static func _beams(r: RandomNumberGenerator) -> Dictionary:
	var it := _flip(r, 6)
	it.merge({"title": "Searchlights", "parts": ["Flip switch 1", "Flip switch 2", "Flip switch 3", "Flip switch 4", "Flip switch 5", "Flip switch 6"],
		"notes": [{"title": "Searchlights, 1 of 2", "text": "Get all 6 lights on.\nA switch turns its lights on or off.\n\n" + _wire_text(it.wires, 0, 3).replace("Breaker", "Switch").replace("lamps", "lights")},
			{"title": "Searchlights, 2 of 2", "text": _wire_text(it.wires, 3, 6).replace("Breaker", "Switch").replace("lamps", "lights")}]})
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
			text.append({"is": "It's the %s lever." % o, "not": "It's not the %s lever." % o, "lies": "The %s sign lies." % o}[signs[i][0]] if signs[i][1] != i else "It's not this lever.")
		return {"rule": "pick", "title": "Levers", "goal": fits[0], "start": [], "says": text,
			"parts": ["Pull red lever", "Pull blue lever", "Pull yellow lever", "Pull green lever"],
			"notes": [{"title": "Levers", "text": "Each lever has a sign.\nThree signs LIE. One tells the TRUTH.\n\nPull the lever with the TRUE sign."}]}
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
			all.append([n.to_upper() + " is not first.", func(o: Array) -> bool: return o[0] != goal[i]])
			all.append(["%s comes right after %s." % [n.to_upper(), (names[goal[i - 1]] as String).to_upper()], func(o: Array) -> bool: return o.find(goal[i]) == o.find(goal[i - 1]) + 1])
		if i < 3:
			all.append([n.to_upper() + " is not last.", func(o: Array) -> bool: return o[3] != goal[i]])
		for k in range(i + 1, 4):
			all.append(["%s comes before %s." % [n.to_upper(), (names[goal[k]] as String).to_upper()], func(o: Array) -> bool: return o.find(goal[i]) < o.find(goal[k])])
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
