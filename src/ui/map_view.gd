## The map: only what somebody has walked, and what they know. On top what to do now, below what the signs mean. As soon as there is
## somewhere to go, that place is marked in green, with the way there.
class_name MapView
extends Control

const HEAD := 62.0
const FOOT := 40.0
const NAMES := {"field": "FIELD", "house": "FARMHOUSE (SAFE)", "mill": "MILL", "barn": "BARN", "chapel": "CHAPEL", "camp": "OLD CAMP", "silo": "SILO", "night": "HIDDEN ROOM", "yard": "CRANE YARD", "tanks": "TANKS", "cold": "COLD STORE", "office": "OFFICE (SAFE)",
	"signal": "SIGNAL", "bay": "BAY 9", "siding": "HIDDEN TRACK",
	"front": "", "square": "CLOCK TOWER", "truck": "TACO TRUCK", "hall": "TOWN HALL", "bar": "BUNNY'S BAR (SAFE)", "church": "CHURCH", "store": "MEMBERS' STORE", "lost": "HIDDEN SHOP"}

var world: World
var _t := 0.0
var _again := 0.0
var _route: Array[int] = []
var _taken: Array[Rect2] = []         ## where a word stands already
var _tag := StyleBoxFlat.new()


func _ready() -> void:
	_tag.set_corner_radius_all(4)


func _process(delta: float) -> void:
	_t += delta
	_again -= delta
	if visible and world.plan:
		if _again <= 0.0:
			_again = 0.5
			_find_route()
		queue_redraw()


func _find_route() -> void:
	_route.clear()
	var o := world.objective()
	if o.has("at"):
		_route = world.plan.path(world.plan.cell_at(world.player.position), world.plan.cell_at(o.at))


