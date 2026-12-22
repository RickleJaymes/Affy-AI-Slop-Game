## Generates res://scenes/world/test_map.tscn (+ shared materials and environment).
## Run: godot --headless --path . --script tools/build_test_map.gd
## The output is a normal scene: open and tweak it in the editor freely. Re-running overwrites it.
extends SceneTree

const MAT_DIR := "res://assets/materials/"
const OUT := "res://scenes/world/test_map.tscn"
const NAV_PATH := "res://scenes/world/test_map_navmesh.res"
const ENV_PATH := "res://assets/environment/default_environment.tres"

var map_root: Node3D
var geo: Node3D
var mats := {}
var rng := RandomNumberGenerator.new()
var _counter := 0


func _initialize() -> void:
	await process_frame   # the scene tree is only live after the first frame
	rng.seed = 1337
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MAT_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/environment"))
	_make_materials()

	map_root = Node3D.new()
	map_root.name = "TestMap"
	root.add_child(map_root)   # navmesh parsing needs global transforms
	_add_environment()

	# Static geometry lives under the navigation region so the navmesh (M3) can be baked from it.
	var nav := NavigationRegion3D.new()
	nav.name = "NavigationRegion3D"
	_add(map_root, nav)
	geo = nav

	_ground()
	_roads()
	_buildings()
	_props()
	_trees()
	_boundary()
	_lamps()
	_containers()
	_bake_navmesh(nav)
	_zombie_spawns()
	_loot_spots()

	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	spawn.position = Vector3(0, 0.1, 6)
	_add(map_root, spawn)

	var packed := PackedScene.new()
	var err := packed.pack(map_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("build_test_map: ", "saved " + OUT if err == OK else "FAILED %d" % err)
	map_root.free()
	quit(0 if err == OK else 1)


# ---------------------------------------------------------------- materials & environment

func _make_materials() -> void:
	mats.ground = _noise_mat("ground", Color(0.36, 0.38, 0.24), Color(0.25, 0.22, 0.15), 0.04, 0.12, 0.95, 0.6)
	mats.asphalt = _noise_mat("asphalt", Color(0.2, 0.2, 0.21), Color(0.12, 0.12, 0.13), 0.2, 0.3, 0.9, 0.5)
	mats.sidewalk = _noise_mat("sidewalk", Color(0.55, 0.54, 0.5), Color(0.42, 0.41, 0.38), 0.15, 0.4, 0.9, 0.4)
	mats.concrete = _noise_mat("concrete", Color(0.62, 0.6, 0.56), Color(0.45, 0.44, 0.42), 0.08, 0.35, 0.92, 0.5)
	mats.brick = _noise_mat("brick", Color(0.55, 0.3, 0.22), Color(0.38, 0.2, 0.15), 0.12, 0.5, 0.9, 0.8)
	mats.plaster = _noise_mat("plaster", Color(0.76, 0.7, 0.6), Color(0.6, 0.55, 0.48), 0.06, 0.3, 0.95, 0.3)
	mats.metal = _noise_mat("metal_sheet", Color(0.42, 0.47, 0.5), Color(0.3, 0.33, 0.35), 0.1, 0.5, 0.55, 0.4, 0.6)
	mats.rust = _noise_mat("rust", Color(0.5, 0.28, 0.15), Color(0.3, 0.18, 0.12), 0.25, 0.5, 0.8, 0.7, 0.3)
	mats.wood = _noise_mat("wood", Color(0.5, 0.36, 0.22), Color(0.35, 0.24, 0.14), 0.3, 0.6, 0.85, 0.6)
	mats.roof = _noise_mat("roof", Color(0.3, 0.22, 0.2), Color(0.2, 0.15, 0.14), 0.15, 0.4, 0.85, 0.6)
	mats.bark = _noise_mat("bark", Color(0.3, 0.22, 0.15), Color(0.18, 0.13, 0.09), 0.4, 0.8, 0.95, 1.0)
	mats.foliage = _noise_mat("foliage", Color(0.22, 0.33, 0.16), Color(0.12, 0.2, 0.1), 0.2, 0.5, 0.9, 0.6)
	mats.car_red = _flat_mat("car_red", Color(0.45, 0.1, 0.08), 0.45, 0.3)
	mats.car_blue = _flat_mat("car_blue", Color(0.12, 0.2, 0.32), 0.45, 0.3)
	mats.tire = _flat_mat("tire", Color(0.06, 0.06, 0.06), 0.9, 0.0)
	mats.glass = _flat_mat("glass_dark", Color(0.08, 0.1, 0.12), 0.1, 0.2)
	mats.barrier = _noise_mat("barrier", Color(0.7, 0.68, 0.62), Color(0.55, 0.53, 0.5), 0.1, 0.5, 0.9, 0.4)
	mats.hazard = _flat_mat("hazard_yellow", Color(0.85, 0.65, 0.1), 0.6, 0.0)
	var bulb := StandardMaterial3D.new()
	bulb.albedo_color = Color(1.0, 0.85, 0.6)
	bulb.emission_enabled = true
	bulb.emission = Color(1.0, 0.8, 0.5)
	bulb.emission_energy_multiplier = 4.0
	mats.bulb = _save_mat("lamp_bulb", bulb)


func _noise_mat(id: String, light: Color, dark: Color, freq: float, uv: float, rough: float,
		normal_strength: float, metal := 0.0) -> Material:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = freq
	noise.fractal_octaves = 5
	noise.seed = rng.randi()
	var grad := Gradient.new()
	grad.set_color(0, dark)
	grad.set_color(1, light)
	var albedo := NoiseTexture2D.new()
	albedo.width = 512
	albedo.height = 512
	albedo.seamless = true
	albedo.noise = noise
	albedo.color_ramp = grad
	var normal := NoiseTexture2D.new()
	normal.width = 512
	normal.height = 512
	normal.seamless = true
	normal.noise = noise
	normal.as_normal_map = true
	normal.bump_strength = 6.0
	var m := StandardMaterial3D.new()
	m.albedo_texture = albedo
	m.normal_enabled = true
	m.normal_texture = normal
	m.normal_scale = normal_strength
	m.roughness = rough
	m.metallic = metal
	# World-space triplanar mapping: textures stay continuous and undistorted on any box size.
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv
	return _save_mat(id, m)


func _flat_mat(id: String, color: Color, rough: float, metal: float) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return _save_mat(id, m)


func _save_mat(id: String, m: Material) -> Material:
	var path := MAT_DIR + id + ".tres"
	ResourceSaver.save(m, path)
	return load(path)


func _add_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.26, 0.37, 0.55)
	sky_mat.sky_horizon_color = Color(0.78, 0.67, 0.56)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.12, 0.11, 0.1)
	sky_mat.ground_horizon_color = Color(0.6, 0.55, 0.5)
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.62, 0.58)
	env.fog_density = 0.0035
	env.fog_sun_scatter = 0.12
	env.fog_aerial_perspective = 0.35
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.005
	env.volumetric_fog_albedo = Color(0.85, 0.8, 0.75)
	env.volumetric_fog_anisotropy = 0.25
	env.volumetric_fog_length = 80.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.88
	ResourceSaver.save(env, ENV_PATH)

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = load(ENV_PATH)
	_add(map_root, we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-34, -38, 0)
	sun.light_color = Color(1.0, 0.88, 0.74)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 90.0
	sun.light_volumetric_fog_energy = 1.2
	_add(map_root, sun)


