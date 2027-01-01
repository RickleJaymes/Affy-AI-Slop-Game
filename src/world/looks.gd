## What makes each zone look like itself: light, sky, walls, ground, plants and what stands about.
class_name Looks

const YARD := 5
const ALL: Array[Dictionary] = [
	{"name": "THE ROWS", "hour": "4:00 PM", "sub": "Find the clock. Get out.",
		"sun": Color(1.0, 0.82, 0.56), "energy": 2.5, "angle": Vector3(-1.08, 0.62, 0), "top": Color(0.3, 0.5, 0.74), "low": Color(0.95, 0.78, 0.55), "cloud": Color(1.0, 0.93, 0.82), "cover": 0.5,
		"ambient": Color(0.62, 0.7, 0.84), "ambient_energy": 1.0, "fog": Color(0.84, 0.74, 0.58), "fog_density": 0.003, "tall": 12.0, "exposure": 1.18,
		"ground": [Color(0.42, 0.34, 0.2), Color(0.46, 0.39, 0.23), Color(0.36, 0.38, 0.18)], "grass": [Color(0.37, 0.43, 0.16), Color(0.5, 0.5, 0.22), Color(0.62, 0.55, 0.26), Color(0.31, 0.38, 0.15)], "grass_count": 40,
		"ivy": [Color(0.27, 0.36, 0.14), Color(0.36, 0.42, 0.17), Color(0.5, 0.44, 0.16)], "loop": "wind", "loop2": "crickets", "landmarks": [],
		"corners": [["hay", 2], ["hay", 2], ["fence", 1], ["barrel", 4], ["crate", 3], ["boulder", 2], ["scarecrow", 5], ["CORN", 1], ["CORN", 1], ["CORN", 1], ["BUSH", 3]], "steps": "dirt", "trees": 0.09},
	{"name": "THE FREIGHT", "hour": "9:00 PM", "sub": "Watch the metal floors. They're loud.",
		"sun": Color(1.0, 0.5, 0.32), "energy": 1.7, "angle": Vector3(-0.85, -0.75, 0), "top": Color(0.13, 0.17, 0.36), "low": Color(0.86, 0.38, 0.27), "cloud": Color(0.82, 0.45, 0.42), "cover": 0.56,
		"ambient": Color(0.5, 0.5, 0.78), "ambient_energy": 0.62, "fog": Color(0.42, 0.28, 0.33), "fog_density": 0.009, "tall": 12.0, "exposure": 1.2,
		"ground": [Color(0.27, 0.26, 0.27), Color(0.31, 0.29, 0.28), Color(0.24, 0.24, 0.26)], "grass": [Color(0.32, 0.34, 0.19), Color(0.4, 0.37, 0.22)], "grass_count": 7,
		"ivy": [], "loop": "wind", "loop2": "place_hum", "landmarks": [],
		"corners": [["pallet", 4], ["crate", 3], ["barrel", 4], ["reel", 1], ["generator", 1], ["cone", 1], ["trash", 1], ["rubble", 1]], "steps": "concrete", "trees": 0.0, "lamps": Color(1.0, 0.72, 0.42)},
	{"name": "MAIN STREET", "hour": "6:00 AM", "sub": "The dead are still going to work.",
		"sun": Color(1.0, 0.9, 0.8), "energy": 1.9, "angle": Vector3(-1.0, 0.5, 0), "top": Color(0.52, 0.64, 0.76), "low": Color(0.88, 0.86, 0.84), "cloud": Color(0.95, 0.93, 0.92), "cover": 0.42,
		"ambient": Color(0.68, 0.76, 0.86), "ambient_energy": 0.85, "fog": Color(0.74, 0.79, 0.83), "fog_density": 0.011, "tall": 12.0, "exposure": 1.05,
		"ground": [Color(0.3, 0.31, 0.32), Color(0.33, 0.33, 0.33), Color(0.28, 0.29, 0.31)], "grass": [Color(0.36, 0.42, 0.24), Color(0.46, 0.48, 0.28)], "grass_count": 6,
		"ivy": [Color(0.3, 0.38, 0.2), Color(0.38, 0.42, 0.24)], "ivy_share": 0.2, "loop": "place_creak", "loop2": "birds", "landmarks": [],
		"corners": [["dumpster", 2], ["hydrant", 1], ["trash", 1], ["trash", 1], ["bench_seat", 1], ["crate", 3], ["cone", 1], ["BUSH", 2]], "steps": "concrete", "trees": 0.03, "lamps": Color(1.0, 0.85, 0.6)},
	{"name": "THE DRAINS", "hour": "MIDNIGHT", "sub": "The Sheriff is down here. You can't kill him.",
		"sun": Color(0.62, 0.8, 1.0), "energy": 1.6, "angle": Vector3(-1.25, 0.5, 0), "top": Color(0.02, 0.04, 0.08), "low": Color(0.05, 0.1, 0.13), "cloud": Color(0.1, 0.16, 0.2), "cover": 0.4, "stars": 0.8,
		"ambient": Color(0.3, 0.52, 0.58), "ambient_energy": 0.42, "fog": Color(0.05, 0.12, 0.13), "fog_density": 0.03, "tall": 9.0, "exposure": 1.3, "roof": true, "dark": true, "water": 0.16,
		"ground": [Color(0.25, 0.29, 0.28), Color(0.29, 0.32, 0.3), Color(0.21, 0.26, 0.25)], "grass": [], "grass_count": 0,
		"ivy": [Color(0.16, 0.3, 0.2), Color(0.2, 0.34, 0.24)], "ivy_share": 0.35, "loop": "place_drip", "loop2": "place_hum", "landmarks": [],
		"corners": [["barrel", 4], ["rubble", 1], ["crate", 3], ["pallet", 2], ["trash", 1]], "steps": "concrete", "trees": 0.0, "lamps": Color(0.55, 0.95, 0.85)},
	{"name": "THE WALL", "hour": "RED SKY", "sub": "The last clock.",
		"sun": Color(1.0, 0.42, 0.26), "energy": 2.8, "angle": Vector3(-1.05, 2.2, 0), "top": Color(0.2, 0.07, 0.1), "low": Color(0.85, 0.27, 0.15), "cloud": Color(0.4, 0.13, 0.13), "cover": 0.6,
		"ambient": Color(0.66, 0.58, 0.68), "ambient_energy": 0.85, "fog": Color(0.5, 0.2, 0.15), "fog_density": 0.006, "tall": 16.0, "exposure": 1.15,
		"ground": [Color(0.34, 0.32, 0.31), Color(0.38, 0.35, 0.34), Color(0.31, 0.29, 0.29)], "grass": [Color(0.35, 0.3, 0.2)], "grass_count": 3,
		"ivy": [], "loop": "wind", "loop2": "place_hum", "landmarks": ["mast", "crane", "tower/1"],
		"corners": [["rubble", 1], ["rubble", 1], ["pallet", 4], ["barrel", 4], ["generator", 1], ["cone", 1], ["grave", 3]], "steps": "concrete", "trees": 0.05, "dead_trees": true, "lamps": Color(1.0, 0.3, 0.2)},
	{"name": "THE YARD", "hour": "4:00 PM", "sub": "You're safe here.",
		"sun": Color(1.0, 0.8, 0.55), "energy": 2.7, "angle": Vector3(-0.98, 0.75, 0), "top": Color(0.28, 0.48, 0.72), "low": Color(0.96, 0.78, 0.56), "cloud": Color(1.0, 0.92, 0.8), "cover": 0.5,
		"ambient": Color(0.6, 0.66, 0.8), "ambient_energy": 0.92, "fog": Color(0.86, 0.74, 0.58), "fog_density": 0.0022, "tall": 16.0, "exposure": 1.15,
		"ground": [Color(0.43, 0.36, 0.22), Color(0.4, 0.38, 0.2), Color(0.47, 0.41, 0.26)], "grass": [Color(0.37, 0.43, 0.16), Color(0.5, 0.5, 0.22), Color(0.6, 0.54, 0.26)], "grass_count": 30,
		"ivy": [Color(0.27, 0.36, 0.14), Color(0.36, 0.42, 0.17), Color(0.5, 0.44, 0.16)], "loop": "wind", "loop2": "birds", "steps": "dirt"},
]
## The Rows in five parts. What a part doesn't say is as in ALL[0]. `walls`: which wall variants; `loops`: how loud each surrounding is.
const PARTS: Array[Dictionary] = [
	{"name": "THE FIELD", "walls": [3, 3, 0], "ground": [Color(0.5, 0.38, 0.19), Color(0.54, 0.43, 0.22), Color(0.44, 0.36, 0.17)], "fog": Color(0.95, 0.76, 0.46), "fog_density": 0.006, "energy": 2.7, "grass": 0.7, "trees": 0.0,
		"corners": [["CORN", 1], ["CORN", 1], ["CORN", 1], ["scarecrow", 5], ["fence", 1], ["hay", 2]], "loops": {"wind": -11.0, "crickets": -9.0}},
	{"name": "THE HOUSE", "walls": [4, 4, 1], "ground": [Color(0.33, 0.39, 0.18), Color(0.4, 0.42, 0.21), Color(0.29, 0.36, 0.16)], "fog": Color(0.86, 0.8, 0.68), "fog_density": 0.002, "energy": 2.5, "grass": 1.3, "trees": 0.1,
		"corners": [["BUSH", 3], ["BUSH", 3], ["picket", 1], ["barrel", 4], ["bench_seat", 1]], "loops": {"wind": -17.0, "crickets": -17.0, "birds": -14.0}},
	{"name": "THE BARN", "walls": [5, 5, 1], "ground": [Color(0.31, 0.22, 0.14), Color(0.36, 0.26, 0.16), Color(0.27, 0.2, 0.13)], "fog": Color(0.72, 0.52, 0.36), "fog_density": 0.007, "ambient": Color(0.7, 0.62, 0.62), "ambient_energy": 0.85, "energy": 2.2, "grass": 0.35, "trees": 0.0,
		"corners": [["hay", 2], ["hay", 2], ["pallet", 4], ["barrel", 4], ["crate", 3], ["reel", 1]], "loops": {"wind": -14.0, "place_creak": -13.0, "flies": -17.0}},
	{"name": "THE MILL", "walls": [0, 2, 6], "ground": [Color(0.47, 0.44, 0.36), Color(0.52, 0.48, 0.4), Color(0.42, 0.41, 0.33)], "fog": Color(0.7, 0.77, 0.82), "fog_density": 0.004, "ambient": Color(0.6, 0.72, 0.88), "sun": Color(1.0, 0.88, 0.7), "energy": 2.4, "grass": 0.6, "trees": 0.12,
		"corners": [["boulder", 2], ["boulder", 2], ["reel", 1], ["fence", 1], ["BUSH", 3]], "loops": {"wind": -4.0, "place_creak": -12.0}},
	{"name": "THE BACK FORTY", "walls": [7, 7, 2], "ground": [Color(0.27, 0.25, 0.22), Color(0.31, 0.28, 0.24), Color(0.23, 0.24, 0.2)], "fog": Color(0.55, 0.53, 0.52), "fog_density": 0.02, "ambient": Color(0.56, 0.6, 0.7), "ambient_energy": 0.8, "sun": Color(0.95, 0.78, 0.62), "energy": 1.5, "grass": 0.5, "trees": 0.22, "dead_trees": true,
		"corners": [["grave", 3], ["grave", 3], ["boulder", 2], ["rubble", 1], ["fence", 1]], "loops": {"wind": -15.0, "place_hum": -13.0}},
]
## The Freight, the same way.
const FREIGHT: Array[Dictionary] = [
	{"name": "THE SWITCHYARD", "walls": [0, 1, 2], "ground": [Color(0.27, 0.26, 0.27), Color(0.31, 0.29, 0.28), Color(0.24, 0.24, 0.26)], "fog": Color(0.5, 0.3, 0.3), "fog_density": 0.007, "energy": 1.9, "grass": 1.0, "trees": 0.0,
		"corners": [["pallet", 4], ["pallet", 4], ["crate", 3], ["barrel", 4], ["reel", 1], ["cone", 1]], "loops": {"wind": -10.0, "place_hum": -20.0}},
	{"name": "DISPATCH", "walls": [5, 5, 1], "ground": [Color(0.33, 0.31, 0.27), Color(0.37, 0.34, 0.29), Color(0.29, 0.28, 0.26)], "fog": Color(0.55, 0.38, 0.32), "fog_density": 0.004, "ambient": Color(0.62, 0.54, 0.66), "ambient_energy": 0.7, "energy": 1.8, "grass": 1.6, "trees": 0.0,
		"corners": [["bench_seat", 1], ["trash", 1], ["barrel", 4], ["crate", 3], ["pallet", 4]], "loops": {"wind": -17.0, "place_creak": -20.0}},
	{"name": "COLD STORAGE", "walls": [3, 3, 4], "ground": [Color(0.36, 0.39, 0.42), Color(0.4, 0.44, 0.47), Color(0.32, 0.35, 0.39)], "fog": Color(0.42, 0.5, 0.62), "fog_density": 0.016, "ambient": Color(0.46, 0.6, 0.86), "ambient_energy": 0.72, "sun": Color(0.75, 0.62, 0.7), "energy": 1.1, "grass": 0.0, "trees": 0.0,
		"corners": [["crate", 3], ["crate", 3], ["pallet", 4], ["generator", 1], ["trash", 1]], "loops": {"wind": -22.0, "place_hum": -9.0}},
	{"name": "THE TANKS", "walls": [6, 6, 2], "ground": [Color(0.25, 0.23, 0.2), Color(0.29, 0.26, 0.21), Color(0.2, 0.2, 0.19)], "fog": Color(0.42, 0.4, 0.28), "fog_density": 0.013, "ambient": Color(0.56, 0.56, 0.6), "ambient_energy": 0.62, "sun": Color(1.0, 0.56, 0.3), "energy": 1.5, "grass": 0.5, "trees": 0.0,
		"corners": [["barrel", 4], ["barrel", 4], ["barrel", 4], ["generator", 1], ["reel", 1], ["rubble", 1]], "loops": {"wind": -17.0, "place_hum": -12.0, "place_creak": -14.0}},
	{"name": "END OF THE LINE", "walls": [7, 7, 4], "ground": [Color(0.21, 0.2, 0.2), Color(0.25, 0.23, 0.22), Color(0.18, 0.18, 0.19)], "fog": Color(0.3, 0.2, 0.27), "fog_density": 0.02, "ambient": Color(0.46, 0.44, 0.66), "ambient_energy": 0.58, "sun": Color(0.95, 0.36, 0.3), "energy": 1.4, "grass": 1.2, "trees": 0.06, "dead_trees": true,
		"corners": [["rubble", 1], ["rubble", 1], ["pallet", 4], ["trash", 1], ["barrel", 4]], "loops": {"wind": -8.0, "place_creak": -15.0}},
]
## And Main Street.
const MAIN: Array[Dictionary] = [
	{"name": "THE SQUARE", "walls": [0, 1, 2], "ground": [Color(0.3, 0.31, 0.32), Color(0.34, 0.34, 0.34), Color(0.27, 0.28, 0.3)], "fog": Color(0.76, 0.8, 0.83), "fog_density": 0.009, "energy": 2.0, "grass": 0.7, "trees": 0.02,
		"corners": [["hydrant", 1], ["trash", 1], ["bench_seat", 1], ["cone", 1], ["crate", 3], ["BUSH", 2]], "loops": {"birds": -15.0, "place_creak": -18.0}},
	{"name": "BUNNY'S BLOCK", "walls": [3, 3, 0], "ground": [Color(0.27, 0.25, 0.28), Color(0.31, 0.28, 0.3), Color(0.24, 0.23, 0.26)], "fog": Color(0.8, 0.7, 0.72), "fog_density": 0.008, "ambient": Color(0.74, 0.68, 0.8), "ambient_energy": 0.78, "sun": Color(1.0, 0.82, 0.72), "energy": 1.9, "grass": 0.4, "trees": 0.0,
		"corners": [["dumpster", 2], ["trash", 1], ["crate", 3], ["barrel", 4], ["pallet", 4]], "loops": {"place_hum": -17.0, "wind": -20.0}},
	{"name": "TOWN HALL", "walls": [4, 4, 5], "ground": [Color(0.44, 0.42, 0.38), Color(0.49, 0.46, 0.41), Color(0.4, 0.39, 0.36)], "fog": Color(0.84, 0.81, 0.74), "fog_density": 0.006, "ambient": Color(0.74, 0.76, 0.8), "sun": Color(1.0, 0.9, 0.74), "energy": 2.1, "grass": 0.8, "trees": 0.1,
		"corners": [["BUSH", 2], ["BUSH", 2], ["bench_seat", 1], ["hydrant", 1]], "loops": {"birds": -12.0, "wind": -18.0}},
	{"name": "THE TRUCK LOT", "walls": [5, 6, 6], "ground": [Color(0.34, 0.31, 0.27), Color(0.38, 0.34, 0.29), Color(0.3, 0.28, 0.25)], "fog": Color(0.82, 0.77, 0.68), "fog_density": 0.01, "ambient": Color(0.74, 0.7, 0.7), "sun": Color(1.0, 0.86, 0.66), "energy": 2.0, "grass": 1.2, "trees": 0.0,
		"corners": [["barrel", 4], ["trash", 1], ["trash", 1], ["crate", 3], ["dumpster", 2], ["cone", 1]], "loops": {"flies": -14.0, "birds": -19.0}},
	{"name": "CHURCH STREET", "walls": [7, 7, 1], "ground": [Color(0.25, 0.28, 0.26), Color(0.29, 0.32, 0.28), Color(0.22, 0.25, 0.24)], "fog": Color(0.66, 0.73, 0.78), "fog_density": 0.024, "ambient": Color(0.6, 0.7, 0.82), "ambient_energy": 0.78, "sun": Color(0.9, 0.9, 0.95), "energy": 1.4, "grass": 1.6, "trees": 0.18, "dead_trees": true,
		"corners": [["grave", 3], ["BUSH", 2], ["bench_seat", 1], ["rubble", 1]], "loops": {"wind": -12.0, "place_creak": -15.0}},
]
const OUTER := 22.0
const THICK := 1.2
const SIGN_RED := Color(0.62, 0.17, 0.12)

