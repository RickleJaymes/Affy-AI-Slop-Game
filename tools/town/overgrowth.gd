## What the years did after the town was built: weeds wherever nobody treads, ivy, cracks, leaves, rain and moss on the walls.
## Comes last and feels its way with rays, so that it stands on what is really there. Nothing here is solid. Its own dice.
extends RefCounted

const PlantPatch := preload("res://scenes/world/plant_patch.gd")
const CHUNK := 40.0
const HALF := 196.0

var k: RefCounted
var land: RefCounted
var space: PhysicsDirectSpaceState3D
var dice := RandomNumberGenerator.new()
var clumps := FastNoiseLite.new()
var _plants := {"weeds": {}, "ivy": {}}


func build(kit: RefCounted, p_land: RefCounted, layout: RefCounted, p_space: PhysicsDirectSpaceState3D) -> void:
	k = kit
	land = p_land
	space = p_space
	dice.seed = 808
	clumps.seed = 12
	clumps.frequency = 0.09
	k.begin("Overgrowth", Transform3D.IDENTITY)
	_feet()
	_curbs()
	_roads()
	_houses(layout.b.footprints)
	for kind: String in _plants:
		var n := 0
		for c: Vector2i in _plants[kind]:
			var mi := PlantPatch.new()
			mi.name = "%s_%d_%d" % [kind.capitalize(), c.x, c.y]
			mi.mesh = _mesh(kind)
			mi.transforms = PlantPatch.pack(_plants[kind][c])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 58.0 + CHUNK * 0.7
			mi.add_to_group("weeds", true)
			k.add(k.visuals, mi)
			n += _plants[kind][c].size()
		print("overgrowth: %d %s in %d groups" % [n, kind, _plants[kind].size()])


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## The ground under a spot in the open; empty when there is a roof over it.
func _open(x: float, z: float) -> Dictionary:
	var hit := _ray(Vector3(x, 14.0, z), Vector3(x, -1.0, z))
	return hit if hit and hit.position.y < 0.35 and hit.normal.y > 0.8 else {}


func _grow(kind: String, at: Vector3, basis: Basis) -> void:
	var c := Vector2i(floori(at.x / CHUNK), floori(at.z / CHUNK))
	if not _plants[kind].has(c):
		_plants[kind][c] = []
	_plants[kind][c].append(Transform3D(basis, at))


func _weed(x: float, z: float, y: float, size: float) -> void:
	if land._reserved.has(Vector2i(floori(x), floori(z))):
		size *= 0.45                              # nothing may be lost in there
	var s := size * dice.randf_range(0.7, 1.35)
	_grow("weeds", Vector3(x, y - 0.03, z), Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(s, s * dice.randf_range(0.8, 1.25), s)))


## At the foot of whatever stands around: houses, fences, barriers, the big wall.
func _feet() -> void:
	var moss := 0
	for i in 46000:
		var x := dice.randf_range(-HALF - 2.5, HALF + 2.5)
		var z := dice.randf_range(-HALF - 2.5, HALF + 2.5)
		var turn := dice.randf() * TAU
		var on := clumps.get_noise_2d(x, z)
		if on < -0.3:
			continue
		var ground := _open(x, z)
		if not ground:
			continue
		var from: Vector3 = ground.position + Vector3.UP * 0.22
		for q in 4:
			var d := Vector3(cos(turn + q * PI * 0.5), 0, sin(turn + q * PI * 0.5))
			var hit := _ray(from, from + d * 0.75)
			if not hit or absf(hit.normal.y) > 0.4:
				continue
			var foot: Vector3 = hit.position + hit.normal * dice.randf_range(0.06, 0.2)
			_weed(foot.x, foot.z, ground.position.y, 0.5 + 0.5 * maxf(on, 0.0))
			if dice.randf() < 0.8:
				var beside: Vector3 = foot + hit.normal.cross(Vector3.UP) * dice.randf_range(-0.5, 0.5)
				_weed(beside.x, beside.z, ground.position.y, 0.3)
			var up: Dictionary = _ray(from + Vector3.UP * 0.7, from + Vector3.UP * 0.7 + d * 0.8)
			if dice.randf() < 0.3 and up and absf(hit.normal.y) < 0.05 and up.normal.dot(hit.normal) > 0.99:
				moss += 1
				var w := dice.randf_range(0.9, 1.8)
				if _flat_wall(hit.position - Vector3.UP * 0.2, hit.normal, w * 0.5, 0.75):
					k.mark(Vector3(hit.position.x, ground.position.y + 0.4, hit.position.z) + hit.normal * 0.022, Vector2(w, 0.82), 0.0, 5, Color(1, 1, 1, dice.randf_range(0.45, 0.85)), _upright(hit.normal))
			break
	print("overgrowth: %d patches of moss" % moss)


