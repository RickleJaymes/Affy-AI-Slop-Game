## Shows one riddle in its room: builds the pieces and moves them to match the state. Rules live in Riddles.
class_name Puzzle
extends Node3D

var index := 0
var it: Dictionary
var state: Dictionary
var plan: MazePlan
var parts: Array[Thing] = []
var _models: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _beam: MeshInstance3D
var _status: MeshInstance3D
var _out: Label3D


func setup(i: int, riddle: Dictionary, p: MazePlan) -> void:
	index = i
	it = riddle
	plan = p
	state = Riddles.fresh(it)
	call("_make_" + it.kind)
	# A post by the middle says what this is, and turns green when it's done.
	var post := Node3D.new()
	post.position = Vector3(2.7, 0, 5.2) if it.kind == "scarecrows" else Vector3(0, 0, 4.6)       # four markers stand round the scarecrows
	add_child(post)
	Build.prop(post, "post", 4, Vector3.ZERO, PI, 1.0, true)
	plan.block(global_position + post.position, 0.3)
	_status = MeshInstance3D.new()
	var s := Shape.new()
	s.glow = 0.15
	s.rock(Vector3(0, 1.18, 0), Vector3(0.2, 0.2, 0.2), Color.WHITE)
	_status.mesh = s.commit()
	post.add_child(_status)
	Build.label(post, it.title, Transform3D(Basis.IDENTITY, Vector3(0, 1.62, 0)), 0.13)
	refresh(true)


## New state from the host. `result` is what the last use did.
func apply(p_state: Dictionary, part := -1, result := "") -> void:
	state = p_state
	refresh(part < 0)
	var at := global_position + Vector3(0, 1.4, 0)
	if part >= 0:
		if part < parts.size():
			at = parts[part].global_position + Vector3(0, 1, 0)
		match it.kind:
			"bells":
				Sound.at("bell", at, 0.0, 12.0, [0.75, 0.95, 1.18, 1.42][part], 0.0)
			"valves", "clocks", "hands", "scarecrows", "mirrors":
				Sound.at("squeak", at, -6.0, 4.0, 0.8)
			"tanks":
				Sound.at("use_drink", at, 0.0, 5.0, 0.5)
			_:
				Sound.at("structure_hit_metal" if it.kind != "feed" else "item_drop", at, -9.0, 4.0, 1.4)
	if result == "wrong":
		Sound.at("horn", at, 0.0, 9.0, 0.7)
	elif result == "done":
		Sound.at("reward", at, 0.0, 9.0)


func _part(at: Vector3, block := 0.35, height := 1.1) -> Thing:
	var t := Thing.make(self, at, it.parts[parts.size()], "part", [index, parts.size()], 0.0, 2.4)
	t.mark = height
	parts.append(t)
	if block > 0.0:
		plan.block(global_position + at, block)
		Build.solid(t, Vector3(block * 1.6, 1.8, block * 1.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0)), Build.THINGS)
	return t


func _label(into: Node, text: String, at: Vector3, size := 0.2, tilt := 0.0) -> Label3D:
	return Build.label(into, text, Transform3D(Basis.from_euler(Vector3(tilt, 0, 0)), at), size)


## What faces whoever comes from the south (+Z): models look to -Z, so they are turned round.
const ROUND := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))


func refresh(at_once := false) -> void:
	_status.set_instance_shader_parameter("tint", Color(0.3, 0.8, 0.35) if state.done else Color(0.85, 0.5, 0.2))
	for t in parts:
		t.enabled = not state.done
	call("_show_" + it.kind, at_once)


