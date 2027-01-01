## A maze as plain data, from a seed: host and guests make the same one. No nodes in here.
## Cells are C metres; every inner edge has an id. Layouts change by phase (the shift): each phase is a few swaps that never cut
## anything off. `tiles` is the same maze in 1 m squares, where the dead find their way.
class_name MazePlan

const C := 6.0
const SIZES := [17, 17, 17, 17, 18]
const SWAPS := [6, 7, 8, 8, 10]
const BY_HAND := [0, 1, 2]                 ## zones whose places are put there by hand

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
# What only hand-made zones have:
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
# The Freight:
var plates: Array[Rect2] = []    ## steel on the ground: it rings underfoot
var tunnels: Array[int] = []     ## cells filled by a stack of containers, open at both ends
var boxes: Array[Dictionary] = []      ## sealed ones: {at, yaw, cell, kind}
var steam := {}                  ## squares nobody sees through just now
# Main Street:
var shops: Array[Dictionary] = []      ## fronts with a shutter: {edge, cell, at, out, room, what: loot|dead|dolls}
var dolls: Array[Dictionary] = []      ## mannequins along the corridors: {at, yaw, cell}
var clerks: Array[Dictionary] = []     ## stands with somebody behind them: {at, yaw}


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
	if zone == 1:
		_rooms_freight()
		return
	if zone == 2:
		_rooms_main()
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


## The Freight: the switchyard with the crane straight ahead, dispatch and the cold store on one side, the tanks and an old camp on
## the other, the signal mast and the vault in the two far corners.
func _rooms_freight() -> void:
	var mirror := rng.randf() < 0.5
	_room("gate", Rect2i(7, 15, 3, 2), -1, "weigh")
	_room("puzzle", Rect2i(6, 7, 5, 5), 0, "yard")
	for w: Array in [["puzzle", 1, 1, 8, 9, 4, 4, 1, "tanks"], ["puzzle", 12, 13, 6, 7, 4, 4, 2, "cold"], ["lantern", 12, 13, 12, 13, 4, 3, -1, "office"], ["lantern", 13, 14, 1, 2, 3, 3, -1, "signal"],
			["lantern", 1, 2, 14, 15, 2, 2, -1, "camp"], ["vault", 1, 2, 1, 2, 3, 3, -1, "vault"], ["secret", 9, 10, 3, 3, 2, 2, -1, "bay"], ["secret", 6, 7, 0, 0, 2, 2, -1, "siding"]]:
		var x := rng.randi_range(w[1], w[2])
		if mirror:
			x = size - x - int(w[5])
		_room(w[0], Rect2i(x, rng.randi_range(w[3], w[4]), w[5], w[6]), w[7], w[8])
	gate = middle(cell(8, size - 1))
	var up := rng.randi_range(7, 9)
	extra["lift"] = edge(cell(up, 6), cell(up, 7))


## Main Street: a lane up to the square with the clock tower, the truck lot and the church on one side, the town hall and Bunny's bar
## on the other.
func _rooms_main() -> void:
	var mirror := rng.randf() < 0.5
	_room("gate", Rect2i(7, 15, 3, 2), -1, "front")
	_room("puzzle", Rect2i(6, 7, 5, 5), 0, "square")
	for w: Array in [["puzzle", 1, 1, 10, 11, 4, 4, 1, "truck"], ["puzzle", 12, 13, 3, 4, 4, 4, 2, "hall"], ["lantern", 12, 13, 10, 11, 4, 3, -1, "bar"], ["lantern", 1, 2, 5, 6, 3, 3, -1, "church"],
			["lantern", 13, 14, 15, 15, 2, 2, -1, "camp"], ["vault", 1, 3, 0, 1, 3, 3, -1, "vault"], ["secret", 8, 9, 3, 3, 2, 2, -1, "store"], ["secret", 6, 8, 0, 0, 2, 2, -1, "lost"]]:
		var x := rng.randi_range(w[1], w[2])
		if mirror:
			x = size - x - int(w[5])
		_room(w[0], Rect2i(x, rng.randi_range(w[3], w[4]), w[5], w[6]), w[7], w[8])
	gate = middle(cell(8, size - 1))
	var up := rng.randi_range(7, 9)
	extra["arcade"] = edge(cell(up, 6), cell(up, 7))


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
	elif zone in [1, 2]:                      # a lane straight ahead, and the crane or the tower at the end of it
		for y in [15, 14, 13, 12]:
			open[edge(cell(8, y), cell(8, y - 1))] = 1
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
	if zone == 1:
		_containers()
	elif zone == 2:
		_storefronts()


