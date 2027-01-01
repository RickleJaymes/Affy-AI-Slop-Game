## Draws what changes all the time: crosshair, health, ammo, friends, marks, and the Director's numbers on F3.
class_name HudDraw
extends Control

var hud: Hud
var world: World
var scores := false
var pulse := 0.0
var reveal := 0.0
var _hit := 0.0
var _hit_kind := 0
var _arcs: Array = []                   ## [from, time left]
var _health := 100.0
var _gap := 8.0
var _bump := 0.0                        ## the crosshair jumps with a shot
var _team_high := 0.0
var _fade := {}


func hit(kind: int) -> void:
	if kind == 4:
		_hit_kind = 4
	elif _hit <= 0.0 or kind in [2, 5] or _hit_kind not in [2, 5]:
		_hit_kind = kind
	_hit = 0.26 if kind in [2, 5] else 0.14


func kick(much: float) -> void:
	_bump = maxf(_bump, 5.0 + much * 16.0)


func hurt(from: Vector3) -> void:
	_arcs.append([from, 1.0])
	if _arcs.size() > 6:
		_arcs.pop_front()


## How far up the friends' list goes, for what stands on top of it.
func team_top() -> float:
	return 96.0 + _team_high


func _process(delta: float) -> void:
	_hit = maxf(_hit - delta, 0.0)
	_bump *= exp(-13.0 * delta)
	pulse = maxf(pulse - delta * 0.5, 0.0)
	reveal = maxf(reveal - delta, 0.0)
	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i][1] -= delta
		if _arcs[i][1] <= 0.0:
			_arcs.remove_at(i)


func _text(at: Vector2, text: String, size: int, color: Color, align := 0, kind := "bold") -> float:
	var f := Ui.font(kind)
	var s := Ui.pt(size)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var p := at - Vector2(w * [0.0, 0.5, 1.0][align], 0)
	draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 5, Color(0, 0, 0, 0.6 * color.a))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, color)
	return w


func _draw() -> void:
	if world == null or world.player == null or hud.panel_kind in ["results", "paper", "bench", "board", "mirror", "radio"]:
		return
	var p := world.player
	_people(p)
	_marks(p)
	if p.state == Survivor.DEAD or p.state == Survivor.WAITING:
		_dead(p)
	else:
		_cross(p)
		_self(p)
		_prompt(p)
		_trouble(p)
		_guns(p)
	_objective()
	_team(p)
	_hurt(p)
	if scores:
		_scores()
	if hud.director_on:
		_director()


func _bar(at: Vector2, size: Vector2, u: float, color: Color, extra := 0.0, extra_color := Color.WHITE) -> void:
	draw_rect(Rect2(at - Vector2(2, 2), size + Vector2(4, 4)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(size.x * clampf(u, 0.0, 1.0), size.y)), color)
	if extra > 0.0:
		draw_rect(Rect2(at + Vector2(size.x * clampf(u, 0.0, 1.0), 0), Vector2(size.x * minf(extra, 1.0 - clampf(u, 0.0, 1.0)), size.y)), extra_color)


static func tone(u: float) -> Color:
	return Ui.good() if u > 0.55 else Ui.careful() if u > 0.25 else Ui.bad()

# --- Oneself ---------------------------------------------------------------------------------------------------------------------------------