# ---------------------------------------------------------------- layout

func _ground() -> void:
	_box("Ground", Vector3(170, 1, 170), Vector3(0, -0.5, 0), mats.ground)


func _roads() -> void:
	# Main east-west road with sidewalks, plus a side street going north. Visual only (flush).
	_box("RoadMain", Vector3(170, 0.04, 9), Vector3(0, 0.02, -6), mats.asphalt, 0.0, false)
	_box("SidewalkS", Vector3(170, 0.05, 2.5), Vector3(0, 0.025, -0.25), mats.sidewalk, 0.0, false)
	_box("SidewalkN", Vector3(170, 0.05, 2.5), Vector3(0, 0.025, -11.75), mats.sidewalk, 0.0, false)
	_box("RoadSide", Vector3(8, 0.041, 60), Vector3(-2, 0.021, -43), mats.asphalt, 0.0, false)
	# Lane markings.
	for i in range(-16, 17):
		_box("Lane", Vector3(2.0, 0.045, 0.15), Vector3(i * 5.0, 0.03, -6), mats.hazard, 0.0, false)


func _buildings() -> void:
	var door := {"w": 1.3, "bottom": 0.0, "top": 2.3}
	var window := {"w": 1.4, "bottom": 1.0, "top": 2.1}
	# House: brick, front door facing the road, windows, interior partition.
	_building("House", Vector3(-15, 0, -21), Vector2(11, 8), 3.2, mats.brick, mats.roof, {
		"south": [_o(door, -1.4), _o(window, -3.6), _o(window, 3.2)],   # door clear of the partition
		"north": [_o(window, -2.5), _o(door, 2.5)],
		"east": [_o(window, 0.0)],
		"west": [_o(window, -1.5)],
	})
	_box("HousePartition", Vector3(0.2, 3.2, 3.0), Vector3(-15, 1.6, -18.6), mats.plaster)
	_box("HousePartition2", Vector3(0.2, 3.2, 3.2), Vector3(-15, 1.6, -23.4), mats.plaster)

	# Warehouse: tall metal shed with a wide door and a loading dock.
	_building("Warehouse", Vector3(14, 0, -25), Vector2(17, 13), 5.5, mats.metal, mats.rust, {
		"south": [_o({"w": 4.0, "bottom": 0.0, "top": 3.8}, -3.0), _o(door, 5.0)],
		"west": [_o(door, 2.0)],
		"east": [_o({"w": 2.0, "bottom": 3.2, "top": 4.4}, -2.0), _o({"w": 2.0, "bottom": 3.2, "top": 4.4}, 2.0)],
	})
	_box("LoadingDock", Vector3(6, 1.2, 3), Vector3(23.5 + 1.5, 0.6, -21), mats.concrete)
	_ramp("DockRamp", Vector3(32.0, 0, -21), 4.0, 1.2, 2.6, PI * 0.5, mats.concrete)

	# Corner shop: plaster, big front opening.
	_building("Shop", Vector3(-30, 0, 9), Vector2(9, 7), 3.4, mats.plaster, mats.roof, {
		"north": [_o({"w": 3.0, "bottom": 0.0, "top": 2.6}, 0.0)],
		"east": [_o(window, 0.0)],
	})

	# Small shed with an open doorway.
	_building("Shed", Vector3(20, 0, 14), Vector2(5, 4), 2.7, mats.wood, mats.rust, {
		"west": [_o(door, 0.0)],
	})