static var _walls := {}


static func parts(zone: int) -> Array[Dictionary]:
	return [PARTS, FREIGHT, MAIN][zone]

# --- Light and sky -------------------------------------------------------------------------------------------------------

static func light(into: Node3D, look: Dictionary) -> void:
	var e := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://src/art/sky.gdshader")
	for k: String in ["top", "low", "cloud", "cover"]:
		sky_mat.set_shader_parameter(k, look[k])
	sky_mat.set_shader_parameter("stars", look.get("stars", 0.0))
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sky_mat
	e.sky.radiance_size = Sky.RADIANCE_SIZE_64
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = look.ambient
	e.ambient_light_energy = look.ambient_energy
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = look.exposure
	e.tonemap_white = 1.6
	e.fog_enabled = true
	e.fog_light_color = look.fog
	e.fog_density = look.fog_density
	e.fog_sky_affect = 0.25
	e.fog_aerial_perspective = 0.25
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.08
	var w := WorldEnvironment.new()
	w.name = "Weather"
	w.environment = e
	into.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation = look.angle
	sun.light_color = look.sun
	sun.light_energy = look.energy
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.2
	sun.shadow_opacity = 0.9
	into.add_child(sun)
	Display.dress(e, sun)


## Hills and forest beyond the walls.
static func horizon(into: Node3D, look: Dictionary, middle: Vector3, radius: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(look.name)
	var haze: Color = (look.low as Color).lerp(look.top, 0.35)
	for i in 14:
		var a := TAU * i / 14.0 + r.randf_range(-0.12, 0.12)
		var far := i % 2 == 0
		var m := MeshInstance3D.new()
		var tone := Color(0.24, 0.29, 0.22).lerp(haze, 0.25) if not far else Color(0.34, 0.38, 0.44).lerp(haze, 0.35)
		m.mesh = Flora.mountain(i, far, tone)
		var d := radius + (260.0 if far else 130.0)
		var h := r.randf_range(130, 190) if far else r.randf_range(38, 62)
		m.position = middle + Vector3(cos(a) * d, -4, sin(a) * d)
		m.scale = Vector3(h * 1.15, h, h * 1.15) if far else Vector3(95, h, 80)
		m.rotation.y = r.randf() * TAU
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		into.add_child(m)

# --- Walls: C long along x, both sides finished, foot at 0 -------------------------------------------------------------------

const VARIANTS := 3

static func wall(zone: int, variant: int) -> ArrayMesh:
	var key := "w%d/%d" % [zone, variant]
	if not _walls.has(key):
		var s := Shape.new(hash(key))
		(Looks as GDScript).call("_wall_%d" % (0 if zone == YARD else zone), s, variant, ALL[zone].tall)
		_walls[key] = s.commit()
	return _walls[key]


static func pillar(zone: int) -> ArrayMesh:
	var key := "p%d" % zone
	if not _walls.has(key):
		var s := Shape.new(hash(key))
		var tall: float = ALL[zone].tall
		match zone:
			1:
				s.box(Vector3(0, tall * 0.5, 0), Vector3(1.5, tall + 0.6, 1.5), Color(0.3, 0.31, 0.34))
				for i in 4:
					s.box(Vector3(0.7 * (1 if i % 2 else -1), tall * 0.5, 0.7 * (1 if i < 2 else -1)), Vector3(0.22, tall + 0.7, 0.22), Color(0.72, 0.52, 0.12))
			2:
				var b := Color(0.62, 0.57, 0.5)
				s.box(Vector3(0, tall * 0.5, 0), Vector3(1.45, tall + 0.5, 1.45), b)
				for y: float in [0.4, 4.0, tall + 0.2]:
					s.box(Vector3(0, y, 0), Vector3(1.65, 0.4, 1.65), b.lightened(0.1))
			3:
				s.loft([[Vector3.ZERO, 1.05, 1.05, Color(0.3, 0.35, 0.33)], [Vector3(0, 0.7, 0), 0.92, 0.92, Color(0.34, 0.39, 0.37)], [Vector3(0, tall - 1.2, 0), 0.88, 0.88, Color(0.34, 0.39, 0.37)], [Vector3(0, tall, 0), 1.5, 1.5, Color(0.3, 0.35, 0.33)]], 8, true, true, PI / 8)
			4:
				s.box(Vector3(0, tall * 0.5, 0), Vector3(1.6, tall + 1.0, 1.6), Color(0.42, 0.4, 0.4), Vector2(0.85, 0.85))
				s.box(Vector3(0, 2.2, 0), Vector3(1.66, 0.3, 1.66), Color(0.55, 0.14, 0.1))
			_:
				for i in 5:
					var h := (tall + 0.8) / 5.0
					s.box(Vector3(s.rand(-0.05, 0.05), h * (i + 0.5), s.rand(-0.05, 0.05)), Vector3(1.55, h - 0.05, 1.55), Color(0.5, 0.48, 0.44).darkened(s.rand(0, 0.14)), Vector2(0.97, 0.97), Vector3(0, s.rand(-0.05, 0.05), 0))
		_walls[key] = s.commit()
	return _walls[key]


static func _wall_0(s: Shape, k: int, tall: float) -> void:        ## big stone, a timber foot, moss
	s.shade = 0.05
	var stone := Color(0.52, 0.5, 0.45)
	if k == 5:                                # barn boards, once red
		s.box(Vector3(0, tall * 0.5, 0), Vector3(6, tall, 0.9), Color(0.2, 0.12, 0.09))
		for z: float in [-1.0, 1.0]:
			for i in 12:
				var red := Color(0.47, 0.17, 0.11).darkened(s.rand(0.0, 0.3)).lerp(Color(0.42, 0.36, 0.3), s.rand(0.0, 0.45))
				var cut := s.rand(3.4, 6.5)
				s.box(Vector3(-2.75 + i * 0.5, cut * 0.5, 0.5 * z), Vector3(0.47, cut - 0.03, 0.12), red)
				s.box(Vector3(-2.75 + i * 0.5, (cut + tall) * 0.5, 0.49 * z), Vector3(0.47, tall - cut - 0.03, 0.12), red.darkened(0.12))
			for y: float in [0.5, 4.0, 8.0, 11.6]:
				s.box(Vector3(0, y, 0.59 * z), Vector3(5.9, 0.28, 0.1), Color(0.72, 0.68, 0.6).darkened(s.rand(0.05, 0.25)))
			s.box(Vector3(0, 2.25, 0.59 * z), Vector3(4.6, 0.24, 0.09), Color(0.68, 0.64, 0.56), Vector2.ONE, Vector3(0, 0, 0.7 * z))
		return
	if k == 4:                                # whitewashed brick with a trellis on it: somebody had a garden
		for y in int(tall / 1.0):
			var x := -3.0 - (y % 2) * 0.5
			while x < 3.0:
				var a := maxf(x, -3.0)
				var b := minf(x + 1.5, 3.0)
				if b - a > 0.05:
					s.box(Vector3((a + b) * 0.5, y + 0.5, 0), Vector3(b - a - 0.02, 0.98, THICK - 0.06), Color(0.77, 0.74, 0.67).lerp(Color(0.55, 0.34, 0.27), 0.75 if s.rand(0, 1) < 0.2 else s.rand(0.0, 0.12)).darkened(maxf(0.0, 0.18 - y * 0.05)))
				x += 1.5
		for z: float in [-1.0, 1.0]:
			for i in 6:
				s.box(Vector3(-1.5 + i * 0.6, 1.8, 0.63 * z), Vector3(0.05, 3.4, 0.03), Props.WOOD.lightened(0.15))
			for i in 5:
				s.box(Vector3(0, 0.6 + i * 0.7, 0.65 * z), Vector3(3.2, 0.05, 0.03), Props.WOOD.lightened(0.15))
			for i in 9:
				s.rock(Vector3(s.rand(-1.5, 1.5), s.rand(0.5, 3.4), 0.7 * z), Vector3.ONE * s.rand(0.12, 0.22), Color(0.72, 0.16, 0.2).darkened(s.rand(0, 0.4)))
		return
	if k == 3:                                # a bank of earth and roots, and stone on top of it: the field grew over the wall
		for i in 7:
			for z: float in [-1.0, 1.0]:
				s.rock(Vector3(-2.6 + i * 0.87, s.rand(0.4, 1.3), 0.42 * z), Vector3(1.3, s.rand(1.6, 3.0), 0.62), Color(0.4, 0.29, 0.16).darkened(s.rand(0, 0.25)))
				var at := Vector3(-2.7 + i * 0.9, s.rand(2.5, 4.4), 0.66 * z)
				for j in 4:
					var to := Vector3(at.x + s.rand(-0.35, 0.35), at.y - s.rand(0.5, 0.9), 0.72 * z)
					s.rod(at, to, 0.035 - j * 0.006, Color(0.34, 0.25, 0.15), 4)
					at = to
		stone = Color(0.6, 0.52, 0.38)
	elif k == 6:                              # patched with tin
		for z: float in [-1.0, 1.0]:
			for i in 4:
				var c: Color = [Props.STEEL.lightened(0.1), Props.RUST.lightened(0.1), Color(0.42, 0.5, 0.52)][i % 3]
				s.box(Vector3(-2.2 + i * 1.45, 1.6 + s.rand(-0.3, 0.4), 0.67 * z), Vector3(1.5, s.rand(2.6, 3.4), 0.05), c.darkened(s.rand(0, 0.2)), Vector2.ONE, Vector3(0, 0, s.rand(-0.06, 0.06)))
		stone = Color(0.56, 0.55, 0.51)
	elif k == 7:                              # nearly black, split, and things have been scratched into it
		stone = Color(0.32, 0.31, 0.31)
		for z: float in [-1.0, 1.0]:
			for i in 14:
				var x0 := -1.9 + (i / 5) * 1.3
				s.box(Vector3(x0 + (i % 5) * 0.12, 1.75 - (i / 5) * 0.12, 0.665 * z), Vector3(0.025, 0.4, 0.02), Color(0.62, 0.6, 0.56), Vector2.ONE, Vector3(0, 0, s.rand(-0.08, 0.08) + (1.05 if i % 5 == 4 else 0.0)))
	var rows := int(tall / 2.0)
	for y in rows:
		var x := -3.0
		while x < 2.99:
			var w := minf(s.rand(1.5, 2.6), 3.0 - x)
			if 3.0 - x - w < 0.8:
				w = 3.0 - x
			var t := stone.darkened(s.rand(0.0, 0.2)).lerp(Color(0.36, 0.4, 0.24), maxf(0.0, s.rand(-0.2, 0.55) - y * 0.05))
			s.box(Vector3(x + w * 0.5, y * 2.0 + 1.0, 0), Vector3(w - 0.03, 1.97, THICK + s.rand(-0.16, 0.12)), t, Vector2(0.985, 0.95))
			x += w
	if k == 1:
		for i in 9:
			for z: float in [-1.0, 1.0]:
				s.box(Vector3(-2.65 + i * 0.66, 1.05, 0.68 * z), Vector3(0.6, s.rand(1.8, 2.4), 0.09), Props.WOOD.darkened(s.rand(0, 0.25)), Vector2.ONE, Vector3(0, 0, s.rand(-0.03, 0.03)))
		for z: float in [-1.0, 1.0]:
			s.box(Vector3(0, 1.5, 0.76 * z), Vector3(5.8, 0.18, 0.06), Props.WOOD)


static func _wall_1(s: Shape, k: int, tall: float) -> void:        ## containers, five high
	if k == 3 or k == 4:                      # refrigerated: white, ribbed, a row of dead fans
		var white := Color(0.68, 0.72, 0.74) if k == 3 else Color(0.5, 0.55, 0.6)
		s.shade = 0.03
		s.box(Vector3(0, tall * 0.5, 0), Vector3(6, tall, THICK - 0.1), white)
		for z: float in [-1.0, 1.0]:
			for y in 4:
				s.box(Vector3(0, y * 3.0 + 0.09, 0.57 * z), Vector3(6, 0.2, 0.1), white.darkened(0.35))
				for i in 8:
					s.box(Vector3(-2.6 + i * 0.74, y * 3.0 + 1.55, 0.565 * z), Vector3(0.5, 2.5, 0.06), white.darkened(s.rand(0.0, 0.1)))
			for i in 7:                             # what ran down it
				s.box(Vector3(s.rand(-2.7, 2.7), s.rand(0.8, 6.0), 0.6 * z), Vector3(s.rand(0.05, 0.16), s.rand(0.9, 2.4), 0.02), Props.RUST.lerp(white, 0.35), Vector2(0.4, 1))
			for x: float in [-1.5, 1.5]:
				s.at = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x, 4.5, 0.62 * z))
				s.disc(Vector3.ZERO, 0.62, 0.14, Props.DARK, 10)
				s.disc(Vector3.ZERO, 0.2, 0.2, Props.STEEL, 6)
				s.at = Transform3D.IDENTITY
				for a in 3:
					s.box(Vector3(x, 4.5, 0.7 * z), Vector3(1.1, 0.1, 0.03), Props.STEEL.darkened(0.2), Vector2.ONE, Vector3(0, 0, a * PI / 3 + 0.3))
			if k == 4:                               # and frost at the foot
				for i in 8:
					s.rock(Vector3(-2.7 + i * 0.77, 0.12, 0.62 * z), Vector3(0.95, s.rand(0.3, 0.8), 0.3), Color(0.82, 0.89, 0.95))
		return
	if k == 6:                                # concrete with pipes on it
		var grey := Color(0.42, 0.41, 0.38)
		for y in 4:
			for i in 2:
				s.box(Vector3(-1.5 + i * 3.0, y * 3.0 + 1.5, 0), Vector3(2.96, 2.96, THICK - 0.1), grey.darkened(s.rand(0, 0.15)))
		for z: float in [-1.0, 1.0]:
			for q: Array in [[2.75, 0.15, SIGN_RED], [3.2, 0.11, Color(0.3, 0.42, 0.5)], [5.9, 0.2, Color(0.72, 0.56, 0.18)], [9.0, 0.13, Props.RUST]]:
				s.rod(Vector3(-3, q[0], 0.72 * z), Vector3(3, q[0], 0.72 * z), q[1], q[2], 7)
				for x: float in [-2.0, 1.0]:
					s.box(Vector3(x, q[0], 0.66 * z), Vector3(0.12, q[1] * 2.6, q[1] * 2.6), Props.DARK)
			s.rod(Vector3(1.9, 0, 0.75 * z), Vector3(1.9, 5.9, 0.75 * z), 0.12, Props.RUST, 7)
			s.box(Vector3(1.9, 1.1, 0.86 * z), Vector3(0.44, 0.44, 0.06), SIGN_RED, Vector2.ONE, Vector3(0, 0, 0.4))
		return
	if k == 5:                                # brick with a tin foot and one lit window high up
		var brick := Color(0.45, 0.27, 0.22)
		s.shade = 0.04
		s.box(Vector3(0, tall * 0.5, 0), Vector3(6, tall, THICK - 0.1), brick)
		for z: float in [-1.0, 1.0]:
			for i in 44:
				s.box(Vector3(s.rand(-2.8, 2.8), s.rand(2.5, tall - 0.3), 0.555 * z), Vector3(0.42, 0.16, 0.03), brick.darkened(s.rand(0.03, 0.24)))
			for i in 10:
				s.box(Vector3(-2.7 + i * 0.6, 1.1, 0.57 * z), Vector3(0.55, 2.2, 0.07), Color(0.32, 0.4, 0.4).darkened(s.rand(0, 0.2)))
			s.box(Vector3(0, 2.25, 0.6 * z), Vector3(6, 0.16, 0.12), Color(0.8, 0.62, 0.2))
			for x: float in [-1.6, 1.6]:
				s.box(Vector3(x, 6.2, 0.56 * z), Vector3(1.6, 1.9, 0.08), Props.DARK)
				s.glow = 0.55 if x > 0 and z > 0 else 0.0
				for i in 6:
					s.box(Vector3(x - 0.5 + (i % 3) * 0.5, 5.8 + i / 3 * 0.85, 0.6 * z), Vector3(0.42, 0.74, 0.05), Color(0.95, 0.72, 0.36) if s.glow > 0 else Props.GLASS)
				s.glow = 0.0
		return
	if k == 7:                                # burnt out, doors hanging, and somebody has been counting
		for y in 5:
			var ash := Color(0.2, 0.17, 0.16).lerp(Props.RUST, s.rand(0.0, 0.5))
			var y1 := y * tall / 5.0
			s.box(Vector3(s.rand(-0.06, 0.06), y1 + 1.2, 0), Vector3(6.0, 2.36, THICK - s.rand(0.02, 0.2)), ash)
			for z: float in [-1.0, 1.0]:
				for i in 9:
					s.box(Vector3(-2.6 + i * 0.65, y1 + 1.2, 0.57 * z), Vector3(0.12, 2.0, 0.08), ash.darkened(0.25))
		for z: float in [-1.0, 1.0]:
			for i in 15:
				s.box(Vector3(-1.7 + (i % 5) * 0.13 + i / 5 * 1.1, 1.7 - i / 5 * 0.2, 0.63 * z), Vector3(0.03, 0.42, 0.02), Color(0.75, 0.72, 0.66), Vector2.ONE, Vector3(0, 0, s.rand(-0.08, 0.08) + (1.05 if i % 5 == 4 else 0.0)))
		return
	var paint := [Color(0.62, 0.2, 0.14), Color(0.17, 0.33, 0.47), Color(0.78, 0.5, 0.14), Color(0.27, 0.4, 0.3), Color(0.5, 0.5, 0.5), Color(0.5, 0.25, 0.14)]
	var h := tall / 5.0
	for y in 5:
		var tone: Color = paint[(k * 5 + y * (k + 2)) % 6]
		var y0 := y * h
		s.shade = 0.03
		s.box(Vector3(0, y0 + 0.1, 0), Vector3(6.0, 0.2, THICK + 0.04), tone.darkened(0.3))
		s.box(Vector3(0, y0 + h - 0.09, 0), Vector3(6.0, 0.18, THICK + 0.04), tone.darkened(0.2))
		for z: float in [-1.0, 1.0]:
			for i in 12:
				var x0 := -3.0 + i * 0.5
				var a := Vector3(x0, y0 + 0.2, 0.58 * z)
				for q: Array in [[0.0, 0.0, 0.17, 0.0], [0.17, 0.0, 0.25, -0.09], [0.25, -0.09, 0.42, -0.09], [0.42, -0.09, 0.5, 0.0]]:
					var p0 := a + Vector3(q[0], 0, q[1] * z)
					var p1 := a + Vector3(q[2], 0, q[3] * z)
					var up := Vector3(0, h - 0.38, 0)
					var c := tone.darkened(0.12) if q[1] != q[3] else tone
					if z > 0:
						s.quad(p1, p0, p0 + up, p1 + up, c)
					else:
						s.quad(p0, p1, p1 + up, p0 + up, c)
			for i in 3:
				s.box(Vector3(s.rand(-2.6, 2.6), y0 + s.rand(0.3, 1.2), 0.585 * z), Vector3(s.rand(0.15, 0.6), s.rand(0.2, 0.8), 0.02), Props.RUST, Vector2(0.6, 1))