func _turn(n: Node3D, axis: String, to: float, at_once: bool) -> void:
	if at_once or not is_inside_tree():
		n.set("rotation", n.rotation * (Vector3.ONE - _axis(axis)) + _axis(axis) * to)
		return
	var from: float = n.rotation.dot(_axis(axis))
	create_tween().tween_property(n, "rotation:" + axis, from + wrapf(to - from, -PI, PI), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _axis(a: String) -> Vector3:
	return {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}[a]

# --- The Rows ----------------------------------------------------------------------------------------------------------------

func _make_scarecrows() -> void:
	for i in 4:
		var t := _part(Vector3(-2.3 + 4.6 * (i % 2), 0, -2.3 + 4.6 * (i / 2)), 0.35, 1.3)
		_models.append(t.model(Props.get_mesh("scarecrow", i)))
	for d in 4:
		var way := Vector3(0, 0, -5.4).rotated(Vector3.UP, -d * PI / 2)
		var side := Node3D.new()
		side.position = way
		add_child(side)
		side.rotation.y = -d * PI / 2 + PI
		var name: String = Riddles.SIDES[it.sides[d]]
		match name:
			"windmill":
				Build.prop(side, "windmill", 0, Vector3.ZERO, 0, 0.13, false)
				var w := Build.prop(side, "mill_wheel", 0, Vector3(0, 3.15, -0.12), 0, 0.16, false)
				w.name = "wheel"
			"silo":
				Build.prop(side, "silo", 0, Vector3.ZERO, 0, 0.14, false)
			"church":
				Build.prop(side, "steeple", 0, Vector3.ZERO, 0, 0.13, false)
			"gate":
				Build.prop(side, "farm_gate", 0, Vector3.ZERO, 0, 1.0, false)
		Build.solid(side, Vector3(0.8, 3, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)), Build.THINGS)
		plan.block(global_position + way, 0.45)
		var sign := _label(side, name.to_upper(), Vector3(0, 2.3, -0.9), 0.42)          # the clues name them, so they have to be read from anywhere
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.outline_size = 14
		sign.outline_modulate = Color(0.08, 0.07, 0.06)


func _show_scarecrows(at_once: bool) -> void:
	for i in 4:
		_turn(_models[i], "y", -int(state.v[i]) * PI / 2, at_once)


func _make_bells() -> void:
	for i in 4:
		var t := _part(Vector3(-3.6 + 2.4 * i, 0, 0), 0.45, 1.6)
		_models.append(t.model(Props.get_mesh("bell", i)))
	_out = _label(self, "", Vector3(0, 2.9, 0), 0.35)


func _show_bells(_at_once: bool) -> void:
	_out.text = "I".repeat(state.v.size()) if not state.done else ""


