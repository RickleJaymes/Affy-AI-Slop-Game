## There is always a stone somewhere. Hold the key and a faint arc shows where it will land, let go and it flies;
## whoever of the dead hears it goes and looks there. With a bottle in the pack it carries much further.
class_name Thrower
extends Node3D

const PAUSE := 1.6                    ## seconds until the next one is picked up
const SPEED := 13.0
const LIFT := 3.0
const GRAVITY := 14.0                 ## the same as Throwable
const STEP := 0.05

var aiming := false

var _wait := 0.0
var _dots: MultiMeshInstance3D
var _ring: MeshInstance3D

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_physics_process(false)
		return
	top_level = true
	_dots = MultiMeshInstance3D.new()
	_ring = MeshInstance3D.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(0.93, 0.88, 0.76, 0.5)
	var ball := SphereMesh.new()
	ball.radius = 0.022
	ball.height = 0.044
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = glow
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ball
	mm.instance_count = 40
	_dots.multimesh = mm
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dots)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.335
	torus.rings = 28
	torus.ring_segments = 6
	torus.material = glow
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	visible = false


func _physics_process(delta: float) -> void:
	_wait -= delta
	var free := _player.has_control() and not _player.builder.is_active() and not _player.item_use.is_active()
	if not aiming:
		if free and _wait <= 0.0 and Input.is_action_just_pressed("throw"):
			aiming = true
		return
	if not free or _player.is_aiming:
		_stop()
		return
	_show_arc()
	if not Input.is_action_pressed("throw"):
		_stop()
		throw()


func _stop() -> void:
	aiming = false
	visible = false


func _start() -> Array[Vector3]:
	var aim := _player.camera_rig.get_aim_ray()
	var way: Vector3 = aim.direction
	return [_player.get_shoulder_position() + way * 0.5 + Vector3.UP * 0.2, way * SPEED + Vector3.UP * LIFT]


func throw() -> void:
	_wait = PAUSE
	var s := _start()
	_player.weapons.interrupt()
	_player.item_use.toss(Items.get_item(&"stone"), s[0], s[1])


func _show_arc() -> void:
	visible = true
	global_transform = Transform3D.IDENTITY
	var s := _start()
	var at := s[0]
	var speed := s[1]
	var space := _player.get_world_3d().direct_space_state
	var n := 0
	_ring.visible = false
	for i in _dots.multimesh.instance_count:
		speed.y -= GRAVITY * STEP
		var next := at + speed * STEP
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, Layers.WORLD | Layers.STRUCTURE | Layers.ZOMBIE))
		if not hit.is_empty():
			_ring.visible = true
			var up: Vector3 = hit.normal
			var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
			_ring.global_transform = Transform3D(Basis(side, up, side.cross(up)), hit.position + up * 0.02)
			break
		at = next
		_dots.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, at))
		n += 1
	_dots.multimesh.visible_instance_count = n
