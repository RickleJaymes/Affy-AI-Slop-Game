## The drawn part of the screen: health, prompts, marks in the world, blood at the edges.
class_name HudDraw
extends Control

var hud: Hud
var kill := 0.0
var red := 0.0
var hurt_from := Vector3.ZERO
var points := {}
var twice := 0.0
var twice_at := Vector3.ZERO
var twice_reach := 30.0
var items_time := 6.0
var _gain := 0
var _gain_time := 0.0
var _hp := 1.0
var _stamina := 0.0
var _vignette: GradientTexture2D
var _t := 0.0
var _box := StyleBoxFlat.new()
var _cap := StyleBoxFlat.new()
var _prompt_at := Vector2.ZERO
var _prompt_of := 0
var _puzzle_of := 0
var _puzzle_a := 0.0


func _ready() -> void:
	_box.set_corner_radius_all(9)
	_box.corner_detail = 5
	_cap.set_corner_radius_all(5)
	_cap.corner_detail = 4
	_vignette = GradientTexture2D.new()
	_vignette.fill = GradientTexture2D.FILL_RADIAL
	_vignette.fill_from = Vector2(0.5, 0.5)
	_vignette.fill_to = Vector2(1.03, 1.0)
	_vignette.width = 256
	_vignette.height = 256
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 1)])
	_vignette.gradient = g


func gained(n: int) -> void:
	_gain = _gain + n if _gain_time > 0.0 else n
	_gain_time = 2.5


func _process(delta: float) -> void:
	_t += delta
	kill = maxf(kill - delta * 3.0, 0.0)
	red = maxf(red - delta * 1.4, 0.0)
	twice = maxf(twice - delta, 0.0)
	items_time = maxf(items_time - delta, 0.0)
	_gain_time = maxf(_gain_time - delta, 0.0)
	for id: int in points.keys():
		points[id][1] -= delta
		if points[id][1] <= 0.0:
			points.erase(id)
	var p := hud.world.player
	_hp = lerpf(_hp, p.hp / p.hp_most, 1.0 - exp(-9.0 * delta))
	_stamina = move_toward(_stamina, 1.0 if p.stamina < 99.0 else 0.0, delta * (4.0 if p.stamina < 99.0 else 1.2))
	queue_redraw()


func _bar(at: Vector2, wide: float, high: float, share: float, color: Color, a := 1.0) -> void:
	var skew := high * 0.45
	var shape := func(w: float, grow: float) -> PackedVector2Array:
		return PackedVector2Array([at + Vector2(skew - grow, -grow), at + Vector2(w + skew + grow, -grow), at + Vector2(w + grow - skew * 0.0, high + grow), at + Vector2(-grow, high + grow)])
	draw_colored_polygon(shape.call(wide, 3.0), Color(0, 0, 0, 0.55 * a))
	if share > 0.01:
		draw_colored_polygon(shape.call(maxf(wide * share, 2.0), 0.0), Color(color, a))


func _word(at: Vector2, text: String, px: int, color := Ui.BONE, mid := false, kind := "bold") -> float:
	var f := Ui.font(kind)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if mid:
		at.x -= w * 0.5
	draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(0, 0, 0, 0.6 * color.a))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	return w