func _props() -> void:
	# Cars on the road.
	_car("CarA", Vector3(-6, 0, -4.2), 0.08, mats.car_red)
	_car("CarB", Vector3(9, 0, -7.8), PI + 0.15, mats.car_blue)
	_car("CarC", Vector3(-1, 0, -32), PI * 0.5 - 0.2, mats.rust)

	# Concrete road barriers.
	for i in 4:
		_box("Barrier", Vector3(2.2, 0.9, 0.6), Vector3(22 + i * 2.4, 0.45, -4.5 - (i % 2) * 0.3), mats.barrier, 0.05 * i)

	# Low cover walls and sandbag-ish blocks near spawn.
	_box("CoverWall", Vector3(4, 1.1, 0.4), Vector3(6, 0.55, 10), mats.concrete)
	_box("CoverWall", Vector3(0.4, 1.1, 3), Vector3(-6, 0.55, 12), mats.concrete)
	_box("CoverWall", Vector3(3, 1.1, 0.4), Vector3(-9, 0.55, 20), mats.brick, 0.3)

	# Crate stacks.
	for c in [Vector3(3, 0, 16), Vector3(4.2, 0, 16.3), Vector3(3.6, 1.1, 16.1), Vector3(-12, 0, 5), Vector3(28, 0, -14)]:
		_box("Crate", Vector3(1.1, 1.1, 1.1), c + Vector3(0, 0.55, 0), mats.wood, rng.randf_range(-0.3, 0.3))

	# Barrels.
	for b in [Vector3(8, 0, 15), Vector3(8.8, 0, 15.5), Vector3(8.3, 0, 16.4), Vector3(-26, 0, 2), Vector3(18, 0, -14)]:
		_cylinder("Barrel", 0.35, 1.0, b + Vector3(0, 0.5, 0), mats.rust if rng.randf() < 0.5 else mats.metal)

	# Shipping container you can climb via a ramp.
	_box("Container", Vector3(6.1, 2.6, 2.45), Vector3(32, 1.3, 8), mats.car_blue)
	_ramp("ContainerRamp", Vector3(32, 0, 15.2), 6.0, 2.6, 2.0, 0.0, mats.wood)

	# Wooden yard fence around the house.
	for i in 6:
		_box("Fence", Vector3(2.0, 1.2, 0.1), Vector3(-25 + i * 2.05, 0.6, -14.3), mats.wood)
	for i in 4:
		_box("Fence", Vector3(0.1, 1.2, 2.0), Vector3(-26.1, 0.6, -15.4 - i * 2.05), mats.wood)


