## Photographs every item for the inventory. Run through tools/make_icons.sh (needs a display).
extends Node

const OUT := "res://assets/ui/icons/"

var _view: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _env: Environment


func _ready() -> void:
	await get_tree().process_frame
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_8X
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.88)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	for l: Array in [[Vector3(-42, 35, 0), 3.2, Color(1, 0.94, 0.85)], [Vector3(-15, -140, 0), 1.8, Color(0.6, 0.75, 1.0)], [Vector3(-60, -60, 0), 0.9, Color.WHITE]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		_view.add_child(sun)
	_env = env
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_cam)
	_stage = Node3D.new()
	_view.add_child(_stage)
	for file in DirAccess.get_files_at("res://resources/items"):
		if not OS.get_cmdline_user_args().is_empty() and file.get_basename() not in OS.get_cmdline_user_args():
			continue
		var item: ItemData = load("res://resources/items/" + file)
		if item.is_weapon():
			await _shoot(item, _gun(item.weapon), Vector2i(512, 224), "_wide", Vector3(0, 92, 0), 0.0)
			await _shoot(item, _gun(item.weapon), Vector2i(192, 192), "", Vector3(-12, 100, 0), -40.0)
		elif item.is_structure():
			await _shoot(item, StructureModel.create(item.structure), Vector2i(192, 192), "", Vector3(-14, 28, 0), 0.0)
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = ItemModel.mesh(item)
			await _shoot(item, mi, Vector2i(192, 192), "", Vector3(-30, 32, 0), 0.0)
	get_tree().quit()


## `look`: camera angles in degrees. `roll` turns the picture.
func _shoot(item: ItemData, model: Node3D, size: Vector2i, suffix: String, look: Vector3, roll: float) -> void:
	_view.size = size
	_stage.add_child(model)
	_env.tonemap_exposure = 1.0 if item.is_weapon() or item.is_structure() or item.icon == ItemData.Icon.WOOD else 0.42   # pale things burn out
	var upright := item.is_weapon() and item.weapon.is_melee()
	if upright:
		model.rotation.x = -PI * 0.5   # blades are modelled standing up
	await get_tree().process_frame
	_cam.basis = Basis.from_euler(look * PI / 180.0) * Basis(Vector3.BACK, deg_to_rad(roll))
	# Frame the model: project every vertex onto the camera plane.
	var lo := Vector2(INF, INF)
	var hi := -lo
	var inv := _cam.basis.inverse()
	var nodes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		nodes.append(model)
	for mi: MeshInstance3D in nodes:
		if mi.mesh == null:
			continue
		for v in mi.mesh.get_faces():
			var p := inv * (mi.global_transform * v)
			lo = lo.min(Vector2(p.x, p.y))
			hi = hi.max(Vector2(p.x, p.y))
	var mid := (lo + hi) * 0.5
	var span := hi - lo
	_cam.size = maxf(span.y, span.x * size.y / size.x) * 1.06
	_cam.global_position = _cam.basis * Vector3(mid.x, mid.y, 6.0)
	for i in 4:
		await get_tree().process_frame
	_view.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + item.id + suffix + ".png"))
	print("%s%s" % [item.id, suffix])
	model.free()


## Paired guns are photographed together.
func _gun(data: WeaponData) -> Node3D:
	var gun := data.model.instantiate() as Node3D
	if data.hold != WeaponData.Hold.DUAL:
		return gun
	var pair := Node3D.new()
	var second := data.model.instantiate() as Node3D
	second.position = Vector3(0.05, 0.05, -0.13)
	second.rotation.x = 0.25
	pair.add_child(gun)
	pair.add_child(second)
	return pair