static func _wall_2(s: Shape, k: int, tall: float) -> void:        ## shop fronts with flats over them
	if k > 2:
		_street_wall(s, k, tall)
		return
	s.shade = 0.035
	var brick: Color = [Color(0.6, 0.33, 0.26), Color(0.72, 0.66, 0.54), Color(0.38, 0.47, 0.5)][k]
	var trim := Color(0.85, 0.81, 0.72)
	s.box(Vector3(0, tall * 0.5, 0), Vector3(6.0, tall, THICK - 0.1), brick)
	s.box(Vector3(0, tall - 0.15, 0), Vector3(6.02, 0.5, THICK + 0.35), trim)
	s.box(Vector3(0, 3.9, 0), Vector3(6.02, 0.25, THICK + 0.14), trim)
	for i in 40:                              # single bricks, so the wall isn't one flat face
		for z: float in [-1.0, 1.0]:
			s.box(Vector3(s.rand(-2.8, 2.8), s.rand(4.3, tall - 0.6), 0.555 * z), Vector3(0.42, 0.16, 0.03), brick.darkened(s.rand(0.03, 0.22)))
	for z: float in [-1.0, 1.0]:
		s.at = Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3.ZERO)
		for y in 2:
			for i in 3:
				var p := Vector3(-1.95 + i * 1.95, 6.0 + y * 3.1, 0.56)
				s.box(p, Vector3(1.12, 1.75, 0.09), trim)
				s.glow = 0.5 if s.rand(0, 1) < 0.14 else 0.0
				s.box(p + Vector3(0, 0, 0.03), Vector3(0.9, 1.5, 0.08), Color(0.95, 0.75, 0.42) if s.glow > 0 else Props.GLASS.lightened(s.rand(0, 0.12)))
				s.glow = 0.0
				s.box(p + Vector3(0, 0, 0.07), Vector3(0.06, 1.5, 0.05), trim)
				s.box(p + Vector3(0, -0.95, 0.08), Vector3(1.3, 0.12, 0.25), trim)
				if s.rand(0, 1) < 0.3:
					for b in 3:
						s.box(p + Vector3(0, -0.5 + b * 0.45, 0.1), Vector3(1.2, 0.17, 0.05), Props.WOOD, Vector2.ONE, Vector3(0, 0, s.rand(-0.15, 0.15)))
		var shop: Color = [Color(0.16, 0.32, 0.32), Color(0.5, 0.16, 0.13), Color(0.24, 0.22, 0.32)][(k + int(z > 0)) % 3]
		s.box(Vector3(0, 1.9, 0.56), Vector3(5.5, 3.7, 0.12), shop)
		s.box(Vector3(-0.95, 1.75, 0.6), Vector3(3.2, 2.1, 0.12), Props.GLASS)
		s.box(Vector3(-0.95, 1.75, 0.64), Vector3(0.08, 2.1, 0.1), shop.lightened(0.1))
		s.box(Vector3(1.8, 1.4, 0.6), Vector3(1.15, 2.6, 0.12), shop.darkened(0.35))
		s.box(Vector3(1.8, 1.75, 0.64), Vector3(0.8, 1.4, 0.1), Props.GLASS)
		s.box(Vector3(0, 3.4, 0.62), Vector3(5.0, 0.55, 0.12), trim.darkened(0.1))
		if (k + int(z > 0)) % 2 == 0:
			for i in 10:
				s.box(Vector3(-2.25 + i * 0.5, 2.95, 0.98), Vector3(0.5, 0.05, 0.95), shop.lightened(0.15) if i % 2 else trim, Vector2.ONE, Vector3(0.42, 0, 0))
	s.at = Transform3D.IDENTITY


