## Goes over the saved town and lists what is wrong with it: things that hang in the air, stick in one another, stand
## twice in the same place, can be walked through, and ground nobody can get to or away from.
## Run: godot --headless --path . --script tools/map_audit.gd [-- <file for the full list>]
extends SceneTree

const SEEN := 1 << 20                 ## what is only seen, made solid for as long as this runs
const HALF := 200.0
const EVERY := 1.0                    ## metres between two rays that look for walls without a collider
const HEIGHTS := [0.45, 1.0, 1.6]     ## and how high they go
const TILE := 40.0                    ## size of the pieces the walking map is baked in

var _town: Node3D
var _space: PhysicsDirectSpaceState3D
var _found := {}                       # kind -> lines


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_town = (load("res://scenes/world/town.scn") as PackedScene).instantiate()
	_town.set_script(null)                    # only what is saved, nothing that is added at run time
	root.add_child(_town)
	_space = _town.get_world_3d().direct_space_state
	var visuals := _town.get_node("Visuals")
	var props: Array[MeshInstance3D] = []
	for n in visuals.get_children():
		if n is MeshInstance3D and (n.name.begins_with("Chunk_") or n.name.begins_with("Overlay_")):
			_make_solid(n)
		elif n is MeshInstance3D and not n.name.begins_with("Shade_") and not n.name.begins_with("Litter_"):
			props.append(n)
	for i in 4:
		await physics_frame
	_doubles(props)
	for p in props:
		_look_at(p)
	_crowds()
	_containers()
	_walk_through()
	_islands()
	var all := ""
	for kind: String in _found:
		var lines: Array = _found[kind]
		all += "== %s: %d\n%s\n" % [kind, lines.size(), "\n".join(lines)]
		print("%s: %d" % [kind, lines.size()])
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string(all)
		f.close()
	_town.free()
	quit()


func _note(kind: String, what: String, at: Vector3, more := "") -> void:
	if not _found.has(kind):
		_found[kind] = []
	_found[kind].append("%s at (%.1f, %.2f, %.1f) %s" % [what, at.x, at.y, at.z, more])


func _make_solid(mi: MeshInstance3D) -> void:
	var shape := mi.mesh.create_trimesh_shape()
	if shape == null:
		return
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.collision_layer = SEEN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)


static func _kind(n: Node) -> String:
	return String(n.name).rstrip("0123456789")


func _doubles(props: Array[MeshInstance3D]) -> void:
	var known := {}
	for p in props:
		var key := "%s %s" % [p.mesh.resource_path, Vector3i((p.global_position * 5.0).round())]
		if known.has(key):
			_note("doubled", _kind(p), p.global_position)
		known[key] = true


func _box(p: MeshInstance3D, by: float) -> Array:
	var b := p.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = (b.size * p.global_basis.get_scale() + Vector3.ONE * by * 2.0).maxf(0.02)
	return [shape, Transform3D(p.global_basis.orthonormalized(), p.global_transform * b.get_center())]


func _touching(shape: Shape3D, at: Transform3D, mask: int) -> Array[Dictionary]:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = at
	q.collision_mask = mask
	return _space.intersect_shape(q, 24)


func _look_at(p: MeshInstance3D) -> void:
	var b := p.global_transform * p.get_aabb()
	var grown := _box(p, 0.06)
	if _touching(grown[0], grown[1], SEEN | Layers.WORLD).is_empty():
		var down := _space.intersect_ray(PhysicsRayQueryParameters3D.create(b.get_center(), b.get_center() + Vector3.DOWN * 60.0, SEEN | Layers.WORLD))
		_note("floating", _kind(p), b.get_center(), "%.2f m over what is below" % (b.position.y - down.position.y) if down else "nothing below")
	else:
		var under := BoxShape3D.new()
		under.size = Vector3(b.size.x * 0.8, 0.2, b.size.z * 0.8).maxf(0.02)
		if _touching(under, Transform3D(Basis.IDENTITY, Vector3(b.get_center().x, b.position.y - 0.02, b.get_center().z)), SEEN | Layers.WORLD).is_empty():
			_note("held only from the side", _kind(p), b.get_center(), "bottom at %.2f" % b.position.y)
	if b.end.y < 0.0 or b.position.y < -0.45 and b.size.y < 4.0:
		_note("sunk into the ground", _kind(p), b.get_center(), "bottom at %.2f" % b.position.y)
	var narrow := minf(b.size.x, b.size.z)
	if b.position.y < 0.5 and b.size.y > 0.6 and narrow > 0.35:
		var core := BoxShape3D.new()
		core.size = Vector3(b.size.x * 0.5, minf(b.size.y, 1.6) * 0.6, b.size.z * 0.5)
		if _touching(core, Transform3D(Basis.IDENTITY, Vector3(b.get_center().x, b.position.y + minf(b.size.y, 1.6) * 0.5, b.get_center().z)), Layers.WORLD).is_empty():
			_note("no collision", _kind(p), b.get_center(), "%.1f x %.1f x %.1f m" % [b.size.x, b.size.y, b.size.z])


## Trees and whatever else there are hundreds of: each one has to start at the ground.
func _crowds() -> void:
	for m in _town.get_node("Visuals").get_children():
		if not m is MultiMeshInstance3D:
			continue
		var many := (m as MultiMeshInstance3D).multimesh
		var low := many.mesh.get_aabb().position.y
		for i in many.instance_count:
			var at := (m as Node3D).global_transform * many.get_instance_transform(i)
			var foot := at.origin + Vector3.UP * low * at.basis.get_scale().y
			var down := _space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 1.5, foot + Vector3.DOWN * 30.0, SEEN | Layers.WORLD))
			if down and foot.y - down.position.y > 0.12:
				_note("floating", _kind(m), foot, "%.2f m over what is below" % (foot.y - down.position.y))


