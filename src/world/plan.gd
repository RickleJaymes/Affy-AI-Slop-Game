## A maze as plain data, from a seed: host and guests make the same one. No nodes in here.
## Cells are C metres; every inner edge has an id. Layouts change by phase (the shift): each phase is a few swaps that never cut
## anything off. `tiles` is the same maze in 1 m squares, where the dead find their way.
class_name MazePlan

const C := 6.0
const SIZES := [17, 16, 17, 17, 18]
const SWAPS := [6, 7, 8, 8, 10]

var zone := 0
var size := 15
var rng := RandomNumberGenerator.new()
var open := PackedByteArray()             ## by edge id, as of `phase`
var fixed := PackedByteArray()            ## 1: never moves (rooms, their doors)
var node := PackedInt32Array()            ## cell -> room index + 10000, or itself
var rooms: Array[Dictionary] = []         ## {kind, rect: Rect2i, puzzle}
var phase := 0
var vault_edge := -1
var tiles := AStarGrid2D.new()
var blocked := {}                         ## tiles taken by things that stand around
var dead_ends: Array[int] = []            ## cells, farthest from the gate first
var notes: Array[Dictionary] = []         ## {at, yaw, title, text, puzzle}
var loot: Array[Dictionary] = []          ## {at, kind}
var riddles: Array[Dictionary] = []
var gate: Vector3                         ## where one arrives
var _corners := {}
# What only hand-made zones have (The Rows):
var extra := {}                  ## name -> edge: walls that only the story opens, never a shift
var hard := {}                   ## squares nobody sees through: the walls of houses
var safe := {}                   ## squares the dead never set foot on
var indoors := {}                ## square -> name of the place
var corn := {}                   ## squares with corn on them: they hide whoever is in there
var parts := PackedByteArray()   ## per cell: which part of the zone it belongs to (Looks.PARTS)
var pages: Array[Dictionary] = []      ## things to read that aren't clues: {at, yaw, set, cell}
var lies: Array[Dictionary] = []       ## chalk that isn't Scrappy's: {at, yaw, cell}
var fall := {}                   ## where whoever died last time left a trace: {at, yaw}
var beds: Array[Vector3] = []    ## where the sleeping ones lie
var meals: Array[Vector3] = []   ## where some of them feed


static func make(p_zone: int, p_seed: int, bare := false) -> MazePlan:
	var p := MazePlan.new()
	p.zone = p_zone
	p.size = SIZES[p_zone]
	p.rng.seed = hash([p_zone, p_seed])
	p._rooms()
	p._carve()
	p._tiles()
	if not bare:
		p._fill()
	return p

# --- Ids -----------------------------------------------------------------------------------------------------

func cell(x: int, y: int) -> int:
	return y * size + x


func xy(c: int) -> Vector2i:
	return Vector2i(c % size, c / size)


func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < size and p.y < size


func middle(c: int) -> Vector3:
	return Vector3((c % size + 0.5) * C, 0, (c / size + 0.5) * C)


func cell_at(p: Vector3) -> int:
	return cell(clampi(int(p.x / C), 0, size - 1), clampi(int(p.z / C), 0, size - 1))


## The edge between two neighbours: even ids run between x and x + 1, odd ones between y and y + 1.
func edge(a: int, b: int) -> int:
	var lo := mini(a, b)
	return lo * 2 + (0 if absi(a - b) == 1 else 1)


func ends(e: int) -> Vector2i:
	return Vector2i(e / 2, e / 2 + (1 if e % 2 == 0 else size))


func is_inner(e: int) -> bool:
	var p := xy(e / 2)
	return p.x < size - 1 if e % 2 == 0 else p.y < size - 1


func edge_at(e: int) -> Vector3:
	var p := middle(e / 2)
	return p + (Vector3(C * 0.5, 0, 0) if e % 2 == 0 else Vector3(0, 0, C * 0.5))


func neighbours(c: int) -> Array[int]:
	var out: Array[int] = []
	var p := xy(c)
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
		if inside(p + d):
			out.append(cell(p.x + d.x, p.y + d.y))
	return out


func room_of(c: int) -> int:
	return node[c] - 10000 if node[c] >= 10000 else -1


func room(kind: String, puzzle := -1) -> Dictionary:
	for r in rooms:
		if r.kind == kind and (puzzle < 0 or r.puzzle == puzzle):
			return r
	return {}


