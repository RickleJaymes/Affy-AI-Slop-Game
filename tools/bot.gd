## Somebody who plays: finds the clues, solves the puzzles, fights or walks around the dead, takes the hour, gets out.
class_name Bot
extends Node

var w: World
var p: Player
var log_every := 0.0
var goal_text := ""
var way := PackedVector2Array()
var _to := Vector3.ZERO
var _again := 0.0
var _stuck := 0.0
var _last := Vector3.ZERO
var stats := {"deaths": 0, "stuck": 0, "hits": 0, "frames": 0, "camera in a wall": 0, "camera nearest": 9.0}
var tough := false                   ## can't die: for tests where the point isn't who wins


func _ready() -> void:
	process_physics_priority = -10


func attach(world: World) -> void:
	w = world
	p = world.player
	p.bot = true
	p.hurt_by.connect(func(_f: Vector3) -> void: stats.hits += 1)


func _physics_process(delta: float) -> void:
	if w == null or not is_instance_valid(w) or p == null or not is_instance_valid(p):
		return
	p.bot_move = Vector3.ZERO
	p.bot_sprint = false
	if tough:
		p.hp = p.hp_most
	if p.state != Player.UP:
		return
	if w.hud.panel_kind == "note":
		w.hud.close()
	if _to == Vector3.ZERO:
		return
	if _defend(delta):
		return
	_again -= delta
	var here := Vector2(p.position.x, p.position.z)
	if _again <= 0.0 or way.is_empty():
		_again = 1.0
		way = w.plan.walk(p.position, _to, true) if w.plan else PackedVector2Array([Vector2(_to.x, _to.z)])
		if way.size() > 1:
			way.remove_at(0)
	while way.size() > 1 and here.distance_to(way[0]) < 0.45:
		way.remove_at(0)
	if way.is_empty():
		return
	var d := way[0] - here
	if d.length() > 0.12:
		p.bot_move = Vector3(d.x, 0, d.y).normalized()
		if _stuck > 1.0 and w.horde:                   # somebody stands there: round them
			for o: Dead in w.horde.all.values():
				if o.is_up() and o.position.distance_to(p.position) < 1.3:
					p.bot_move = p.bot_move.rotated(Vector3.UP, 1.2 if int(_stuck) % 2 else -1.2)
					break
		p.cam.yaw = lerp_angle(p.cam.yaw, atan2(-d.x, -d.y), 1.0 - exp(-8.0 * delta))
	p.bot_sprint = w.st.hour and p.stamina > 30.0 and w.horde.all.values().any(func(x: Dead) -> bool: return x.state == Dead.CHASE)
	_stuck = _stuck + delta if p.position.distance_to(_last) < 0.3 else 0.0
	if _stuck == 0.0:
		_last = p.position
	if _stuck > 6.0:
		stats.stuck += 1
		print("  stuck at ", p.position, " cell ", w.plan.cell_at(p.position) if w.plan else -1, " going for ", goal_text, " ", _to, " next ", way[0], " against ", _against(), "" if w.plan == null else " standing on a blocked square" if w.plan.tiles.is_point_solid(w.plan.tile(p.position)) else "")
		_stuck = 0.0
		p.position = w.safe_spot(p.position)


## The camera must never be in a wall, wherever one runs.
func _process(_d: float) -> void:
	if p == null or not is_instance_valid(p) or not p.is_inside_tree() or p.cam == null:
		return
	stats.frames += 1
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.1                 # further than the picture's near edge
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, p.cam.global_position)
	q.collision_mask = Build.WALLS
	stats["camera in a wall"] += int(not p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty())
	stats["camera nearest"] = minf(stats["camera nearest"], p.cam.global_position.distance_to(p.global_position + Vector3(0, 1.5, 0)))