func _cross(p: Player) -> void:
	var c := size * 0.5
	if _hit > 0.0:
		var col := Color(1, 1, 1, 0.95) if _hit_kind in [0, 1] else Ui.bad() if _hit_kind in [2, 5] else Color(0.6, 0.65, 0.7) if _hit_kind == 3 else Color(0.3, 0.7, 1.0)
		var r := 7.0 + _hit * (44.0 if _hit_kind in [2, 5] else 26.0)
		for a in 4:
			var d := Vector2.from_angle(PI / 4 + a * PI / 2)
			draw_line(c + d * r, c + d * (r + (9.0 if _hit_kind in [1, 2, 5] else 6.0)), Color(0, 0, 0, 0.5), 4.0)
			draw_line(c + d * r, c + d * (r + (9.0 if _hit_kind in [1, 2, 5] else 6.0)), col, 2.4 if _hit_kind in [2, 5] else 1.8)
		if _hit_kind == 5:
			draw_arc(c, r - 3.0, 0, TAU, 20, col, 1.8)
	if not Settings.get_value("crosshair") or not Arsenal.is_gun(p.held()) and p.mount.is_empty() or p.cased != &"" or p.held_by > 0 or p.healing() >= 0.0:
		if not Arsenal.is_gun(p.held()):
			draw_circle(c, 2.2, Color(0, 0, 0, 0.5))
			draw_circle(c, 1.4, Color(1, 1, 1, 0.8))
		return
	var px := size.y * 0.5 / tan(deg_to_rad(p.cam.fov * 0.5)) * tan(deg_to_rad(p.spread()))
	_gap = lerpf(_gap, px, 0.35)
	var g := clampf(_gap + _bump, 3.0, 130.0)
	var white := Color(1, 1, 1, 0.85)
	if int(Arsenal.of(p.held()).get("pellets", 1)) > 1:
		draw_arc(c, g, 0, TAU, 40, Color(0, 0, 0, 0.35), 3.5)
		draw_arc(c, g, 0, TAU, 40, white, 1.5)
		draw_circle(c, 1.5, white)
		return
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN] + ([] if p.aiming() > 0.5 else [Vector2.UP]):
		draw_line(c + d * g, c + d * (g + 8.0), Color(0, 0, 0, 0.45), 3.5)
		draw_line(c + d * g, c + d * (g + 8.0), white, 1.7)
	if p.aiming() > 0.5:
		draw_circle(c, 1.3, white)


func _self(p: Player) -> void:
	var at := Vector2(34, size.y - 58)
	var down := p.state == Survivor.DOWN
	_health = lerpf(_health, p.hp, 0.25)
	var most := 100.0 if down else p.most
	var c := Ui.bad() if down else tone((p.hp + p.temp) / most)
	_bar(at, Vector2(250, 17), _health / most, c, p.temp / most, Color(c.lightened(0.4), 0.65))
	_text(at + Vector2(262, 17), "%d" % maxi(ceili(p.hp + p.temp), 0), 27, Color.WHITE)
	_text(at + Vector2(0, -9), Data.CAST[p.id].name, 15, Data.CAST[p.id].color)
	for i in Data.DOWNS - 1:                                # how often one may still go down
		var x := at.x + 250 - i * 15.0 - 6
		draw_circle(Vector2(x, at.y - 13), 4.6, Color(0, 0, 0, 0.55))
		draw_circle(Vector2(x, at.y - 13), 3.2, Ui.bad() if p.downs > i else Color(1, 1, 1, 0.22))
	if p.rush > 0.0:
		_text(at + Vector2(0, 38), "ADRENALINE %d" % ceili(p.rush), 14, Ui.careful())