func room_middle(r: Dictionary) -> Vector3:
	var rect: Rect2i = r.rect
	return Vector3(rect.position.x + rect.size.x * 0.5, 0, rect.position.y + rect.size.y * 0.5) * C

# --- Making it -------------------------------------------------------------------------------------------------

func _rooms() -> void:
	node.resize(size * size)
	for i in node.size():
		node[i] = i
	if zone == 0:
		_rooms_rows()
		return
	var mid := size / 2
	_room("gate", Rect2i(mid - 1, size - 2, 3, 2))
	var want := [["vault", 3, 3, -1], ["puzzle", 3, 3, 0], ["puzzle", 3, 3, 1], ["puzzle", 3, 3, 2], ["lantern", 2, 2, 0], ["lantern", 2, 2, 1], ["lantern", 2, 2, 2]]
	for w: Array in want:
		for attempt in 4000:
			var rect := Rect2i(rng.randi_range(0, size - w[1]), rng.randi_range(0, size - w[2]), w[1], w[2])
			if w[0] == "vault" and rect.position.y > size / 3 and attempt < 200:
				continue                       # the vault lies at the far end
			var room_free := rooms.all(func(r: Dictionary) -> bool: return not (r.rect as Rect2i).grow(1 if attempt < 1500 else 0).intersects(rect))
			if room_free:
				_room(w[0], rect, w[3])
				break
	gate = middle(cell(mid, size - 1))


## The Rows are laid out by hand: the field right behind the gate, the house on one side, the barn on the other, the mill and the
## chapel further back, the vault at the far end. The seed mirrors it, nudges the places and draws the corridors between them.
func _rooms_rows() -> void:
	var mirror := rng.randf() < 0.5
	_room("gate", Rect2i(7, 15, 3, 2))
	_room("puzzle", Rect2i(6, 9, 5, 5), 0, "field")
	for w: Array in [["lantern", 0, 1, 10, 11, 4, 3, -1, "house"], ["puzzle", 1, 1, 3, 4, 4, 4, 1, "mill"], ["puzzle", 12, 13, 8, 9, 4, 4, 2, "barn"], ["vault", 7, 9, 1, 2, 3, 3, -1, "vault"],
			["lantern", 13, 14, 2, 3, 3, 3, -1, "chapel"], ["lantern", 13, 14, 14, 15, 2, 2, -1, "camp"], ["secret", 1, 2, 15, 15, 2, 2, -1, "silo"], ["secret", 3, 4, 0, 0, 2, 2, -1, "night"]]:
		var x := rng.randi_range(w[1], w[2])
		if mirror:
			x = size - x - int(w[5])
		_room(w[0], Rect2i(x, rng.randi_range(w[3], w[4]), w[5], w[6]), w[7], w[8])
	gate = middle(cell(8, size - 1))
	var mow := rng.randi_range(7, 9)
	extra["mow"] = edge(cell(mow, 8), cell(mow, 9))


func place(name: String) -> Dictionary:
	for r in rooms:
		if r.get("place", "") == name:
			return r
	return {}


## The north-west corner of a place, for whatever is put there by hand.
func origin(name: String) -> Vector3:
	var at: Vector2i = place(name).rect.position
	return Vector3(at.x, 0, at.y) * C


func _room(kind: String, rect: Rect2i, puzzle := -1, called := "") -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			node[cell(x, y)] = 10000 + rooms.size()
	rooms.append({"kind": kind, "rect": rect, "puzzle": puzzle, "place": called})


func _is_vault(c: int) -> bool:
	return node[c] >= 10000 and rooms[node[c] - 10000].kind == "vault"


## Shut until something opens it: the vault and the hidden places.
func _is_shut(c: int) -> bool:
	return node[c] >= 10000 and rooms[node[c] - 10000].kind in ["vault", "secret"]


