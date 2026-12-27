## How far one can run in a straight line, in every part of the town: sweeps a body over the saved map in 24 directions from
## every third metre of open ground, and prints the longest ways. What is wanted: a turn, a detour or a choice every 40 m.
## Run: godot --headless --path . --script tools/run_audit.gd [-- <file for the picture>]
extends SceneTree

const HALF := 196.0
const EVERY := 4.0
const WAYS := 24
const FAR := 140.0
const LONG := 40.0
const APART := 14.0                   ## runs that start and end closer than this to a longer one are the same one

var _space: PhysicsDirectSpaceState3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var town := (load("res://scenes/world/town.scn") as PackedScene).instantiate()
	town.set_script(null)
	root.add_child(town)
	_space = town.get_world_3d().direct_space_state
	for i in 4:
		await physics_frame
	var body := SphereShape3D.new()
	body.radius = 0.38
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = Layers.WORLD
	var runs := []
	var open := {}
	var long := {}
	for x in range(int(-HALF / EVERY), int(HALF / EVERY) + 1):
		for z in range(int(-HALF / EVERY), int(HALF / EVERY) + 1):
			var at := Vector3(x * EVERY, 0.75, z * EVERY)
			q.transform = Transform3D(Basis.IDENTITY, at)
			q.motion = Vector3.ZERO
			if not _space.intersect_shape(q, 1).is_empty():
				continue
			var part := _part(at)
			open[part] = open.get(part, 0) + 1
			var best := 0.0
			for i in WAYS / 2:
				var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / WAYS)
				var ends := []
				for s: float in [1.0, -1.0]:
					q.motion = way * s * FAR
					ends.append(at + way * s * FAR * _space.cast_motion(q)[0])
				var length: float = ends[0].distance_to(ends[1])
				best = maxf(best, length)
				if length > LONG:
					runs.append([length, ends[0], ends[1], part])
			if best > LONG:
				long[part] = long.get(part, 0) + 1
	runs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var kept := []
	for r: Array in runs:
		var same := false
		for o: Array in kept:
			if o[3] == r[3] and _near(r[1], o) + _near(r[2], o) < APART:
				same = true
				break
		if not same:
			kept.append(r)
	var parts := open.keys()
	parts.sort()
	for p: int in parts:
		var own := kept.filter(func(r: Array) -> bool: return r[3] == p)
		print("part %d %s: %d%% of the open ground lies on a run over %d m, %d runs, longest:" % [p, SectorMap.NAMES[p - 1] if p > 0 else "?", 100 * long.get(p, 0) / open[p], LONG, own.size()])
		for r: Array in own.slice(0, 6):
			print("    %5.1f m  (%.0f, %.0f) to (%.0f, %.0f)" % [r[0], r[1].x, r[1].z, r[2].x, r[2].z])
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_draw(args[0], kept)
	town.free()
	quit()


## The same as Sectors.of, which needs the running game.
static func _part(at: Vector3) -> int:
	for a: Array in SectorMap.AREAS:
		if at.x >= a[1] and at.x < a[1] + a[3] and at.z >= a[2] and at.z < a[2] + a[4]:
			return a[0]
	return 9


static func _near(p: Vector3, run: Array) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, run[1], run[2]))


## The map from above at body height, what is solid in white, with the long runs in red.
func _draw(file: String, runs: Array) -> void:
	const SIZE := 1600
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var scale := SIZE / 400.0
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = Layers.WORLD
	for y in SIZE:
		for x in SIZE:
			ray.from = Vector3(x / scale - 200.0, 2.4, y / scale - 200.0)
			ray.to = ray.from + Vector3.DOWN * 1.9
			ray.hit_from_inside = true
			img.set_pixel(x, y, Color(0.75, 0.75, 0.72) if not _space.intersect_ray(ray).is_empty() else Color(0.09, 0.1, 0.09))
	for r: Array in runs:
		var n := int(r[0] * scale)
		for i in n:
			var p: Vector3 = (r[1] as Vector3).lerp(r[2], float(i) / n)
			var c := Vector2i(int((p.x + 200.0) * scale), int((p.z + 200.0) * scale))
			if Rect2i(0, 0, SIZE, SIZE).has_point(c):
				img.set_pixelv(c, Color(0.9, 0.2, 0.12).lerp(Color(0.95, 0.7, 0.2), clampf(1.0 - (r[0] - 40.0) / 60.0, 0.0, 1.0)))
	img.save_png(file)
