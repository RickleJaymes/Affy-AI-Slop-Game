## The chosen character in the flesh: a small stage of its own, turning when dragged.
class_name CharacterStage
extends SubViewportContainer

const SIZE := Vector2i(470, 590)

var _view := SubViewport.new()
var _turntable := Node3D.new()
var _model: NpcModel
var _rim := SpotLight3D.new()
var _yaw := PI + 0.35
var _camera := Camera3D.new()


func _init() -> void:
	custom_minimum_size = SIZE
	stretch = true
	mouse_default_cursor_shape = CURSOR_HSIZE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.size = SIZE
	add_child(_view)
	_view.add_child(_turntable)
	_camera.fov = 27.0
	_view.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 1.25, 4.5), Vector3(0, 0.98, 0))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.5, 0.65)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_camera.environment = env
	_lamp(Vector3(-2.2, 3.0, 2.6), Color(1.0, 0.86, 0.7), 9.0, SpotLight3D.new())
	_lamp(Vector3(2.4, 2.3, -2.2), Color.WHITE, 14.0, _rim)


func _lamp(at: Vector3, color: Color, energy: float, l: SpotLight3D) -> void:
	l.light_color = color
	l.light_energy = energy
	l.spot_range = 9.0
	l.spot_angle = 32.0
	_view.add_child(l)
	l.look_at_from_position(at, Vector3(0, 1.1, 0))


func show_character(data: CharacterData) -> void:
	if _model:
		_model.queue_free()
	_model = NpcModel.new()
	_model.setup(data.looks)
	_model.process_mode = Node.PROCESS_MODE_ALWAYS
	_turntable.add_child(_model)
	_model.watching = true
	_rim.light_color = data.color
	_yaw = PI + 0.35


func _process(delta: float) -> void:
	_turntable.rotation.y = lerp_angle(_turntable.rotation.y, _yaw, 1.0 - exp(-10.0 * delta))
	if _model:
		_model.look_at_point = _camera.global_position


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw += event.relative.x * 0.012