func _carve() -> void:
	var n := size * size
	open.resize(n * 2)
	fixed.resize(n * 2)
	var tower := cell(place("chapel").rect.position.x, place("chapel").rect.position.y) if zone == 0 else -1      # no way in behind the steeple
	var edges_of := {}                       # node -> [[edge, other node], ...]
	for e in n * 2:
		if not is_inner(e):
			fixed[e] = 1
			continue
		var a := ends(e)
		if node[a.x] == node[a.y]:
			open[e] = 1
			fixed[e] = 1
			continue
		if node[a.x] >= 10000 or node[a.y] >= 10000:
			fixed[e] = 1
		if _is_shut(a.x) or _is_shut(a.y) or e in extra.values() or tower in [a.x, a.y]:
			continue
		edges_of.get_or_add(node[a.x], []).append([e, node[a.y]])
		edges_of.get_or_add(node[a.y], []).append([e, node[a.x]])
	if zone == 0:                             # out of the gate, straight ahead, into the corn
		open[edge(cell(8, 15), cell(8, 14))] = 1
		open[edge(cell(8, 14), cell(8, 13))] = 1
	# Depth first with a liking for straight on: long corridors, real dead ends.
	var start := node[cell(size / 2, size - 2)]
	var seen := {start: true}
	var stack := [[start, -1]]
	while not stack.is_empty():
		var top: Array = stack.back()
		var ways: Array = edges_of[top[0]].filter(func(w: Array) -> bool: return not seen.has(w[1]))
		if ways.is_empty():
			stack.pop_back()
			continue
		var way: Array = ways[rng.randi() % ways.size()]
		if top[1] >= 0 and rng.randf() < 0.4:
			for w: Array in ways:
				if w[0] % 2 == top[1] % 2:
					way = w
		open[way[0]] = 1
		seen[way[1]] = true
		stack.append([way[1], way[0]])
	# Loops, so that one can always get away; and never a puzzle room with one door only.
	for e in n * 2:
		if is_inner(e) and open[e] == 0 and fixed[e] == 0 and rng.randf() < 0.07:
			open[e] = 1
	for i in rooms.size():
		if rooms[i].kind in ["vault", "secret"]:
			continue
		var ways: Array = edges_of[10000 + i]
		while ways.filter(func(w: Array) -> bool: return open[w[0]] == 1).size() < 2:
			open[ways[rng.randi() % ways.size()][0]] = 1
	# The vault has one door, away from other rooms.
	var doors: Array[int] = []
	for e in n * 2:
		if is_inner(e):
			var a := ends(e)
			if _is_vault(a.x) != _is_vault(a.y) and node[a.x if _is_vault(a.y) else a.y] < 10000:
				doors.append(e)
	vault_edge = doors[rng.randi() % doors.size()]
	for r in rooms:
		if r.kind == "secret":
			var ways: Array[int] = []
			for c in n:
				if room_of(c) >= 0 and rooms[room_of(c)] == r:
					for o in neighbours(c):
						if node[o] < 10000:
							ways.append(edge(c, o))
			extra[r.place] = ways[rng.randi() % ways.size()]


## Moves the maze on to a later phase; returns [opened, closed].
func shift_to(p: int) -> Array:
	var before := open.duplicate()
	while phase < p:
		phase += 1
		var r := RandomNumberGenerator.new()
		r.seed = hash([rng.seed, phase])
		var walls: Array[int] = []
		for e in open.size():
			if fixed[e] == 0 and open[e] == 0:
				walls.append(e)
		for i in SWAPS[zone]:
			for attempt in 12:
				var up := walls[r.randi() % walls.size()]
				if open[up]:
					continue
				var a := ends(up)
				var way := path(a.x, a.y, true)
				var can: Array[int] = []
				for k in way.size() - 1:
					var e := edge(way[k], way[k + 1])
					if fixed[e] == 0:
						can.append(e)
				if can.is_empty():
					continue
				open[up] = 1
				open[can[r.randi() % can.size()]] = 0
				break
	var opened: Array[int] = []
	var closed: Array[int] = []
	for e in open.size():
		if open[e] != before[e]:
			(opened if open[e] else closed).append(e)
			_edge_tiles(e, open[e] == 0)
	return [opened, closed]


## Cells from one to another, both included; empty if there's no way.
## `plain`: without what the story has opened, so every computer shifts the same walls whatever has happened.
func path(from: int, to: int, plain := false) -> Array[int]:
	var back := {from: from}
	var line := [from]
	var i := 0
	while i < line.size() and not back.has(to):
		for n in neighbours(line[i]):
			if not back.has(n) and open[edge(line[i], n)] and not (plain and edge(line[i], n) in extra.values()):
				back[n] = line[i]
				line.append(n)
		i += 1
	var out: Array[int] = []
	if not back.has(to):
		return out
	var c := to
	while c != from:
		out.append(c)
		c = back[c]
	out.append(from)
	out.reverse()
	return out


