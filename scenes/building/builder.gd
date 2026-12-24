## Build mode: shows a ghost of the structure kit in hand, snaps and rotates it, and places it.
class_name Builder
extends Node

const GRID := 0.25
const TURN := PI / 4.0
const GOOD := Color(0.35, 0.9, 0.45, 0.45)
const BAD := Color(0.95, 0.25, 0.2, 0.45)
## How far a structure may sink into its neighbours (corners, door frames) and still fit.
const TOLERANCE := 0.24
const JOIN_REACH := 1.9                  ## how far off the line of sight stairs and floors still join on
const EDGE_REACH := 1.5                  ## metres from the edge of a floor at which walls stand on it
const JOIN_FAR := 5.5                    ## metres from the player

@export var min_distance := 1.1
@export var max_distance := 4.5
@export var snap_distance := 1.1

var problem := ""                   ## why it can't be placed here; empty = fine
var _stack: ItemStack
var _ghost: StructureModel
var _ghost_mat := StandardMaterial3D.new()
var _turns := 0
var _wait_release := false          # the click that placed the last kit must not fire the gun

@onready var _player := get_parent() as Player


func _ready() -> void:
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func is_active() -> bool:
	return _stack != null


func blocks_fire() -> bool:
	return is_active() or _wait_release


func structure_name() -> String:
	return _stack.item.display_name if _stack else ""


func start(stack: ItemStack) -> void:
	if _stack == stack:
		cancel()
		return
	cancel()
	_player.item_use.cancel()
	_player.weapons.interrupt()
	_stack = stack
	_turns = 0
	_ghost = StructureModel.create(stack.item.structure)
	_ghost.override_material(_ghost_mat)
	_ghost.visible = false
	_player.get_parent().add_child(_ghost)


func cancel() -> void:
	_stack = null
	if _ghost:
		_ghost.queue_free()
		_ghost = null


func _physics_process(_delta: float) -> void:
	if not Input.is_action_pressed("fire"):
		_wait_release = false
	if _stack == null:
		return
	if _player.health.is_dead() or not _player.inventory.slots.has(_stack):
		cancel()
		return
	_ghost.visible = _player.has_control()
	if not _player.has_control():
		return
	if Input.is_action_just_pressed("aim"):
		cancel()
		return
	if Input.is_action_just_pressed("rotate_build"):
		_turns += 1
	update_ghost()
	if Input.is_action_just_pressed("fire"):
		_wait_release = true
		place()


## Moves the ghost to where the player is looking and checks whether it fits.
func update_ghost() -> void:
	var data := _stack.item.structure
	var yaw := snappedf(_player.camera_rig.yaw, TURN) + _turns * TURN
	if data.kind in [StructureData.Kind.FLOOR, StructureData.Kind.STAIRS]:
		var joined := _join_on(data)
		if joined != Transform3D.IDENTITY or data.kind == StructureData.Kind.FLOOR:
			problem = "" if joined != Transform3D.IDENTITY else "Needs a wall, stairs or another floor to rest on"
			_show(joined if problem == "" else Transform3D(Basis(Vector3.UP, yaw), _aim_point(data) + Vector3.UP * Platforms.RISE))
			return
	var pos := _aim_point(data)
	var snapped := _snap_to_neighbour(data, pos, yaw) if data.snaps else Vector3.INF
	pos = snapped if snapped.is_finite() else Vector3(snappedf(pos.x, GRID), pos.y, snappedf(pos.z, GRID))
	problem = ""
	var ground := _ground_below(pos)
	if ground.is_empty():
		problem = "No ground here"
	elif ground.normal.y < 0.94:
		problem = "Too steep"
	else:
		pos.y = ground.position.y
	var at := Transform3D(Basis(Vector3.UP, yaw), pos)
	var off_the_edge: bool = ground.is_empty() or ground.position.y < _player.global_position.y - 1.0
	var under := _edge_near(pos, EDGE_REACH * (2.2 if off_the_edge else 1.0)) if data.snaps else null
	if under:                                 # upstairs: along the edge
		problem = ""
		at = Platforms.edge_spot(under, pos)
		at.basis = at.basis * Basis(Vector3.UP, PI * (_turns % 2))
	if problem == "" and _is_blocked(data, at):
		problem = "Something is in the way"
	_show(at)


func _show(at: Transform3D) -> void:
	_ghost.global_transform = at
	_ghost_mat.albedo_color = GOOD if problem == "" else BAD


## Stairs and floors join on to what is there: the free place closest to where the player looks.
func _join_on(data: StructureData) -> Transform3D:
	var aim := _player.camera_rig.get_aim_ray()
	var best := Transform3D.IDENTITY
	var closest := JOIN_REACH
	for at in Platforms.spots(get_tree(), data, _player.global_position):
		var middle := at.origin + Vector3.UP * data.size.y * 0.5
		var to: Vector3 = middle - aim.origin
		if to.dot(aim.direction) < 0.0 or Vector2(middle.x - _player.global_position.x, middle.z - _player.global_position.z).length() > JOIN_FAR:
			continue
		var off := to.cross(aim.direction).length()
		if off >= closest:
			continue
		if data.kind == StructureData.Kind.STAIRS:
			var ground := _ground_at(at.origin + Vector3.UP * 1.0, 2.0)
			if ground.is_empty() or absf(ground.position.y - at.origin.y) > Platforms.NEAR or ground.normal.y < 0.94:
				continue
			at.origin.y = ground.position.y
		if _is_blocked(data, at):
			continue
		best = at
		closest = off
	return best


