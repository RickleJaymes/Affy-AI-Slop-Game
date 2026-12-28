## Films walks in an empty studio, no town needed: a picture sheet for each figure, one row per gait, eight moments of
## one stride. Also measures how far feet slide while they carry weight.
## Run (needs a display): godot --path . res://tools/walk_sheet.tscn -- --walks=<dir>[:affy,rick,walker]
## "views" as a figure: what the player's own camera sees next to walls, hip on the left and aimed on the right.
extends Node3D

const SHOTS := 8
const CELL := Vector2i(230, 300)
const GAITS := {"walk": [Vector2(0, -1), []], "sprint": [Vector2(0, -1), ["sprint"]], "sneak": [Vector2(0, -1), ["crouch"]],
		"side": [Vector2(1, 0), ["aim"]], "back": [Vector2(0, 1), ["aim"]]}

var _cam := Camera3D.new()


func _ready() -> void:
	var where := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--walks="):
			where = a.trim_prefix("--walks=")
	var who := where.get_slice(":", 1).split(",") if ":" in where else PackedStringArray(["affy", "rick", "walker"])
	var dir := where.get_slice(":", 0)
	DirAccess.make_dir_recursive_absolute(dir)
	_studio()
	for id in who:
		if id == "views":
			await _views(dir)
		elif CharacterData.find(StringName(id)):
			await _person(id, dir)
		else:
			await _zombies(id, dir)
	get_tree().quit()


func _studio() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.57, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0)
	add_child(sun)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	add_child(floor_body)
	for i in 160:                      # stripes, half a metre each: a foot that slides shows against them
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		(m.mesh as BoxMesh).size = Vector3(160, 0.02, 0.5)
		m.position = Vector3(0, -0.01, (i - 80) * 0.5)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.32, 0.32, 0.33) if i % 2 else Color(0.42, 0.42, 0.42)
		m.material_override = mat
		add_child(m)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 2.15
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)


func _person(id: String, dir: String) -> void:
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	p.input_override = true
	p.set_process(false)               # posed here, once a tick
	GameState.running = true
	p.role.choose(CharacterData.find(StringName(id)))
	p.weapons.unequip()
	var rows: Array = []
	for g: String in GAITS:
		p.global_position = Vector3.ZERO
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		p.stats.stamina = 100.0
		p.crouching = "crouch" in GAITS[g][1]
		for a: String in GAITS[g][1]:
			if a != "crouch":
				Input.action_press(a)
		var way: Vector2 = GAITS[g][0]
		var keys := {"move_right": way.x, "move_left": -way.x, "move_back": way.y, "move_forward": -way.y}
		for k: String in keys:
			if keys[k] > 0.0:
				Input.action_press(k)
		for i in 70:
			await get_tree().physics_frame
			p.model.animate(1.0 / 60.0, p)
		_cam.make_current()
		rows.append(await _film(p, func() -> float: return p.model._gait.phase, p.model._skeleton, "%s %s" % [id, g]))
		for k: String in keys:
			Input.action_release(k)
		for a: String in GAITS[g][1]:
			if a != "crouch":
				Input.action_release(a)
	_save(rows, dir.path_join("walk_%s.png" % id))
	p.queue_free()
	await get_tree().process_frame


func _zombies(id: String, dir: String) -> void:
	var data := load("res://resources/zombies/%s.tres" % id) as ZombieData
	var rows: Array = []
	for i in 5:
		seed(i + 3)
		var holder := Node3D.new()
		add_child(holder)
		var m := ZombieModel.new()
		holder.add_child(m)
		var h := HealthComponent.new()
		holder.add_child(h)
		m.build(h)
		m.setup(data)
		if "_walk" in m:
			m.set("_walk", i % 4)
		_cam.make_current()
		rows.append(await _film(holder, func() -> float: return m._phase, m._skeleton, "%s %d" % [id, i], m, data.chase_speed if i % 2 else data.wander_speed))
		holder.queue_free()
	_save(rows, dir.path_join("walk_%s.png" % id))


