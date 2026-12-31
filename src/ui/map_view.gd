## The map: only what somebody has walked, and what they know.
class_name MapView
extends Control

var world: World


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var plan := world.plan
	if plan == null:
		return
	var s := minf(size.x, size.y) / plan.size
	var off := (size - Vector2.ONE * s * plan.size) * 0.5
	draw_rect(Rect2(off - Vector2.ONE * 10, Vector2.ONE * (s * plan.size + 20)), Color(Ui.INK, 0.82))
	var cells: Dictionary = world.st.cells
	var tower := Game.yard("tower")
	for c: int in cells:
		var p := plan.xy(c)
		var room := plan.room_of(c)
		var tone := Color(Ui.PAPER, 0.8)
		if room >= 0:
			var kind: String = plan.rooms[room].kind
			tone = {"gate": Color(0.6, 0.72, 0.5), "vault": Color(0.85, 0.65, 0.3), "puzzle": Color(0.55, 0.68, 0.82), "lantern": Color(0.9, 0.78, 0.5), "secret": Color(0.62, 0.5, 0.75)}[kind]
			if kind == "puzzle" and world.st.solved[plan.rooms[room].puzzle]:
				tone = Color(0.5, 0.75, 0.42)
		draw_rect(Rect2(off + Vector2(p) * s, Vector2(s, s)).grow(-s * 0.04), tone)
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
			draw_line(from, to, Ui.AMBER if warn else Color(0.16, 0.13, 0.12), wide)
	# Places.
	for r in plan.rooms:
		var m := _at(plan.room_middle(r), s, off)
		var seen: bool = cells.has(plan.cell_at(plan.room_middle(r))) or tower > 0 and r.kind in ["puzzle", "lantern"] or tower > 1 and r.kind == "vault" or r.kind == "gate"
		if not seen:
			continue
		match r.kind:
			"gate":
				_word(m, "GATE", s)
			"secret":
				_word(m, (r.place as String).to_upper(), s)
			"lantern":
				if r.get("place", "") != "":
					_word(m + Vector2(0, -s * 0.9), {"house": "HOUSE", "chapel": "CHAPEL", "camp": "CAMP"}[r.place], s, 0.8)
			"vault":
				_word(m, "VAULT", s)
			"puzzle":
				_word(m, ({"field": "FIELD", "barn": "BARN", "mill": "MILL"}.get(r.get("place", ""), str(r.puzzle + 1)) as String) if not world.st.solved[r.puzzle] else "OK", s, 1.3)
	for i in world.maze.lanterns.size():
		var l: Dictionary = world.maze.lanterns[i]
		if tower > 0 or cells.has(plan.cell_at(l.at)):
			var m := _at(l.at, s, off)
			draw_circle(m, s * 0.24, Color(0.15, 0.1, 0.08))
			draw_circle(m, s * 0.17, Ui.AMBER if world.st.lanterns.has(i) else Color(0.4, 0.38, 0.36))
	for i in plan.notes.size():                          # clues seen but not read
		var n: Dictionary = plan.notes[i]
		if cells.has(plan.cell_at(n.at)) and not world.st.read.has(i):
			_word(_at(n.at, s, off), "?", s, 1.4)
	for id: int in world.st.bags:
		draw_circle(_at(world.st.bags[id][0], s, off), s * 0.2, Ui.RED)
	for id: int in world.friends:
		var f: Friend = world.friends[id]
		if f.heard:
			draw_circle(_at(f.position, s, off), s * 0.24, Color.BLACK)
			draw_circle(_at(f.position, s, off), s * 0.18, Net.color_of(id))
	var me := _at(world.player.position, s, off)
	var a := -world.player.cam.yaw
	var tip := PackedVector2Array()
	for v: Vector2 in [Vector2(0, -0.45), Vector2(0.28, 0.3), Vector2(0, 0.15), Vector2(-0.28, 0.3)]:
		tip.append(me + v.rotated(a) * s * 1.1)
	draw_colored_polygon(tip, Ui.RED)
	draw_polyline(tip + PackedVector2Array([tip[0]]), Color.BLACK, 1.5, true)


func _at(p: Vector3, s: float, off: Vector2) -> Vector2:
	return off + Vector2(p.x, p.z) / MazePlan.C * s


func _word(at: Vector2, text: String, s: float, big := 0.8) -> void:
	var f := Ui.font("bold")
	var px := int(clampf(s * 0.5 * big, 10, 40))
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var p := at + Vector2(-w.x * 0.5, px * 0.36)
	draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0, 0, 0, 0.7))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