func _guns(p: Player) -> void:
	var right := size.x - 34
	var y := size.y - 42
	if not p.mount.is_empty():
		_text(Vector2(right, y), "[%s] let go" % Controls.key_name("interact"), 17, Ui.BONE, 2)
		_bar(Vector2(right - 160, y - 42), Vector2(160, 12), p.gun_heat, Ui.careful() if p.gun_heat < 0.75 else Ui.bad())
		return
	if p.cased != &"":
		_text(Vector2(right, y), "[%s] put it down" % Controls.key_name("swap"), 17, Ui.BONE, 2)
		return
	var g := p.gun()
	if Arsenal.is_gun(p.held()):
		var low := p.rounds() <= int(g.mag) * 0.25
		var spare := "%d" % p.spare if p.slot == 0 and p.state == Survivor.UP else "∞"
		var w := _text(Vector2(right, y), spare, 24, Ui.DIM, 2)
		_text(Vector2(right - w - 12, y), "%d" % p.rounds(), 46, Ui.bad() if low else Color.WHITE, 2, "title")
	_text(Vector2(right, y - 46), Arsenal.title(p.held()), 15, Ui.DIM, 2)
	if not world.fight():
		return
	var x := right
	var yy := y - 82.0
	for i: Array in [["ability", Data.CAST[p.id].ability, 1.0 - p.wait / float(Data.CAST[p.id].wait), p.show_time], ["gadget", Arsenal.title(p.kit.gadget) + (" x%d" % p.gadgets if p.gadgets > 1 else "") if p.kit.get("gadget", &"") != &"" else "", 1.0, 0.0], ["heal", Arsenal.title(p.kit.medical) if p.kit.get("medical", &"") != &"" else "", 1.0, 0.0]]:
		if i[1] == "":
			continue
		var ready: bool = i[2] >= 1.0
		var col := Ui.BONE if ready else Color(Ui.DIM, 0.7)
		var kw := _text(Vector2(x, yy), "[%s]" % Controls.key_name(i[0]), 15, Ui.AMBER if ready else col, 2)
		var tw := _text(Vector2(x - kw - 8, yy), i[1], 16, col, 2)
		if not ready:
			draw_rect(Rect2(x - kw - 8 - tw, yy + 5, tw, 3), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(x - kw - 8 - tw, yy + 5, tw * i[2], 3), Ui.AMBER)
		yy -= 25.0 * maxf(float(Settings.get_value("text_size")), 1.0)
	if p.tired > 0.05:                                       # shoves that are left
		var n := p.shoves_left()
		var most := 5 if world.bonus(&"bunny") else 4
		for k in most:
			var q := size * 0.5 + Vector2((k - (most - 1) * 0.5) * 13.0, 46)
			draw_circle(q, 4.0, Color(0, 0, 0, 0.45))
			draw_circle(q, 2.8, Color(1, 1, 1, 0.8) if k < n else Ui.bad())


func _ring(c: Vector2, u: float, color := Ui.AMBER) -> void:
	draw_arc(c, 21, 0, TAU, 40, Color(0, 0, 0, 0.5), 6.0)
	draw_arc(c, 21, -PI / 2, -PI / 2 + TAU * clampf(u, 0.0, 1.0), 40, color, 4.0)


func _prompt(p: Player) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.6)
	var text := ""
	var sub := ""
	if p.healing() >= 0.0:
		_ring(c - Vector2(0, 46), p.healing())
		_text(c, "Using %s" % Arsenal.title(p.kit.medical), 19, Color.WHITE, 1)
		return
	if p.mate:
		var n := world.name_of(p.mate.pid)
		text = {"up": "Help %s up", "pull": "Pull %s up", "jump": "Bring %s back", "free": "Pull %s loose"}[p.mate_need] % n
		sub = "hold"
	elif p.target:
		text = p.target.prompt
		sub = p.target.sub
		if p.target.hold > 0.25 and sub == "":
			sub = "hold"
		var at := p.target.global_position + Vector3(0, p.target.mark, 0)
		if not p.cam.is_position_behind(at):
			var q := p.cam.unproject_position(at) * size / get_viewport_rect().size
			draw_circle(q, 5.5, Color(0, 0, 0, 0.5))
			draw_circle(q, 3.6, Ui.AMBER)
	else:
		var f := p.heal_target()
		if f:
			text = "Heal %s" % world.name_of(f.pid)
			_key_line(c, "heal", text, "")
		return
	if p.using > 0.0:
		_ring(c - Vector2(0, 48), p.using)
	_key_line(c, "interact", text, sub)


func _key_line(c: Vector2, action: String, text: String, sub: String) -> void:
	var f := Ui.font("bold")
	var k := Controls.key_name(action)
	var ks := f.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.pt(19)).x
	var ts := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.pt(21)).x
	var wide := ks + ts + 34
	var x := c.x - wide * 0.5
	draw_rect(Rect2(x, c.y - 21, ks + 18, 28), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(x, c.y - 21, ks + 18, 28), Ui.AMBER, false, 2.0)
	_text(Vector2(x + 9, c.y), k, 19, Ui.AMBER)
	_text(Vector2(x + ks + 32, c.y), text, 21, Color.WHITE)
	if sub != "":
		_text(Vector2(c.x, c.y + 26), sub, 15, Ui.DIM, 1)