## Steps to every cell from one; -1 where one can't get.
func distances(from: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(size * size)
	out.fill(-1)
	out[from] = 0
	var line := [from]
	var i := 0
	while i < line.size():
		for n in neighbours(line[i]):
			if out[n] < 0 and open[edge(line[i], n)]:
				out[n] = out[line[i]] + 1
				line.append(n)
		i += 1
	return out

# --- One metre squares -------------------------------------------------------------------------------------------

func _tiles() -> void:
	var n := size * int(C)
	tiles.region = Rect2i(0, 0, n, n)
	tiles.cell_size = Vector2.ONE
	tiles.offset = Vector2(0.5, 0.5)
	tiles.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	tiles.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	tiles.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	tiles.update()
	for i in n:
		for q: Vector2i in [Vector2i(i, 0), Vector2i(i, n - 1), Vector2i(0, i), Vector2i(n - 1, i)]:
			tiles.set_point_solid(q)
	for y in range(1, size):
		for x in range(1, size):
			if has_post(x, y):
				for q: Vector2i in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
					tiles.set_point_solid(Vector2i(x, y) * int(C) + q)
	for e in open.size():
		if is_inner(e) and not open[e]:
			_edge_tiles(e, true)


## A pillar stands where four cells meet, but not inside rooms.
func has_post(x: int, y: int) -> bool:
	if x == 0 or y == 0 or x == size or y == size:
		return true
	var a := node[cell(x - 1, y - 1)]
	return not (a >= 10000 and a == node[cell(x, y - 1)] and a == node[cell(x - 1, y)] and a == node[cell(x, y)])


func _edge_tiles(e: int, solid: bool) -> void:
	var p := xy(e / 2) * int(C)
	for i in range(1, int(C) - 1):
		for k in 2:
			var t := p + (Vector2i(int(C) - 1 + k, i) if e % 2 == 0 else Vector2i(i, int(C) - 1 + k))
			if not blocked.has(t):
				tiles.set_point_solid(t, solid)


func set_vault(is_open: bool) -> void:
	_edge_tiles(vault_edge, not is_open)
	open[vault_edge] = int(is_open)


## A wall only the story moves.
func set_extra(name: String, is_open: bool) -> void:
	open[extra[name]] = int(is_open)
	_edge_tiles(extra[name], not is_open)


## The wall of a house: nobody walks or sees through it.
func wall_off(t: Vector2i) -> void:
	tiles.set_point_solid(t)
	blocked[t] = true
	hard[t] = true


func set_free(t: Vector2i) -> void:
	tiles.set_point_solid(t, false)
	blocked.erase(t)


## What the dead can see: walls stop it, and so does more than a few metres of corn.
func sight(a: Vector3, b: Vector3) -> bool:
	if not clear(a, b, true):
		return false
	if corn.is_empty():
		return true
	var d := b - a
	var steps := int(Vector2(d.x, d.z).length() / 0.5) + 1
	var thick := 0
	for i in steps:
		thick += int(corn.has(tile(a + d * i / steps)))
	return thick < 7


func tile(p: Vector3) -> Vector2i:
	var n := size * int(C) - 1
	return Vector2i(clampi(floori(p.x), 0, n), clampi(floori(p.z), 0, n))


func block(at: Vector3, radius: float) -> void:
	var r := ceili(radius)
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var t := tile(at) + Vector2i(x, y)
			if tiles.is_in_boundsv(t) and Vector2(t.x + 0.5 - at.x, t.y + 0.5 - at.z).length() < maxf(radius + 0.35, 0.72 if radius >= 0.25 else 0.0):       # on a corner of four squares it takes all four
				tiles.set_point_solid(t)
				blocked[t] = true


## The closest free square to a point.
func free_near(p: Vector3) -> Vector2i:
	var t := tile(p)
	if not tiles.is_point_solid(t):
		return t
	for r in range(1, 6):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := t + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and tiles.is_in_boundsv(q) and not tiles.is_point_solid(q):
					return q
	return t


## Points to walk along. With `near` it goes as close as it can when there's no way.
func walk(from: Vector3, to: Vector3, near := false) -> PackedVector2Array:
	return tiles.get_point_path(free_near(from), free_near(to), near)


## Nothing in the way between two points at this height of things (walls and what stands around)?
func clear(a: Vector3, b: Vector3, walls_only := false) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var steps := int(d.length() / 0.45) + 1
	for i in steps + 1:
		var t := Vector2i(floori(a.x + d.x * i / steps), floori(a.z + d.y * i / steps))
		if not tiles.is_in_boundsv(t):
			return false
		if hard.has(t):
			return false
		if tiles.is_point_solid(t) and not (walls_only and blocked.has(t)) and _really(Vector2(a.x + d.x * i / steps, a.z + d.y * i / steps), t):
			return false
	return true


## Squares next to a wall are only partly wall.
func _really(p: Vector2, t: Vector2i) -> bool:
	if blocked.has(t):
		return true
	var fx := absf(p.x - roundf(p.x / C) * C)
	var fy := absf(p.y - roundf(p.y / C) * C)
	return fx < 0.65 or fy < 0.65

# --- What is in it -------------------------------------------------------------------------------------------------

## One of the four corners of a cell, never handed out twice. -1 = all taken.
func corner(c: int, away := 1.85) -> Dictionary:
	var taken: int = _corners.get(c, 0)
	var order := [0, 1, 2, 3]
	for i in 4:
		var j := rng.randi_range(i, 3)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	for k: int in order:
		if taken & (1 << k):
			continue
		_corners[c] = taken | (1 << k)
		var d := Vector3(1 if k & 1 else -1, 0, 1 if k & 2 else -1)
		return {"at": middle(c) + d * away, "yaw": atan2(d.x, d.z)}         # -Z looks to the middle of the cell
	return {}


func _fill() -> void:
	var far := distances(cell(size / 2, size - 1))
	for c in size * size:
		if node[c] < 10000:
			var ways := 0
			for n in neighbours(c):
				ways += open[edge(c, n)]
			if ways == 1:
				dead_ends.append(c)
	dead_ends.sort_custom(func(a: int, b: int) -> bool: return far[a] > far[b])
	riddles = Riddles.for_zone(zone, rng)
	if zone == 0:
		_fill_rows()
		return
	var halls: Array[int] = []
	for c in size * size:
		if node[c] < 10000:
			halls.append(c)
	# Clues lie in dead ends, well apart; the rest of the dead ends pay in other ways.
	var ends_left := dead_ends.duplicate()
	var used: Array[int] = []
	for i in riddles.size():
		for n: Dictionary in riddles[i].notes:
			var c := _spread(ends_left if not ends_left.is_empty() else halls, used)
			ends_left.erase(c)
			used.append(c)
			var spot := corner(c, 1.5)
			notes.append({"at": spot.at, "yaw": spot.yaw, "title": n.title, "text": n.text, "puzzle": i, "cell": c})
	var give := func(kind: String, count: int, ends_first: bool) -> void:
		for i in count:
			var c: int
			if ends_first and not ends_left.is_empty():
				c = ends_left.pop_front()
			else:
				c = halls[rng.randi() % halls.size()]
			var spot := corner(c)
			if not spot.is_empty():
				loot.append({"at": spot.at, "yaw": spot.yaw, "kind": kind})
	give.call("chest", 6 + zone, true)
	give.call("mark", 5, false)
	give.call("bandage", 4, false)
	give.call("bottle", 8, false)
	give.call("ammo", 3 + zone / 2, false)
	give.call("scrap", 26 + zone * 3, false)


func _spread(from: Array, used: Array[int]) -> int:
	var best: int = from[0]
	var best_d := -1.0
	for i in mini(from.size(), 14):
		var c: int = from[rng.randi() % from.size()]
		var d := 99.0
		for u in used:
			d = minf(d, Vector2(xy(u) - xy(c)).length())
		if d > best_d:
			best_d = d
			best = c
	return best


# --- The Rows ----------------------------------------------------------------------------------------------------------------

func _fill_rows() -> void:
	var halls: Array[int] = []
	for c in size * size:
		if node[c] < 10000:
			halls.append(c)
	for e: int in extra.values():               # nothing lies where a wall comes down or a harvester comes through
		halls.erase(ends(e).x)
		halls.erase(ends(e).y)
	# Which part of the zone a corridor belongs to: whatever place is closest.
	parts.resize(size * size)
	var middles := [["field", 0, 4.0], ["house", 1, 1.0], ["barn", 2, 1.0], ["mill", 3, 1.0], ["vault", 4, 1.0], ["chapel", 4, 1.0], ["camp", 2, 0.0], ["silo", 1, 0.0], ["night", 3, 0.0]]
	for c in size * size:
		var best := 1e9
		for m: Array in middles:
			var rect: Rect2i = place(m[0]).rect
			var d := (Vector2(xy(c)) + Vector2.ONE * 0.5 - (Vector2(rect.position) + Vector2(rect.size) * 0.5)).length() - rect.size.x * 0.5
			if d < best:
				best = d
				parts[c] = m[1]
	# Half of the clues are where they belong, the other half where paths end.
	var ends_left := dead_ends.filter(func(c: int) -> bool: return c in halls)
	var used: Array[int] = []
	var by_hand := {"0/0": ["mill", 5.0, 18.5, 0.6], "1/0": ["house", 9.0, 9.4, PI], "2/0": ["house", 14.6, 4.7, 0.0]}
	for i in riddles.size():
		for k in riddles[i].notes.size():
			var n: Dictionary = riddles[i].notes[k]
			var key := "%d/%d" % [i, k]
			var spot := {}
			if by_hand.has(key):
				var h: Array = by_hand[key]
				spot = {"at": origin(h[0]) + Vector3(h[1], 0, h[2]), "yaw": h[3]}
			else:
				var c := _spread(ends_left if not ends_left.is_empty() else halls, used)
				ends_left.erase(c)
				used.append(c)
				spot = corner(c, 1.5)
			notes.append({"at": spot.at, "yaw": spot.yaw, "title": n.title, "text": n.text, "puzzle": i, "cell": cell_at(spot.at)})
	for p: Array in [["field", 6.0, 27.2, 0.0, "pickards"], ["house", 9.3, 4.75, 0.0, "pickards"], ["barn", 5.2, 16.2, 1.6, "pickards"], ["mill", 18.6, 6.0, 3.6, "pickards"], ["silo", 9.6, 2.4, 0.8, "pickards"], ["night", 6.0, 2.2, 0.0, "us"], ["camp", 2.4, 9.4, -2.3, "us"]]:
		pages.append({"at": origin(p[0]) + Vector3(p[1], 0, p[2]), "yaw": p[3], "set": p[4]})
	var spread := func() -> Dictionary:
		var c := _spread(ends_left if not ends_left.is_empty() else halls, used)
		ends_left.erase(c)
		used.append(c)
		return corner(c, 1.6)
	var one: Dictionary = spread.call()
	pages.append({"at": one.at, "yaw": one.yaw, "set": "us"})
	fall = spread.call()
	for i in 3:
		var l: Dictionary = spread.call()
		if not l.is_empty():
			lies.append(l)
	for p: Array in [["field", 3.0, 27.0, "chest"], ["barn", 8.4, 5.9, "chest"], ["silo", 3.0, 9.0, "chest"], ["silo", 9.2, 9.2, "chest"], ["silo", 9.4, 5.6, "ammo"], ["night", 9.4, 9.2, "chest"], ["night", 2.6, 9.0, "bandage"], ["house", 16.4, 8.2, "bandage"],
			["house", 8.6, 7.4, "bottle"], ["camp", 9.4, 2.6, "chest"], ["chapel", 15.0, 3.0, "scrap"], ["chapel", 3.0, 15.0, "ammo"]]:
		loot.append({"at": origin(p[0]) + Vector3(p[1], 0, p[2]), "yaw": 0.0, "kind": p[3]})
	var give := func(kind: String, count: int, ends_first: bool) -> void:
		for i in count:
			var c: int = ends_left.pop_front() if ends_first and not ends_left.is_empty() else halls[rng.randi() % halls.size()]
			var spot := corner(c)
			if not spot.is_empty():
				loot.append({"at": spot.at, "yaw": spot.yaw, "kind": kind})
	give.call("chest", 4, true)
	var marks := 0
	while marks < 5:                             # always five, or the medal can't be had
		var spot := corner(halls[rng.randi() % halls.size()])
		if not spot.is_empty():
			loot.append({"at": spot.at, "yaw": spot.yaw, "kind": "mark"})
			marks += 1
	give.call("bandage", 3, false)
	give.call("bottle", 7, false)
	give.call("ammo", 2, false)
	give.call("scrap", 26, false)
	# The sleeping ones: one behind a fence by the gate, one in the lane into the corn, the rest out in the rows and by the mill.
	var f := origin("field")
	beds = [origin("field") + Vector3(19.4, 0, 26.0)]
	for p: Vector2 in [Vector2(5.5, 14.5), Vector2(24.5, 13.5), Vector2(10.5, 25.5), Vector2(20.5, 4.5)]:
		beds.append(f + Vector3(p.x + rng.randf_range(-1, 1), 0, p.y + rng.randf_range(-1, 1)))
	beds.append(origin("mill") + Vector3(4.5, 0, 4.5))
	meals = [origin("chapel") + Vector3(13.5, 0, 13.0), origin("barn") + Vector3(22.0, 0, 12.0)]
