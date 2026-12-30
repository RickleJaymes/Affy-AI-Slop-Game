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


func _ready() -> void:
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
		_word(mid + Vector2(0, 4), "Somebody has to get you up. %d s" % ceili(p.bleed) if w.others_up() else "", 22, Ui.BONE, true)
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
	_prompt(p, mid)


func _prompt(p: Player, mid: Vector2) -> void:
	if hud.panel_kind != "":
		return
	var text := ""
	if p.prey:
		text = "Put it down quietly"
	elif p.target:
		text = p.target.prompt
	if text == "":
		return
	var key := Controls.key_name("interact")
	var f := Ui.font("bold")
	var kw := f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var at := mid + Vector2(-(kw + 36 + tw) * 0.5, size.y * 0.17)
	var cap := Rect2(at + Vector2(0, -23), Vector2(kw + 20, 32))
	draw_rect(cap.grow(2), Color(0, 0, 0, 0.5))
	draw_rect(cap, Ui.BONE)
	if p.holding > 0.0:
		draw_rect(Rect2(cap.position, Vector2(cap.size.x * p.holding, cap.size.y)), Ui.AMBER)
	draw_string(f, at + Vector2(10, 0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Ui.INK)
	_word(at + Vector2(kw + 32, 0), text, 21)


## Where a place in the world is on the screen; far outside if behind.
func _spot(cam: Camera3D, at: Vector3) -> Vector2:
	if cam.is_position_behind(at):
		return Vector2(-9999, 0)
	return cam.unproject_position(at) * (size / get_viewport().get_visible_rect().size)


func _marks(cam: Camera3D) -> void:
	var w := hud.world
	if w.player.target:
		var t := w.player.target
		var s := _spot(cam, t.global_position + Vector3(0, t.mark if t.mark > 0.0 else 1.0, 0))
		draw_circle(s, 5.0, Color(0, 0, 0, 0.5))
		draw_circle(s, 3.4, Ui.AMBER)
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
				_diamond(_spot(cam, d.position + Vector3(0, 1.2, 0)), Color(Ui.RED if d.state in [Dead.CHASE, Dead.WINDUP] else Color(1.0, 0.55, 0.4), a), 8.0)
		for i in w.plan.notes.size():
			if not w.st.read.has(i) and w.plan.notes[i].at.distance_to(twice_at) < twice_reach:
				_word(_spot(cam, w.plan.notes[i].at + Vector3(0, 1.3, 0)), "?", 32, Color(Ui.AMBER, a), true)
		for i in w.plan.loot.size():
			if not w.st.taken.has(i) and w.plan.loot[i].at.distance_to(twice_at) < twice_reach:
				_diamond(_spot(cam, w.plan.loot[i].at + Vector3(0, 0.5, 0)), Color(Ui.GREEN, a), 6.0)
	if w.plan and w.st.hour:
		var g := _spot(cam, w.plan.gate + Vector3(0, 2.5, 0))
		_word(g, "GATE  %d m" % int(w.plan.gate.distance_to(w.player.position)), 18, Ui.GREEN, true)
	for f: Friend in w.friends.values():
		if f.state == Player.DOWN:
			_word(_spot(cam, f.position + Vector3(0, 1.4, 0)), "HELP  %d m" % int(f.position.distance_to(w.player.position)), 20, Ui.RED, true)


func _diamond(at: Vector2, c: Color, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), c)
