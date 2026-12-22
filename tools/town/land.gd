## Ground, hills, painted ground mask, forest and the map picture for the HUD.
extends RefCounted

const WORLD := 440.0         ## metres covered by the mask
const MASK := 1540           ## pixels (3.5 per metre)
const LAND := 640.0
const STEP := 5.0
const TREE_CHUNK := 48.0

var k: RefCounted
var half := 200.0
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var mask: Image
var crowns: Array[Vector3] = []   ## tree positions for the map picture
var _reserved := {}          # 1 m cells around markers
var keep_out: Image          ## where no tree may stand (low resolution)


func build(kit: RefCounted, layout: RefCounted, p_half: float) -> void:
	k = kit
	half = p_half
	rng.seed = 77
	noise.seed = 5
	noise.frequency = 0.018
	k.begin("Land", Transform3D.IDENTITY)
	_paint(layout.areas)
	_ground()
	_forest(layout)
	_edge()
	_map_picture(layout)


func height_at(x: float, z: float) -> float:
	var out := maxf(absf(x), absf(z)) - (half + 1.0)
	if out <= 0.0:
		return 0.0
	# Roads run out through dips in the hills.
	var road := minf(absf(x), absf(z))
	var dip := smoothstep(6.0, 45.0, road)
	var t := smoothstep(0.0, 75.0, out)
	return t * (7.0 + 24.0 * (noise.get_noise_2d(x, z) * 0.5 + 0.5)) * lerpf(0.16, 1.0, dip) + noise.get_noise_2d(x * 4, z * 4) * 0.8 * smoothstep(0.0, 12.0, out)


# ---------------------------------------------------------------- ground mask

## R = bare dirt, G = grass height, both 0..1. B = built over: 0.5 road or hard floor, 1 wooden floor
## (only used to pick footstep sounds and impacts).
func _paint(areas: Array[Dictionary]) -> void:
	mask = Image.create(MASK, MASK, false, Image.FORMAT_RGB8)
	mask.fill(Color(0.08, 0.62, 0))
	keep_out = Image.create(int(WORLD), int(WORLD), false, Image.FORMAT_L8)
	for kind in ["field", "dirt", "mud", "clear"]:
		for a in areas:
			if a.kind == kind:
				_paint_area(a)
	mask.save_png("res://assets/town/ground_mask.png")


func _paint_area(a: Dictionary) -> void:
	var scale := MASK / WORLD
	var soft: float = {"field": 2.5, "dirt": 1.6, "mud": 1.8, "clear": 0.35}[a.kind]
	var h: Vector2 = a.size * 0.5
	var reach := h.length() + soft
	var c := Vector2(a.pos.x, a.pos.z)
	var turn := Transform2D(a.yaw, Vector2.ZERO)     # world -> area space
	if absf(a.yaw) < 0.001:
		reach = 0.0
	var ex := Vector2(reach, reach) if reach > 0.0 else h + Vector2(soft, soft)
	var from := ((c - ex + Vector2.ONE * WORLD * 0.5) * scale).floor().max(Vector2.ZERO)
	var to := ((c + ex + Vector2.ONE * WORLD * 0.5) * scale).ceil().min(Vector2.ONE * MASK)
	for y in range(int(from.y), int(to.y)):
		for x in range(int(from.x), int(to.x)):
			var p := turn * (Vector2(x + 0.5, y + 0.5) / scale - Vector2.ONE * WORLD * 0.5 - c)
			var d := p.abs() - h
			var outside := Vector2(maxf(d.x, 0), maxf(d.y, 0)).length() + minf(maxf(d.x, d.y), 0.0)
			var w := 1.0 - smoothstep(-soft, soft, outside)
			if w <= 0.0:
				continue
			var old := mask.get_pixel(x, y)
			match a.kind:
				"field":
					old.g = lerpf(old.g, 1.0, w)
				"dirt":
					old.r = lerpf(old.r, 0.85, w)
					old.g = lerpf(old.g, 0.22, w)
				"mud":
					old.r = lerpf(old.r, 1.0, w)
					old.g = lerpf(old.g, 0.0, w)
				"clear":
					old.g = lerpf(old.g, 0.0, w)
					if w > 0.5 and h.x * h.y > 10.0:
						old.b = 1.0 if a.get("wood", false) else 0.5
			mask.set_pixel(x, y, old)
	if a.kind != "field":
		var f := (c - ex - Vector2.ONE * 1.8 + Vector2.ONE * WORLD * 0.5).max(Vector2.ZERO)
		var t := (c + ex + Vector2.ONE * 1.8 + Vector2.ONE * WORLD * 0.5).min(Vector2.ONE * WORLD)
		for y in range(int(f.y), int(t.y)):
			for x in range(int(f.x), int(t.x)):
				var p := (turn * (Vector2(x + 0.5, y + 0.5) - Vector2.ONE * WORLD * 0.5 - c)).abs() - h
				if maxf(p.x, p.y) < 1.8:
					keep_out.set_pixel(x, y, Color.WHITE)