func _draw() -> void:
	var w := hud.world
	var p := w.player
	var mid := size * 0.5
	var low := clampf(1.0 - p.hp / (p.hp_most * 0.35), 0.0, 1.0)
	draw_texture_rect(_vignette, Rect2(Vector2.ZERO, size), false, Color(0.03, 0.01, 0.04, 0.42))
	var blood := maxf(red, low * (0.5 + sin(_t * 5.0) * 0.12))
	if blood > 0.01:
		draw_texture_rect(_vignette, Rect2(Vector2.ZERO, size), false, Color(0.75, 0.03, 0.02, blood * 0.8))
	if p.show_time > 0.0:
		draw_texture_rect(_vignette, Rect2(Vector2.ZERO, size), false, Color(0.95, 0.25, 0.6, 0.4 * minf(p.show_time, 1.0)))
	# Health, bottom left.
	var at := Vector2(40, size.y - 58)
	var color := Ui.RED.lerp(Ui.BONE, smoothstep(0.2, 0.55, _hp))
	_bar(at, 260, 16, _hp, color)
	if _stamina > 0.01:
		_bar(at + Vector2(-3, 24), 200, 5, p.stamina / 100.0, Ui.AMBER if p._tired <= 0.0 else Ui.RED, _stamina)
	if items_time > 0.0 and w.zone != Game.YARD or p.hp < p.hp_most * 0.45 and p.items.bandage > 0:
		var a := clampf(items_time, 0.0, 1.0) if p.hp >= p.hp_most * 0.45 else 1.0
		var s := "%s  Bandage %d     %s  Bottle %d" % [Controls.key_name("heal"), p.items.bandage, Controls.key_name("throw"), p.items.bottle]
		_word(at + Vector2(4, -16), s, 17, Color(Ui.BONE, a))
	if _gain_time > 0.0:
		_word(Vector2(size.x - 190, size.y - 48), "+%d scrap" % _gain, 26, Color(Ui.AMBER, minf(_gain_time, 1.0)))
	if p.state == Player.DOWN:
		_word(mid + Vector2(0, -40), "DOWN", 60, Ui.RED, true, "title")
		_word(mid + Vector2(0, 4), "A friend has to get you up. %d s" % ceili(p.bleed) if w.others_up() else "", 22, Ui.BONE, true)
		return
	if p.state == Player.DEAD:
		return
	# The middle.
	if hud.panel_kind == "":
		var aim := p._aim
		var c := Color(1, 1, 1, lerpf(0.4, 0.95, aim))
		draw_circle(mid, 2.6, Color(0, 0, 0, 0.4))
		draw_circle(mid, 1.7, c)
		if aim > 0.3:
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(mid + d * 9, mid + d * 16, c, 2.0)
			_word(Vector2(size.x - 190, size.y - 84), "%d / %d" % [p.loaded, p.items.ammo], 34, Ui.BONE if p.loaded > 0 else Ui.RED)
		if kill > 0.0:
			for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(mid + d * 8, mid + d * 15, Color(Ui.RED, kill), 3.0)
	if red > 0.2:                                        # where it came from
		var to := hurt_from - p.position
		var a := atan2(to.x, -to.z) + p.cam.yaw
		draw_arc(mid, 120, a - PI / 2 - 0.3, a - PI / 2 + 0.3, 14, Color(Ui.RED, red), 7.0, true)
	_marks(p.cam)
	_goal(p.cam)
	_puzzle(p, get_process_delta_time())
	_prompt(p, mid)
	if p.held_by > 0:
		_grabbed(p, mid)


# --- Boxes ------------------------------------------------------------------------------------------------------------------

func _panel(r: Rect2, a := 1.0, edge := Color.TRANSPARENT) -> void:
	_box.bg_color = Color(Ui.INK, 0.9 * a)
	_box.border_color = Color(edge, edge.a * a)
	_box.set_border_width_all(2 if edge.a > 0.0 else 0)
	draw_style_box(_box, r)


## A key as it looks on the keyboard. `share`: how far it has been held.
func _key(at: Vector2, key: String, share := 0.0, px := 24) -> float:
	var f := Ui.font("bold")
	var wide := maxf(f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 22.0, px * 1.75)
	var r := Rect2(at, Vector2(wide, px * 1.75))
	_cap.bg_color = Ui.BONE
	draw_style_box(_cap, r)
	if share > 0.0:
		_cap.bg_color = Ui.AMBER
		draw_style_box(_cap, Rect2(r.position + Vector2(0, r.size.y * (1.0 - share)), Vector2(r.size.x, r.size.y * share)))
	draw_string(f, at + Vector2(0, r.size.y * 0.5 + px * 0.36), key, HORIZONTAL_ALIGNMENT_CENTER, wide, px, Ui.INK)
	return wide


