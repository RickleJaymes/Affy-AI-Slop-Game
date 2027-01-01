## What every street of this town has in common: its colours, lamps, signs and stains, what hangs on walls, things to shoot for
## fun, safe rooms, and how the crew gets to say something about it.
class_name Street
extends Level

const ROAD := [Color(0.25, 0.26, 0.28), Color(0.28, 0.28, 0.3), Color(0.22, 0.23, 0.26)]
const LOT := [Color(0.3, 0.3, 0.31), Color(0.33, 0.325, 0.32), Color(0.27, 0.27, 0.29)]
const CONC := Color(0.5, 0.49, 0.47)
const DARK := Color(0.13, 0.13, 0.14)
const STEEL := Color(0.46, 0.48, 0.5)
const WOOD := Color(0.46, 0.33, 0.21)
const PAPER := Color(0.9, 0.87, 0.77)
# The motel
const TEAL := Color(0.38, 0.55, 0.53)
const CREAM := Color(0.82, 0.74, 0.58)
const CORAL := Color(0.78, 0.4, 0.3)
# The laundromat
const BRICK := Color(0.47, 0.26, 0.2)
const MINT := Color(0.62, 0.74, 0.66)
# The diner
const CHROME := Color(0.66, 0.68, 0.7)
const RED := Color(0.66, 0.16, 0.13)
const SODIUM := Color(1.0, 0.66, 0.32)
const PINK := Color(1.0, 0.35, 0.55)
const AQUA := Color(0.35, 0.9, 0.88)
const WARM := Color(1.0, 0.8, 0.55)
const COLD := Color(0.75, 0.88, 1.0)


var s := {}                                        ## what has happened here; kept in world.st.level
var _passed := {}
var _eggs_at: Array[Node3D] = []
var _egg := {}

# --- Lamps, signs, stains -------------------------------------------------------------------------------------------------------------------------------

func _door(id: int, a: Vector3, b: Vector3, color: Color, state := 0, glass := false) -> void:
	world.pieces.door(id, a, b, color, state, glass)


## A lamp on a wall or a ceiling that can be seen as well.
func _bulb(at: Vector3, color: Color, energy := 1.6, reach := 7.5, flicker := false, long := 0.0) -> void:
	shine(at, Vector3(maxf(long, 0.22), 0.07, 0.16), color, 1.3)
	lamp(at - Vector3(0, 0.25, 0), color, energy * 0.48, reach, flicker)


## Letters made of light tubes: the sign and the light it throws.
func _neon(text: String, at: Vector3, yaw: float, size: float, color: Color, energy := 1.8, reach := 9.0, flicker := false) -> void:
	sign_text(text, at, yaw, size, color, true, 110.0)
	lamp(at + Basis(Vector3.UP, yaw) * Vector3(0, -0.2, 0.9), color, energy, reach, flicker)


## A picture in a frame, a poster, a notice: what hangs on walls. `yaw`: where it looks (0 = +z).
func _hang(at: Vector3, yaw: float, wide := 0.7, high := 0.5, a := Color(0.5, 0.62, 0.6), b := Color(0.3, 0.4, 0.3), frame := WOOD) -> void:
	_s.at = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _s.rand(-0.05, 0.05)), at)
	_s.box(Vector3(0, 0, 0.02), Vector3(wide + 0.1, high + 0.1, 0.03), frame)
	_s.box(Vector3(0, high * 0.14, 0.04), Vector3(wide, high * 0.72, 0.01), a)
	_s.box(Vector3(0, -high * 0.36, 0.04), Vector3(wide, high * 0.28, 0.01), b)
	_s.box(Vector3(wide * 0.2, high * 0.05, 0.046), Vector3(wide * 0.16, high * 0.24, 0.01), b.lightened(0.25))
	_s.at = Transform3D.IDENTITY


func _clock(at: Vector3, yaw: float) -> void:
	_s.at = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2), at)
	_s.disc(Vector3.ZERO, 0.24, 0.06, DARK, 12)
	_s.at = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2), at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.02))
	_s.disc(Vector3.ZERO, 0.21, 0.05, PAPER, 12)
	_s.at = Transform3D(Basis(Vector3.UP, yaw), at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.05))
	_s.box(Vector3(0, 0.06, 0), Vector3(0.02, 0.13, 0.01), DARK)
	_s.box(Vector3(0.05, -0.03, 0), Vector3(0.1, 0.02, 0.01), DARK)
	_s.at = Transform3D.IDENTITY