## Stands a mark up against a wall that faces `n`.
func _upright(n: Vector3) -> Basis:
	var x := Vector3.UP.cross(n).normalized()
	return Basis(x, n, x.cross(n))


## Whether a wall goes on flat to both sides and up: no window, no corner, no step.
func _flat_wall(at: Vector3, n: Vector3, half: float, high: float) -> bool:
	var x := Vector3.UP.cross(n).normalized()
	for s: float in [-1.0, 0.0, 1.0]:
		for y: float in [0.12, high]:
			var p := at + x * s * half + Vector3.UP * y
			var hit := _ray(p + n * 0.35, p - n * 0.05)
			if not hit or absf(n.dot(p - hit.position)) > 0.02:
				return false
	return true


## Along the kerbs and in the joints of the pavement.
func _curbs() -> void:
	for i in 1500:
		var side := 1.0 if i % 2 else -1.0
		var along := dice.randf_range(5.5, 73.0) * (1.0 if dice.randf() < 0.5 else -1.0)
		var off: float = [4.02, 4.02, 7.14, 5.6, 4.6][dice.randi() % 5]
		var p := Vector2(along, off * side) if i % 5 < 3 else Vector2(off * side, clampf(along, -46, 40))
		if clumps.get_noise_2d(p.x * 1.7, p.y * 1.7) < 0.02:
			continue
		var ground := _open(p.x, p.y)
		if ground:
			_weed(p.x, p.y, ground.position.y, 0.2 if off > 4.1 and off < 7.0 else 0.32)
	for i in 420:                                     # and where the roads have split
		var on_main := i % 3 != 0
		var a := dice.randf_range(-190, 190)
		var o := dice.randf_range(-3.9, 3.9)
		var p := Vector2(a, o) if on_main else Vector2(o, a)
		if clumps.get_noise_2d(p.x * 2.0, p.y * 2.0) < 0.2:
			continue
		var ground := _open(p.x, p.y)
		if ground and ground.position.y < 0.03:
			_weed(p.x, p.y, 0.0, 0.26)


func _roads() -> void:
	var put := func(cell: int, count: int, size: Callable, spread: float, alpha: Vector2, turned: bool) -> void:
		for i in count:
			var on_main := dice.randf() < 0.6
			var a := dice.randf_range(-150, 150)
			var o := dice.randf_range(-spread, spread)
			var p := Vector3(a, 0, o) if on_main else Vector3(o, 0, a)
			var s: Vector2 = size.call()
			var yaw := (0.0 if on_main else PI * 0.5) + (dice.randf() * TAU if turned else dice.randfn(0.0, 0.16))
			var r := Basis(Vector3.UP, yaw)
			var clear := true
			for c: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var q := p + r * Vector3(c.x * s.x * 0.4, 0, c.y * s.y * 0.4)
				var hit := _ray(q + Vector3.UP * 3.0, q - Vector3.UP)
				clear = clear and hit and hit.position.y < 0.03
			if clear:
				k.mark(p + Vector3.UP * (0.021 + 0.0004 * (i % 9)), s, yaw, cell, (Color(0.5, 0.5, 0.5) if cell == 7 else Color.WHITE) * Color(1, 1, 1, dice.randf_range(alpha.x, alpha.y)))
	put.call(0, 130, func() -> Vector2: return Vector2.ONE * dice.randf_range(1.8, 3.8), 2.6, Vector2(0.7, 1.0), true)
	put.call(1, 130, func() -> Vector2: return Vector2(dice.randf_range(4, 8), dice.randf_range(2, 3)), 2.8, Vector2(0.8, 1.0), false)
	put.call(1, 60, func() -> Vector2: return Vector2(dice.randf_range(4, 6.5), 2.4), 1.2, Vector2(0.8, 1.0), true)
	put.call(7, 56, func() -> Vector2: return Vector2(dice.randf_range(0.7, 1.7), dice.randf_range(0.6, 1.3)), 3.2, Vector2(0.9, 1.0), true)
	put.call(6, 70, func() -> Vector2: return Vector2.ONE * dice.randf_range(0.8, 2.0), 3.0, Vector2(0.4, 0.8), true)
	put.call(2, 26, func() -> Vector2: return Vector2(dice.randf_range(6, 13), 2.6), 1.6, Vector2(0.5, 0.9), false)
	for i in 230:                                     # leaves lie where the wind drops them: in the gutter and in corners
		var side := 1.0 if i % 2 else -1.0
		var a := dice.randf_range(-110, 110)
		var on_main := i % 5 < 3
		var p := Vector3(a, 0, 3.72 * side) if on_main else Vector3(3.72 * side, 0, clampf(a, -46, 92))
		var ground := _open(p.x, p.z)
		if ground and ground.position.y < 0.03:
			k.mark(p + Vector3.UP * 0.026, Vector2(dice.randf_range(0.9, 2.4), dice.randf_range(0.45, 0.62)), 0.0 if on_main else PI * 0.5, 3, Color(1, 1, 1, 1) * dice.randf_range(0.75, 1.0))