func _draw() -> void:
	var plan := world.plan
	if plan == null:
		return
	_taken.clear()
	var s := minf(size.x, size.y - HEAD - FOOT) / plan.size
	var off := Vector2((size.x - s * plan.size) * 0.5, HEAD)
	_tag.bg_color = Color(Ui.INK, 0.93)
	draw_style_box(_tag, Rect2(off + Vector2(-12, -HEAD), Vector2(s * plan.size + 24, s * plan.size + HEAD + FOOT)))
	var o := world.objective()
	var goes: bool = o.has("at")
	draw_string(Ui.font("bold"), off + Vector2(2, -37), Looks.ALL[world.zone].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Ui.DIM)
	draw_string(Ui.font("bold"), off + Vector2(2, -12), o.text, HORIZONTAL_ALIGNMENT_LEFT, s * plan.size, 21, Ui.GREEN if goes else Ui.AMBER)
	var cells: Dictionary = world.st.cells
	var tower := Game.yard("tower")
	for c: int in cells:
		var p := plan.xy(c)
		var room := plan.room_of(c)
		var tone := Color(0.56, 0.53, 0.47)
		if room >= 0:
			tone = {"gate": Color(0.36, 0.5, 0.33), "vault": Color(0.72, 0.52, 0.2), "puzzle": Color(0.36, 0.5, 0.68), "lantern": Color(0.66, 0.58, 0.4), "secret": Color(0.5, 0.4, 0.62)}[plan.rooms[room].kind]
			if plan.rooms[room].kind == "puzzle" and world.st.solved[plan.rooms[room].puzzle]:
				tone = Color(0.32, 0.42, 0.32)
		draw_rect(Rect2(off + Vector2(p) * s, Vector2(s, s)), tone)
	var wide := maxf(s * 0.13, 2.0)
	var nose := Game.has_trait("nose")
	for c: int in cells:
		var p := plan.xy(c)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var q := p + d
			var shut := true
			var warn := false
			if plan.inside(q):
				var e := plan.edge(c, plan.cell(q.x, q.y))
				shut = not plan.open[e]
				warn = nose and world.next_walls.has(e)
			if not shut and not warn:
				continue
			var a := off + Vector2(p) * s
			var from := a + Vector2(maxf(d.x, 0), maxf(d.y, 0)) * s
			var to := from + (Vector2(0, s) if d.x != 0 else Vector2(s, 0))
			draw_line(from, to, Ui.AMBER if warn else Color(0.1, 0.09, 0.09), wide)
	if goes:
		_way(o, s, off)
	# Signs first, words after, so no word lies under a sign.
	for i in world.maze.lanterns.size():
		var l: Dictionary = world.maze.lanterns[i]
		if tower > 0 or cells.has(plan.cell_at(l.at)):
			_checkpoint(_at(l.at, s, off), world.st.lanterns.has(i))
	for i in plan.notes.size():                          # clues seen but not read
		if cells.has(plan.cell_at(plan.notes[i].at)) and not world.st.read.has(i) and not world.st.solved[plan.notes[i].puzzle]:
			_clue(_at(plan.notes[i].at, s, off))
	for id: int in world.st.bags:
		_scrap(_at(world.st.bags[id][0], s, off))
	for r in plan.rooms:
		var m := _at(plan.room_middle(r), s, off)
		var seen: bool = cells.has(plan.cell_at(plan.room_middle(r))) or tower > 0 and r.kind in ["puzzle", "lantern"] or tower > 1 and r.kind == "vault" or r.kind == "gate"
		if not seen or goes and (r.kind == "gate" and o.name == "GATE" or r.kind == "vault" and o.name != "GATE"):
			continue
		var name: String = NAMES.get(r.get("place", ""), "")
		match r.kind:
			"gate":
				_word(m, "GATE", 15, Ui.BONE)
			"vault":
				_word(m, "VAULT", 15, Ui.BONE)
			"puzzle":
				var done: bool = world.st.solved[r.puzzle]
				_word(m, "DONE" if done else "PUZZLE %d" % (r.puzzle + 1), 16, Ui.GREEN if done else Ui.BONE)
			_:
				if name != "":
					_word(m + Vector2(0, -s * 0.85), name, 13, Ui.BONE)
	for id: int in world.friends:
		var f: Friend = world.friends[id]
		if f.heard:
			draw_circle(_at(f.position, s, off), 8.0, Color.BLACK)
			draw_circle(_at(f.position, s, off), 6.0, Net.color_of(id))
	_me(_at(world.player.position, s, off), -world.player.cam.yaw, 1.0)
	if goes:
		_goal(o, s, off)
	# What the signs mean.
	var x := off.x + 12.0
	var y := off.y + s * plan.size + FOOT * 0.5 + 1.0
	for one: Array in [["You", func(v: Vector2) -> void: _me(v, 0.0, 0.85)], ["Clue", _clue], ["Checkpoint", _checkpoint.bind(true)], ["Your scrap", _scrap]]:
		(one[1] as Callable).call(Vector2(x, y))
		x += 15.0
		draw_string(Ui.font("text"), Vector2(x, y + 6), one[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Ui.BONE)
		x += Ui.font("text").get_string_size(one[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 32.0


## The way there, as the walls stand now.
func _way(o: Dictionary, s: float, off: Vector2) -> void:
	if _route.size() < 2:
		return
	var line := PackedVector2Array([_at(world.player.position, s, off)])
	for i in range(1, _route.size() - 1):
		line.append(_at(world.plan.middle(_route[i]), s, off))
	line.append(_at(o.at, s, off))
	draw_polyline(line, Color(0.05, 0.07, 0.04, 0.85), 8.0, true)
	draw_polyline(line, Ui.GREEN, 4.0, true)


func _goal(o: Dictionary, s: float, off: Vector2) -> void:
	var m := _at(o.at, s, off)
	var beat := 0.5 + 0.5 * sin(_t * 4.5)
	draw_arc(m, 15.0 + beat * 7.0, 0, TAU, 36, Color(Ui.GREEN, 1.0 - beat * 0.6), 4.0, true)
	draw_circle(m, 11.0, Color(0.05, 0.07, 0.04))
	draw_circle(m, 8.0, Ui.GREEN)
	_word(m + Vector2(0, -36 if m.y > off.y + 60 else 36), o.name, 22, Ui.GREEN, true)


func _me(at: Vector2, turn: float, k: float) -> void:
	var tip := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -13), Vector2(9, 10), Vector2(0, 5), Vector2(-9, 10)]:
		tip.append(at + v.rotated(turn) * k)
	draw_colored_polygon(tip, Ui.RED)
	draw_polyline(tip + PackedVector2Array([tip[0]]), Color.WHITE, 2.0, true)


func _clue(at: Vector2) -> void:
	draw_circle(at, 10.0, Color(0.08, 0.07, 0.06))
	draw_circle(at, 8.5, Ui.AMBER)
	draw_string(Ui.font("bold"), at + Vector2(-9, 5.5), "?", HORIZONTAL_ALIGNMENT_CENTER, 18, 15, Ui.INK)


func _checkpoint(at: Vector2, on: bool) -> void:
	draw_circle(at, 8.0, Color(0.08, 0.07, 0.06))
	draw_circle(at, 5.5, Color(1.0, 0.9, 0.55) if on else Color(0.42, 0.4, 0.38))


func _scrap(at: Vector2) -> void:
	draw_rect(Rect2(at - Vector2(7, 7), Vector2(14, 14)), Color(0.08, 0.07, 0.06))
	draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), Ui.RED)


func _at(p: Vector3, s: float, off: Vector2) -> Vector2:
	return off + Vector2(p.x, p.z) / MazePlan.C * s


## On a dark tag of its own, inside the map, and never on top of another.
func _word(at: Vector2, text: String, px: int, color: Color, edge := false) -> void:
	var f := Ui.font("bold")
	var box := Vector2(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12.0, px + 8.0)
	var r := Rect2(at - box * 0.5, box)
	r.position.x = clampf(r.position.x, 2.0, size.x - box.x - 2.0)
	for k in 4:
		var hit := _taken.filter(func(t: Rect2) -> bool: return t.intersects(r))
		if hit.is_empty():
			break
		r.position.y = (hit[0] as Rect2).end.y + 2.0
	_taken.append(r)
	_tag.bg_color = Color(Ui.INK, 0.88)
	_tag.border_color = color
	_tag.set_border_width_all(2 if edge else 0)
	draw_style_box(_tag, r)
	_tag.set_border_width_all(0)
	draw_string(f, r.position + Vector2(6, px + 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