## The other streets: 3 Bunny's block (dark brick, neon), 4 town hall (pale stone, columns), 5 clapboard, 6 a fence of signs round the
## truck lot, 7 wet stone with tall narrow windows behind the church.
static func _street_wall(s: Shape, k: int, tall: float) -> void:
	s.shade = 0.035
	var tone: Color = [Color(0.34, 0.2, 0.24), Color(0.74, 0.7, 0.61), Color(0.62, 0.66, 0.6), Color(0.66, 0.5, 0.34), Color(0.4, 0.43, 0.43)][k - 3]
	s.box(Vector3(0, tall * 0.5, 0), Vector3(6.0, tall, THICK - 0.1), tone)
	s.box(Vector3(0, tall - 0.15, 0), Vector3(6.02, 0.5, THICK + 0.3), tone.lightened(0.14))
	for z: float in [-1.0, 1.0]:
		s.at = Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3.ZERO)
		match k:
			3:
				for i in 46:
					s.box(Vector3(s.rand(-2.8, 2.8), s.rand(0.3, tall - 0.6), 0.555), Vector3(0.42, 0.16, 0.03), tone.darkened(s.rand(0.03, 0.25)))
				s.box(Vector3(-1.3, 1.15, 0.58), Vector3(1.2, 2.3, 0.1), Color(0.2, 0.22, 0.24))         # back doors, a fan, a ladder that goes nowhere
				s.box(Vector3(1.4, 2.5, 0.62), Vector3(1.1, 0.9, 0.2), Props.STEEL.darkened(0.3))
				for i in 4:
					s.box(Vector3(1.4, 2.2 + i * 0.2, 0.74), Vector3(1.0, 0.05, 0.03), Props.DARK)
				for x: float in [0.2, 0.75]:
					s.rod(Vector3(x, 4.2, 0.85), Vector3(x, tall - 0.5, 0.85), 0.035, Props.DARK, 4)
				for i in 9:
					s.rod(Vector3(0.2, 4.6 + i * 0.75, 0.85), Vector3(0.75, 4.6 + i * 0.75, 0.85), 0.025, Props.DARK, 4)
				s.glow = 0.9
				s.box(Vector3(-1.3, 3.4, 0.66), Vector3(1.9, 0.12, 0.06), [Color(1.0, 0.35, 0.55), Color(0.35, 0.8, 0.95)][int(z > 0)])
				s.glow = 0.0
			4:
				s.box(Vector3(0, 0.5, 0.6), Vector3(6.0, 1.0, 0.3), tone.darkened(0.16))
				for x: float in [-2.1, 0.0, 2.1]:
					s.loft([[Vector3(x, 1.0, 0.68), 0.34, 0.34, tone.lightened(0.1)], [Vector3(x, 8.2, 0.68), 0.27, 0.27, tone.lightened(0.16)]], 9)
					s.box(Vector3(x, 8.35, 0.7), Vector3(0.9, 0.3, 0.5), tone.lightened(0.14))
				s.box(Vector3(0, 8.9, 0.66), Vector3(6.0, 0.7, 0.36), tone.lightened(0.05))
				for x: float in [-1.05, 1.05]:
					s.box(Vector3(x, 4.4, 0.57), Vector3(1.0, 3.6, 0.07), Props.GLASS.darkened(0.15))
					s.box(Vector3(x, 4.4, 0.61), Vector3(0.07, 3.6, 0.05), tone.lightened(0.2))
					s.box(Vector3(x, 4.4, 0.61), Vector3(1.0, 0.07, 0.05), tone.lightened(0.2))
			5:
				for y in int(tall / 0.5):
					s.box(Vector3(0, 0.25 + y * 0.5, 0.56), Vector3(5.98, 0.44, 0.08), tone.darkened(s.rand(0.0, 0.14)), Vector2.ONE, Vector3(-0.09, 0, 0))
				for p: Vector2 in [Vector2(-1.4, 5.6), Vector2(1.4, 5.6), Vector2(-1.4, 8.9), Vector2(1.4, 8.9)]:
					s.box(Vector3(p.x, p.y, 0.62), Vector3(1.35, 1.8, 0.08), Color(0.88, 0.85, 0.78))
					s.box(Vector3(p.x, p.y, 0.66), Vector3(1.05, 1.5, 0.06), Props.GLASS)
					for side: float in [-1.0, 1.0]:
						s.box(Vector3(p.x + 0.92 * side, p.y, 0.64), Vector3(0.42, 1.8, 0.07), Color(0.24, 0.34, 0.34))
				s.box(Vector3(0, 1.3, 0.62), Vector3(1.3, 2.6, 0.1), Color(0.42, 0.17, 0.13))
				s.box(Vector3(0, 2.95, 1.05), Vector3(2.0, 0.1, 1.0), Color(0.3, 0.32, 0.32), Vector2.ONE, Vector3(0.2, 0, 0))
			6:                                       # whatever could be nailed up, paint and all
				var paints := [Color(0.75, 0.24, 0.16), Color(0.88, 0.7, 0.24), Color(0.2, 0.46, 0.46), Color(0.84, 0.8, 0.7), Color(0.36, 0.3, 0.4)]
				for y in 6:
					for i in 3:
						s.box(Vector3(-2.0 + i * 2.0 + s.rand(-0.15, 0.15), 1.0 + y * 2.0, 0.58), Vector3(1.96, s.rand(1.6, 1.96), 0.08), (paints[int(s.rand(0, 4.99))] as Color).lerp(tone, 0.35), Vector2.ONE, Vector3(0, 0, s.rand(-0.03, 0.03)))
				for x: float in [-2.9, 0.1, 2.9]:
					s.box(Vector3(x, tall * 0.5, 0.66), Vector3(0.16, tall, 0.1), Props.WOOD.darkened(0.2))
			7:
				for y in 6:
					for i in 4:
						s.box(Vector3(-2.25 + i * 1.5, y * 2.0 + 1.0, 0.54), Vector3(1.46, 1.95, 0.08 + s.rand(0, 0.05)), tone.darkened(s.rand(0.0, 0.16)).lerp(Color(0.24, 0.34, 0.24), 0.4 if y == 0 else 0.0))
				for x: float in [-1.5, 1.5]:
					s.box(Vector3(x, 5.6, 0.62), Vector3(1.0, 4.4, 0.06), tone.lightened(0.12), Vector2(0.7, 1))
					s.glow = 0.28
					for i in 5:
						s.box(Vector3(x, 4.0 + i * 0.75, 0.66), Vector3(0.62, 0.66, 0.05), [Color(0.55, 0.18, 0.16), Color(0.2, 0.36, 0.55), Color(0.72, 0.56, 0.2), Color(0.22, 0.44, 0.3)][(i + int(x > 0)) % 4])
					s.glow = 0.0
	s.at = Transform3D.IDENTITY


