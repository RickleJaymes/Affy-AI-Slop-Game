## Art preview: puts baked models on a lit stage and saves screenshots.
## Run: godot --path . --script tools/preview.gd -- <out_dir> <set>     sets: classes, npcs, infected, specials, props, guns, cafe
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


func _person(id: String, at: Vector3, yaw := 0.0) -> void:
	var living := not id.begins_with("zombie")
	var body: CharacterBody = load("res://assets/models/%s.res" % id)
	var sk := body.make_skeleton()
	stage.add_child(sk)
	sk.position = at
	sk.rotation.y = yaw
	var mi := MeshInstance3D.new()
	mi.mesh = body.mesh
	mi.skin = body.skin
	mi.material_override = load("res://assets/materials/%s.tres" % ("character_alive" if living else "character"))
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	var look: Array = LOOKS.get(id, [Color(0.36, 0.42, 0.3), Color(0.3, 0.27, 0.22), Color(0.17, 0.18, 0.22), Color(0.5, 0.42, 0.06), 0.3])
	for k in 4:
		mi.set_instance_shader_parameter(["skin_color", "top_color", "bottom_color", "accent_color"][k], look[k])
	mi.set_instance_shader_parameter("look", Vector4(at.x * 1.3 + 7.0, 0.0 if living else 0.6, look[4], 0))
	for side in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		sk.set_bone_pose_rotation(sk.find_bone("arm_" + side), Quaternion.from_euler(Vector3(0.2, 0, -s * 0.22)))
		sk.set_bone_pose_rotation(sk.find_bone("forearm_" + side), Quaternion.from_euler(Vector3(0.45, 0, 0)))


const LOOKS := {
	"class_gunner": [Color(0.62, 0.43, 0.33), Color(0.17, 0.2, 0.13), Color(0.16, 0.16, 0.12), Color(0.3, 0.1, 0.07), 0.3],
	"class_bruiser": [Color(0.5, 0.33, 0.24), Color(0.12, 0.12, 0.13), Color(0.1, 0.12, 0.17), Color(0.33, 0.05, 0.035), 0.05],
	"class_mechanic": [Color(0.66, 0.48, 0.38), Color(0.1, 0.17, 0.25), Color(0.1, 0.17, 0.25), Color(0.62, 0.3, 0.04), 0.5],
	"class_drifter": [Color(0.55, 0.38, 0.28), Color(0.15, 0.14, 0.13), Color(0.11, 0.1, 0.1), Color(0.13, 0.17, 0.15), 0.0],
	"npc_bunny": [Color(0.36, 0.215, 0.145), Color(0.74, 0.68, 0.58), Color(0.12, 0.15, 0.22), Color(0.62, 0.27, 0.36), 0.0],
	"npc_tdog": [Color(0.8, 0.58, 0.48), Color(0.4, 0.03, 0.03), Color(0.36, 0.03, 0.03), Color(0.8, 0.78, 0.74), 1.0],
	"npc_moist": [Color(0.66, 0.46, 0.35), Color(0.5, 0.14, 0.06), Color(0.09, 0.1, 0.13), Color(0.55, 0.5, 0.4), 0.0],
}


func _row(ids: Array, name: String) -> void:
	for i in ids.size():
		_person(ids[i], Vector3((i - (ids.size() - 1) * 0.5) * -1.2, 0, 0))
		_person(ids[i], Vector3((i - (ids.size() - 1) * 0.5) * -1.2, 0, 60), PI)
	var far := 0.9 + ids.size() * 0.95
	await _shoot(name + "_front", Vector3(0, 1.3, -far - 1.6), Vector3(0, 0.93, 0))
	await _shoot(name + "_back", Vector3(0, 1.5, 58.4 - far), Vector3(0, 0.93, 60))
	for i in ids.size():
		var x := (i - (ids.size() - 1) * 0.5) * -1.2
		await _shoot("%s_face%d" % [name, i], Vector3(x + 0.35, 1.68, -1.35), Vector3(x, 1.52, 0))


func _classes() -> void:
	await _row(["class_gunner", "class_bruiser", "class_mechanic", "class_drifter"], "classes")


func _npcs() -> void:
	await _row(["npc_bd", "npc_affy", "npc_old_man", "npc_moist", "npc_bunny", "npc_tdog"], "npcs")


func _bbq() -> void:
	await _row(["npc_tdog"], "cafe")


func _cafe() -> void:
	await _row(["npc_bunny"], "cafe")
	for e: Array in [["bunny", -0.75, 0.6, Color(0.9, 0.88, 0.84)], ["bunny_lop", -0.25, 0.3, Color(0.42, 0.27, 0.17)], ["bunny", 0.25, 1.6, Color(0.3, 0.29, 0.28)], ["bunny_lop", 0.75, 2.4, Color(0.75, 0.55, 0.35)]]:
		_put(e[0], Vector3(e[1] * 0.6, 0, -3), e[2], "prop", e[3])
	await _shoot("cafe_bunnies", Vector3(0, 0.75, -4.7), Vector3(0, 0.12, -3))


func _infected() -> void:
	await _row(["zombie_man", "zombie_woman", "zombie_hoodie", "zombie_heavy", "zombie_old", "zombie_runner"], "infected")


func _specials() -> void:
	await _row(["zombie_retcher", "zombie_pouncer", "zombie_wailer", "zombie_gasbag", "zombie_hardcase", "zombie_tank", "zombie_foreman"], "specials")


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


func _guns() -> void:
	var sets := [["rifle", "smg", "shotgun", "spas", "lmg"], ["sniper", "crossbow", "pistol", "revolver", "speedloader", "shell", "two_shells"], ["machete", "bat", "axe", "sledge", "crowbar"]]
	for s in sets.size():
		for i in sets[s].size():
			var id: String = sets[s][i]
			for part: String in ["", "_mag", "_bolt"]:
				if ResourceLoader.exists("res://assets/models/%s%s.res" % [id, part]):
					var at := Vector3(0.0, 2.0 - i * 0.24, 0) if s < 2 else Vector3((i - 2) * 0.3, 1.1, 0)
					_put(id + part, at + Vector3(0, 0, s * 20.0), PI * 0.5 if s < 2 else 1.0, "gun")
		await _shoot("guns_%d" % s, Vector3(-0.35, 1.75, s * 20.0 - 2.4), Vector3(0.05, 1.45, s * 20.0))