## Down, held, hanging: what it is and who can help.
func _trouble(p: Player) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.74)
	var helped: bool = world.helped.has(p.pid)
	var alone := world._alone(p.pid)
	if p.held_by > 0:
		var z: Zed = world.horde.all.get(p.held_by)
		var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
		_text(c, "%s HAS YOU" % String(Zed.KINDS[z.kind].name if z else "SOMETHING").to_upper(), 30, Color(Ui.bad(), beat), 1, "title")
		if alone:
			_text(c + Vector2(0, 28), "Nobody's left to help. Hold [%s] to fight it off" % Controls.key_name("interact"), 18, Color.WHITE, 1)
			if p.using > 0.0:
				_ring(c + Vector2(0, 62), p.using)
		else:
			_text(c + Vector2(0, 28), "A friend has to shoot it, shove it or pull you loose", 18, Color.WHITE, 1)
	elif p.state == Survivor.DOWN:
		_text(c, "YOU'RE DOWN", 30, Ui.bad(), 1, "title")
		_text(c + Vector2(0, 28), "Somebody is helping you" if helped else "Hold [%s] to patch yourself up" % Controls.key_name("heal") if p.can_save_self() else "Keep shooting. A friend can get you up" if not alone else "", 18, Color.WHITE, 1)
		if p.can_save_self() and p.healing() > 0.0:
			_ring(c + Vector2(0, 62), p.healing())
	elif p.state == Survivor.HANG:
		_text(c, "HANG ON", 30, Ui.bad(), 1, "title")
		_bar(c + Vector2(-100, 14), Vector2(200, 9), p.grip_left(), Ui.careful())
		_text(c + Vector2(0, 46), "Somebody is pulling you up" if helped else "A friend can pull you up", 18, Color.WHITE, 1)


func _dead(p: Player) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.78)
	var w := world.watchable(p.spectate)
	_text(c, "YOU'RE DEAD" if p.state == Survivor.DEAD else "YOU'RE LOCKED IN SOMEWHERE AHEAD", 30, Ui.bad(), 1, "title")
	_text(c + Vector2(0, 28), "You'll turn up again further on" if p.state == Survivor.DEAD else "Your friends have to let you out", 18, Color.WHITE, 1)
	if w:
		_text(c + Vector2(0, 54), "Watching %s    [%s] next" % [world.name_of(w.pid), Controls.key_name("attack")], 15, Ui.DIM, 1)


func _hurt(p: Player) -> void:
	var c := size * 0.5
	for a: Array in _arcs:
		var d: Vector3 = a[0] - p.position
		if Vector2(d.x, d.z).length() < 0.3:
			continue
		var ang := atan2(d.x, -d.z) + p.cam.yaw - PI / 2
		draw_arc(c, 120, ang - 0.28, ang + 0.28, 14, Color(Ui.bad(), a[1] * 0.85), 7.0)
	var low := 1.0 - clampf(p.health() / 32.0, 0.0, 1.0) if p.state == Survivor.UP else 0.7 if p.state in [Survivor.DOWN, Survivor.HANG] else 0.0
	var much := maxf(low * 0.55, clampf(0.35 - p.since_hurt, 0.0, 0.35) * 0.8)
	much = maxf(much, pulse * 0.25)
	if p.held_by > 0:
		much = maxf(much, 0.6)
	if much > 0.01 and size.x > 400.0 and size.y > 400.0:
		var e := 150.0
		var bad := Color(Ui.bad().darkened(0.35), much)
		var no := Color(bad, 0.0)
		for q: Array in [[Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, e), Vector2(0, e)], [Vector2(0, size.y), size, Vector2(size.x, size.y - e), Vector2(0, size.y - e)], [Vector2.ZERO, Vector2(0, size.y), Vector2(e, size.y), Vector2(e, 0)], [Vector2(size.x, 0), size, Vector2(size.x - e, size.y), Vector2(size.x - e, 0)]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([bad, bad, no, no]))