static func _wall_3(s: Shape, k: int, tall: float) -> void:        ## old concrete, pipes, green marks of the water
	s.shade = 0.05
	var c := Color(0.36, 0.41, 0.39)
	for i in 4:
		for y in 4:
			var t := c.darkened(s.rand(0, 0.13)).lerp(Color(0.16, 0.27, 0.2), 0.55 if y == 0 else maxf(0.0, s.rand(-0.3, 0.3)))
			s.box(Vector3(-2.25 + i * 1.5, (y + 0.5) * tall / 4, 0), Vector3(1.47, tall / 4 - 0.03, THICK + s.rand(-0.06, 0.05)), t)
	for z: float in [-1.0, 1.0]:
		var heights: Array = [[2.7, 0.2], [3.3, 0.12], [6.3, 0.26]] if k != 1 else [[4.4, 0.34]]
		for p: Array in heights:
			var tone: Color = [Color(0.45, 0.27, 0.16), Color(0.24, 0.38, 0.38), Color(0.5, 0.42, 0.18)][int(p[0]) % 3]
			s.rod(Vector3(-3, p[0], 0.62 * z + p[1] * z), Vector3(3, p[0], 0.62 * z + p[1] * z), p[1], tone, 7)
			for x: float in [-1.8, 1.2]:
				s.rod(Vector3(x, p[0], 0.62 * z + p[1] * z), Vector3(x + 0.18, p[0], 0.62 * z + p[1] * z), p[1] * 1.25, tone.darkened(0.25), 7)
		if k == 2:
			s.box(Vector3(0.4, 1.3, 0.6 * z), Vector3(1.5, 1.5, 0.16), c.darkened(0.3))
			for i in 5:
				s.rod(Vector3(-0.15 + i * 0.27, 0.6, 0.7 * z), Vector3(-0.15 + i * 0.27, 2.0, 0.7 * z), 0.035, Props.RUST, 5)


