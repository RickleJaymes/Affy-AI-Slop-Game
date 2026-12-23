## Photographs everybody's face for the choice screen. Run through tools/make_portraits.sh (needs a display).
extends SceneTree

const OUT := "res://assets/ui/characters/"
const SIZE := Vector2i(576, 450)


func _initialize() -> void:
	await process_frame
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.45, 0.6)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var cam := Camera3D.new()
	cam.fov = 11.0
	cam.environment = env
	view.add_child(cam)
	var key := _lamp(view, Color(1.0, 0.88, 0.74), 3.4)
	var rim := _lamp(view, Color.WHITE, 6.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for data in CharacterData.all():
		data.looks.manner = NpcData.Manner.STARE if data.id == &"bd" else NpcData.Manner.POINT       # hands down
		var model := NpcModel.new()
		model.setup(data.looks)
		view.add_child(model)
		var eyes := Vector3(0, model.eye_height() - 0.05, 0)
		cam.look_at_from_position(eyes + Vector3(-0.75, 0.02, -2.2), eyes + Vector3(0, 0.0, 0))
		key.look_at_from_position(eyes + Vector3(-2.2, 1.1, -1.8), eyes)
		rim.look_at_from_position(eyes + Vector3(1.8, 0.9, 1.6), eyes)
		rim.light_color = data.color.lerp(Color.WHITE, 0.25)
		env.background_color = Color(data.color * 0.2, 1.0)
		model.watching = true
		model.look_at_point = cam.global_position
		for i in 40:
			await process_frame
		view.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(OUT + data.id + ".jpg"), 0.92)
		print(data.id)
		model.free()
	quit()


func _lamp(parent: Node, color: Color, energy: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_range = 8.0
	l.spot_angle = 30.0
	l.shadow_enabled = true
	parent.add_child(l)
	return l