## Builds at the ghost's position and uses up one kit. Returns null if it doesn't fit, or if it is
## the host who builds it.
func place() -> Structure:
	if _stack == null:
		return null
	if problem != "":
		Events.notice.emit(problem, Events.NOTICE_WARN)
		return null
	var item := _stack.item
	var at := _ghost.global_transform
	var built: Structure = null
	if Net.guest:
		Net.town.build(item.id, at)
	else:
		built = Structure.spawn(get_tree().get_first_node_in_group("structure_root"), item.structure, at)
		built.strengthen(_player.role)
		Events.structure_built.emit(built)
		Events.noise_emitted.emit(at.origin, 12.0, _player)
	AudioManager.play_3d(Structure.PLACE_SOUND, at.origin, -2.0, 0.08, 6.0, 40.0)
	_player.inventory.remove_at(_player.inventory.slots.find(_stack), 1)
	if not _player.inventory.slots.has(_stack):
		# Carry on with another stack of the same kit if there is one.
		var next := _player.inventory.slots.find_custom(func(s: ItemStack) -> bool: return s and s.item == item)
		var turns := _turns
		cancel()
		if next >= 0:
			start(_player.inventory.slots[next])
			_turns = turns
	return built


# ---------------------------------------------------------------- placement rules

## Spot on the ground the camera points at, kept within reach of the player.
func _aim_point(data: StructureData) -> Vector3:
	var aim := _player.camera_rig.get_aim_ray()
	var space := _player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(aim.origin, aim.origin + aim.direction * 14.0,
			Layers.WORLD | Layers.STRUCTURE)
	var hit := space.intersect_ray(ray)
	var target: Vector3 = hit.position if hit else aim.origin + aim.direction * 14.0
	var from := _player.global_position
	var flat := Vector3(target.x - from.x, 0, target.z - from.z)
	var ahead := Vector3(aim.direction.x, 0, aim.direction.z).normalized()
	# Something between camera and player (or straight down): use the view direction instead.
	if flat.dot(ahead) < 0.1:
		flat = ahead
	return from + flat.normalized() * clampf(flat.length(), maxf(min_distance, data.size.z * 0.5 + 0.55), max_distance)


## Position that puts one end of the new piece on an end of a nearby one, or INF.
func _snap_to_neighbour(data: StructureData, pos: Vector3, yaw: float) -> Vector3:
	var best := Vector3.INF
	var best_distance := snap_distance
	var along := Basis(Vector3.UP, yaw).x * data.size.x * 0.5
	for s: Structure in get_tree().get_nodes_in_group("structure"):
		if not s.data.snaps or s.global_position.distance_to(pos) > 4.0 or absf(s.global_position.y - pos.y) > 1.2:
			continue
		var reach := s.global_basis.x * s.data.size.x * 0.5
		for end in [s.global_position + reach, s.global_position - reach]:
			for candidate in [end + along, end - along]:
				var d := Vector2(candidate.x - pos.x, candidate.z - pos.z).length()
				# Only offer free spots, so the end of a row wins over a gap that is already filled.
				if d < best_distance and not _is_blocked(data, Transform3D(Basis(Vector3.UP, yaw), candidate)):
					best = candidate
					best_distance = d
	return best


## The floor on the player's level whose edge is close to `pos`.
func _edge_near(pos: Vector3, closest: float) -> Structure:
	var best: Structure = null
	for s in Platforms.all(get_tree()):
		if Platforms.is_floor(s) and absf(s.global_position.y + Platforms.THICK - _player.global_position.y) < 0.5:
			var off := Platforms.edge_spot(s, pos).origin - pos
			if Vector2(off.x, off.z).length() < closest and not _is_blocked(_stack.item.structure, Platforms.edge_spot(s, pos)):
				closest = Vector2(off.x, off.z).length()
				best = s
	return best


func _ground_below(pos: Vector3) -> Dictionary:
	return _ground_at(Vector3(pos.x + 0.013, _player.global_position.y + 1.5, pos.z + 0.017), 4.0)       # never right on an edge


## The ground, or a floor somebody built. Other buildings don't count: nothing goes on top of a generator.
func _ground_at(top: Vector3, deep: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * deep, Layers.WORLD | Layers.STRUCTURE)
	for i in 6:
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(q)
		var s := hit.get("collider") as Structure
		if s == null or Platforms.is_floor(s):
			return hit
		q.exclude = q.exclude + [s.get_rid()]
	return {}


func _is_blocked(data: StructureData, xform: Transform3D) -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(data.size.x - TOLERANCE, 0.05), maxf(data.size.y - 0.3, 0.06), maxf(data.size.z - TOLERANCE, 0.05))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = xform * Transform3D(Basis.IDENTITY, Vector3.UP * (data.size.y * 0.5 + 0.05))
	if data.kind == StructureData.Kind.FLOOR:
		q.transform = xform * Transform3D(Basis.IDENTITY, Vector3.UP * 0.07)
	elif data.kind == StructureData.Kind.STAIRS:
		q.shape = Platforms.ramp(data.size - Vector3(TOLERANCE, 0.3, TOLERANCE))
		q.transform = xform * Transform3D(Basis.IDENTITY, Vector3.UP * 0.12)
	q.collision_mask = Layers.WORLD | Layers.STRUCTURE | Layers.TRAP | Layers.PLAYER | Layers.ZOMBIE
	return not _player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