static func _wall_4(s: Shape, k: int, tall: float) -> void:        ## the wall: poured concrete, too tall, somebody has been counting
	s.shade = 0.04
	var c := Color(0.47, 0.45, 0.45)
	for y in 4:
		for i in 2:
			s.box(Vector3(-1.5 + i * 3.0, (y + 0.5) * tall / 4, 0), Vector3(2.97, tall / 4 - 0.05, THICK), c.darkened(s.rand(0, 0.14)))
			for z: float in [-1.0, 1.0]:
				for q: Vector2 in [Vector2(-0.8, 0.8), Vector2(0.8, 0.8), Vector2(-0.8, -0.8), Vector2(0.8, -0.8)]:
					s.box(Vector3(-1.5 + i * 3.0 + q.x, (y + 0.5) * tall / 4 + q.y, 0.6 * z), Vector3(0.12, 0.12, 0.03), c.darkened(0.45))
	for x: float in [-2.9, 0.0]:
		s.box(Vector3(x, tall * 0.5, 0), Vector3(0.3, tall + 0.3, THICK + 0.3), c.darkened(0.15))
	for z: float in [-1.0, 1.0]:
		if k == 0:                              # tallies
			for g in 5:
				for i in 5:
					s.box(Vector3(-2.3 + (g % 3) * 0.75 + (i * 0.1 if i < 4 else 0.15), 1.9 - (g / 3) * 0.6, 0.61 * z), Vector3(0.03, 0.4 if i < 4 else 0.55, 0.02), Color(0.9, 0.88, 0.85), Vector2.ONE, Vector3(0, 0, 0.0 if i < 4 else 1.0))
		elif k == 1:                            # scaffold
			for x: float in [-2.4, 0.0, 2.4]:
				s.rod(Vector3(x, 0, 0.75 * z), Vector3(x, 9, 0.75 * z), 0.035, Props.RUST, 5)
			for y: float in [2.9, 5.9, 8.8]:
				s.rod(Vector3(-2.9, y, 0.78 * z), Vector3(2.9, y, 0.78 * z), 0.03, Props.RUST, 5)
				s.box(Vector3(0, y + 0.06, 0.74 * z), Vector3(5.6, 0.05, 0.26), Props.WOOD)
			s.rod(Vector3(-2.4, 3, 0.76 * z), Vector3(0, 5.9, 0.76 * z), 0.025, Props.RUST, 4)
		else:
			s.box(Vector3(0, 2.2, 0.6 * z), Vector3(6.0, 0.35, 0.04), Color(0.55, 0.13, 0.1))
			s.glow = 1.5
			s.box(Vector3(1.4, 5.2, 0.66 * z), Vector3(0.35, 0.2, 0.14), Color(1.0, 0.25, 0.15))
			s.glow = 0.0