func _lines(x: float, z0: float, z1: float, y: float, dashed := true, color := Color(0.72, 0.7, 0.62)) -> void:
	var z := z0
	while z < z1:
		deco(Vector3(x, y + 0.016, z + (1.1 if dashed else 1.45)), Vector3(0.13, 0.012, 2.2 if dashed else 2.9), color.darkened(_s.rand(0, 0.25)))
		z += 5.2 if dashed else 2.95


func _stain(at: Vector3, wide: float) -> void:
	for i in 5:                                                    # one big blot and what dripped around it
		var size := wide * (0.42 if i == 0 else _s.rand(0.06, 0.2))
		var c := at + (Vector3.ZERO if i == 0 else Vector3(_s.rand(-0.7, 0.7) * wide, 0, _s.rand(-0.7, 0.7) * wide)) + Vector3(0, 0.022 + 0.002 * i, 0)
		var rim := PackedVector3Array()
		for k in 11:
			var a := TAU * k / 11.0
			rim.append(c + Vector3(cos(a), 0, sin(a)) * size * _s.rand(0.55, 1.0) * (1.25 if k % 4 == 0 else 1.0))
		for k in 11:
			_s.tri(c, rim[(k + 1) % 11], rim[k], Color(0.2, 0.025, 0.025))

# --- What lies beyond ----------------------------------------------------------------------------------------------------------------------------

## Ground (x0, z0, x1, z1 each), the town with somebody's lights still on, and the wall behind all of it. `end`: where the map ends.
func town_beyond(lands: Array, end: float, seed_: int) -> void:
	section("far")
	for r: Array in lands:
		_s.box(Vector3((r[0] + r[2]) * 0.5, -0.9, (r[1] + r[3]) * 0.5), Vector3(r[2] - r[0], 1.0, r[3] - r[1]), Color(0.15, 0.17, 0.17))
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var near := maxf(absf(bounds.position.x), bounds.end.x) + 12.0
	for i in 74:
		var side := i % 3
		var p := Vector3(r.randf_range(-130, 130), 0, r.randf_range(end - 74, end - 42)) if side == 0 else Vector3(r.randf_range(near, near + 72) * (1 if side == 1 else -1), 0, r.randf_range(end - 10, 30))
		var h := r.randf_range(7, 24) * (1.5 if i % 11 == 0 else 1.0)
		var w := Vector3(r.randf_range(9, 20), h, r.randf_range(9, 18))
		var c: Color = [Color(0.2, 0.2, 0.24), Color(0.25, 0.2, 0.2), Color(0.18, 0.21, 0.23)][i % 3]
		deco(p + Vector3(0, h * 0.5 - 0.5, 0), w, c)
		deco(p + Vector3(w.x * 0.2, h + 0.5, 0), Vector3(3, 2.4, 3), c.darkened(0.15))
		for k in int(h * 0.5):
			if r.randf() < 0.3:
				var y := r.randf_range(2, h - 1.5)
				if side == 0:
					shine(p + Vector3(r.randf_range(-0.42, 0.42) * w.x, y, w.z * 0.5), Vector3(1.0, 1.3, 0.1), Color(0.95, 0.66, 0.34), 0.45)
				else:
					shine(p + Vector3(-signf(p.x) * w.x * 0.5, y, r.randf_range(-0.42, 0.42) * w.z), Vector3(0.1, 1.3, 1.0), Color(0.95, 0.66, 0.34), 0.45)
	section("great_wall")
	for i in 30:
		var x := -290.0 + i * 20.0
		for y in 5:
			deco(Vector3(x, 10.0 + y * 20.0, end - 122.0), Vector3(19.7, 19.6, 8), Color(0.25, 0.26, 0.31).darkened(0.05 * ((i * 3 + y) % 4)))
		if i % 3 == 0:
			deco(Vector3(x, 104, end - 121), Vector3(7, 9, 9), Color(0.2, 0.21, 0.25))
			shine(Vector3(x, 110, end - 117), Vector3(1.4, 1.4, 1.4), Color(1.0, 0.16, 0.1), 1.6)


## Something rings that was meant to keep people out.
func shop_alarm(at: Vector3, secs: float) -> void:
	var l := Build.lamp_light(self, at, Color(1.0, 0.2, 0.12), 2.6, 11.0)
	for i in int(secs / 0.5):
		if not is_inside_tree():
			return
		l.visible = i % 2 == 0
		if i % 2 == 0:
			Sound.at("klaxon", at, -8.0, 15.0, 1.35, 0.0)
		await get_tree().create_timer(0.5).timeout
	l.queue_free()