func _trees() -> void:
	# Forest edge to the south and scattered trees elsewhere (kept off roads/buildings).
	for i in 70:
		var p := Vector3(rng.randf_range(-75, 75), 0, rng.randf_range(24, 75))
		_tree(p)
	for i in 30:
		var p := Vector3(rng.randf_range(-75, 75), 0, rng.randf_range(-75, -40))
		if absf(p.x + 2) < 8 or (p.x > 3 and p.x < 25 and p.z > -34):
			continue
		_tree(p)


func _boundary() -> void:
	# Invisible walls keep the player in the test area.
	for side in [Vector3(80, 0, 0), Vector3(-80, 0, 0), Vector3(0, 0, 80), Vector3(0, 0, -80)]:
		var size := Vector3(1, 12, 160) if side.x != 0 else Vector3(160, 12, 1)
		var body := StaticBody3D.new()
		body.name = _uname("Boundary")
		body.set_meta(&"surface", &"none")   # invisible: no bullet effects
		body.position = side + Vector3(0, 6, 0)
		_add(geo, body)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		_add(body, cs)


## Bakes the walkable area from the static colliders and stores it as its own resource.
func _bake_navmesh(nav: NavigationRegion3D) -> void:
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = Layers.WORLD
	# Small cells keep 1.3 m doorways open. Must match navigation/3d/default_cell_size.
	mesh.cell_size = 0.1
	mesh.cell_height = 0.1
	mesh.agent_radius = 0.4
	mesh.agent_height = 1.8
	mesh.agent_max_climb = 0.2
	mesh.agent_max_slope = 45.0
	# Ignore everything above head height (building roofs, boundary tops).
	mesh.filter_baking_aabb = AABB(Vector3(-80, -1, -80), Vector3(160, 4.1, 160))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, nav)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	ResourceSaver.save(mesh, NAV_PATH)
	nav.navigation_mesh = load(NAV_PATH)
	print("navmesh: %d polygons" % mesh.get_polygon_count())


