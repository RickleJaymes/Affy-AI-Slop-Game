## The dead who live here. Most of them stand together in small groups where there is something to find, because that is
## where people went. The others have places of their own: in a dark room, on their knees over somebody, on a round
## between the same few corners, or out in the open with their face to the wall. Where they
## are is decided once, when a sector is seen for the first time; they are there when people come near, and
## whoever is dead stays dead. But it never stays quiet: one at a time others walk in from somewhere out of
## sight, more often at night, every morning there are some more, and with the days there is room for a few more of them.
class_name Residents
extends RefCounted

const NEAR := 78.0                    ## metres at which they are put in their places
const FAR := 115.0                    ## and beyond which they aren't needed
const UNSEEN := 17.0
const TOGETHER := 0.6                 ## share of them that stands in groups
const GROUP := [3, 5]                 ## so many, at least and at most
const GROUPS_APART := 24.0
const LOOT_NEAR := 9.0                ## metres in which things to search count for a place
const INDOORS := 0.4                  ## share of the others behind doors
const APART := 9.0
const FROM_START := 24.0              ## nobody this close to where it all begins
const FROM_SHELTER := 9.0
const MORE := 4                       ## that many more in each part, once enough days have passed

var plans := {}                       ## sector -> Array of places still taken: {at, facing, habit, beat, kind}

var _spawner: WaveSpawner
var _manager: ZombieManager
var _up := {}                         # Zombie -> its place
var _refill := 0.0


func _init(spawner: WaveSpawner) -> void:
	_spawner = spawner
	_manager = spawner.manager
	_refill = spawner.config.refill_every


func _tree() -> SceneTree:
	return _manager.get_tree()


## How many belong to a sector at the most.
func most(sector: int) -> int:
	var all := _spawner.config.residents
	return roundi((all[sector] if sector < all.size() else 8) * _spawner.crowd()) + (2 if _spawner.clock and _spawner.clock.is_night else 0) + grown()


## Every other day there is one more in every part of town.
func grown() -> int:
	return clampi((_spawner.clock.day - 1) / 2, 0, MORE) if _spawner.clock else 0


## A night has passed: half of the empty places are taken again, wherever nobody is looking.
func morning() -> void:
	for s: int in plans:
		_take_places(s, ceili((most(s) - left(s)) * 0.5))


func _take_places(s: int, count: int) -> void:
	count = mini(count, most(s) - left(s))
	for place: Dictionary in (_plan(s) if count > 0 else []):
		if count > 0 and not Party.anybody_near(_tree(), place.at, 30.0) and (plans[s] as Array).all(func(o: Dictionary) -> bool: return o.at.distance_to(place.at) > (1.0 if place.get("group", false) else APART * 0.5)):
			plans[s].append(place)
			count -= 1


## How many of them are left there, put in their places or not.
func left(sector: int) -> int:
	return (plans.get(sector, []) as Array).size()


## Called every second or so. `unseen` false: the game has only just begun, nobody is looking yet.
func update(delta: float, unseen := true) -> void:
	for z: Zombie in _up.keys():
		if not z.is_alive() or z.generation != _up[z].generation:
			_gone(z)
		elif z.is_unaware() and not z.pinned and not Party.anybody_near(_tree(), z.global_position, FAR):
			_up.erase(z)
			z.release()
	for p in Party.standing(_tree()):
		for s in range(1, 10):
			if (s == Sectors.of(p.global_position) or plans.has(s)) and Sectors.is_open(_tree(), _middle(s)):
				_put_up(s, unseen)
	_refill -= delta
	if _refill <= 0.0:
		_refill = _spawner.config.refill_every * randf_range(0.7, 1.4) * (0.6 if _spawner.clock and _spawner.clock.is_night else 1.0)
		_walk_in()