# --- The others --------------------------------------------------------------------------------------------------------------------------------------

func _team(p: Player) -> void:
	_team_high = 0.0
	var k := maxf(float(Settings.get_value("text_size")), 1.0)
	var y := size.y - 108
	for s: Survivor in world.people.values():
		if s.pid == p.pid:
			continue
		var c := world.color_of(s.pid)
		var dead := s.state in [Survivor.DEAD, Survivor.WAITING]
		if world.fight():
			_bar(Vector2(34, y - 7), Vector2(150, 7), 0.0 if dead else (s.hp - s.temp) / s.most if s.state == Survivor.UP else s.hp / 100.0, tone(s.hp / s.most) if s.state == Survivor.UP else Ui.bad(), s.temp / s.most if s.state == Survivor.UP else 0.0, Color(1, 1, 1, 0.45))
		var word := "dead" if s.state == Survivor.DEAD else "locked in" if s.state == Survivor.WAITING else "GRABBED" if s.held_by > 0 else "DOWN" if s.state == Survivor.DOWN else "HANGING" if s.state == Survivor.HANG else ""
		var w := _text(Vector2(34, y - 13), world.name_of(s.pid), 15, Color(c, 0.5) if dead else c)
		if word != "":
			_text(Vector2(44 + w, y - 13), word, 15, Ui.bad() if not dead else Ui.DIM)
		elif world.fight():
			var x := 194.0
			for i: Array in [[s.medical, "✚", Ui.bad().lightened(0.3)], [s.gadget, "◆", Ui.careful()]]:
				if i[0] != &"":
					x += _text(Vector2(x, y + 1), i[1], 14, i[2]) + 5.0
		y -= 33.0 * k
		_team_high += 33.0 * k


## Names over heads, and their shape through walls.
func _people(p: Player) -> void:
	for s: Survivor in world.people.values():
		if s.pid == p.pid or s.node == null or s.state == Survivor.WAITING:
			continue
		var b: Body = s.node.body
		var trouble := s.held_by > 0 or s.state in [Survivor.DOWN, Survivor.HANG]
		var c := Ui.bad() if trouble else world.color_of(s.pid)
		if Settings.get_value("outlines") and world.fight() and s.state != Survivor.DEAD:
			if not b.mesh.material_overlay or _fade.get(s.pid) != c:
				b.mesh.material_overlay = Gear.xray(c)
				_fade[s.pid] = c
		elif b.mesh.material_overlay:
			b.mesh.material_overlay = null
		var at: Vector3 = (s.node as Node3D).position + Vector3(0, 2.05 if s.state == Survivor.UP else 1.3, 0)
		var d := at.distance_to(world.eye())
		if p.cam.is_position_behind(at):
			if trouble:
				_edge(p, at, c, world.name_of(s.pid))
			continue
		var q := p.cam.unproject_position(at) * size / get_viewport_rect().size
		if trouble or s.state == Survivor.DEAD and s.shut_in < 0 and p.kit.get("medical") == &"paddles":
			if Rect2(Vector2(40, 40), size - Vector2(80, 80)).has_point(q):
				_text(q, "%s  %dm" % ["DOWN" if s.state == Survivor.DOWN else "GRABBED" if s.held_by else "HANGING" if s.state == Survivor.HANG else "dead", d], 17, c, 1)
			else:
				_edge(p, at, c, world.name_of(s.pid))
		elif d < 26.0 or not world.fight():
			_text(q, world.name_of(s.pid), 14, Color(c, clampf((30.0 - d) / 10.0, 0.0, 0.8)), 1)
	if reveal > 0.0:
		for id: int in world.pieces.items:
			var t: Thing = world.pieces.items[id]
			if t.global_position.distance_to(world.eye()) < 45.0:
				_diamond(p, t.global_position + Vector3(0, 0.3, 0), Ui.AMBER, "")