# --- Things to shoot for fun -------------------------------------------------------------------------------------------------------------------

## `many` of `places` get one. Which ones are left is in world.st.eggs.
func eggs(mesh: String, kind: String, places: Array, many: int, name_: String, title: String, text: String, size := 1.0) -> void:
	_egg = {"kind": kind, "many": many, "name": name_, "title": title, "text": text}
	var left := range(places.size())
	for i in many:
		var n := Node3D.new()
		n.position = places[left.pop_at(rng.randi() % left.size())]
		n.rotation.y = rng.randf() * TAU
		n.scale = Vector3.ONE * size
		add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = Props.get_mesh(mesh)
		n.add_child(m)
		var b := Build.solid(n, Vector3(0.3, 0.36, 0.34), Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0)), Build.THINGS)
		b.set_meta("shot", "%s%d" % [kind, i])
		_eggs_at.append(n)


func _pop(i: int) -> void:
	_eggs_at[i].visible = false
	for b in _eggs_at[i].find_children("*", "StaticBody3D", true, false):
		(b as StaticBody3D).collision_layer = 0


func on_shot(id: Variant, pid: int) -> void:
	if _egg.is_empty() or not String(id).begins_with(_egg.kind):
		return
	var i := int(String(id).trim_prefix(_egg.kind))
	if i < _egg.many and i not in world.st.eggs:
		Net.tell("egg", [i, pid])


## What all of them know. Maps call it for what they don't know themselves.
func on_tell(what: String, a: Array) -> void:
	if what != "egg" or a[0] in world.st.eggs:
		return
	world.st.eggs.append(a[0])
	Fx.burst(self, _eggs_at[a[0]].position + Vector3(0, 0.2, 0), Color(0.7, 0.68, 0.66), 14, 3.0, 0.06, 0.6)
	Sound.at("lamp_out", _eggs_at[a[0]].position, -4.0, 7.0, 1.5)
	_pop(a[0])
	if world.st.eggs.size() == _egg.many:
		var n := int(60 * Data.PAY[world.level_no])
		Game.bank(n)
		world.hud.banner(_egg.title, _egg.text)
		world.hud.gain(n, a[1])
		Sound.ui("reward", -10.0)
	else:
		world.hud.note("%s  %d of %d" % [_egg.name, world.st.eggs.size(), _egg.many])


func catch_up() -> void:
	for i: int in world.st.eggs:
		_pop(i)

# --- Safe rooms ----------------------------------------------------------------------------------------------------------------------------------

## How many of those who can still walk are in there: [in, all].
func count_in(room: AABB) -> Array:
	var n := 0
	var all := 0
	for p: Survivor in world.people.values():
		if p.in_play():
			all += 1
			n += 1 if room.has_point(p.at + Vector3(0, 0.3, 0)) else 0
	return [n, all]


## Everybody is inside, and its door is shut. (Looked at a few times a second.)
func all_in(room: AABB, door_id := -1) -> bool:
	if Engine.get_physics_frames() % 10 != 0:
		return false
	var c := count_in(room)
	return c[1] > 0 and c[0] == c[1] and (door_id < 0 or world.st.doors.get(door_id, 1) == 0)


func room_line(room: AABB, text: String, last := "Shut the door") -> Array:
	var c := count_in(room)
	if c[1] > 0 and c[0] == c[1]:
		return [last, ""]
	return [text, "%d of %d inside" % c]


## For those the computer plays: into the room, and the last one shuts the door.
func room_goal(room: AABB, at: Vector3, door_id: int, by_door: Vector3) -> Dictionary:
	var c := count_in(room)
	if c[0] == c[1]:
		return {"thing": world.pieces.doors[door_id].thing, "at": by_door}
	return {"at": at, "near": 1.5, "rush": true}

# --- Talk -------------------------------------------------------------------------------------------------------------------------------------------

func _say(key: String, after := 0.0) -> void:
	if _passed.has(key):
		return
	_passed[key] = true
	await get_tree().create_timer(after).timeout
	for i in 20:                                                        # not in the middle of a fight
		if not is_inside_tree() or world.over:
			return
		if world.director.engaged() < 3 and world.director.phase != Director.PEAK:
			break
		await get_tree().create_timer(1.5).timeout
	world.banter(key, 0)


func _say_now(key: String) -> void:
	_passed[key] = true
	world.banter(key, 0)