func _put_up(sector: int, unseen: bool) -> void:
	if not plans.has(sector):
		plans[sector] = _plan(sector)
	for place: Dictionary in plans[sector]:
		if place.get("up", false) or _manager.alive_count >= _spawner.config.most_at_once or not Party.anybody_near(_tree(), place.at, NEAR):
			continue
		if unseen and not SpawnScout.hidden(_manager.player, place.at, UNSEEN):
			continue
		var z := _spawner.raise(ZombieData.by_number(place.kind), place.at)
		if z == null:
			return
		_live_there(z, place)


func _live_there(z: Zombie, place: Dictionary) -> void:
	place.up = true
	_up[z] = {"place": place, "generation": z.generation}
	if place.beat:
		z.beat.assign(place.beat)
		z.habit = &"idle"
		z.rotation.y = place.facing
		z.change_state(&"wander")
	else:
		z.settle(place.facing, place.habit)


## Dead: its place stays empty.
func _gone(z: Zombie) -> void:
	var place: Dictionary = _up[z].place
	_up.erase(z)
	for s: int in plans:
		(plans[s] as Array).erase(place)


## Somebody new shuffles in from the far side of the sector and heads for where it is missing.
func _walk_in() -> void:
	var who := Party.random(_tree())
	var s := Sectors.of(who.global_position)
	for other: int in plans:              # the same goes for where nobody is
		if other != s and randf() < 0.4:
			_take_places(other, 1)
	if not plans.has(s) or left(s) >= most(s):
		return
	var fresh := _plan(s)
	if fresh.is_empty():
		return
	var place: Dictionary = fresh.pick_random()
	var z := _spawner.raise(ZombieData.by_number(place.kind), SpawnScout.entries(who, 1)[0])
	if z == null:
		return
	plans[s].append(place)
	_live_there(z, place)
	z.post = place.at
	z.change_state(&"wander")


# ---------------------------------------------------------------- who stands where

static func _middle(sector: int) -> Vector3:
	for a: Array in SectorMap.AREAS:
		if a[0] == sector:
			return Vector3(clampf(a[1] + a[3] * 0.5, -195, 195), 0, clampf(a[2] + a[4] * 0.5, -195, 195))
	return Vector3.ZERO


## The way to the closest side of the wall. They all look there.
static func to_the_wall(at: Vector3) -> float:
	var out := Vector3(signf(at.x), 0, 0) if absf(at.x) > absf(at.z) else Vector3(0, 0, signf(at.z))
	return atan2(-out.x, -out.z) + randf_range(-0.12, 0.12)


func _plan(sector: int) -> Array:
	var out := []
	var wanted := most(sector)
	var taboo: Array[Vector3] = []
	for m: Node3D in _tree().get_nodes_in_group("shelter"):
		taboo.append(m.global_position)
	var start := _tree().get_first_node_in_group("story_street") as Node3D
	_gather(sector, roundi(wanted * TOGETHER), out, taboo, start)
	var marks := _marks("zombie_feast", sector)
	for m: Node3D in marks.slice(0, 2 if sector < 5 else 3):
		if out.size() < wanted and _is_apart(m.global_position, out, taboo, start):
			var side: Vector3 = -m.global_basis.x.normalized()
			var at := Ground.nearest(_manager.nav_map, m.global_position + side * 0.75)
			out.append(_place(sector, at, atan2(side.x, side.z), &"feed"))
	var inside := mini(out.size() + roundi((wanted - out.size()) * INDOORS), wanted)
	for m: Node3D in _marks("zombie_lurk", sector):
		if out.size() >= inside:
			break
		if _is_apart(m.global_position, out, taboo, start):
			out.append(_place(sector, m.global_position, to_the_wall(m.global_position), &"idle"))
	for attempt in 400:
		if out.size() >= wanted:
			break
		var at := _somewhere(sector)
		if at.y > 0.5 or Sectors.of(at) != sector or not _is_apart(at, out, taboo, start):
			continue
		var place := _place(sector, at, to_the_wall(at), &"idle")
		if out.size() % 3 == 0:
			place.beat = _round_from(at, sector)
		out.append(place)
	return out