## The wall around it all: far too tall.
static func outer(zone: int) -> ArrayMesh:
	var key := "o%d" % zone
	if not _walls.has(key):
		var s := Shape.new(hash(key))
		var c := Color(0.5, 0.48, 0.45) if zone != 3 else Color(0.33, 0.38, 0.36)
		if zone == 4:
			c = Color(0.44, 0.41, 0.41)
		var tall := OUTER if zone != 3 else 9.0
		var rows := int(tall / 4.4)
		for y in rows:
			for i in 2:
				s.box(Vector3(-1.5 + i * 3.0, (y + 0.5) * tall / rows, 0), Vector3(2.96, tall / rows - 0.05, 1.6 + s.rand(-0.08, 0.08)), c.darkened(s.rand(0, 0.13)).lerp(Color(0.33, 0.37, 0.24), 0.35 if y == 0 and zone in [0, YARD] else 0.0))
		s.box(Vector3(-2.95, tall * 0.5, 0), Vector3(0.6, tall + 0.4, 2.2), c.darkened(0.18))
		s.box(Vector3(0, tall + 0.1, 0), Vector3(6.05, 0.5, 2.0), c.darkened(0.25))
		_walls[key] = s.commit()
	return _walls[key]


## The floor in squares of 2 m, coloured by what is walked on and what grows.
## `part_at`: which part of the zone a place belongs to; the edges run into each other.
static func ground(zone: int, wide: float, deep: float, p_seed: int, part_at := Callable()) -> ArrayMesh:
	var s := Shape.new(p_seed)
	s.shade = 0.035
	var noise := FastNoiseLite.new()
	noise.seed = p_seed
	noise.frequency = 0.045
	var tones: Array = ALL[zone].ground
	var nx := int(wide / 2.0)
	var nz := int(deep / 2.0)
	var h := func(x: int, z: int) -> float: return noise.get_noise_2d(x * 9.0, z * 9.0) * (0.09 if zone in [0, YARD] else 0.03)
	for z in nz:
		for x in nx:
			var v := noise.get_noise_2d(x * 2.0, z * 2.0) + s.rand(-0.16, 0.16)
			if part_at.is_valid():
				tones = parts(zone)[part_at.call(Vector3(x * 2.0 + 1.0 + s.rand(-2.5, 2.5), 0, z * 2.0 + 1.0 + s.rand(-2.5, 2.5)))].ground
			var tone: Color = tones[0] if absf(v) < 0.15 else tones[1] if v < 0 else tones[2]
			var a := Vector3(x * 2.0, h.call(x, z), z * 2.0)
			var b := Vector3(x * 2.0 + 2, h.call(x + 1, z), z * 2.0)
			var c := Vector3(x * 2.0 + 2, h.call(x + 1, z + 1), z * 2.0 + 2)
			var d := Vector3(x * 2.0, h.call(x, z + 1), z * 2.0 + 2)
			if (x + z) % 2:
				s.quad(a, b, c, d, tone)
			else:
				s.quad(b, c, d, a, tone)
	return s.commit()