## Lootable containers. They are solid, so they must exist before the navmesh is baked.
func _containers() -> void:
	# [kind, position on the floor, yaw in degrees (0 = front faces +Z)]
	for c in [
		["fridge", Vector3(-19.8, 0, -24.2), 90], ["cabinet", Vector3(-17.6, 0, -24.4), 0],   # house
		["medbox", Vector3(-10.4, 0, -18.2), -90], ["crate", Vector3(-10.5, 0, -23.6), -90],
		["locker", Vector3(21.8, 0, -28.5), -90], ["toolbox", Vector3(21.9, 0, -23.0), -90],  # warehouse
		["crate", Vector3(8.5, 0, -30.4), 0], ["crate", Vector3(13.0, 0, -30.5), 8], ["crate", Vector3(17.5, 0, -25.0), 60],
		["fridge", Vector3(-33.6, 0, 11.8), 180], ["cabinet", Vector3(-31.6, 0, 12.0), 180],  # shop
		["medbox", Vector3(-26.2, 0, 11.6), 180], ["cabinet", Vector3(-33.9, 0, 8.0), 90],
		["toolbox", Vector3(21.9, 0, 14.6), -90], ["locker", Vector3(20.4, 0, 12.6), 0],      # shed
		["crate", Vector3(25.5, 1.2, -21.6), 0], ["crate", Vector3(32.0, 2.6, 7.4), 0],       # dock, container roof
	]:
		_container(c[0], c[1], deg_to_rad(c[2]))
	# Trunks sit on the rear deck of the three cars (same transforms as in _props).
	for car in [[Vector3(-6, 0, -4.2), 0.08], [Vector3(9, 0, -7.8), PI + 0.15], [Vector3(-1, 0, -32), PI * 0.5 - 0.2]]:
		var yaw: float = car[1]
		_container("trunk", car[0] + Vector3(0, 1.075, 1.8).rotated(Vector3.UP, yaw), yaw)


func _container(kind: String, pos: Vector3, yaw: float) -> void:
	var c: Node3D = load("res://scenes/inventory/loot_container.tscn").instantiate()
	c.name = _uname(kind.capitalize())
	c.set("data", load("res://resources/containers/%s.tres" % kind))
	c.position = pos
	c.rotation.y = yaw
	_add(geo, c)


## Places where loose items can lie. LootDirector fills them.
func _loot_spots() -> void:
	var holder := Node3D.new()
	holder.name = "LootSpots"
	_add(map_root, holder)
	for p in [Vector3(-13, 0, -19.5), Vector3(-18, 0, -19), Vector3(10, 0, -22), Vector3(19, 0, -28), Vector3(14, 0, -21),
			Vector3(-29, 0, 10), Vector3(-32, 0, 6.8), Vector3(19, 0, 15), Vector3(4.5, 0, 14.8), Vector3(-10.8, 0, 5.5),
			Vector3(27, 0, -13), Vector3(-24, 0, -16), Vector3(30, 0, 11), Vector3(-9, 0, 21), Vector3(-2, 0, -36),
			Vector3(24, 0, -3), Vector3(-40, 0, -10), Vector3(45, 0, -9), Vector3(-20, 0, 27), Vector3(12, 0, 30)]:
		var m := Marker3D.new()
		m.name = _uname("LootSpot")
		m.position = p
		_add(holder, m)
		m.add_to_group("loot_spawn", true)


## Horde entry points around the edge of the map (snapped to the navmesh when used).
func _zombie_spawns() -> void:
	var holder := Node3D.new()
	holder.name = "ZombieSpawns"
	_add(map_root, holder)
	for p in [Vector3(-74, 0, -6), Vector3(74, 0, -6), Vector3(-2, 0, -74), Vector3(-45, 0, -60), Vector3(45, 0, -60),
			Vector3(-70, 0, 35), Vector3(-35, 0, 68), Vector3(0, 0, 72), Vector3(35, 0, 68), Vector3(70, 0, 35),
			Vector3(-70, 0, -35), Vector3(70, 0, -35), Vector3(-45, 0, 25), Vector3(50, 0, 25)]:
		var m := Marker3D.new()
		m.name = _uname("ZombieSpawn")
		m.position = p
		_add(holder, m)
		m.add_to_group("zombie_spawn", true)