func _make_feed() -> void:
	for i in 5:
		var t := _part(Vector3(-3.4 + 1.1 * i, 0, 1.6), 0.0, 0.8)
		var m := Node3D.new()
		t.add_child(m)
		var mesh := MeshInstance3D.new()
		mesh.mesh = Props.get_mesh("sack", i)
		mesh.scale = Vector3.ONE * (0.75 + int(it.weights[i]) * 0.035)
		m.add_child(mesh)
		_label(m, "%d lb" % it.weights[i], Vector3(0, 0.36, 0.28), 0.2)
		_models.append(m)
	var s := Shape.new(4)
	s.box(Vector3(0, 0.12, 0), Vector3(4.6, 0.24, 1.3), Props.STEEL.darkened(0.2))
	s.box(Vector3(0, 1.3, -0.75), Vector3(0.2, 2.6, 0.2), Props.WOOD)
	s.box(Vector3(0, 2.5, -0.62), Vector3(1.5, 0.75, 0.12), Props.DARK)
	var scale_ := MeshInstance3D.new()
	scale_.mesh = s.commit()
	scale_.position = Vector3(-1.2, 0, -1.0)
	add_child(scale_)
	Build.solid(scale_, Vector3(4.6, 0.5, 1.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Build.THINGS)
	for i in 5:
		plan.block(global_position + Vector3(-3.2 + i, 0, -1.0), 0.6)
	_out = _label(scale_, "0", Vector3(0, 2.48, -0.54), 0.5)
	var lever := _part(Vector3(2.8, 0, 0.6), 0.3)
	lever.model(Props.get_mesh("post", 2), Transform3D(ROUND, Vector3.ZERO))
	_models.append(lever.model(Props.get_mesh("lever"), Transform3D(Basis.from_euler(Vector3(0.6, 0, 0)), Vector3(0, 1.05, 0))))


func _show_feed(at_once: bool) -> void:
	for i in 5:
		var on := int(state.v[i]) == 1
		var to := (Vector3(-1.2, 0.24, -1.0) + Vector3(-1.7 + 0.85 * i, 0, 0)) - parts[i].position if on else Vector3.ZERO
		if at_once:
			_models[i].position = to
		else:
			create_tween().tween_property(_models[i], "position", to, 0.3).set_trans(Tween.TRANS_SINE)
	_out.text = "%d lb" % Riddles.weight(it, state)

# --- Lamps on wires: The Freight and The Wall -----------------------------------------------------------------------------------

func _make_breakers() -> void:
	var n: int = it.wires.size()
	var board := Node3D.new()
	board.position = Vector3(0, 0, -1.9)
	add_child(board)
	var s := Shape.new(9)
	for x: float in [-n * 0.55, n * 0.55]:
		s.box(Vector3(x, 1.5, 0), Vector3(0.14, 3.0, 0.14), Props.DARK)
	s.box(Vector3(0, 2.45, 0), Vector3(n * 1.1 + 0.3, 1.0, 0.16), Color(0.25, 0.29, 0.28))
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	board.add_child(m)
	Build.solid(board, Vector3(n * 1.1, 3, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)), Build.THINGS)
	for i in n * 2:
		plan.block(global_position + board.position + Vector3((i - n + 0.5) * 0.55, 0, 0), 0.3)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 1.1
		var b := MeshInstance3D.new()
		var g := Shape.new()
		g.glow = 1.6
		g.rock(Vector3.ZERO, Vector3(0.42, 0.42, 0.3), Color.WHITE)
		b.mesh = g.commit()
		b.position = Vector3(x, 2.55, 0.12)
		board.add_child(b)
		_bulbs.append(b)
		_label(board, str(i + 1), Vector3(x, 2.13, 0.1), 0.22)
		var t := _part(Vector3(x, 0, 0), 0.3)
		t.model(Props.get_mesh("post", 2), Transform3D(ROUND, Vector3.ZERO))
		_label(t, str(i + 1), Vector3(0, 0.75, 0.2), 0.2)
		_models.append(t.model(Props.get_mesh("lever"), Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0))))


func _show_breakers(at_once: bool) -> void:
	for i in _bulbs.size():
		_bulbs[i].set_instance_shader_parameter("tint", Color(0.25, 1.0, 0.35) if int(state.v[i]) else Color(0.32, 0.05, 0.04))
	if at_once:
		for m in _models:
			m.rotation.x = 0.5


func _make_beams() -> void:
	_make_breakers()


func _show_beams(at_once: bool) -> void:
	_show_breakers(at_once)


## Levers fall over when they are thrown; called for whichever kind has some.
func pull(part: int) -> void:
	if it.kind in ["breakers", "beams", "liars"] or it.kind in ["feed", "valves"] and part == parts.size() - 1:
		var m := _models[part]
		var t := create_tween()
		t.tween_property(m, "rotation:x", 1.2, 0.12)
		t.tween_property(m, "rotation:x", 0.5, 0.5)


func _make_valves() -> void:
	for i in 3:
		var t := _part(Vector3(-2.4 + i * 1.8, 0, 0), 0.35, 1.15)
		t.model(Props.get_mesh("post", i), Transform3D(ROUND, Vector3.ZERO))
		_models.append(t.model(Props.get_mesh("valve", i), Transform3D(ROUND, Vector3(0, 1.1, 0.32))))
		Build.prop(t, "dial", 10, Vector3(0, 1.95, 0), PI, 1.0, false)
		var tank := Build.prop(t, "silo", 0, Vector3(0, 0, -2.3), 0, 0.17, false)
		tank.set_instance_shader_parameter("tint", Props.SIGN[i])
		plan.block(global_position + t.position + Vector3(0, 0, -2.3), 0.5)
		Build.solid(t, Vector3(0.9, 3, 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, -2.3)), Build.THINGS)
		_labels.append(_label(t, "0", Vector3(0, 1.72, 0.12), 0.2))
		_labels[i].modulate = Color(0.1, 0.1, 0.1)
		var hand := Build.prop(t, "hand", 0, Vector3(0, 1.95, 0), PI, 1.0, false)
		_bulbs.append(hand)
	var lever := _part(Vector3(3.2, 0, 0), 0.3)
	lever.model(Props.get_mesh("post", 4), Transform3D(ROUND, Vector3.ZERO))
	_models.append(lever.model(Props.get_mesh("lever"), Transform3D(Basis.from_euler(Vector3(0.5, 0, 0)), Vector3(0, 1.05, 0))))