func _edge(p: Player, at: Vector3, c: Color, text: String) -> void:
	var d := at - p.cam.global_position
	var l := p.cam.global_basis.inverse() * d
	var way := Vector2(l.x, -l.y * 0.5 + (0.6 if l.z > 0 else 0.0) * absf(l.z)).normalized()
	var q := size * 0.5 + way * minf(size.y * 0.4, 380.0)
	if way.length_squared() < 0.5:
		return
	draw_colored_polygon(PackedVector2Array([q + way * 15, q + way.orthogonal() * 8, q - way.orthogonal() * 8]), c)
	_text(q - way * 16 + Vector2(0, 5), text, 14, c, 1)


func _diamond(p: Player, at: Vector3, c: Color, text: String) -> void:
	if p.cam.is_position_behind(at):
		return
	var q := p.cam.unproject_position(at) * size / get_viewport_rect().size
	if not Rect2(Vector2(-40, -40), size + Vector2(80, 80)).has_point(q):      # right beside the camera it's a million pixels away
		return
	draw_colored_polygon(PackedVector2Array([q + Vector2(0, -9), q + Vector2(7, 0), q + Vector2(0, 9), q + Vector2(-7, 0)]), Color(0, 0, 0, 0.5))
	draw_colored_polygon(PackedVector2Array([q + Vector2(0, -6), q + Vector2(4.5, 0), q + Vector2(0, 6), q + Vector2(-4.5, 0)]), c)
	if text != "":
		_text(q + Vector2(0, -15), text, 15, c, 1)


func _marks(p: Player) -> void:
	for m: Dictionary in hud.pings:
		var at: Vector3 = m.at
		if m.zed != 0:
			if not world.horde.all.has(m.zed):
				m.left = 0.0
				continue
			at = (world.horde.all[m.zed] as Zed).position + Vector3(0, 2.1, 0)
		_diamond(p, at, world.color_of(m.pid), "%s%dm" % [m.text + "  " if m.text != "" else "", int(at.distance_to(p.position))])


func _objective() -> void:
	var o: Array = world.level.objective()
	if o[0] == "":
		return
	_text(Vector2(34, 52), o[0], 21, Color.WHITE)
	if o[1] != "":
		_text(Vector2(34, 76), o[1], 16, Ui.AMBER)