func _lamps() -> void:
	for i in range(-3, 4):
		var x := i * 18.0 + 9.0
		var base := Vector3(x, 0, -0.9)
		_cylinder("LampPost", 0.08, 5.0, base + Vector3(0, 2.5, 0), mats.metal)
		_box("LampArm", Vector3(0.1, 0.1, 1.4), base + Vector3(0, 4.95, -0.65), mats.metal, 0.0, false)
		_box("LampBulb", Vector3(0.35, 0.12, 0.25), base + Vector3(0, 4.85, -1.3), mats.bulb, 0.0, false)
		var light := OmniLight3D.new()
		light.name = _uname("LampLight")
		light.position = base + Vector3(0, 4.6, -1.3)
		light.light_color = Color(1.0, 0.78, 0.5)
		light.light_energy = 1.2
		light.omni_range = 11.0
		light.omni_attenuation = 1.3
		_add(map_root, light)


# ---------------------------------------------------------------- builders

func _o(spec: Dictionary, at: float) -> Dictionary:
	var d := spec.duplicate()
	d.at = at
	return d


## Four walls with openings (doors/windows), a roof slab and a wooden floor.
func _building(id: String, center: Vector3, size: Vector2, height: float, wall_mat: Material,
		roof_mat: Material, openings: Dictionary) -> void:
	var t := 0.3
	var sides := {
		"north": {"len": size.x, "fixed": center.z - size.y * 0.5 + t * 0.5, "axis_x": true},
		"south": {"len": size.x, "fixed": center.z + size.y * 0.5 - t * 0.5, "axis_x": true},
		"west": {"len": size.y - t * 2.0, "fixed": center.x - size.x * 0.5 + t * 0.5, "axis_x": false},
		"east": {"len": size.y - t * 2.0, "fixed": center.x + size.x * 0.5 - t * 0.5, "axis_x": false},
	}
	for side in sides:
		var info: Dictionary = sides[side]
		var ops: Array = openings.get(side, []).duplicate()
		ops.sort_custom(func(a, b): return a.at < b.at)
		var half: float = info.len * 0.5
		var cursor := -half
		var pieces: Array = []   # [a, b, y0, y1] along the wall axis
		for op in ops:
			var a: float = op.at - op.w * 0.5
			var b: float = op.at + op.w * 0.5
			pieces.append([cursor, a, 0.0, height])
			if op.bottom > 0.0:
				pieces.append([a, b, 0.0, op.bottom])
			if op.top < height:
				pieces.append([a, b, op.top, height])
			cursor = b
		pieces.append([cursor, half, 0.0, height])
		for p in pieces:
			var length: float = p[1] - p[0]
			var h: float = p[3] - p[2]
			if length < 0.01 or h < 0.01:
				continue
			var mid: float = (p[0] + p[1]) * 0.5
			var y: float = (p[2] + p[3]) * 0.5
			if info.axis_x:
				_box(id + "Wall", Vector3(length, h, t), Vector3(center.x + mid, y, info.fixed), wall_mat)
			else:
				_box(id + "Wall", Vector3(t, h, length), Vector3(info.fixed, y, center.z + mid), wall_mat)
	_box(id + "Roof", Vector3(size.x + 0.5, 0.25, size.y + 0.5), center + Vector3(0, height + 0.125, 0), roof_mat)
	_box(id + "Floor", Vector3(size.x - t * 2.0, 0.04, size.y - t * 2.0), center + Vector3(0, 0.02, 0), mats.wood, 0.0, false)