func _show_valves(at_once: bool) -> void:
	for i in 3:
		var v := int(state.v[i])
		_labels[i].text = str(v * 10)
		_turn(_models[i], "z", v * 0.63, at_once)
		_turn(_bulbs[i], "z", v * TAU / 10.0, at_once)


func _make_keypad() -> void:
	Build.prop(self, "chest", 0, Vector3(0, 0, -1.6), PI, 2.4, true)
	for x: float in [-0.7, 0.0, 0.7]:
		plan.block(global_position + Vector3(x, 0, -1.6), 0.6)
	var s := Shape.new(6)
	s.box(Vector3(0, 1.05, -0.12), Vector3(1.5, 2.1, 0.2), Color(0.22, 0.24, 0.26))
	s.box(Vector3(0, 1.9, 0.0), Vector3(1.2, 0.3, 0.05), Color(0.05, 0.1, 0.07))
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	add_child(m)
	Build.solid(self, Vector3(1.5, 2.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 1.05, -0.1)), Build.THINGS)
	plan.block(global_position + Vector3(-0.4, 0, -0.1), 0.35)
	plan.block(global_position + Vector3(0.4, 0, -0.1), 0.35)
	for i in 9:
		var at := Vector3(-0.42 + (i % 3) * 0.42, 1.56 - (i / 3) * 0.36, 0.02)
		var t := _part(Vector3(at.x, 0, 0.02), 0.0, at.y)
		var k := Shape.new(i)
		k.box(Vector3(0, at.y, 0), Vector3(0.34, 0.3, 0.08), Color(0.6, 0.6, 0.57))
		_models.append(t.model(k.commit()))
		_label(t, str(i + 1), Vector3(0, at.y, 0.06), 0.24).modulate = Color(0.1, 0.1, 0.1)
	_out = _label(self, "", Vector3(0, 1.9, 0.04), 0.28)
	_out.modulate = Color(0.4, 1.0, 0.5)


func _show_keypad(_at_once: bool) -> void:
	var typed := " ".join(state.v.map(func(x: Variant) -> String: return str(int(x) + 1)))
	_out.text = "OPEN" if state.done else typed + " _".repeat(4 - state.v.size())

# --- Main Street -----------------------------------------------------------------------------------------------------------------

func _dials(names: Array, marks: int) -> void:
	for i in names.size():
		var t := _part(Vector3((i - (names.size() - 1) * 0.5) * 2.5, 0, 0), 0.35, 1.2)
		var s := Shape.new(12)
		s.box(Vector3(0, 0.15, 0), Vector3(0.8, 0.3, 0.6), Props.DARK)
		s.loft([[Vector3(0, 0.3, 0), 0.14, 0.14, Props.DARK], [Vector3(0, 1.75, 0), 0.1, 0.1, Props.DARK]], 7)
		s.box(Vector3(0, 1.32, 0.12), Vector3(1.5, 0.32, 0.06), Color(0.2, 0.3, 0.27))
		t.model(s.commit())
		Build.prop(t, "dial", marks, Vector3(0, 2.4, 0), PI, 1.5, false)
		_models.append(Build.prop(t, "hand", 1, Vector3(0, 2.4, 0), PI, 1.6, false))
		_label(t, names[i], Vector3(0, 1.32, 0.17), 0.2)
		_labels.append(_label(t, "", Vector3(0, 1.0, 0.2), 0.24))


func _make_clocks() -> void:
	_dials(["BANK", "BARBER", "DINER"], 12)


func _show_clocks(at_once: bool) -> void:
	for i in 3:
		var h := int(state.v[i])
		_turn(_models[i], "z", h * TAU / 12.0, at_once)
		_labels[i].text = "%d o'clock" % (12 if h == 0 else h)