## What is in the way.
func _against() -> String:
	var out := []
	for i in p.get_slide_collision_count():
		var c := p.get_slide_collision(i)
		var n := c.get_collider() as Node3D
		if n and c.get_normal().y < 0.7:
			out.append("%s in %s at %s, normal %s" % [n.name, n.get_parent().name, n.global_position.snapped(Vector3.ONE * 0.1), c.get_normal().snapped(Vector3.ONE * 0.1)])
	for d: Dead in w.horde.all.values() if w.horde else []:
		if d.is_up() and d.position.distance_to(p.position) < 1.3:
			out.append("dead of kind %d in state %d, %.2f m away" % [d.kind, d.state, d.position.distance_to(p.position)])
	return "nothing" if out.is_empty() else "; ".join(out)


func _defend(delta: float) -> bool:
	if w.horde == null:
		return false
	var near: Dead
	var best := 3.4
	for d: Dead in w.horde.all.values():
		var l := d.position.distance_to(p.position)
		if d.is_up() and (d.state in [Dead.CHASE, Dead.WINDUP, Dead.RECOVER, Dead.STAGGER, Dead.GRAB, Dead.GRIP, Dead.CHARGE] or d.state == Dead.STILL and l < 1.8) and l < best and w.plan.clear(p.position, d.position, true) and d.get_meta("bored", 0.0) < 12.0:
			best = l
			near = d
	if p.held_by > 0:                                  # the player tears loose by itself as long as `bot` is set
		if p.id == &"rick" and p.wait <= 0.0:
			p.use_ability()
		return true
	var low := w.horde.on_floor(p.position, p.flat_way())
	if low and p._swing < 0.0 and (near == null or best > 2.4 or near.state == Dead.STAGGER):
		p.finish(low)
		return true
	if near == null:
		for d: Dead in w.horde.all.values():            # one lies there still: over to it, before it gets up
			if d.state == Dead.FLOOR and d.position.distance_to(p.position) < 3.0 and w.plan.clear(p.position, d.position):
				var over := d.position - p.position
				p.cam.yaw = lerp_angle(p.cam.yaw, atan2(-over.x, -over.z), 1.0 - exp(-14.0 * delta))
				p.bot_move = over.normalized() * Vector3(1, 0, 1)
				return true
		if p.hp < p.hp_most * 0.6 and p.items.bandage > 0 and p._heal < 0.0:
			p.heal()
		return p._heal >= 0.0
	near.set_meta("bored", near.get_meta("bored", 0.0) + delta)
	var to := near.position - p.position
	p.cam.yaw = lerp_angle(p.cam.yaw, atan2(-to.x, -to.z), 1.0 - exp(-14.0 * delta))
	if near.kind == 4:                                 # nobody fights him
		return false
	# The way somebody plays who has understood it: a lunge is shoved or rolled away from, and what reels gets the heavy blow.
	if near.state == Dead.CHARGE:
		if near.since > Dead.ROAR and best < 3.2 and randf() < 0.25:
			p.bot_move = to.normalized().cross(Vector3.UP)
			p.dodge()
	elif (near.state == Dead.WINDUP and near.since > near.windup() * 0.3 or near.state == Dead.GRAB and near.since > 0.3) and best < 2.6:
		if randf() < 0.12:                             # reacts late now and then, like people
			if best < 2.0 and p.stamina > 18.0 and near.kind != 4:
				p.shove()
			elif p.stamina > 24.0:
				p.dodge()
	elif best < 2.3 and p._swing < 0.0:
		if p.stamina > 35.0:
			if near.kind == 2 and near.state != Dead.STAGGER:
				if p._push <= 0.0 and best < 2.0:       # arms up: shove it open first
					p.shove()
				else:
					p.strike(true)
			elif near.state == Dead.STAGGER and near.hold - near.since > 0.6:
				p.strike(true)
			elif near.grit < 2 or w.horde._clock - near.last_hit > 1.7:
				p.strike(false)
			elif p.stamina > 45.0:                      # two light ones, then something heavy before it swings back
				p.strike(true)
			else:
				p.bot_move = -to.normalized() * Vector3(1, 0, 1)
	if p.stamina < 30.0 or best < 1.2:
		p.bot_move = -to.normalized() * Vector3(1, 0, 1)
	return true