## Eight moments of one stride, from the side with the camera going along. The ones of the dead are moved by hand.
func _film(who: Node3D, phase: Callable, sk: Skeleton3D, title: String, dead: ZombieModel = null, speed := 0.0) -> Array[Image]:
	var out: Array[Image] = []
	var last := {}
	var slid := 0.0
	var lift := 0.09 if dead else 0.03          # the dead have no ankles, so this is their heel
	var steps := 0
	var before: float = phase.call()
	var turned := 0.0
	var next := 0.0
	for i in 900:
		if dead:
			who.position += Vector3(0, 0, -speed / 60.0)
			dead.animate(1.0 / 60.0, speed, 0.0 if speed < 1.0 else 0.75)
		await get_tree().physics_frame
		if not dead:
			who.model.animate(1.0 / 60.0, who)
		var now: float = phase.call()
		turned += absf(wrapf(now - before, -PI, PI))
		before = now
		# The lower of both ankles shouldn't move over the ground.
		var low := 0
		var at: Array[Vector3] = []
		for s in 2:
			var b := sk.find_bone("foot_l" if s == 0 else "foot_r")
			var pose := sk.get_bone_global_pose(b if b >= 0 else sk.find_bone("shin_l" if s == 0 else "shin_r"))
			at.append(sk.global_transform * (pose * Vector3(0, -0.085, -0.125) if b >= 0 else pose * Vector3(0, -0.4, 0)))
		if at[1].y < at[0].y:
			low = 1
		if last.get("foot", -1) == low and i > 1 and at[low].y < lift and last.at.y < lift:
			slid += Vector2(at[low].x - last.at.x, at[low].z - last.at.z).length()
			steps += 1
		last = {"foot": low, "at": at[low]}
		if turned >= next and out.size() < SHOTS:
			next += TAU / SHOTS
			var c := who.global_position + Vector3.UP * 0.92
			_cam.look_at_from_position(c + Vector3(-6, 0.5, -1.2), c)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var side := mini(img.get_height() * CELL.x / CELL.y, img.get_width())
			img = img.get_region(Rect2i((img.get_width() - side) / 2, 0, side, img.get_height()))
			img.resize(CELL.x, CELL.y)
			img.convert(Image.FORMAT_RGB8)
			out.append(img)
		if turned > TAU * 2.0:
			break
	print("%s: the carrying foot slides %.0f mm a tick, %.2f m a stride" % [title, 1000.0 * slid / maxf(steps, 1), slid / 2.0])
	return out


func _save(rows: Array, path: String) -> void:
	var sheet := Image.create(CELL.x * SHOTS, CELL.y * rows.size(), false, Image.FORMAT_RGB8)
	for y in rows.size():
		for x in rows[y].size():
			sheet.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, CELL), Vector2i(x * CELL.x, y * CELL.y))
	sheet.save_png(path)


## Walls that far from the middle of the player, on these sides.
const PLACES := [["", 1.0], ["back", 0.35], ["back", 0.6], ["back", 1.0], ["right", 0.35], ["right", 0.6], ["right+back", 0.35], ["right+back+left", 0.5]]

func _views(dir: String) -> void:
	var p := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(p)
	p.input_override = true
	GameState.running = true
	p.role.choose(CharacterData.find(&"affy"))
	p.inventory.add(Items.stack(&"pistol", 1))
	p.weapons.equip(p.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s != null and s.item.id == &"pistol"))
	p.camera_rig.camera.make_current()
	get_window().size = Vector2i(480, 270)
	var sheet := Image.create(480 * 4, 270 * 4, false, Image.FORMAT_RGB8)
	var n := 0
	for place: Array in PLACES:
		var walls := preload("res://tools/camera_test.gd").build(self, Vector3.ZERO, 0.0, place[0].split("+", false), place[1])
		for aim: bool in [false, true]:
			if aim:
				Input.action_press("aim")
			for i in 50:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i((n % 4) * 480, (n / 4) * 270))
			n += 1
			print("%s %.2f %s: lens %s, body %s" % [place[0], place[1], "aim" if aim else "hip", p.camera_rig.camera.global_position, "left out" if p.camera_rig.inside else "there"])
			Input.action_release("aim")
		for w in walls:
			w.queue_free()
	sheet.save_png(dir.path_join("views.png"))
	p.queue_free()
	await get_tree().process_frame