func _make_hands() -> void:
	_dials(it.places.map(func(p: int) -> String: return Riddles.PLACES[p]), 4)


func _show_hands(at_once: bool) -> void:
	for i in 4:
		var h := int(state.v[i])
		_turn(_models[i], "z", [4, 9, 6, 0][h] * TAU / 12.0, at_once)
		_labels[i].text = Riddles.HOURS[h]


func _make_tacos() -> void:
	var truck := Build.prop(self, "truck", 0, Vector3(0, 0, -2.6), -PI / 2, 1.0, true, true)
	truck.name = "truck"
	for x in 8:
		plan.block(global_position + Vector3(-3.4 + x, 0, -2.6), 1.2)
	var tones := [Color(0.94, 0.78, 0.45), Color(0.45, 0.25, 0.14), Color(0.35, 0.18, 0.14), Color(0.8, 0.16, 0.1), Color(0.98, 0.8, 0.25), Color(0.93, 0.9, 0.95)]
	var s := Shape.new(15)
	s.box(Vector3(0, 0.45, 0.4), Vector3(5.6, 0.9, 0.7), Props.STEEL)
	var counter := MeshInstance3D.new()
	counter.mesh = s.commit()
	add_child(counter)
	Build.solid(self, Vector3(5.6, 1, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0.4)), Build.THINGS)
	for x in 6:
		plan.block(global_position + Vector3(-2.5 + x, 0, 0.4), 0.4)
	for i in 6:
		var t := _part(Vector3(-2.3 + 0.92 * i, 0, 0.75), 0.0, 1.0)
		var b := Shape.new(i)
		b.loft([[Vector3(0, 0.9, -0.3), 0.24, 0.2, Props.STEEL.darkened(0.2)], [Vector3(0, 1.08, -0.3), 0.32, 0.26, Props.STEEL.lightened(0.1)]], 8, true, false)
		b.loft([[Vector3(0, 0.98, -0.3), 0.27, 0.22, tones[i]], [Vector3(0, 1.1, -0.3), 0.2, 0.16, tones[i]]], 7, true, true, 0.0, 0.1)
		t.model(b.commit())
		_label(t, (Riddles.FILLING[i] as String).to_upper(), Vector3(0, 0.62, 0.02), 0.15).modulate = Color(0.1, 0.09, 0.08)
	_out = _label(self, "", Vector3(0, 1.75, 0.3), 0.2)


func _show_tacos(_at_once: bool) -> void:
	_out.text = "DONE" if state.done else ", ".join(state.v.map(func(x: Variant) -> String: return Riddles.FILLING[int(x)]))


func _make_portraits() -> void:
	for i in 4:
		var t := _part(Vector3(-3.0 + 2.0 * i, 0, 0), 0.35, 1.5)
		var s := Shape.new(3)
		s.box(Vector3(0, 0.55, -0.1), Vector3(0.12, 1.1, 0.12), Props.WOOD)
		s.box(Vector3(0, 0.08, -0.1), Vector3(0.8, 0.16, 0.5), Props.WOOD.darkened(0.2))
		t.model(s.commit())
		_models.append(t.model(Props.get_mesh("portrait", i), Transform3D(ROUND, Vector3(0, 1.6, 0))))
		_label(t, Riddles.FOUNDERS[i], Vector3(0, 0.92, 0.06), 0.17)


func _show_portraits(_at_once: bool) -> void:
	for i in 4:
		_models[i].position.z = -0.12 if state.done or state.v.any(func(x: Variant) -> bool: return int(x) == i) else 0.0

# --- The Drains ----------------------------------------------------------------------------------------------------------------------