## Held down: who one is, what one can do and carries, what the others do for everybody, and how everybody is doing.
func _scores() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	var p := world.player
	var k := maxf(float(Settings.get_value("text_size")), 1.0)
	var brief := k > 1.1                                           # big letters: names only for what one carries
	var c: Dictionary = Data.CAST[p.id]
	var wide := minf((size.x - 130.0) / 3.0, 520.0)
	var tall := minf(size.y - 90.0, 700.0 * minf(k, 1.25))
	var x := size.x * 0.5 - wide * 1.5 - 12.0
	var top := (size.y - tall) * 0.5
	var mid := x + wide + 12.0
	var right := mid + wide + 12.0
	for r: float in [x, mid, right]:
		draw_rect(Rect2(r, top, wide, tall), Color(Ui.INK, 0.93))
	draw_rect(Rect2(x, top, wide, 4), c.color)
	draw_rect(Rect2(mid, top, wide, 4), c.color)
	draw_rect(Rect2(right, top, wide, 4), Ui.AMBER)
	# Oneself
	var pad := 24.0
	var w := wide - pad * 2.0
	x += pad
	var y := top + 46.0 * minf(k, 1.2)
	var lv: Array = Game.level_of(int(Game.profile.xp.get(p.id, 0)))
	_text(Vector2(x, y), String(c.name).to_upper(), 34, c.color, 0, "title")
	_text(Vector2(x + w, y), "Level %d" % lv[0], 19, Ui.BONE, 2)
	draw_rect(Rect2(x + w - 120, y + 8, 120, 4), Color(1, 1, 1, 0.15))
	draw_rect(Rect2(x + w - 120, y + 8, 120.0 * lv[1] / lv[2], 4), Ui.AMBER)
	y += 42.0 * k
	var ready := p.wait <= 0.0
	_text(Vector2(x, y), "[%s]  %s" % [Controls.key_name("ability"), c.ability], 21, Ui.AMBER)
	_text(Vector2(x + w, y), "Ready" if ready else "%d s" % ceili(p.wait), 17, Ui.good() if ready else Ui.DIM, 2)
	y = _para(Vector2(x, y), "%s Every %d s." % [c.ability_text, c.wait], w, 17) + 30.0 * k
	_text(Vector2(x, y), c.passive, 21, Ui.AMBER)
	_text(Vector2(x + w, y), "Always on", 17, Ui.DIM, 2)
	y = _para(Vector2(x, y), c.passive_text, w, 17) + 30.0 * k
	_text(Vector2(x, y), c.team, 21, Ui.AMBER)
	_text(Vector2(x + w, y), "Helps the whole team", 17, Ui.DIM, 2)
	y = _para(Vector2(x, y), c.team_text, w, 17) + 20.0 * k
	draw_rect(Rect2(x, y, w, 1), Color(1, 1, 1, 0.16))
	y += 28.0 * k
	for i: Array in [["first", p.kit.get("primary", &"")], ["second", p.kit.get("secondary", &"")], ["heal", p.kit.get("medical", &"")], ["gadget", p.kit.get("gadget", &"") if p.gadgets > 0 else &""]]:
		if y > top + tall - 14.0:
			break
		var what: StringName = i[1]
		_text(Vector2(x, y), "[%s]" % Controls.key_name(i[0]), 17, Ui.AMBER if what != &"" else Ui.DIM)
		if what == &"":
			_text(Vector2(x + 46 * k, y), "nothing", 17, Ui.DIM)
			y += 27.0 * k
			continue
		_text(Vector2(x + 46 * k, y), Arsenal.title(what), 18, Color.WHITE)
		y = y + 27.0 * k if brief else _para(Vector2(x + 46, y - 2), Arsenal.of(what).text, w - 46, 15, Ui.DIM) + 23.0
	# What one has earned
	x = mid + pad
	y = top + 46.0 * minf(k, 1.2)
	_text(Vector2(x, y), "PERKS", 34, c.color, 0, "title")
	var left := Game.unpicked(p.id)
	if left > 0:
		_text(Vector2(x + w, y), "%d to pick in the Yard" % left, 16, Ui.AMBER, 2)
	y += 34.0 * k
	var any := false
	for lv_ in range(1, Growth.MOST + 1):
		var id := Game.perk(p.id, lv_)
		if id == &"" or y > top + tall - 30.0:
			continue
		any = true
		_text(Vector2(x, y), Growth.TEXT[id][0], 17, Ui.AMBER)
		y = y + 24.0 * k if brief else _para(Vector2(x, y - 3), Growth.TEXT[id][1], w, 15) + 21.0
	if not any:
		y = _para(Vector2(x, y), "None yet. You pick them at the mirror in the Yard, one per level.", w, 16, Ui.DIM) + 30.0 * k
	var bought := Arsenal.parts_of(p.kit).map(func(n: StringName) -> String: return Growth.PARTS[n].name)
	for id: StringName in Game.profile.gear:
		bought.append(Growth.GEAR[id].name)
	if not bought.is_empty() and y < top + tall - 50.0:
		draw_rect(Rect2(x, y - 6, w, 1), Color(1, 1, 1, 0.16))
		_text(Vector2(x, y + 22 * k), "Bought", 17, Ui.DIM)
		_para(Vector2(x, y + 24 * k), ", ".join(bought), w, 16)
	# The team
	x = right + pad
	y = top + 46.0 * minf(k, 1.2)
	_text(Vector2(x, y), "YOUR TEAM", 34, Ui.BONE, 0, "title")
	y += 36.0 * k
	var cols: Array = [[w - 270.0, "Kills", "kills"], [w - 180.0, "Specials", "specials"], [w - 80.0, "Heads", "heads"], [w, "Saves", "saves"]]
	for i: Array in cols:
		_text(Vector2(x + i[0], y), i[1], 14, Ui.DIM, 2)
	y += 27.0 * k
	for s: Survivor in world.people.values():
		var n: Dictionary = world.st.score.get(s.pid, {})
		_text(Vector2(x, y), world.name_of(s.pid).left(18) + ("" if s.pid > 0 else "  (computer)"), 18, world.color_of(s.pid))
		for i: Array in cols:
			_text(Vector2(x + i[0], y), "%d" % n.get(i[2], 0), 18, Color.WHITE, 2)
		y += 28.0 * k
	draw_rect(Rect2(x, y - 8, w, 1), Color(1, 1, 1, 0.16))
	y += 24.0 * k
	_text(Vector2(x, y), "What you all get from each other", 17, Ui.DIM)
	y += 30.0 * k
	var had := {}
	for s: Survivor in world.people.values():
		if had.has(s.who) or y > top + tall - 24.0:
			continue
		had[s.who] = true
		var o: Dictionary = Data.CAST[s.who]
		var tw := _text(Vector2(x, y), o.team, 18, Ui.AMBER)
		_text(Vector2(x + tw + 10, y), o.name, 15, o.color)
		y = y + 27.0 * k if brief or world.people.size() > 5 else _para(Vector2(x, y), o.team_text, w, 16) + 28.0


