## The screen of the drive-in. Every time that road comes back, somebody on it is a little closer.
class_name MovieScreen
extends Node3D

const SIZE := Vector2(19.0, 9.4)
const FAR := 170.0
const CARDS: Array[String] = ["PLEASE REMAIN\nIN YOUR CAR", "OUR FEATURE\nWILL CONTINUE", "DO NOT TURN ROUND", "LOCK YOUR DOORS", "THANK YOU\nFOR WAITING", "LAST ONE\nTO LEAVE\nTURNS OFF\nTHE LIGHT"]

## Turns up each time the figure is shown, 0..1.
var close := 0.0

var _look := ShaderMaterial.new()
var _card := Label3D.new()
var _glow := OmniLight3D.new()
var _next := 0.0
var _step := 0
var _time := 0.0


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	_look.shader = preload("res://assets/shaders/movie.gdshader")
	quad.material = _look
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = FAR
	mi.rotation.y = PI * 0.5
	add_child(mi)
	_card.font_size = 96
	_card.pixel_size = 0.014
	_card.line_spacing = -10
	_card.outline_size = 0
	_card.modulate = Color(0.05, 0.045, 0.04)
	_card.visibility_range_end = FAR
	_card.rotation.y = PI * 0.5
	_card.position.x = 0.05
	add_child(_card)
	_glow.light_color = Color(0.9, 0.9, 0.85)
	_glow.omni_range = 26.0
	_glow.light_specular = 0.05
	_glow.distance_fade_enabled = true
	_glow.distance_fade_begin = 55.0
	_glow.distance_fade_length = 20.0
	_glow.position = Vector3(7.0, -1.5, 0)
	_glow.add_to_group(Exposure.LAMPS)
	add_child(_glow)
	_show()


func _process(delta: float) -> void:
	_time += delta
	_next -= delta
	if _next <= 0.0:
		_step += 1
		_show()
	_glow.light_energy = (0.9 + 0.25 * sin(_time * 23.0) * sin(_time * 7.1)) * (0.6 if _look.get_shader_parameter("reel") == 2 else 1.0)


## Leader, a card, the road, snow; and again.
func _show() -> void:
	var part := _step % 4
	_card.visible = part == 1
	_look.set_shader_parameter("reel", [0, 3, 2, 1][part])
	_next = [8.0, 5.0, 6.0, 1.2][part]
	if part == 1:
		_card.text = CARDS[(_step / 4) % CARDS.size()]
	elif part == 2:
		_look.set_shader_parameter("close", close)
		close = fmod(close + 0.16, 1.12)
