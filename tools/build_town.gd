## Generates res://scenes/world/town.tscn: the small town the game is played in.
## Run: godot --headless --path . --script tools/build_town.gd
## Run it through tools/build_town.sh, which also imports the pictures it paints.
## The layout lives in tools/town/layout.gd, building parts in buildings.gd, meshes in kit.gd.
extends SceneTree

const Kit := preload("res://tools/town/kit.gd")
const Layout := preload("res://tools/town/layout.gd")
const Land := preload("res://tools/town/land.gd")
const Overgrowth := preload("res://tools/town/overgrowth.gd")
const OUT := "res://scenes/world/town.tscn"
const NAV_TILES := 10
const HALF := 200.0          ## playable half size

var town: Node3D
var kit: RefCounted


func _initialize() -> void:
	await process_frame
	var started := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/town"))
	_make_materials()
	town = Node3D.new()
	town.name = "Town"
	town.set_script(load("res://scenes/world/town.gd"))
	root.add_child(town)
	kit = Kit.new()
	kit.root = town
	kit.rng.seed = 4242
	kit.geo = _node("Geometry")
	kit.roofs = _node("Roofs")
	kit.visuals = _node("Visuals")
	var layout: RefCounted = Layout.new()
	layout.build(kit, _node("Probes"), _node("Markers"))
	var land: RefCounted = Land.new()
	land.build(kit, layout, HALF)
	layout.quarantine.scatter(land)
	if not ResourceLoader.exists("res://assets/town/ground_mask.png"):
		print("pictures painted; import them and run again")
		town.free()
		quit(0)
		return
	layout.mark_indoors()
	for i in 3:
		await physics_frame
	var made: Dictionary = kit.harden(town.get_world_3d().direct_space_state)
	var pieces := 0
	for who: String in made:
		pieces += made[who][0]
		if "--solid" in OS.get_cmdline_user_args():
			print("%4d  %-44s at %s, %s" % [made[who][0], who, made[who][1].snapped(Vector3.ONE * 0.1), made[who][2].snapped(Vector3.ONE * 0.01)])
	print("made solid: %d pieces" % pieces)
	Overgrowth.new().build(kit, land, layout, town.get_world_3d().direct_space_state)
	kit.commit()
	print("geometry %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	await _bake_navigation()
	kit.stand_ins.free()
	var packed := PackedScene.new()
	var err := packed.pack(town)
	if err == OK:
		err = ResourceSaver.save(packed, OUT.replace(".tscn", ".scn"), ResourceSaver.FLAG_COMPRESS)
	print("build_town: %s in %.1f s" % ["saved" if err == OK else "FAILED %d" % err, (Time.get_ticks_msec() - started) / 1000.0])
	town.free()
	quit(0 if err == OK else 1)


func _node(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	town.add_child(n)
	n.owner = town
	return n


## The map is baked in tiles on several threads; neighbouring tiles join up at their edges.
func _bake_navigation() -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_nav_settings(AABB()), source, kit.geo)
	var holder := _node("Navigation")
	var size := HALF * 2.0 / NAV_TILES
	var pending := [NAV_TILES * NAV_TILES]
	var meshes: Array[NavigationMesh] = []
	for i in NAV_TILES:
		for j in NAV_TILES:
			var box := AABB(Vector3(-HALF + i * size, -1.0, -HALF + j * size), Vector3(size, 9.0, size))
			var mesh := _nav_settings(box)
			meshes.append(mesh)
			NavigationServer3D.bake_from_source_geometry_data_async(mesh, source, func() -> void: pending[0] -= 1)
	while pending[0] > 0:
		await process_frame
	var polygons := 0
	var gone := 0
	for i in meshes.size():
		gone += _drop_hollows(meshes[i])
		polygons += meshes[i].get_polygon_count()
		meshes[i].filter_baking_aabb = AABB()
		var region := NavigationRegion3D.new()
		region.name = "Tile%02d" % i
		region.navigation_mesh = meshes[i]
		holder.add_child(region)
		region.owner = town
	print("navmesh: %d polygons, %d inside solid things left out" % [polygons, gone])


## The baker takes big boxes for hollow and finds ground inside them. Nobody may be sent there, nor behind the wall.
func _drop_hollows(mesh: NavigationMesh) -> int:
	var space := town.get_world_3d().direct_space_state
	var inside := PhysicsPointQueryParameters3D.new()
	inside.collision_mask = 1
	var v := mesh.get_vertices()
	var keep: Array[PackedInt32Array] = []
	for i in mesh.get_polygon_count():
		var p := mesh.get_polygon(i)
		var mid := Vector3.ZERO
		for c in p:
			mid += v[c] / p.size()
		inside.position = mid + Vector3.UP * 0.9
		var behind := mid.y < 1.0 and maxf(absf(mid.x), absf(mid.z)) > SectorMap.WALL - 1.6 and mid.distance_to(SectorMap.TOWER) > 12.0
		if not behind and space.intersect_point(inside, 1).is_empty():
			keep.append(p)
	var gone := mesh.get_polygon_count() - keep.size()
	mesh.clear_polygons()
	for p in keep:
		mesh.add_polygon(p)
	return gone


func _nav_settings(box: AABB) -> NavigationMesh:
	var m := NavigationMesh.new()
	m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	m.geometry_collision_mask = 1
	m.cell_size = 0.1
	m.cell_height = 0.1
	m.agent_radius = 0.4
	m.agent_height = 1.8
	m.agent_max_climb = 0.2
	m.agent_max_slope = 45.0
	m.region_min_size = 12.0
	m.edge_max_length = 12.0
	if box.size != Vector3.ZERO:
		m.border_size = 1.0
		m.filter_baking_aabb = AABB(box.position - Vector3(1, 0, 1), box.size + Vector3(2, 0, 2))
	return m


## What years outside did to each material, see surface.gdshader.
const WEATHER := {
	"metal": {"rust": 0.55, "edge_wear": 0.5, "core": Color(0.42, 0.41, 0.39), "runs": 0.4},
	"corrugated": {"rust": 0.5, "runs": 0.5},
	"trim": {"edge_wear": 0.5, "core": Color(0.4, 0.33, 0.26), "runs": 0.45},
	"planks": {"edge_wear": 0.6, "core": Color(0.5, 0.42, 0.34), "runs": 0.3},
	"concrete": {"edge_wear": 0.5, "core": Color(0.5, 0.48, 0.44)}, "cast": {"edge_wear": 1.0, "core": Color(0.56, 0.54, 0.5), "runs": 0.75},
	"plaster": {"runs": 0.65}, "brick": {"runs": 0.45}, "siding": {"runs": 0.6},
	"asphalt": {"gain": 1.35, "repairs": 0.22},
}


func _make_materials() -> void:
	var clouds := "res://assets/textures/detail.png"
	for e: Array in [["brick", 1.0, 0.6], ["siding", 0.9, 0.55], ["trim", 0.7, 0.4], ["plaster", 0.7, 0.4], ["planks", 1.0, 0.5], ["corrugated", 1.0, 0.6],
			["metal", 0.6, 0.45], ["shingles", 1.2, 0.4], ["tiles", 0.7, 0.5], ["concrete", 0.9, 0.5], ["cast", 0.9, 0.5], ["asphalt", 1.0, 0.25], ["bark", 1.0, 0.0]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/surface.gdshader")
		m.set_shader_parameter("albedo_map", load("res://assets/textures/%s_albedo.jpg" % e[0]))
		m.set_shader_parameter("normal_map", load("res://assets/textures/%s_normal.jpg" % e[0]))
		m.set_shader_parameter("orm_map", load("res://assets/textures/%s_orm.jpg" % e[0]))
		m.set_shader_parameter("clouds", load(clouds))
		m.set_shader_parameter("normal_depth", e[1])
		m.set_shader_parameter("grime", e[2])
		m.set_shader_parameter("patchwork", 1.0 if e[0] in ["plaster", "concrete", "cast", "asphalt", "metal"] else 0.0)
		m.set_shader_parameter("wetness", 1.0 if e[0] == "asphalt" else 0.0)
		m.set_shader_parameter("tile", Kit.TILE[e[0]])
		for p: String in WEATHER.get(e[0], {}):
			m.set_shader_parameter(p, WEATHER[e[0]][p])
		ResourceSaver.save(m, "res://assets/materials/town_%s.tres" % e[0])
		if e[0] == "metal":              # the same, looked after a little longer
			m.set_shader_parameter("wear", 0.45)
			m.set_shader_parameter("rust", 0.32)
			ResourceSaver.save(m, "res://assets/materials/town_painted.tres")
	var wall := ShaderMaterial.new()
	wall.shader = load("res://assets/shaders/wall.gdshader")
	wall.set_shader_parameter("albedo_map", load("res://assets/textures/cast_albedo.jpg"))
	wall.set_shader_parameter("normal_map", load("res://assets/textures/cast_normal.jpg"))
	wall.set_shader_parameter("clouds", load(clouds))
	ResourceSaver.save(wall, "res://assets/materials/town_bigwall.tres")
	var paint := ShaderMaterial.new()
	paint.shader = load("res://assets/shaders/paint.gdshader")
	paint.set_shader_parameter("clouds", load(clouds))
	ResourceSaver.save(paint, "res://assets/materials/town_paint.tres")
	var stain := ShaderMaterial.new()
	stain.shader = load("res://assets/shaders/stain.gdshader")
	stain.set_shader_parameter("splats", load("res://assets/textures/blood.png"))
	stain.set_shader_parameter("clouds", load(clouds))
	ResourceSaver.save(stain, "res://assets/materials/town_stain.tres")
	var marks := ShaderMaterial.new()
	marks.shader = load("res://assets/shaders/marks.gdshader")
	marks.set_shader_parameter("pictures", load("res://assets/textures/marks.png"))
	ResourceSaver.save(marks, "res://assets/materials/town_marks.tres")
	var goods := StandardMaterial3D.new()
	goods.vertex_color_use_as_albedo = true
	goods.albedo_texture = load("res://assets/textures/goods.png")
	goods.roughness = 0.75
	ResourceSaver.save(goods, "res://assets/materials/town_goods.tres")
	for q: Array in [["weeds", 0.0, 1.0], ["ivy", 4.0, 0.25]]:
		var weeds := ShaderMaterial.new()
		weeds.shader = load("res://assets/shaders/weeds.gdshader")
		weeds.set_shader_parameter("plants", load("res://assets/textures/weeds.png"))
		weeds.set_shader_parameter("row", q[1])
		weeds.set_shader_parameter("sway", q[2])
		ResourceSaver.save(weeds, "res://assets/materials/town_%s.tres" % q[0])
	var glass := ShaderMaterial.new()
	glass.shader = load("res://assets/shaders/glass.gdshader")
	glass.set_shader_parameter("clouds", load(clouds))
	ResourceSaver.save(glass, "res://assets/materials/town_glass.tres")
	var neon := StandardMaterial3D.new()
	neon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	neon.vertex_color_use_as_albedo = true
	neon.vertex_color_is_srgb = true
	neon.albedo_color = Color(1.25, 1.25, 1.25)
	ResourceSaver.save(neon, "res://assets/materials/town_neon.tres")
	var litter := StandardMaterial3D.new()
	litter.vertex_color_use_as_albedo = true
	litter.cull_mode = BaseMaterial3D.CULL_DISABLED
	litter.roughness = 0.9
	ResourceSaver.save(litter, "res://assets/materials/town_litter.tres")
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.018, 0.026, 0.02)
	water.roughness = 0.07
	water.metallic_specular = 0.75
	water.normal_enabled = true
	water.normal_texture = load("res://assets/textures/dirt_normal.jpg")
	water.normal_scale = 0.12
	ResourceSaver.save(water, "res://assets/materials/town_water.tres")
	for e: Array in [["leaves_pine", Color(1.45, 1.6, 1.4)], ["leaves_oak", Color(1.4, 1.35, 1.1)]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/foliage.gdshader")
		m.set_shader_parameter("leaves", load("res://assets/textures/leaves.png"))
		m.set_shader_parameter("tint", e[1])
		ResourceSaver.save(m, "res://assets/materials/%s.tres" % e[0])
	var trunk := ShaderMaterial.new()
	trunk.shader = load("res://assets/shaders/bark.gdshader")
	trunk.set_shader_parameter("albedo_map", load("res://assets/textures/bark_albedo.jpg"))
	trunk.set_shader_parameter("normal_map", load("res://assets/textures/bark_normal.jpg"))
	ResourceSaver.save(trunk, "res://assets/materials/trunk.tres")