## Text over as many lines as it takes, under `at`. Returns where the last one is.
func _para(at: Vector2, text: String, wide: float, points: int, color := Ui.BONE) -> float:
	var f := Ui.font("text")
	var s := Ui.pt(points)
	var high := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, s).y
	draw_multiline_string(f, at + Vector2(0, f.get_ascent(s) + 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, wide, s, -1, color)
	return at.y + high + 5.0

# --- F3 -----------------------------------------------------------------------------------------------------------------------------------------------------

func _director() -> void:
	var d := world.director
	var at := Vector2(size.x - 440, 90)
	draw_rect(Rect2(at - Vector2(16, 26), Vector2(440, 250 + world.people.size() * 24)), Color(0, 0, 0, 0.72))
	if Net.guest:
		_text(at, "The Director runs at the host", 17, Ui.DIM)
		return
	var c: Color = [Ui.careful(), Ui.bad(), Color(0.9, 0.55, 0.4), Ui.good()][d.phase]
	_text(at, "DIRECTOR", 16, Ui.DIM)
	_text(at + Vector2(110, 0), Director.PHASES[d.phase] + ("  + EVENT " + str(d.event.wave) if not d.event.is_empty() else ""), 20, c)
	_text(at + Vector2(400, 0), "%ds" % d.phase_time, 16, Ui.DIM, 2)
	var z := world.horde
	var rows := ["zombies %d / %d   after you %d   asleep %d   still coming %d" % [z.count(), d.most_alive(), z.hunting(), z.count() - z.hunting(), d.pending],
		"specials %d   bosses %d   bodies drawn %d" % [z.specials().size(), z.bosses().size(), z.fallen.size()],
		"next horde %ds   next special %ds" % [d.next_horde, d.next_special],
		"peak ends in %.1f   quiet ends in %d" % [maxf(d.peak_left, 0.0) if d.phase == Director.PEAK else 0.0, d.relax_left if d.phase == Director.RELAX else 0],
		"front %dm   back %dm   of %dm" % [d.lead, d.tail, world.level.length],
		"doing %+.2f   standing round %ds   music %d" % [d.form, d.idle, d.music],
		"frame %.1f ms   fps %d" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Engine.get_frames_per_second()]]
	var y := 26.0
	for r: String in rows:
		_text(at + Vector2(0, y), r, 15, Ui.BONE, 0, "text")
		y += 21.0
	y += 14.0
	for s: Survivor in world.people.values():
		_text(at + Vector2(0, y), world.name_of(s.pid), 15, world.color_of(s.pid))
		_bar(at + Vector2(140, y - 11), Vector2(180, 11), s.stress, Ui.good().lerp(Ui.bad(), s.stress))
		_text(at + Vector2(330, y), "%.2f  %dm" % [s.stress, s.along], 14, Ui.DIM)
		y += 24.0
