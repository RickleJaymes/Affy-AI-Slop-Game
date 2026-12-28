## Some people notice things: what nobody has searched yet, and what lies around, catches the light now and then
## as long as it is in plain sight. How far depends on the character (PlayerRole.STATS, loot_sight), 0 = not at all.
class_name KeenEye
extends CanvasLayer

const LOOK_EVERY := 15                ## physics ticks
const MOST := 14
const EVERY := 2.8                    ## seconds between two glints of the same thing
const LASTS := 0.5

var seen: Array[Vector3] = []         ## in plain sight right now

var _view: Control
var _time := 0.0

@onready var _player := get_parent() as Player


func _ready() -> void:
	if _player is Teammate:
		set_process(false)
		set_physics_process(false)
		queue_free()
		return
	layer = 1
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_paint)
	add_child(_view)
	set_process(false)


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % LOOK_EVERY != 0:
		return
	var reach := _player.role.bonus(&"loot_sight")
	if reach <= 0.0 and seen.is_empty():
		return
	seen.clear()
	if reach > 0.0 and _player.has_control():
		_look(reach)
	set_process(not seen.is_empty())
	_view.queue_redraw()


func _look(reach: float) -> void:
	var eye := _player.global_position + Vector3.UP * lerpf(1.6, 1.05, _player.crouch_amount)
	var ahead := -_player.camera_rig.camera.global_basis.z
	var space := _player.get_world_3d().direct_space_state
	var things := LootSight.marks(get_tree(), eye, reach)
	things.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for t: Array in things:
		var to: Vector3 = t[0] - eye
		if to.normalized().dot(ahead) < 0.3:
			continue
		# up to just before it, so that it isn't in its own way
		var ray := PhysicsRayQueryParameters3D.create(eye, eye + to * maxf(1.0 - 0.8 / maxf(to.length(), 0.8), 0.0), Layers.WORLD | Layers.STRUCTURE)
		if not space.intersect_ray(ray).is_empty():
			continue
		seen.append(t[0])
		if seen.size() >= MOST:
			break


func _process(delta: float) -> void:
	_time += delta
	_view.queue_redraw()


func _paint() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for at in seen:
		var turn := fposmod(_time + fposmod(at.x * 1.7 + at.z * 2.3, EVERY), EVERY)       # each in its own time
		if turn > LASTS or camera.is_position_behind(at):
			continue
		var p := camera.unproject_position(at)
		var grown := sin(PI * turn / LASTS)
		var r := grown * clampf(12.0 - camera.global_position.distance_to(at) * 0.25, 6.0, 10.0)
		var color := Color(HudDraw.BONE, 0.75 * grown)
		_view.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), color, 1.6, true)
		_view.draw_line(p - Vector2(0, r), p + Vector2(0, r), color, 1.6, true)