func _make_tanks() -> void:
	for i in 3:
		var big: float = [1.15, 0.92, 0.72][i]
		var t := _part(Vector3([-2.9, 0.0, 2.6][i], 0, -0.4), big, 1.2)
		t.reach = 3.2
		var s := Shape.new(i)
		for k in 8:
			var a := TAU * (k + 0.5) / 8
			s.box(Vector3(cos(a) * big, 1.4, sin(a) * big), Vector3(0.1, 2.8, 0.1), Props.RUST)
		for y: float in [0.1, 1.45, 2.8]:
			for k in 8:
				var a := TAU * (k + 0.5) / 8
				var b := TAU * (k + 1.5) / 8
				s.rod(Vector3(cos(a) * big, y, sin(a) * big), Vector3(cos(b) * big, y, sin(b) * big), 0.06, Props.RUST, 4)
		t.model(s.commit())
		var w := Shape.new(i + 5)
		w.glow = 0.25
		w.loft([[Vector3.ZERO, big * 0.93, big * 0.93, Color(0.16, 0.5, 0.55)], [Vector3(0, 1, 0), big * 0.93, big * 0.93, Color(0.3, 0.75, 0.78)]], 8, true, true, PI / 8)
		_models.append(t.model(w.commit()))
		_labels.append(_label(t, "", Vector3(0, 3.1, big), 0.34))


func _show_tanks(at_once: bool) -> void:
	for i in 3:
		var to := maxf(float(state.v[i]) / int(it.room[i]) * 2.6, 0.02)
		if at_once:
			_models[i].scale.y = to
		else:
			create_tween().tween_property(_models[i], "scale:y", to, 0.9).set_trans(Tween.TRANS_SINE)
		_labels[i].text = "%d / %d" % [state.v[i], it.room[i]]
		_labels[i].modulate = Color(1.0, 0.8, 0.3) if int(state.get("from", -1)) == i else Color(0.95, 0.93, 0.85)


const GRID := 1.5

func _spot(p: Vector2i) -> Vector3:
	return Vector3((p.x - 2) * GRID, 0, (p.y - 2) * GRID)


func _make_mirrors() -> void:
	for p: Vector2i in it.mirrors:
		var t := _part(_spot(p), 0.3, 1.2)
		_models.append(t.model(Props.get_mesh("mirror")))
	var lamp := Shape.new(2)
	lamp.box(Vector3(0, 0.6, 0), Vector3(0.4, 1.2, 0.4), Props.DARK)
	lamp.glow = 2.0
	lamp.box(Vector3(0.15, 1.2, 0), Vector3(0.4, 0.3, 0.3), Color(0.7, 1.0, 0.95))
	var m := MeshInstance3D.new()
	m.mesh = lamp.commit()
	m.position = _spot(Vector2i(-1, it.row))
	add_child(m)
	plan.block(global_position + m.position, 0.3)
	Build.solid(m, Vector3(0.5, 1.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), Build.THINGS)
	var ring := Shape.new(5)
	ring.box(Vector3(0, 0.45, 0), Vector3(0.3, 0.9, 0.3), Props.STEEL)
	ring.glow = 0.8
	ring.rock(Vector3(0, 1.2, 0), Vector3(0.55, 0.55, 0.55), Color(0.95, 0.75, 0.25))
	var target := MeshInstance3D.new()
	target.mesh = ring.commit()
	target.position = _spot(it.target)
	add_child(target)
	plan.block(global_position + target.position, 0.3)
	Build.solid(target, Vector3(0.5, 1.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), Build.THINGS)
	_beam = MeshInstance3D.new()
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


func _show_mirrors(at_once: bool) -> void:
	for i in _models.size():
		_turn(_models[i], "y", PI / 4 if int(state.v[i]) == 0 else -PI / 4, at_once)
	var s := Shape.new(1)
	s.glow = 2.4
	var line: Array = Riddles.beam(it, state.v).line
	for i in line.size() - 1:
		s.rod(_spot(line[i]) + Vector3(0, 1.2, 0), _spot(line[i + 1]) + Vector3(0, 1.2, 0), 0.035, Color(0.6, 1.0, 0.92), 5)
	_beam.mesh = s.commit()


