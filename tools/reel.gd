## Contact sheets of the player's animations on an empty stage, quick to draw and easy to judge.
## Run: godot --path . res://tools/reel.tscn -- <file.png> <character> <clip,...|motion,...> [front|back|hands] [frames]
##      e.g. ... -- /tmp/a.png affy revolver:cylinder front 12      or      ... -- /tmp/b.png bunny walk,sprint
extends Node3D

const PLAYER := preload("res://scenes/player/player.tscn")
const CAMERAS := {"front": [Vector3(-1.5, 1.6, -1.9), Vector3(0.05, 1.25, -0.1), 30.0], "back": [Vector3(0.75, 1.75, 1.7), Vector3(0.1, 1.4, -0.4), 40.0],
		"hands": [Vector3(-0.75, 1.75, -1.1), Vector3(0.05, 1.32, -0.3), 30.0], "side": [Vector3(-3.4, 1.0, -0.3), Vector3(0, 0.95, 0), 36.0], "whole": [Vector3(-2.2, 1.4, -3.0), Vector3(0, 0.92, 0), 34.0]}

var _player: Player
var _cam := Camera3D.new()
var _view := "front"
var _frames: Array[Image] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_stage()
	_player = PLAYER.instantiate()
	add_child(_player)
	for i in 3:
		await get_tree().physics_frame
	for c in CharacterData.all():
		if c.id == a[1]:
			_player.role.choose(c)
	if a.size() > 3:
		_view = a[3]
	var count := int(a[4]) if a.size() > 4 else 12
	_player.input_override = true
	for what in a[2].split(","):
		if ":" in what:
			await _clip(what.get_slice(":", 0), what.get_slice(":", 1), count)
		else:
			await _motion(what, count)
	_save(a[0])
	get_tree().quit()


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.45, 0.48)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.66, 0.75)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 205, 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 20, 0)
	fill.light_energy = 1.1
	add_child(fill)
	var ground := StaticBody3D.new()
	ground.collision_layer = 0xFFFF
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	(plane.mesh as PlaneMesh).size = Vector2(80, 80)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.3, 0.3, 0.29)
	plane.material_override = grey
	ground.add_child(plane)
	add_child(ground)
	add_child(_cam)
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _give(id: String) -> void:
	_player.weapons.unequip()
	_player.inventory.slots[0] = Items.stack(StringName(id), 1)
	_player.weapons.equip(0)
	while _player.weapons.state != WeaponHolder.State.READY:
		await get_tree().physics_frame


## "gun:clip" drawn at even steps; "gun:aim", "gun:hip" and "gun:low" are stills.
func _clip(gun: String, clip: String, count: int) -> void:
	await _give(gun)
	var w := _player.weapons
	_player.set_physics_process(false)
	_player.set_process(false)
	w.set_physics_process(false)
	if clip in ["aim", "hip", "low"]:
		_player.is_aiming = clip == "aim"
		w.combat_timer = 0.0 if clip == "low" else 9.0
		_settle(60)
		await _snap()
		_player.is_aiming = false
	else:
		w.state = WeaponHolder.State.RELOADING
		w._play_clip(StringName(clip), 1.0)
		_settle(30)
		for i in count:
			w._clip_time = float(i) / (count - 1) * 0.999
			_settle(5)
			await _snap()
		w.interrupt()
	_player.set_physics_process(true)
	_player.set_process(true)
	w.set_physics_process(true)


func _settle(steps: int) -> void:
	for i in steps:
		_player.model.animate(1.0 / 60.0, _player)


const MOTIONS := {"idle": [], "walk": ["move_forward"], "sprint": ["move_forward", "sprint"], "back": ["move_back"], "left": ["move_left"], "right": ["move_right"],
		"creep": ["move_forward", "crouch"], "crouch": ["crouch"], "aimwalk": ["move_forward", "aim"], "aimleft": ["move_left", "aim"], "jump": ["jump"], "stop": ["move_forward", "sprint"]}

## Motions start with the gun that is held; "bare" puts it away.
func _motion(what: String, count: int) -> void:
	if what == "bare":
		_player.weapons.unequip()
		return
	if not MOTIONS.has(what):
		await _give(what)
		return
	for key: String in MOTIONS[what]:
		Input.action_press(key)
	for i in 4 if what == "jump" else 60:
		await get_tree().physics_frame
	if what == "stop":
		_release(what)
	for i in count:
		for k in {"idle": 12, "jump": 4, "stop": 4}.get(what, 3 if what == "sprint" else 5):
			await get_tree().physics_frame
		await _snap()
	_release(what)
	for i in 45:
		await get_tree().physics_frame


func _release(what: String) -> void:
	for key: String in MOTIONS[what]:
		Input.action_release(key)


func _snap() -> void:
	var c: Array = CAMERAS[_view]
	var at := Transform3D(Basis(Vector3.UP, _player.camera_rig.yaw), _player.get_global_transform_interpolated().origin * Vector3(1, 0, 1))
	_cam.fov = c[2]
	_cam.look_at_from_position(at * (c[0] as Vector3), at * (c[1] as Vector3))
	_cam.make_current()
	await RenderingServer.frame_post_draw
	_frames.append(get_viewport().get_texture().get_image())


func _save(path: String) -> void:
	var size := _frames[0].get_size()
	var across := 6
	var sheet := Image.create(size.x * across, size.y * ceili(_frames.size() / float(across)), false, Image.FORMAT_RGB8)
	for i in _frames.size():
		_frames[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(_frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % across * size.x, i / across * size.y))
	sheet.save_png(path)