## Chests, fridges and the like: standing on something, and not inside anything else.
func _containers() -> void:
	for c in _town.get_node("Geometry").get_children():
		if not c.has_method("refill") and not (c.get_script() and "loot_container" in String(c.get_script().resource_path)):
			continue
		for cs: CollisionShape3D in c.find_children("*", "CollisionShape3D", true, false):
			if not cs.shape is BoxShape3D or cs.get_parent() != c:
				continue
			var size := (cs.shape as BoxShape3D).size
			var foot := cs.global_position - Vector3.UP * size.y * 0.5
			var down := _space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.1, foot + Vector3.DOWN * 4.0, SEEN | Layers.WORLD, [c.get_rid()]))
			if down and foot.y - down.position.y > 0.08:
				_note("floating", "container " + _kind(c), foot, "%.2f m over what is below" % (foot.y - down.position.y))
			var core := BoxShape3D.new()
			core.size = (size - Vector3.ONE * 0.24).maxf(0.05)
			for hit in _touching(core, cs.global_transform.orthonormalized(), Layers.WORLD):
				if hit.collider != c:
					_note("stuck in one another", "container " + _kind(c), cs.global_position, "in " + _kind(hit.collider))
					break


## Rays across the town, in both directions: a wall one can see but walk through.
func _walk_through() -> void:
	var holes := {}
	for turn: bool in [false, true]:
		var line := -HALF + 2.0
		while line < HALF - 2.0:
			for y: float in HEIGHTS:
				var from := Vector3(line, y, -HALF + 2.0) if turn else Vector3(-HALF + 2.0, y, line)
				var step := Vector3(0, 0, 1) if turn else Vector3(1, 0, 0)
				var end := from + step * (HALF * 2.0 - 4.0)
				for i in 400:
					var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, SEEN))
					if hit.is_empty():
						break
					var ball := SphereShape3D.new()
					ball.radius = 0.22
					if _touching(ball, Transform3D(Basis.IDENTITY, hit.position), Layers.WORLD).is_empty():
						var cell := Vector3i(floori(hit.position.x / 2.0), 0, floori(hit.position.z / 2.0))
						if not holes.has(cell):
							holes[cell] = [hit.position, 0, {}]
						holes[cell][1] += 1
						holes[cell][2][y] = true
					from = hit.position + step * 0.05
			line += EVERY
	for cell: Vector3i in holes:
		var h: Array = holes[cell]
		if h[2].size() >= 2:                      # taller than something one steps over
			_note("walk-through scenery", "%d rays" % h[1], h[0], "at " + ", ".join(h[2].keys().map(func(y: float) -> String: return "%.1f m" % y)))


## Parts of the walkable ground that aren't connected to Main Street. Polygons belong together when they share an edge,
## and across the border between two tiles when their edges lie next to one another.
func _islands() -> void:
	var up: Array[int] = []               # polygon -> another one of the same part
	var mids: Array[Vector3] = []
	var sizes: Array[float] = []
	var borders := {}                     # line between two tiles -> edges on it: [from, to, height, polygon]
	for region: NavigationRegion3D in _town.get_node("Navigation").get_children():
		var mesh := region.navigation_mesh
		var v := mesh.get_vertices()
		var edges := {}
		for i in mesh.get_polygon_count():
			var p := mesh.get_polygon(i)
			var me := up.size()
			up.append(me)
			var mid := Vector3.ZERO
			var area := 0.0
			for k in p.size():
				mid += v[p[k]] / p.size()
				if k > 0 and k < p.size() - 1:
					area += (v[p[k]] - v[p[0]]).cross(v[p[k + 1]] - v[p[0]]).length() * 0.5
				var a := p[k]
				var b := p[(k + 1) % p.size()]
				var edge := Vector2i(mini(a, b), maxi(a, b))
				if edges.has(edge):
					up[_top(up, me)] = _top(up, edges[edge])
				edges[edge] = me
				for axis in [0, 2]:
					var line := roundf(v[a][axis] / TILE) * TILE
					if absf(v[a][axis] - line) < 0.16 and absf(v[b][axis] - line) < 0.16:
						var key := Vector2(axis, line)
						if not borders.has(key):
							borders[key] = []
						borders[key].append([minf(v[a][2 - axis], v[b][2 - axis]), maxf(v[a][2 - axis], v[b][2 - axis]), (v[a].y + v[b].y) * 0.5, me])
			mids.append(mid)
			sizes.append(area)
	for key: Vector2 in borders:
		var list: Array = borders[key]
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in list.size():
			for k in range(i + 1, list.size()):
				if list[k][0] > list[i][1] - 0.3:
					break
				if absf(list[k][2] - list[i][2]) < 0.35:
					up[_top(up, list[i][3])] = _top(up, list[k][3])
	var parts := {}
	for i in up.size():
		var t := _top(up, i)
		if not parts.has(t):
			parts[t] = [0.0, mids[i]]
		parts[t][0] += sizes[i]
	var biggest := 0.0
	for t: int in parts:
		biggest = maxf(biggest, parts[t][0])
	print("walkable: %d polygons in %d parts, the biggest has %.0f square metres" % [up.size(), parts.size(), biggest])
	for t: int in parts:
		if parts[t][0] < biggest and parts[t][0] > 0.6:
			_note("cut off ground" if parts[t][1].y < 0.8 else "cut off, higher up", "%.1f square metres" % parts[t][0], parts[t][1])


static func _top(up: Array[int], i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i