func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(LAND / STEP)
	for z in n + 1:
		for x in n + 1:
			var p := Vector3(x * STEP - LAND * 0.5, 0, z * STEP - LAND * 0.5)
			p.y = height_at(p.x, p.z)
			var e := 2.0
			st.set_normal(Vector3(height_at(p.x - e, p.z) - height_at(p.x + e, p.z), 2 * e, height_at(p.x, p.z - e) - height_at(p.x, p.z + e)).normalized())
			st.add_vertex(p)
	for z in n:
		for x in n:
			var a := z * (n + 1) + x
			for i: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(i)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/terrain.gdshader")
	for id in ["grass", "dirt"]:
		m.set_shader_parameter(id + "_albedo", load("res://assets/textures/%s_albedo.jpg" % id))
		m.set_shader_parameter(id + "_normal", load("res://assets/textures/%s_normal.jpg" % id))
	m.set_shader_parameter("clouds", load("res://assets/textures/detail.png"))
	if ResourceLoader.exists("res://assets/town/ground_mask.png"):
		m.set_shader_parameter("mask", load("res://assets/town/ground_mask.png"))
	m.set_shader_parameter("world_size", WORLD)
	ResourceSaver.save(m, "res://assets/materials/terrain.tres")
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	mi.material_override = load("res://assets/materials/terrain.tres")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add(k.visuals, mi)
	k.collide(Vector3(half * 2 + 40, 1.0, half * 2 + 40), Vector3(0, -0.5, 0), &"grass")


# ---------------------------------------------------------------- forest

func _blocked(x: float, z: float) -> bool:
	if _reserved.has(Vector2i(floori(x), floori(z))):
		return true
	var h := WORLD * 0.5
	return absf(x) < h - 1 and absf(z) < h - 1 and keep_out.get_pixel(int(x + h), int(z + h)).r > 0.5


## Nothing grows on or right next to a marked spot: jobs, pages, loot and people need to be reached.
func _reserve(markers: Node3D) -> void:
	for m: Node3D in markers.get_children():
		for x in range(-3, 4):
			for z in range(-3, 4):
				if x * x + z * z <= 9:
					_reserved[Vector2i(floori(m.position.x) + x, floori(m.position.z) + z)] = true


