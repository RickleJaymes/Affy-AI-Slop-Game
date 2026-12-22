## Art preview: puts baked models on a lit stage and saves screenshots.
## Run: godot --path . --script tools/preview.gd -- <out_dir> <set>     sets: people, props
extends SceneTree

var stage: Node3D
var cam: Camera3D
var out := ""


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	out = args[0]
	stage = Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.45, 0.48)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.9
	sun.light_color = Color(1, 0.93, 0.82)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.3, 0.29, 0.27)
	floor_mesh.material_override = fm
	stage.add_child(floor_mesh)
	cam = Camera3D.new()
	cam.fov = 35
	stage.add_child(cam)
	await call("_" + args[1])
	quit()


func _shoot(id: String, from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(out + "/" + id + ".png")


func _people() -> void:
	var mat: ShaderMaterial = load("res://assets/materials/character.tres")
	var living: ShaderMaterial = load("res://assets/materials/character_alive.tres")
	var i := 0
	for id in ["survivor", "zombie_man", "zombie_woman", "zombie_hoodie", "zombie_runner", "zombie_tank"]:
		var body: CharacterBody = load("res://assets/models/%s.res" % id)
		var sk := body.make_skeleton()
		stage.add_child(sk)
		sk.position = Vector3(i * 1.25 - 3.1, 0, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = body.mesh
		mi.skin = body.skin
		mi.material_override = living if i == 0 else mat
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		if i == 0:
			mi.set_instance_shader_parameter("skin_color", Color(0.78, 0.57, 0.44))
			mi.set_instance_shader_parameter("top_color", Color(0.23, 0.27, 0.18))
			mi.set_instance_shader_parameter("bottom_color", Color(0.2, 0.19, 0.17))
			mi.set_instance_shader_parameter("look", Vector4(1, 0, 0.35, 0))
		else:
			mi.set_instance_shader_parameter("top_color", [Color(0.5, 0.42, 0.3), Color(0.42, 0.16, 0.14), Color(0.2, 0.26, 0.33), Color(0.4, 0.38, 0.3), Color(0.3, 0.3, 0.24)][i - 1])
			mi.set_instance_shader_parameter("look", Vector4(i * 1.3, 0.6, 0.2 * i, 0))
		for side in ["l", "r"]:
			var s := 1.0 if side == "l" else -1.0
			sk.set_bone_pose_rotation(sk.find_bone("arm_" + side), Quaternion.from_euler(Vector3(0.25 if i == 0 else 0.6, 0, -s * 0.12)))
			sk.set_bone_pose_rotation(sk.find_bone("forearm_" + side), Quaternion.from_euler(Vector3(0.5, 0, 0)))
		i += 1
	await _shoot("people_front", Vector3(0, 1.5, -8.5), Vector3(0, 0.95, 0))
	await _shoot("people_back", Vector3(-3.6, 1.9, 5.5), Vector3(-1.6, 1.0, 0))
	await _shoot("people_faces", Vector3(-1.9, 1.72, -2.6), Vector3(-1.9, 1.6, 0))
	await _shoot("people_faces2", Vector3(1.4, 1.72, -3.4), Vector3(1.6, 1.4, 0))


func _put(id: String, pos: Vector3, yaw: float, mat: String, tint := Color.WHITE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/models/%s.res" % id)
	mi.material_override = load("res://assets/materials/%s.tres" % mat)
	mi.position = pos
	mi.rotation.y = yaw
	stage.add_child(mi)
	mi.set_instance_shader_parameter("tint", tint)


func _props() -> void:
	_put("sedan", Vector3(-5.5, 0, 0), 0.7, "vehicle", Color(0.42, 0.1, 0.08))
	_put("police", Vector3(-1.9, 0, 0), 0.7, "vehicle", Color(0.75, 0.75, 0.72))
	_put("pickup", Vector3(1.9, 0, 0), 0.7, "vehicle", Color(0.12, 0.22, 0.3))
	_put("van", Vector3(6, 0, 0), 0.7, "vehicle", Color(0.6, 0.58, 0.5))
	await _shoot("props_cars", Vector3(0, 3.2, -15), Vector3(0, 0.6, 0))
	await _shoot("props_cars_rear", Vector3(-3, 2.5, 9), Vector3(-1, 0.6, 0))
	for c in stage.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh:
			c.free()
	var x := -6.4
	for e in [["sofa", 2.6, Color(0.35, 0.22, 0.16)], ["bed", 2.2, Color(0.2, 0.26, 0.34)], ["chair", 1.0, Color(0.8, 0.8, 0.8)], ["trash_bags", 1.7, Color.WHITE],
			["hydrant", 0.8, Color.WHITE], ["gas_pump", 1.2, Color(0.5, 0.12, 0.08)], ["dumpster", 2.6, Color(0.14, 0.28, 0.17)]]:
		x += e[1] * 0.5
		_put(e[0], Vector3(x, 0, 0), 0.5, "prop", e[2])
		x += e[1] * 0.5 + 0.15
	x = -5.0
	for e in [["rock_a", 2.0], ["rock_b", 2.0], ["tyres", 1.7], ["sandbags", 2.6], ["covered_body", 2.0]]:
		_put(e[0], Vector3(x, 0, -3), 0.4, "prop")
		x += e[1] + 0.2
	await _shoot("props_things", Vector3(0, 3.4, -13.5), Vector3(0, 0.4, -1))
	for c in stage.get_children():
		if c is MeshInstance3D and c.mesh is ArrayMesh:
			c.free()
	_put("rifle", Vector3(0, 1.35, 0), PI * 0.5, "gun")
	_put("pistol", Vector3(-0.55, 1.05, 0), PI * 0.5, "gun")
	_put("machete", Vector3(0.05, 0.7, 0), PI * 0.5, "gun")
	_put("bat", Vector3(0.45, 0.65, 0), PI * 0.5, "gun")
	await _shoot("props_guns", Vector3(-0.1, 1.25, -2.0), Vector3(0, 1.1, 0))