## Which corridors run through a stack of containers, and which dead ends have a sealed one standing in them. The walls around
## those never move.
func _containers() -> void:
	var by_extra := {}
	for e: int in extra.values() + [vault_edge]:
		by_extra[ends(e).x] = true
		by_extra[ends(e).y] = true
	var straight: Array[int] = []
	var blind: Array[int] = []
	for c in size * size:
		if node[c] >= 10000 or by_extra.has(c) or xy(c).x == 8 and xy(c).y > 11:
			continue
		var ways: Array[int] = []
		for n in neighbours(c):
			if open[edge(c, n)]:
				ways.append(n)
		if ways.size() == 1:
			blind.append(c)
		elif ways.size() == 2 and absi(ways[0] - c) == absi(ways[1] - c):
			straight.append(c)
	_shuffle(straight)
	_shuffle(blind)
	for c in straight:
		if tunnels.size() < 5 and not tunnels.any(func(o: int) -> bool: return Vector2(xy(o) - xy(c)).length() < 3.0):
			tunnels.append(c)
	var kinds := ["knock", "loot", "quiet", "page", "scratch", "loot"]
	for i in mini(kinds.size(), maxi(blind.size() - 5, 3)):
		if i >= blind.size():
			break
		var c := blind[i]
		for n in neighbours(c):
			if open[edge(c, n)]:
				var out := (middle(n) - middle(c)).normalized()
				boxes.append({"at": middle(c) - out * 1.3, "yaw": atan2(-out.x, -out.z), "cell": c, "kind": kinds[i]})
	for c: int in tunnels + boxes.map(func(b: Dictionary) -> int: return b.cell):
		for n in neighbours(c):
			if open[edge(c, n)] == 0 or c in tunnels:
				fixed[edge(c, n)] = 1