## What E does, in a box next to the thing itself.
func _prompt(p: Player, mid: Vector2) -> void:
	if hud.panel_kind != "" or p.held_by > 0:
		return
	var text := ""
	var more := ""
	var tint := Color.TRANSPARENT
	var at := Vector3.ZERO
	var what := 0
	if p.prey:
		text = "Stealth kill"
		at = p.prey.position + Vector3(0, 1.3, 0)
		what = p.prey.get_instance_id()
	elif p.fallen:
		text = "Finish it"
		more = "Before it gets back up"
		tint = Ui.RED
		at = p.fallen.position + Vector3(0, 0.3, 0)
		what = p.fallen.get_instance_id()
	elif p.target:
		var t := p.target
		text = t.prompt
		more = t.sub
		tint = t.tint
		at = t.global_position + Vector3(0, t.mark if t.mark > 0.0 else 1.0, 0)
		what = t.get_instance_id()
		if t.what == "part":
			var it: Dictionary = hud.world.plan.riddles[t.args[0]]
			more = Riddles.now(it, hud.world.st.riddles[t.args[0]], t.args[1])
			tint = Riddles.color(it, t.args[1])
		if t.hold > 0.3 and more == "":
			more = "Hold"
	if text == "":
		_prompt_of = 0
		return
	var f := Ui.font("bold")
	var key := Controls.key_name("interact")
	var kw := maxf(f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 22.0, 42.0)
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	if more != "":
		tw = maxf(tw, Ui.font("text").get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	var wide := 14.0 + kw + 16.0 + tw + 20.0 + (12.0 if tint.a > 0.0 else 0.0)
	var high := 66.0
	var s := _spot(p.cam, at)
	# On the thing: four corners round it. The box stands to the right of that, and always wholly on the screen.
	if s.x > -999.0:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var c := s + d * 21.0
			for w: Array in [[5.0, Color(0, 0, 0, 0.55)], [2.5, Ui.AMBER]]:
				draw_polyline(PackedVector2Array([c - Vector2(d.x * 10.0, 0), c, c - Vector2(0, d.y * 10.0)]), w[1], w[0])
	else:
		s = mid + Vector2(-wide * 0.5 - 38.0, size.y * 0.2)
	var to := Vector2(clampf(s.x + 38.0, 16.0, size.x - wide - 16.0), clampf(s.y - high * 0.5, 120.0, size.y - high - 110.0))
	_prompt_at = to if _prompt_of != what else _prompt_at.lerp(to, 0.35)
	_prompt_of = what
	at = Vector3.ZERO
	var o := _prompt_at
	_panel(Rect2(o, Vector2(wide, high)))
	_key(o + Vector2(14, (high - 42.0) * 0.5), key, p.holding)
	var x := o.x + 14.0 + kw + 16.0
	if tint.a > 0.0:
		_cap.bg_color = tint
		draw_style_box(_cap, Rect2(Vector2(x - 4.0, o.y + 13.0), Vector2(7, high - 26.0)))
		x += 12.0
	draw_string(f, Vector2(x, o.y + (42.0 if more == "" else 31.0)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Ui.BONE)
	if more != "":
		draw_string(Ui.font("text"), Vector2(x, o.y + 53.0), more, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.82, 0.8, 0.75))


## In a puzzle's room: what it is called, what to do, how far one is. Nowhere else.
func _puzzle(p: Player, delta: float) -> void:
	var w := hud.world
	var here := -1
	if w.plan and p.state == Player.UP and hud.panel_kind == "" and hud._big <= 0.0 and not hud.tipping():
		var room := w.plan.room_of(w.plan.cell_at(p.position))
		if room >= 0 and w.plan.rooms[room].kind == "puzzle" and not w.st.solved[w.plan.rooms[room].puzzle]:
			here = w.plan.rooms[room].puzzle
	if here >= 0:
		_puzzle_of = here
	_puzzle_a = move_toward(_puzzle_a, 1.0 if here >= 0 else 0.0, delta * 4.0)
	if _puzzle_a <= 0.01 or _puzzle_of >= w.plan.riddles.size():
		return
	var it: Dictionary = w.plan.riddles[_puzzle_of]
	var task: String = Riddles.TASKS[it.kind]
	var got := 0
	for k in w.plan.notes.size():
		got += int(w.plan.notes[k].puzzle == _puzzle_of and w.st.read.has(k))
	var far := Riddles.progress(it, w.st.riddles[_puzzle_of])
	var clues := "Clues found: %d of %d%s" % [got, it.notes.size(), "  (%s to read)" % Controls.key_name("notebook") if got > 0 else ""]
	var f := Ui.font("bold")
	var t := Ui.font("text")
	var line := (far + "     " if far != "" else "") + clues
	var wide := maxf(maxf(f.get_string_size(task, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, t.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x), 300.0) + 48.0
	var at := Vector2((size.x - wide) * 0.5, 18.0)
	_panel(Rect2(at, Vector2(wide, 74)), _puzzle_a)
	draw_string(f, at + Vector2(0, 33), task, HORIZONTAL_ALIGNMENT_CENTER, wide, 24, Color(Ui.BONE, _puzzle_a))
	var lw := t.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var x := at.x + (wide - lw) * 0.5
	if far != "":
		draw_string(t, Vector2(x, at.y + 59), far, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Ui.AMBER, _puzzle_a))
		x += t.get_string_size(far + "     ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(t, Vector2(x, at.y + 59), clues, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.82, 0.8, 0.75, _puzzle_a))


func _grabbed(p: Player, mid: Vector2) -> void:
	var at := Vector2(mid.x - 170.0, size.y * 0.66)
	_panel(Rect2(at, Vector2(340, 96)), 1.0, Ui.RED)
	var key := Controls.key_name("interact")
	var down := fmod(_t * 7.0, 1.0) < 0.5
	_key(at + Vector2(20, 21 + (3.0 if down else 0.0)), key, 0.0, 26)
	draw_string(Ui.font("bold"), at + Vector2(92, 42), "Mash %s to break free!" % key, HORIZONTAL_ALIGNMENT_LEFT, 236, 21, Ui.BONE)
	draw_rect(Rect2(at + Vector2(92, 58), Vector2(226, 14)), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(at + Vector2(92, 58), Vector2(226 * clampf(p.struggle, 0.0, 1.0), 14)), Ui.AMBER)


## Where to go now: on the place itself, or at the edge of the picture with an arrow towards it.
func _goal(cam: Camera3D) -> void:
	var w := hud.world
	var o := w.objective()
	if not o.has("at") or hud.panel_kind != "" or w.over:
		return
	var at: Vector3 = o.at + Vector3(0, 2.5, 0)
	var far := int((o.at as Vector3).distance_to(w.player.position))
	if far < 4:
		return
	var s := _spot(cam, at)
	var mid := size * 0.5
	var inside := s.x > 130.0 and s.x < size.x - 130.0 and s.y > 110.0 and s.y < size.y - 130.0
	if not inside:
		var v := cam.global_basis.inverse() * (at - cam.global_position)
		var way := Vector2(v.x, -v.y if v.z < 0.0 else absf(v.z) * 0.6 + absf(v.y)).normalized()
		var k := minf((size.x * 0.5 - 130.0) / maxf(absf(way.x), 0.01), (size.y * 0.5 - 130.0) / maxf(absf(way.y), 0.01))
		s = mid + way * k
	var text := "%s  %d m" % [o.name, far]
	var f := Ui.font("bold")
	var wide := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 30.0
	_panel(Rect2(s - Vector2(wide * 0.5, 19), Vector2(wide, 38)), 0.95, Ui.GREEN)
	draw_string(f, s + Vector2(-wide * 0.5, 7), text, HORIZONTAL_ALIGNMENT_CENTER, wide, 21, Ui.GREEN)
	var out := Vector2.DOWN if inside else (s - mid).normalized()
	var tip := s + out * (38.0 if absf(out.y) > 0.7 else wide * 0.5 + 20.0)
	draw_colored_polygon(PackedVector2Array([tip, tip - out * 13.0 + out.orthogonal() * 10.0, tip - out * 13.0 - out.orthogonal() * 10.0]), Ui.GREEN)


## Where a place in the world is on the screen; far outside if behind.
func _spot(cam: Camera3D, at: Vector3) -> Vector2:
	if cam.is_position_behind(at):
		return Vector2(-9999, 0)
	var s := cam.unproject_position(at) * (size / get_viewport().get_visible_rect().size)
	return s if absf(s.x) < 9000.0 and absf(s.y) < 9000.0 else Vector2(-9999, 0)        # right beside the lens: nowhere


func _marks(cam: Camera3D) -> void:
	var w := hud.world
	# The other parts of the same puzzle: a dot each, so one sees what there is to use.
	if w.maze and hud.panel_kind == "":
		for z: Puzzle in w.maze.puzzles:
			if z.state.done or z.global_position.distance_to(w.player.position) > 9.0:
				continue
			for t in z.parts:
				if t == w.player.target or t.global_position.distance_to(w.player.position) > 7.0:
					continue
				var s := _spot(cam, t.global_position + Vector3(0, t.mark, 0))
				draw_circle(s, 6.0, Color(0, 0, 0, 0.5))
				draw_circle(s, 4.0, Ui.BONE)
	for id: int in points:
		var s := _spot(cam, points[id][0])
		var c: Color = Net.color_of(id) if Net.active else Ui.AMBER
		var a := clampf(points[id][1], 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([s, s + Vector2(-9, -16), s + Vector2(9, -16)]), Color(c, a))
		_word(s + Vector2(0, -22), "%d m" % int(points[id][0].distance_to(w.player.position)), 16, Color(c, a), true)
	if twice > 0.0 and w.horde:
		var a := clampf(twice, 0.0, 1.0)
		for d: Dead in w.horde.all.values():
			if d.is_up() and w.horde.is_revealed(d.id):
				_diamond(_spot(cam, d.position + Vector3(0, 1.2, 0)), Color(Ui.RED if d.state in [Dead.CHASE, Dead.WINDUP, Dead.GRAB, Dead.GRIP, Dead.CHARGE] else Color(1.0, 0.55, 0.4), a), 8.0)
		for i in w.plan.notes.size():
			if not w.st.read.has(i) and w.plan.notes[i].at.distance_to(twice_at) < twice_reach:
				_word(_spot(cam, w.plan.notes[i].at + Vector3(0, 1.3, 0)), "?", 32, Color(Ui.AMBER, a), true)
		for i in w.plan.loot.size():
			if not w.st.taken.has(i) and w.plan.loot[i].at.distance_to(twice_at) < twice_reach:
				_diamond(_spot(cam, w.plan.loot[i].at + Vector3(0, 0.5, 0)), Color(Ui.GREEN, a), 6.0)
	for f: Friend in w.friends.values():
		if f.state == Player.DOWN:
			_word(_spot(cam, f.position + Vector3(0, 1.4, 0)), "HELP  %d m" % int(f.position.distance_to(w.player.position)), 20, Ui.RED, true)
		elif f.is_held():
			_word(_spot(cam, f.position + Vector3(0, 2.3, 0)), "GRABBED! Hit it", 20, Ui.RED, true)


func _diamond(at: Vector2, c: Color, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), c)
