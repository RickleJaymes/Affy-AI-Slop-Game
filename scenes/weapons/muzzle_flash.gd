## Brief muzzle flash: two crossed emissive quads plus a flickering light. Attach to a muzzle marker.
class_name MuzzleFlash
extends Node3D

const DURATION := 0.05

var _light: OmniLight3D
var _quads: Node3D
var _timer := 0.0

static var _material: StandardMaterial3D


func _ready() -> void:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.albedo_texture = _make_texture()
		_material.albedo_color = Color(1.0, 0.75, 0.4)
	_quads = Node3D.new()
	add_child(_quads)
	for i in 3:
		var q := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.32, 0.32) if i < 2 else Vector2(0.22, 0.22)
		mesh.material = _material
		q.mesh = mesh
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Two quads along the barrel (crossed) and one facing forward.
		if i == 0:
			q.rotation.y = PI * 0.5
		elif i == 1:
			q.rotation = Vector3(0, PI * 0.5, PI * 0.5)
		q.position.z = -0.08 if i < 2 else 0.0
		_quads.add_child(q)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.7, 0.35)
	_light.omni_range = 6.0
	_light.light_energy = 3.0
	_light.shadow_enabled = false
	add_child(_light)
	visible = false


func flash() -> void:
	_timer = DURATION
	_quads.rotation.z = randf() * TAU
	_quads.scale = Vector3.ONE * randf_range(0.8, 1.3)
	_light.light_energy = randf_range(2.5, 4.0)
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		visible = false


static func _make_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 0.6, 0.2, 0))
	g.add_point(0.35, Color(1, 0.85, 0.5, 0.8))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t