## Walks there; true when it has arrived.
func go(at: Vector3, near: float, what: String, most := 150.0) -> bool:
	goal_text = what
	_to = at
	way.clear()
	var left := most
	while left > 0.0 and is_inside_tree():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
		if not is_instance_valid(w) or w.over or p.busy and w.hud.panel_kind == "results":
			return false
		if p.state == Player.UP and Vector2(p.position.x - at.x, p.position.z - at.z).length() < near:
			_to = Vector3.ZERO
			return true
		if p.state == Player.DEAD:
			stats.deaths += 1
			print("  %s died going for %s at %d s (%d hits so far)" % [p.position.snapped(Vector3.ONE), what, w.st.clock, stats.hits])
			while p.state != Player.UP and is_inside_tree():
				await get_tree().physics_frame
			way.clear()
			left = most
	print("  gave up on ", what, " ", at, " from ", p.position, " busy ", p.busy, " state ", p.state, " way ", way.size())
	for d: Dead in w.horde.all.values():
		if d.position.distance_to(p.position) < 4.0:
			print("    near: kind ", d.kind, " state ", d.state, " at ", d.position, " since ", d.since)
	_to = Vector3.ZERO
	return false


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout


## Everything a zone asks for. `share`: 0 all, 1 or 2 when two of them split the work.
func play(share := 0) -> bool:
	for i in 3:
		if share > 0 and i % 2 != share - 1:
			continue
		for k in w.plan.notes.size():
			if not _on():
				return over_ok
			if w.plan.notes[k].puzzle == i and not w.st.read.has(k):
				if await go(w.maze.note_things[k].global_position, 1.9, "note %d" % k):
					p.use(w.maze.note_things[k])
					await wait(1.0)
		if not await _solve(i):
			return over_ok and not _on()
	while _on() and w.st.solved.count(true) < 3:
		await wait(1.0)
	if not _on():
		return over_ok
	if not w.st.vault:
		if await go(w.maze.vault_thing.global_position, 2.6, "vault"):
			p.use(w.maze.vault_thing)
			await wait(4.0)
	if not _on():
		return over_ok
	for i in 4:
		if _on() and not w.st.hour and await go(w.maze.hour_thing.global_position, 2.0, "hour"):
			p.use(w.maze.hour_thing)
			await wait(0.5)
	for i in 30:
		if await go(w.plan.gate, 3.0, "gate"):
			await wait(1.0)
			p.use(w.maze.gate_thing)
			await wait(2.0)
		if not _on():
			return true
	return false


## Still in the zone? When it's over because somebody else took the last step, that is fine as well.
func _on() -> bool:
	return is_instance_valid(w) and not w.over
var over_ok := true


func _solve(i: int) -> bool:
	for tries in 60:
		if not _on():
			return false
		if w.st.solved[i]:
			return true
		var steps := Riddles.solution(w.plan.riddles[i], w.st.riddles[i])
		if steps.is_empty() and w.st.riddles[i].get("done", false):       # a friend was quicker
			await get_tree().create_timer(0.5).timeout
			continue
		if steps.is_empty():
			print("  no solution known for ", w.plan.riddles[i].title, " ", w.st.riddles[i])
			return false
		for part in steps:
			var t: Thing = w.maze.puzzles[i].parts[part]
			if not await go(t.global_position, minf(t.reach, 2.0), "%s part %d" % [w.plan.riddles[i].title, part], 200.0):
				return false
			if not _on() or w.st.solved[i]:
				break
			p.use(t)
			await wait(0.35)
	if not _on():
		return false
	print("  can't solve ", w.plan.riddles[i].title, " ", w.st.riddles[i])
	return w.st.solved[i]