func _forest(layout: RefCounted) -> void:
	_reserve(layout.markers)
	var groups := {}          # [species, chunk] -> transforms
	var solid := []
	var cells := {}
	var place := func(id: String, x: float, z: float, scl: float, trunk: float) -> void:
		var spot := Vector2i(floori(x / 2.2), floori(z / 2.2))
		if trunk > 0.0 and cells.has(spot):
			return
		cells[spot] = true
		var chunk := TREE_CHUNK if absf(x) < half and absf(z) < half else 115.0
		var key := [id, Vector2i(floori(x / chunk), floori(z / chunk)), chunk]
		if not groups.has(key):
			groups[key] = []
		var y := height_at(x, z)
		groups[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(scl, scl * rng.randf_range(0.9, 1.15), scl)), Vector3(x, y - 0.05, z)))
		if trunk > 0.0:
			crowns.append(Vector3(x, 0, z))
		if trunk > 0.0 and absf(x) < half and absf(z) < half:
			solid.append([Vector3(x, 0, z), trunk * scl])
	var pines: Array[String] = ["pine_a", "pine_b", "pine_a", "pine_c"]
	# Woods around the town and between the outlying places, with clearings.
	for i in 15000:
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		var edge := maxf(absf(x) / 88.0, absf(z) / 96.0)
		var clump := noise.get_noise_2d(x * 1.6, z * 1.6)
		var dense := clampf(0.5 + clump * 2.2, 0.05, 1.0) if edge > 1.25 else 1.0
		if _blocked(x, z) or edge + clump * 0.35 < 1.0 or rng.randf() > 0.3 * dense:
			continue
		if x < -150 and z > -90 and z < -20:          # the swamp
			place.call("dead_tree", x, z, rng.randf_range(0.7, 1.2), 0.28)
			continue
		if rng.randf() < 0.12:
			place.call("oak_a", x, z, rng.randf_range(0.8, 1.15), 0.32)
		else:
			place.call(pines[rng.randi() % 4], x, z, rng.randf_range(0.75, 1.25), 0.27)
	# Hills outside: scenery only.
	for i in 5600:
		var x := rng.randf_range(-half - 100, half + 100)
		var z := rng.randf_range(-half - 100, half + 100)
		if maxf(absf(x), absf(z)) < half + 3.0 or minf(absf(x), absf(z)) < 9.0 or rng.randf() > 0.75:
			continue
		place.call(pines[rng.randi() % 3], x, z, rng.randf_range(0.9, 1.5), 0.2)
	# Street and garden trees
	for q: Array in [["oak_a", -52, 8.6], ["oak_b", -73, 12], ["oak_a", 64, 7.6 + 1.6], ["oak_b", -8.6, 42], ["oak_a", -20, 50], ["oak_b", -4.6 - 6, 66], ["dead_tree", 11, 44], ["oak_a", -52, -56.8 - 3], ["oak_b", -30, -71],
			["oak_a", -72, -70], ["oak_b", 9.5, -62], ["dead_tree", 31, -60], ["oak_a", 54.6, -69], ["oak_b", 74, -70], ["oak_a", -52.6, -33], ["oak_b", -30, -34.5], ["oak_a", 30.8, -33], ["dead_tree", 53, -32.5], ["oak_b", 10, -36],
			["dead_tree", -72, 34], ["oak_a", -46, 38], ["oak_b", -30, 88], ["oak_a", -54, 88], ["oak_a", 14, 70], ["oak_b", 66, 84], ["dead_tree", -86, 12], ["oak_b", -34, 46], ["oak_a", 78, 16], ["oak_b", -8.4, 20 + 60]]:
		if not _blocked(q[1], q[2]):
			place.call(q[0], q[1], q[2], rng.randf_range(0.85, 1.1), 0.32)
	# Bushes along walls, fences and in the woods
	for i in 2400:
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		if _blocked(x, z) or rng.randf() > (0.8 if maxf(absf(x), absf(z)) > 78 else 0.25):
			continue
		place.call("bush", x, z, rng.randf_range(0.7, 1.5), 0.0)
	var tallest := {"bush": 45.0}
	for key: Array in groups:
		var list: Array = groups[key]
		var mi := PlantPatch.new()
		mi.name = key[0].to_pascal_case()
		mi.mesh = _plant(key[0])
		mi.transforms = PlantPatch.pack(list)
		mi.add_to_group("bush" if key[0] == "bush" else "tree", true)
		if key[2] > 100.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif key[0] != "bush":
			mi.set_meta("shade", true)
		if tallest.has(key[0]):
			mi.visibility_range_end = tallest[key[0]] + 24.0
		k.add(k.visuals, mi)
	var body := StaticBody3D.new()
	body.name = "Trunks"
	body.set_meta(&"surface", &"wood")
	k.add(k.geo, body)
	var shapes := {}
	for s: Array in solid:
		var r := snappedf(s[1], 0.04)
		if not shapes.has(r):
			shapes[r] = CylinderShape3D.new()
			shapes[r].radius = r
			shapes[r].height = 5.0
		var cs := CollisionShape3D.new()
		cs.shape = shapes[r]
		cs.position = s[0] + Vector3.UP * 2.5
		k.add(body, cs)
	for i in 190:
		var x := rng.randf_range(-half + 3, half - 3)
		var z := rng.randf_range(-half + 3, half - 3)
		if _blocked(x, z) or maxf(absf(x), absf(z)) < 70:
			continue
		var s := rng.randf_range(0.6, 1.5)
		k.prop(["rock_a", "rock_b"][i % 2], Vector3(x, -0.1, z), rng.randf() * TAU, Color(0.62, 0.6, 0.56), Vector3(1.3, 1.0, 1.1) * s, "prop", 90.0, s)
	print("trees: %d solid, %d groups" % [solid.size(), groups.size()])