## Shops with a shutter stand in front of walls that never move: all round the square, a few by the truck, some along the corridors.
func _storefronts() -> void:
	var by_extra := {}
	for e: int in extra.values() + [vault_edge]:
		by_extra[ends(e).x] = true
		by_extra[ends(e).y] = true
	var halls: Array[int] = []
	for c in size * size:
		var ways := 0
		var shut: Array[int] = []
		for n in neighbours(c):
			if open[edge(c, n)]:
				ways += 1
			elif not by_extra.has(c):
				shut.append(edge(c, n))
		if shut.is_empty() or ways < 2:
			continue
		if room_of(c) >= 0:
			var r := rooms[room_of(c)]
			var spot: Vector2i = xy(c) - r.rect.position
			if r.place == "square" and spot != Vector2i.ZERO or r.place == "truck" and (spot.x + spot.y) % 2 == 1:
				_storefront(shut[rng.randi() % shut.size()], c, true)
		elif ways == 2 and not (xy(c).x == 8 and xy(c).y > 11):
			halls.append(c)
	_shuffle(halls)
	var made := 0
	for c in halls:
		if made >= 10 or shops.any(func(s: Dictionary) -> bool: return not s.room and Vector2(xy(s.cell) - xy(c)).length() < 2.5):
			continue
		for n in neighbours(c):
			if open[edge(c, n)] == 0:
				_storefront(edge(c, n), c, false)
				made += 1
				break
	# What is behind them.
	var order := range(shops.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: int = order[i]
		order[i] = order[j]
		order[j] = keep
	var dead := 0
	var loot_ := 0
	for i: int in order:
		if room_of(shops[i].cell) == room_of(cell(8, 9)) and dead < 4:
			shops[i].what = "dead"
			dead += 1
		elif loot_ < 6:
			shops[i].what = "loot"
			loot_ += 1


func _storefront(e: int, c: int, in_room: bool) -> void:
	var out := (middle(c) - edge_at(e)).normalized()
	fixed[e] = 1
	shops.append({"edge": e, "cell": c, "at": edge_at(e), "out": out, "room": in_room, "what": "dolls"})
	for k in 4:                                # nothing else goes in the two corners it takes
		var d := Vector3(1 if k & 1 else -1, 0, 1 if k & 2 else -1)
		if d.dot(out) < 0.0:
			_corners[c] = int(_corners.get(c, 0)) | (1 << k)


func _shuffle(a: Array[int]) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep := a[i]
		a[i] = a[j]
		a[j] = keep


## Steel on the ground, `wide` metres around `at`.
func plate(at: Vector3, wide: Vector2) -> void:
	plates.append(Rect2(Vector2(at.x, at.z) - wide * 0.5, wide))


func on_steel(p: Vector3) -> bool:
	for r in plates:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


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
	for s in shops:
		for i in 4:
			var t := tile((s.at as Vector3) + (s.out as Vector3) * 1.5 + Vector3(s.out.z, 0, s.out.x) * (i - 1.5))
			tiles.set_point_solid(t)
			blocked[t] = true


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
	if corn.is_empty() and steam.is_empty():
		return true
	var d := b - a
	var steps := int(Vector2(d.x, d.z).length() / 0.5) + 1
	var thick := 0
	for i in steps:
		var t := tile(a + d * i / steps)
		thick += int(corn.has(t)) + 3 * int(steam.has(t))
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
	if zone in BY_HAND:
		_fill_by_hand([ROWS, FREIGHT, MAIN][zone])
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


# --- Zones made by hand ----------------------------------------------------------------------------------------------------------------
# Places are named as in `rooms`, distances are metres from their north-west corner.
# parts: [place, which of Looks.parts, how much smaller it counts]. notes: "puzzle/clue" -> [place, x, z, yaw]. pages: [place, x, z, yaw, set]

const ROWS := {
	"parts": [["field", 0, 4.0], ["house", 1, 1.0], ["barn", 2, 1.0], ["mill", 3, 1.0], ["vault", 4, 1.0], ["chapel", 4, 1.0], ["camp", 2, 0.0], ["silo", 1, 0.0], ["night", 3, 0.0]],
	"notes": {"0/0": ["mill", 5.0, 18.5, 0.6], "1/0": ["house", 9.0, 9.4, PI], "2/0": ["house", 14.6, 4.7, 0.0]},
	"pages": [["field", 6.0, 27.2, 0.0, "pickards-0"], ["house", 9.3, 4.75, 0.0, "pickards-1"], ["barn", 5.2, 16.2, 1.6, "pickards-2"], ["mill", 18.6, 6.0, 3.6, "pickards-3"], ["silo", 9.6, 2.4, 0.8, "pickards-4"], ["night", 6.0, 2.2, 0.0, "us"], ["camp", 2.4, 9.4, -2.3, "us"]],
	"stray": "us", "lies": 3,
	"loot": [["field", 3.0, 27.0, "chest"], ["barn", 8.4, 5.9, "chest"], ["silo", 3.0, 9.0, "chest"], ["silo", 9.2, 9.2, "chest"], ["silo", 9.4, 5.6, "ammo"], ["night", 9.4, 9.2, "chest"], ["night", 2.6, 9.0, "bandage"], ["house", 16.4, 8.2, "bandage"],
			["house", 8.6, 7.4, "bottle"], ["camp", 9.4, 2.6, "chest"], ["chapel", 15.0, 3.0, "scrap"], ["chapel", 3.0, 15.0, "ammo"]],
	# The sleeping ones: one behind a fence by the gate, one in the lane into the corn, the rest out in the rows and by the mill.
	"beds": [["field", 19.4, 26.0, 0], ["field", 5.5, 14.5, 1], ["field", 24.5, 13.5, 1], ["field", 10.5, 25.5, 1], ["field", 20.5, 4.5, 1], ["mill", 4.5, 4.5, 0]],
	"meals": [["chapel", 13.5, 13.0], ["barn", 22.0, 12.0]],
}
const FREIGHT := {
	"parts": [["yard", 0, 3.0], ["weigh", 0, 0.0], ["office", 1, 1.0], ["cold", 2, 1.0], ["tanks", 3, 1.0], ["signal", 4, 1.0], ["vault", 4, 1.0], ["camp", 3, 0.0], ["bay", 0, 0.0], ["siding", 4, 0.0]],
	"notes": {"0/0": ["office", 9.0, 9.4, PI], "1/1": ["signal", 14.6, 4.4, 0.4], "2/0": ["office", 14.6, 4.9, 0.0]},
	"pages": [["yard", 27.2, 12.2, -0.8, "shift-0"], ["office", 10.4, 4.9, 0.0, "shift-1"], ["cold", 5.2, 16.4, 1.6, "shift-2"], ["tanks", 20.2, 19.6, 2.2, "shift-3"], ["bay", 9.6, 2.4, 0.8, "shift-4"], ["siding", 6.0, 2.2, 0.0, "tries"], ["camp", 2.6, 9.6, -2.3, "tries"]],
	"stray": "tries", "lies": 0,
	"loot": [["yard", 3.2, 20.6, "chest"], ["yard", 26.6, 20.8, "ammo"], ["cold", 5.0, 6.2, "chest"], ["cold", 18.6, 16.6, "bandage"], ["bay", 3.0, 9.0, "chest"], ["bay", 9.2, 9.2, "chest"], ["bay", 9.4, 5.6, "ammo"], ["siding", 9.4, 9.2, "chest"], ["siding", 2.6, 9.2, "bandage"],
			["office", 16.4, 8.2, "bandage"], ["office", 8.6, 7.4, "bottle"], ["camp", 9.6, 2.6, "chest"], ["signal", 15.0, 14.6, "scrap"], ["signal", 14.8, 9.0, "ammo"], ["tanks", 3.0, 21.0, "chest"]],
	# One in a cage by the gate, wide awake; the others lie in the cold and on the loading dock until the power goes.
	"beds": [["weigh", 4.5, 4.5, 0], ["cold", 6.4, 8.8, 0], ["cold", 17.6, 9.4, 0], ["cold", 6.8, 14.6, 0], ["yard", 22.5, 26.6, 0], ["tanks", 20.4, 9.6, 0], ["yard", 9.6, 4.2, 0]],
	"meals": [["signal", 13.5, 12.4], ["cold", 22.2, 12.0]],
}

const MAIN := {
	"parts": [["square", 0, 3.0], ["front", 0, 0.0], ["bar", 1, 1.0], ["camp", 1, 0.0], ["hall", 2, 1.0], ["truck", 3, 1.0], ["church", 4, 1.0], ["vault", 4, 1.0], ["store", 2, 0.0], ["lost", 4, 0.0]],
	"notes": {"0/0": ["bar", 9.0, 9.4, PI], "1/1": ["church", 14.6, 4.4, 0.4], "2/0": ["bar", 14.6, 4.9, 0.0]},
	"pages": [["square", 24.4, 11.4, -0.8, "mayor-0"], ["bar", 10.4, 4.9, 0.0, "mayor-1"], ["hall", 5.2, 16.4, 1.6, "mayor-2"], ["truck", 20.2, 19.6, 2.2, "mayor-3"], ["store", 9.6, 2.4, 0.8, "mayor-4"], ["lost", 6.0, 2.4, 0.0, "again"], ["camp", 2.6, 9.6, -2.3, "again"]],
	"stray": "again", "lies": 0,
	"loot": [["square", 4.0, 20.6, "chest"], ["hall", 18.6, 16.6, "bandage"], ["hall", 5.0, 6.4, "chest"], ["store", 3.0, 9.0, "chest"], ["store", 9.2, 9.2, "chest"], ["store", 9.4, 5.6, "ammo"], ["lost", 9.4, 9.2, "chest"], ["lost", 2.6, 9.2, "bandage"],
			["bar", 16.4, 8.2, "bandage"], ["bar", 8.6, 7.4, "bottle"], ["camp", 9.6, 2.6, "chest"], ["church", 15.0, 14.6, "scrap"], ["church", 14.8, 9.0, "ammo"], ["truck", 3.4, 20.6, "chest"]],
	# A Pretender in a shop window by the gate; the others lie about until the minute before six.
	"beds": [["front", 3.6, 4.6, 0], ["hall", 6.4, 8.8, 0], ["hall", 17.6, 9.4, 0], ["square", 20.4, 25.4, 0], ["truck", 20.4, 12.6, 0], ["church", 13.8, 14.4, 0]],
	"meals": [["church", 13.5, 11.8], ["hall", 22.2, 12.0]],
	"clerks": [["front", 14.6, 3.9, 2.2], ["square", 24.2, 18.6, 1.57], ["truck", 19.2, 6.4, 2.4]],
}


func _fill_by_hand(made: Dictionary) -> void:
	var halls: Array[int] = []
	for c in size * size:
		if node[c] < 10000:
			halls.append(c)
	for e: int in extra.values():               # nothing lies where a wall comes down or a harvester comes through
		halls.erase(ends(e).x)
		halls.erase(ends(e).y)
	for c in tunnels:
		halls.erase(c)
	for b in boxes:
		halls.erase(b.cell)
	# Which part of the zone a corridor belongs to: whatever place is closest.
	parts.resize(size * size)
	for c in size * size:
		var best := 1e9
		for m: Array in made.parts:
			var rect: Rect2i = place(m[0]).rect
			var d := (Vector2(xy(c)) + Vector2.ONE * 0.5 - (Vector2(rect.position) + Vector2(rect.size) * 0.5)).length() - rect.size.x * 0.5
			if d < best:
				best = d
				parts[c] = m[1]
	# Half of the clues are where they belong, the other half where paths end.
	var ends_left := dead_ends.filter(func(c: int) -> bool: return c in halls)
	var used: Array[int] = []
	for i in riddles.size():
		for k in riddles[i].notes.size():
			var n: Dictionary = riddles[i].notes[k]
			var key := "%d/%d" % [i, k]
			var spot := {}
			if made.notes.has(key):
				var h: Array = made.notes[key]
				spot = {"at": origin(h[0]) + Vector3(h[1], 0, h[2]), "yaw": h[3]}
			else:
				var c := _spread(ends_left if not ends_left.is_empty() else halls, used)
				ends_left.erase(c)
				used.append(c)
				spot = corner(c, 1.5)
			notes.append({"at": spot.at, "yaw": spot.yaw, "title": n.title, "text": n.text, "puzzle": i, "cell": cell_at(spot.at)})
	for p: Array in made.pages:
		pages.append({"at": origin(p[0]) + Vector3(p[1], 0, p[2]), "yaw": p[3], "set": p[4]})
	var spread := func() -> Dictionary:
		var c := _spread(ends_left if not ends_left.is_empty() else halls, used)
		ends_left.erase(c)
		used.append(c)
		return corner(c, 1.6)
	var one: Dictionary = spread.call()
	pages.append({"at": one.at, "yaw": one.yaw, "set": made.stray})
	fall = spread.call()
	for i in int(made.lies):
		var l: Dictionary = spread.call()
		if not l.is_empty():
			lies.append(l)
	for p: Array in made.loot:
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
	for b: Array in made.beds:
		beds.append(origin(b[0]) + Vector3(b[1] + rng.randf_range(-1, 1) * b[3], 0, b[2] + rng.randf_range(-1, 1) * b[3]))
	for c: Array in made.get("clerks", []):
		clerks.append({"at": origin(c[0]) + Vector3(c[1], 0, c[2]), "yaw": c[3]})
	if zone == 2:
		_dolls(halls)
		for i in shops.size():                     # locked up until the shutters go
			if shops[i].what == "loot":
				loot.append({"at": shops[i].at + shops[i].out * 1.45 + Vector3(shops[i].out.z, 0, shops[i].out.x) * 0.5, "yaw": atan2(-shops[i].out.x, -shops[i].out.z), "kind": ["chest", "bandage", "scrap", "chest", "ammo", "bandage"][loot.size() % 6], "shop": i})
	for m: Array in made.meals:
		meals.append(origin(m[0]) + Vector3(m[1], 0, m[2]))
	if zone == 1:
		_steel(halls)


## Mannequins stand about in the corridors, in twos and threes. Most of them are.
func _dolls(halls: Array[int]) -> void:
	var from := halls.filter(func(c: int) -> bool: return c not in dead_ends)
	var used: Array[int] = []
	for i in 9:
		var c := _spread(from, used)
		if c in used:
			continue
		used.append(c)
		for k in 1 + i % 3:
			var spot := corner(c, 1.75)
			if not spot.is_empty():
				dolls.append({"at": spot.at, "yaw": spot.yaw + rng.randf_range(-0.5, 0.5), "cell": c})


## Where the ground is steel. In a corridor there's always a way round it, along the wall; through a container there is none.
func _steel(halls: Array[int]) -> void:
	plate(origin("weigh") + Vector3(10.5, 0, 4.5), Vector2(7, 3))              # right in the way, and somebody in a cage who hears it
	plate(origin("yard") + Vector3(15, 0, 20), Vector2(10, 3))
	plate(origin("tanks") + Vector3(12, 0, 15), Vector2(10, 3))
	plate(origin("signal") + Vector3(9, 0, 12.5), Vector2(6, 3))
	for c in tunnels:
		var along_x := open[edge(c, c + 1)] == 1
		plate(middle(c), Vector2(6, 3) if along_x else Vector2(3, 6))
	for c in halls:
		if c not in dead_ends and rng.randf() < 0.2:
			plate(middle(c), Vector2(2.8, 2.8))
	var a := ends(extra.bay)                    # the scale
	plate(middle(a.x if room_of(a.x) < 0 else a.y), Vector2(4, 4))