func _car(id: String, pos: Vector3, yaw: float, paint: Material) -> void:
	var body := StaticBody3D.new()
	body.name = _uname(id)
	body.position = pos
	body.rotation.y = yaw
	_add(geo, body)
	body.set_meta(&"surface", &"metal")
	_mesh_part(body, _box_mesh(Vector3(1.9, 0.75, 4.3)), paint, Vector3(0, 0.7, 0))
	_mesh_part(body, _box_mesh(Vector3(1.7, 0.6, 2.2)), paint, Vector3(0, 1.35, 0.25))
	_mesh_part(body, _box_mesh(Vector3(1.72, 0.45, 2.0)), mats.glass, Vector3(0, 1.37, 0.25))
	for wx in [-0.85, 0.85]:
		for wz in [-1.35, 1.35]:
			var wheel := _mesh_part(body, _cyl_mesh(0.36, 0.3), mats.tire, Vector3(wx, 0.36, wz))
			wheel.rotation.z = PI * 0.5
	_collider(body, Vector3(1.9, 0.9, 4.3), Vector3(0, 0.625, 0))
	_collider(body, Vector3(1.7, 0.6, 2.2), Vector3(0, 1.35, 0.25))


func _tree(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = _uname("Tree")
	body.position = pos
	body.rotation.y = rng.randf() * TAU
	_add(geo, body)
	body.set_meta(&"surface", &"wood")
	var s := rng.randf_range(0.8, 1.4)
	_mesh_part(body, _cyl_mesh(0.22 * s, 3.0 * s), mats.bark, Vector3(0, 1.5 * s, 0))
	for k in 3:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = (2.0 - k * 0.45) * s
		cone.height = 2.2 * s
		cone.radial_segments = 10
		_mesh_part(body, cone, mats.foliage, Vector3(0, (2.6 + k * 1.2) * s, 0))
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3 * s
	shape.height = 3.0 * s
	cs.shape = shape
	cs.position = Vector3(0, 1.5 * s, 0)
	_add(body, cs)


## Sloped box from ground level up to `rise`, `run` long, `width` wide. yaw=0 slopes down toward +Z.
func _ramp(id: String, foot: Vector3, run: float, rise: float, width: float, yaw: float, mat: Material) -> void:
	var length := sqrt(run * run + rise * rise)
	var angle := atan2(rise, run)
	var pivot := StaticBody3D.new()
	pivot.name = _uname(id)
	pivot.position = foot
	pivot.rotation.y = yaw
	pivot.set_meta(&"surface", _surface_for(mat))
	_add(geo, pivot)
	var thick := 0.3
	var center := Vector3(0, rise * 0.5 - thick * 0.5 * cos(angle), -run * 0.5 - thick * 0.5 * sin(angle))
	var mi := _mesh_part(pivot, _box_mesh(Vector3(width, thick, length)), mat, center)
	mi.rotation.x = angle
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thick, length)
	cs.shape = shape
	cs.position = center
	cs.rotation.x = angle
	_add(pivot, cs)


func _box(id: String, size: Vector3, pos: Vector3, mat: Material, yaw := 0.0, collide := true) -> Node3D:
	var node: Node3D = StaticBody3D.new() if collide else Node3D.new()
	node.name = _uname(id)
	node.position = pos
	node.rotation.y = yaw
	_add(geo, node)
	_mesh_part(node, _box_mesh(size), mat, Vector3.ZERO)
	if collide:
		_collider(node, size, Vector3.ZERO)
		node.set_meta(&"surface", _surface_for(mat))
	return node


## Impact-effect surface tag read by weapons (Fx.SURFACES keys).
func _surface_for(mat: Material) -> StringName:
	if mat in [mats.wood, mats.bark, mats.foliage]:
		return &"wood"
	if mat in [mats.metal, mats.rust, mats.car_red, mats.car_blue]:
		return &"metal"
	return &"concrete"


func _cylinder(id: String, radius: float, height: float, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = _uname(id)
	body.position = pos
	_add(geo, body)
	body.set_meta(&"surface", _surface_for(mat))
	_mesh_part(body, _cyl_mesh(radius, height), mat, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	_add(body, cs)


func _mesh_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = _uname("Mesh")
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_add(parent, mi)
	return mi


func _collider(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.name = _uname("Shape")
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	_add(parent, cs)


func _box_mesh(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _cyl_mesh(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 14
	return m


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = map_root


func _uname(base: String) -> String:
	_counter += 1
	return "%s_%d" % [base, _counter]