## Rain under the eaves, leaves in the lee, and ivy on walls that nobody has touched for years.
func _houses(footprints: Array) -> void:
	var runs := 0
	for f: Dictionary in footprints:
		var r := Basis(Vector3.UP, f.yaw)
		var half: Vector2 = f.size * 0.5
		var overgrown := dice.randf() < 0.4
		for side: Array in [[Vector3.BACK, half.y, half.x], [Vector3.FORWARD, half.y, half.x], [Vector3.RIGHT, half.x, half.y], [Vector3.LEFT, half.x, half.y]]:
			var n: Vector3 = r * side[0]
			var x := Vector3.UP.cross(n).normalized()
			for i in ceili(side[2] * 0.7):
				var at: Vector3 = f.pos + n * side[1] + x * dice.randf_range(-side[2] + 0.8, side[2] - 0.8)
				var w := dice.randf_range(0.7, 1.7)
				var h := dice.randf_range(0.9, 1.9)
				var top: float = f.height - 0.12
				var hit := _ray(at + n * 1.0 + Vector3.UP * (top - 0.3), at - n * 0.5 + Vector3.UP * (top - 0.3))
				if not hit or hit.normal.dot(n) < 0.99:
					continue
				var wall: Vector3 = hit.position
				if _flat_wall(wall - Vector3.UP * (h - 0.3), n, w * 0.45, h - 0.15):
					runs += 1
					k.mark(wall + Vector3.UP * (0.3 - h * 0.5) + n * 0.02, Vector2(w, h), 0.0, 4, Color(1, 1, 1, dice.randf_range(0.5, 0.95)), _upright(n))
			if dice.randf() < 0.55:
				var at: Vector3 = f.pos + n * (side[1] + 0.35) + x * dice.randf_range(-side[2], side[2])
				var ground := _open(at.x, at.z)
				if ground:
					k.mark(ground.position + Vector3.UP * 0.03, Vector2(dice.randf_range(1.2, 2.6), 0.75), 0.0 if absf(n.z) > 0.7 else PI * 0.5, 3, Color(1, 1, 1, 1))
			if overgrown and dice.randf() < 0.5:
				_climb(f.pos + n * side[1] + x * dice.randf_range(-side[2], side[2]) * 0.85, n, x, f.height)
	print("overgrowth: %d runs of rain" % runs)


func _climb(at: Vector3, n: Vector3, x: Vector3, height: float) -> void:
	var wide := dice.randf_range(0.8, 2.6)
	var high := dice.randf_range(0.5, 1.0) * height
	var step := 0.55
	for i in range(floori(-wide / step), ceili(wide / step) + 1):
		var reach := high * (1.0 - pow(absf(i * step) / (wide + 0.4), 2.0)) * dice.randf_range(0.7, 1.1)
		var y := 0.0
		while y < reach:
			var p := at + x * (i * step + dice.randf_range(-0.15, 0.15)) + Vector3.UP * (y + 0.35)
			var hit := _ray(p + n * 0.9, p - n * 0.4)
			y += 0.5
			if not hit or hit.normal.dot(n) < 0.98:
				continue
			var s := dice.randf_range(0.8, 1.15)
			var foot: Vector3 = hit.position + n * dice.randf_range(0.03, 0.09) - Vector3.UP * 0.45
			_grow("ivy", foot, Basis(x, Vector3.UP, n) * Basis(Vector3.BACK, dice.randf_range(-0.35, 0.35)) * Basis(Vector3.RIGHT, dice.randf_range(-0.04, 0.1)).scaled(Vector3(s, s, s)))


## Weeds: three cards through one another. Ivy: a single one, bent a little.
func _mesh(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turns := 3 if kind == "weeds" else 1
	for i in turns:
		var r := Basis(Vector3.UP, PI * i / turns)
		var n := r.z
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			st.set_normal(n)
			st.set_uv(Vector2(lerpf(0.01, 0.99, q.x), lerpf(0.995, 0.01, q.y)))
			st.add_vertex(r * Vector3(q.x - 0.5, q.y, 0))
	st.set_material(load("res://assets/materials/town_%s.tres" % kind))
	return st.commit()