func _make_signs() -> void:
	for i in 8:
		var t := _part(Vector3(-3.3 + 2.2 * (i % 4), 0, -1.6 + 2.6 * (i / 4)), 0.4, 1.0)
		var s := Shape.new(i + 20)
		s.loft([[Vector3.ZERO, 0.42, 0.36, Color(0.33, 0.37, 0.36)], [Vector3(0, 0.95, 0), 0.36, 0.3, Color(0.38, 0.42, 0.4)], [Vector3(0, 1.05, 0), 0.25, 0.2, Color(0.4, 0.44, 0.42)]], 7, true, true, 0.3, 0.06)
		s.glow = 0.3
		_sign(s, i)
		_models.append(t.model(s.commit()))
		_label(t, Riddles.SIGNS[i], Vector3(0, 0.3, 0.42), 0.2)


## Chalk drawings on the stone's front.
func _sign(s: Shape, k: int) -> void:
	var w := Color(0.95, 0.96, 0.9)
	var line := func(pts: Array) -> void:
		for i in pts.size() - 1:
			s.rod(Vector3(pts[i][0], 0.7 + pts[i][1], 0.36), Vector3(pts[i + 1][0], 0.7 + pts[i + 1][1], 0.36), 0.016, w, 4)
	match k:
		0: line.call([[0.16, 0.1], [-0.05, -0.1], [-0.2, 0], [-0.05, 0.1], [0.16, -0.1], [0.16, 0.1]])
		1: line.call([[-0.18, 0.08], [-0.1, 0.0], [-0.18, -0.08], [-0.24, 0.0], [-0.18, 0.08], [-0.1, 0.0], [0.2, 0.0], [0.2, -0.1]])
		2: line.call([[-0.2, 0], [0, 0.12], [0.2, 0], [0, -0.12], [-0.2, 0]]); s.rock(Vector3(0, 0.7, 0.37), Vector3(0.1, 0.1, 0.04), w)
		3: line.call([[0.06, 0.18], [-0.1, 0.1], [-0.14, -0.02], [-0.08, -0.13], [0.08, -0.17], [-0.0, -0.05], [-0.01, 0.07], [0.06, 0.18]])
		4: line.call([[-0.1, 0.17], [-0.1, -0.13], [0.16, -0.13], [0.14, -0.04], [0.02, 0.0], [0.02, 0.17], [-0.1, 0.17]])
		5: line.call([[0, 0.19], [0.1, -0.15], [-0.17, 0.06], [0.17, 0.06], [-0.1, -0.15], [0, 0.19]])
		6: line.call([[-0.2, -0.1], [-0.1, 0.05], [0.0, -0.08], [0.1, 0.07], [0.2, -0.02], [0.17, 0.12]])
		7: line.call([[-0.1, -0.16], [-0.14, 0.05], [-0.08, 0.15], [-0.04, 0.03], [0.0, 0.18], [0.04, 0.03], [0.1, 0.14], [0.1, -0.02], [0.18, 0.02], [0.08, -0.16], [-0.1, -0.16]])


func _show_signs(_at_once: bool) -> void:
	for i in 8:
		var on: bool = state.done and it.goal.has(i) or state.v.any(func(x: Variant) -> bool: return int(x) == i)
		(_models[i] as MeshInstance3D).set_instance_shader_parameter("tint", Color(0.7, 1.6, 1.4) if on else Color.WHITE)

# --- The Wall ----------------------------------------------------------------------------------------------------------------------------

func _make_liars() -> void:
	for i in 4:
		var t := _part(Vector3(-3.3 + 2.2 * i, 0, 0), 0.35)
		t.model(Props.get_mesh("post", i), Transform3D(ROUND, Vector3.ZERO))
		_models.append(t.model(Props.get_mesh("lever"), Transform3D(Basis.from_euler(Vector3(0.5, 0, 0)), Vector3(0, 1.05, 0))))
		var s := Shape.new(i)
		s.box(Vector3(0, 1.2, -0.35), Vector3(0.1, 2.4, 0.1), Props.DARK)
		s.box(Vector3(0, 2.15, -0.28), Vector3(1.9, 0.6, 0.08), (Props.SIGN[i] as Color).darkened(0.25))
		t.model(s.commit())
		_label(t, it.says[i], Vector3(0, 2.15, -0.22), 0.19)


func _show_liars(_at_once: bool) -> void:
	pass