## Groups around places with much to search, the richest first, but not the same ones every time.
func _gather(sector: int, count: int, out: Array, taboo: Array[Vector3], start: Node3D) -> void:
	var things: Array[Vector3] = []
	for c: Node3D in _tree().get_nodes_in_group("loot_container"):
		if c.global_position.y < 1.6 and Sectors.of(c.global_position) == sector:
			things.append(c.global_position)
	var order := []
	for t in things:
		var rich := things.reduce(func(n: int, o: Vector3) -> int: return n + int(o.distance_to(t) < LOOT_NEAR), 0) as int
		order.append([rich * randf_range(0.6, 1.4), t])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var middles: Array[Vector3] = []
	for o: Array in order:
		if count < GROUP[0]:
			return
		var at := Ground.nearest(_manager.nav_map, o[1])
		if middles.any(func(m: Vector3) -> bool: return m.distance_to(at) < GROUPS_APART) or not _is_apart(at, [], taboo, start) or at.y > 0.8:
			continue
		var size := mini(randi_range(GROUP[0], GROUP[1]), count)
		var turn := randf() * TAU
		var there := []
		for i in size * 3:
			if there.size() >= size:
				break
			var spot := Ground.nearest(_manager.nav_map, at + Vector3.FORWARD.rotated(Vector3.UP, turn + i * 2.4) * (0.8 + 0.35 * i))
			if absf(spot.y - at.y) < 0.5 and Sectors.of(spot) == sector and there.all(func(p: Dictionary) -> bool: return p.at.distance_to(spot) > 1.1):
				var place := _place(sector, spot, to_the_wall(spot) + randf_range(-0.5, 0.5), &"idle")
				place.group = true
				there.append(place)
		if there.size() < 2:
			continue
		middles.append(at)
		out.append_array(there)
		count -= there.size()


func _marks(group: String, sector: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(_tree().get_nodes_in_group(group).filter(func(m: Node3D) -> bool: return Sectors.of(m.global_position) == sector))
	out.shuffle()
	return out


func _place(sector: int, at: Vector3, facing: float, habit: StringName) -> Dictionary:
	var kind := _spawner.config.pick(sector, func(d: ZombieData) -> int:
		return (plans.get(sector, []) as Array).reduce(func(n: int, p: Dictionary) -> int: return n + int(p.kind == ZombieData.number_of(d)), 0))
	return {"at": at, "facing": facing, "habit": habit, "beat": [], "kind": ZombieData.number_of(kind)}


func _somewhere(sector: int) -> Vector3:
	for a: Array in SectorMap.AREAS:
		if a[0] == sector:
			return Ground.nearest(_manager.nav_map, Vector3(clampf(a[1] + randf() * a[3], -195, 195), 0.1, clampf(a[2] + randf() * a[4], -195, 195)))
	return Vector3.ZERO


static func _is_apart(at: Vector3, others: Array, taboo: Array[Vector3], start: Node3D) -> bool:
	if start and at.distance_to(start.global_position) < FROM_START:
		return false
	return others.all(func(o: Dictionary) -> bool: return at.distance_to(o.at) > APART) and taboo.all(func(t: Vector3) -> bool: return at.distance_to(t) > FROM_SHELTER)


func _round_from(at: Vector3, sector: int) -> Array:
	var turn := randf() * TAU
	var out := [at]
	for i in 3:
		var to := Ground.nearest(_manager.nav_map, at + Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 4.0) * randf_range(8.0, 15.0))
		if to.y < 0.6 and Sectors.of(to) == sector:
			out.append(to)
	return out


# ---------------------------------------------------------------- saving

func save_state() -> Dictionary:
	var out := {}
	for s: int in plans:
		out[s] = (plans[s] as Array).map(func(p: Dictionary) -> Dictionary:
			var copy := p.duplicate()
			copy.erase("up")
			return copy)
	return out


func load_state(s: Dictionary) -> void:
	_up.clear()
	plans = s.duplicate(true)