func _plant(id: String) -> ArrayMesh:
	var mesh := load("res://assets/models/%s.res" % id) as ArrayMesh
	for i in mesh.get_surface_count():
		var leaves := mesh.surface_get_name(i) == "leaves"
		var mat := "trunk" if not leaves else ("leaves_pine" if id.begins_with("pine") else "leaves_oak")
		mesh.surface_set_material(i, load("res://assets/materials/%s.tres" % mat))
	ResourceSaver.save(mesh, mesh.resource_path)
	return mesh


## Invisible walls just inside the first hill slopes.
func _edge() -> void:
	k.begin("Edge", Transform3D.IDENTITY)
	var d := half - 1.0
	for s in [-1.0, 1.0]:
		k.collide(Vector3(1, 12, d * 2 + 2), Vector3(s * (d + 0.5), 6, 0), &"none")
		k.collide(Vector3(d * 2 + 2, 12, 1), Vector3(0, 6, s * (d + 0.5)), &"none")


# ---------------------------------------------------------------- HUD map

func _map_picture(layout: RefCounted) -> void:
	const SIZE := 1100         # 2.5 pixels per metre
	var scale := SIZE / WORLD
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var m := mask.get_pixel(x * MASK / SIZE, y * MASK / SIZE)
			var base := Color(0.17, 0.2, 0.15).lerp(Color(0.27, 0.24, 0.19), m.r)
			if m.r > 0.95 and m.g < 0.05:
				base = Color(0.1, 0.14, 0.16)            # swamp
			img.set_pixel(x, y, base.lightened(0.05 * noise.get_noise_2d(x * 3, y * 3)))
	var fill := func(pos: Vector3, yaw: float, size: Vector2, col: Color) -> void:
		var c := Vector2(pos.x + WORLD * 0.5, pos.z + WORLD * 0.5) * scale
		var h := size * 0.5 * scale
		var r := ceili(h.length()) + 1
		var turn := Transform2D(yaw, Vector2.ZERO)
		for y in range(maxi(int(c.y) - r, 0), mini(int(c.y) + r, SIZE)):
			for x in range(maxi(int(c.x) - r, 0), mini(int(c.x) + r, SIZE)):
				var p := (turn * (Vector2(x + 0.5, y + 0.5) - c)).abs() - h
				if p.x <= 0 and p.y <= 0:
					img.set_pixel(x, y, col)
	for a in layout.areas:
		if a.kind == "clear" and a.size.x * a.size.y > 40.0:
			fill.call(a.pos, a.yaw, a.size, Color(0.33, 0.33, 0.33))
	for p in crowns:
		if maxf(absf(p.x), absf(p.z)) > WORLD * 0.5 - 1.0:
			continue
		var c := Vector2(p.x + WORLD * 0.5, p.z + WORLD * 0.5) * scale
		for y in range(-4, 5):
			for x in range(-4, 5):
				if x * x + y * y <= 17 and Rect2i(0, 0, SIZE, SIZE).has_point(Vector2i(int(c.x) + x, int(c.y) + y)):
					img.set_pixel(int(c.x) + x, int(c.y) + y, Color(0.12, 0.17, 0.11).lightened(0.04 * float(x - y > 0)))
	for f in layout.b.footprints:
		fill.call(f.pos, f.yaw, f.size + Vector2(1.0, 1.0), Color(0.1, 0.1, 0.1))
		fill.call(f.pos, f.yaw, f.size, Color(0.62, 0.55, 0.42) if f.size.x * f.size.y > 120 else Color(0.5, 0.47, 0.42))
	img.save_png("res://assets/town/map.png")
