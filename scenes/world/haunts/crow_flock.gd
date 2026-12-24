## Crows on the ground, busy with something. They leave all at once when somebody comes too near:
## later for those who creep, and they are back when nobody is looking.
class_name CrowFlock
extends Node3D

const WINGS := preload("res://assets/audio/generated/wings.wav")
const CAW := preload("res://assets/audio/generated/crow.wav")
const FLIGHT := 6.0
const FAR := 75.0

var count := 7
var flying := false

var _birds := MultiMeshInstance3D.new()
var _spots: Array[Transform3D] = []
var _course: Array[Vector3] = []
var _time := 0.0
var _away := 0.0
var _player: Player
var _clock: DayNight

static var _sitting: Mesh
static var _winged: Mesh


static func create(p_count: int) -> CrowFlock:
	var f := CrowFlock.new()
	f.count = p_count
	return f


func _ready() -> void:
	if _sitting == null:
		_sitting = _make_sitting()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _sitting
	mm.instance_count = count
	_birds.multimesh = mm
	_birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_birds.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_birds.visibility_range_end = FAR
	_birds.custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 40, 80))
	add_child(_birds)
	_settle()


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		_clock = get_tree().get_first_node_in_group("day_night") as DayNight
		return
	var distance := _player.global_position.distance_to(global_position)
	if _away > 0.0:
		_away -= delta
		if _away <= 0.0:
			if distance > 40.0 and _clock and _clock.darkness < 0.5:
				_settle()
			else:
				_away = 8.0
		return
	if flying:
		_fly(delta)
		return
	if distance > FAR:
		return
	_time += delta
	for i in count:          # peck, look up, hop
		var peck := maxf(sin(_time * (2.0 + i * 0.21) + i * 2.2), 0.0)
		var x := _spots[i]
		x.basis = x.basis * Basis(Vector3.RIGHT, -0.75 * peck * peck)
		_birds.multimesh.set_instance_transform(i, x)
	var nerve := 4.5 if _player.crouch_amount > 0.5 else 12.0 if _player.get_horizontal_speed() > 5.0 else 8.0
	if distance < nerve or (_clock and _clock.darkness > 0.6):
		scatter()


func scatter() -> void:
	if flying or _away > 0.0:
		return
	flying = true
	_time = 0.0
	_birds.multimesh.mesh = winged()
	if _player and _player.global_position.distance_to(global_position) < 40.0:
		AudioManager.play_3d(WINGS, global_position + Vector3.UP, 0.0, 0.05, 9.0, 60.0)
		AudioManager.play_3d(CAW, global_position + Vector3.UP * 3.0, 0.0, 0.1, 12.0, 90.0)


func _fly(delta: float) -> void:
	_time += delta
	for i in count:
		var t := maxf(_time - i * 0.05, 0.0)
		var p := _spots[i].origin + _course[i] * t * (0.6 + t * 0.35) + Vector3.UP * t * (3.4 - t * 0.12)
		var ahead := Vector3(_course[i].x, 1.6, _course[i].z)
		_birds.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(ahead, Vector3.UP), p))
	if _time > FLIGHT:
		flying = false
		_birds.visible = false
		_away = randf_range(60.0, 110.0)


func _settle() -> void:
	flying = false
	_away = 0.0
	_birds.visible = true
	_birds.multimesh.mesh = _sitting
	_spots.clear()
	_course.clear()
	for i in count:
		var a := TAU * i / count + randf_range(-0.4, 0.4)
		_spots.append(Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 2.2)))
		_course.append(Vector3(cos(a + randf_range(-0.5, 0.5)), 0, sin(a)) * randf_range(2.6, 4.4))
		_birds.multimesh.set_instance_transform(i, _spots[i])


static func _make_sitting() -> Mesh:
	var k := MeshKit.new()
	var black := Color(0.022, 0.022, 0.026)
	var lean := MeshKit.place(Vector3(0, 0.15, 0), Vector3(-1.15, 0, 0))
	k.lathe([Vector2(0.015, -0.24), Vector2(0.045, -0.12), Vector2(0.085, 0.0), Vector2(0.07, 0.1), Vector2(0.035, 0.16)], lean, black, 0.0, 0.45, 8)
	k.lathe([Vector2(0.03, 0.0), Vector2(0.052, 0.04), Vector2(0.035, 0.085), Vector2(0.004, 0.1)], MeshKit.place(Vector3(0, 0.2, -0.15)), black, 0.0, 0.45, 8)
	k.rod(Vector3(0, 0.245, -0.19), Vector3(0, 0.235, -0.265), 0.012, Color(0.05, 0.05, 0.05), 0.0, 0.4, 5)
	for s: float in [-0.03, 0.03]:
		k.rod(Vector3(s, 0.1, 0), Vector3(s, 0.0, -0.01), 0.006, Color(0.04, 0.04, 0.04), 0.0, 0.6, 4)
	return k.commit()


## A bird in the air. Shared with everything else that flies.
static func winged() -> Mesh:
	if _winged == null:
		_winged = _make_winged()
	return _winged


static func _make_winged() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0, -0.2), Vector3(0.46, 0, 0.05), Vector3(0, 0, 0.14), Vector3(0, 0, -0.2), Vector3(0, 0, 0.14), Vector3(-0.46, 0, 0.05), Vector3(-0.04, 0, 0.08), Vector3(0.04, 0, 0.08), Vector3(0, 0, 0.32)]:
		st.add_vertex(v)
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/crow.gdshader")
	st.set_material(look)
	return st.commit()
