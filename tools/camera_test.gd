## Automated test of the camera with the back, the side and the face to walls: it never enters one,
## never jumps outwards, never stares at the player's own back, and what is aimed at gets hit.
## Run: godot --headless --fixed-fps 60 --path . -- --camera-test   (exit code 0 = pass)
extends "res://tools/test_base.gd"

const WALKER := preload("res://resources/zombies/walker.tres")
const GAP := 0.36        ## from the player's middle to the wall: touching it
const ROOMS := {
	"wall right": ["right"], "wall left": ["left"], "wall behind": ["back"], "corner right": ["right", "back"],
	"corner left": ["left", "back"], "alley": ["left", "right"], "closet": ["left", "right", "back", "roof"], "low room": ["back", "right", "roof"],
}

var _manager: ZombieManager
var _walls: Array[Node] = []
var _spot: Vector3
var _yaw := 0.0


func _run() -> void:
	seed(9)
	Settings.set_value("camera_side", 1.0, false)
	_manager = get_parent().get_node("Zombies")
	while not _manager.is_ready_to_spawn():
		await get_tree().physics_frame
	await _wait(0.3)
	_player.health.invulnerable = true
	_spot = _player.global_position
	_yaw = _player.camera_rig.yaw
	await _test_place()
	for id: String in ROOMS:
		await _test_room(id)
	await _test_turning()
	await _test_corner()
	await _test_steady()
	await _test_sides()
	_test_file()


## Builds walls around the player. Directions are as seen by somebody looking along `_yaw`.
static func build(parent: Node, at: Vector3, yaw: float, sides: Array, gap := GAP) -> Array[Node]:
	var out: Array[Node] = []
	var places := {"right": [Vector3(gap + 0.15, 1.5, 0), Vector3(0.3, 3, 8)], "left": [Vector3(-gap - 0.15, 1.5, 0), Vector3(0.3, 3, 8)],
			"back": [Vector3(0, 1.5, gap + 0.15), Vector3(8, 3, 0.3)], "roof": [Vector3(0, 2.75, 0), Vector3(8, 0.3, 8)]}
	for side: String in sides:
		var body := StaticBody3D.new()
		body.collision_layer = Layers.WORLD
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = places[side][1]
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		(mesh.mesh as BoxMesh).size = places[side][1]
		body.add_child(shape)
		body.add_child(mesh)
		body.transform = Transform3D(Basis(Vector3.UP, yaw), at + Basis(Vector3.UP, yaw) * (places[side][0] as Vector3))
		parent.add_child(body)
		body.reset_physics_interpolation()
		out.append(body)
	return out


func _test_room(id: String) -> void:
	_walls = build(get_parent(), _spot, _yaw, ROOMS[id])
	_player.global_position = _spot
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	var rig := _player.camera_rig
	var inside := 0
	var blind := 0
	var gone := 0
	var frames := 0
	for aiming in [false, true]:
		(Input.action_press if aiming else Input.action_release).call("aim")
		for look: Vector2 in [Vector2(0, 0), Vector2(0, -0.45), Vector2(0, 0.4), Vector2(0.5, 0), Vector2(-0.5, 0)]:
			rig.yaw = _yaw + look.x
			rig.pitch = look.y
			await _wait(0.5)
			for i in 6:
				await get_tree().process_frame
				frames += 1
				inside += int(_in_wall())
				blind += int(_blocked())
				gone += int(not _shown())
	_check(inside == 0 and blind == 0 and gone == 0, "%s: a free view of a whole body, hip and aimed (%d of %d frames in a wall, %d blind, %d without the body)" % [id, inside, frames, blind, gone])
	# And it can still fight.
	rig.yaw = _yaw
	var z := _manager.spawn(WALKER, _spot + Basis(Vector3.UP, _yaw) * Vector3(0, 0, -5), true)
	z.freeze(60.0)          # the manager would walk it on otherwise
	await _wait(0.2)
	var w := _player.weapons
	_player.inventory.slots[0] = Items.stack(&"rifle", 1)
	_player.inventory.slots[0].rounds = 30
	w.unequip()
	w.equip(0)
	await _wait(1.2)
	var before := z.health.health
	await _aim_at(z.global_position + Vector3.UP * 1.2, 30)
	_send("fire", true)
	Input.action_press("fire")
	await _wait(0.3)
	Input.action_release("fire")
	_send("fire", false)
	_check(z.health.health < before, "%s: shots go where the crosshair is" % id)
	Input.action_release("aim")
	_manager.despawn_all()
	for wall in _walls:
		wall.queue_free()
	await _wait(0.2)


## Spinning round in a corner: every frame is outside the walls, and the way out is smooth.
func _test_turning() -> void:
	_walls = build(get_parent(), _spot, _yaw, ["right", "back"])
	await _wait(0.3)
	var rig := _player.camera_rig
	var inside := 0
	var last := _from_head()
	var leap := 0.0
	for i in 360:
		rig.yaw = _yaw + TAU * i / 180.0
		await get_tree().process_frame
		inside += int(_in_wall())
		leap = maxf(leap, _from_head().length() - last.length())
		last = _from_head()
	_check(inside == 0 and leap < 0.35, "turning on the spot in a corner: %d frames in a wall, never leaps out (%.2f m at most)" % [inside, leap])
	for wall in _walls:
		wall.queue_free()
	rig.pitch = 0.0
	await _wait(1.5)
	_check(_from_head().distance_to(Vector3(rig.shoulder_offset, 0, rig.arm_length)) < 0.04, "out in the open it is back over the right shoulder, level with the head")
	_check(not rig.inside and _shown(), "and the whole body is there")


## Behind the edge of a wall that only covers the body, the camera sees past it: so does the gun.
func _test_corner() -> void:
	var face := Basis(Vector3.UP, _yaw)
	var wall := build(get_parent(), _spot + face * Vector3(-3.7, 0, -1.4), _yaw, ["back"])
	var rig := _player.camera_rig
	var z := _manager.spawn(WALKER, _spot + face * Vector3(1.5, 0, -8), true)
	z.freeze(60.0)          # the manager would walk it on otherwise
	Input.action_press("aim")
	await _wait(0.8)
	var from := _player.get_shoulder_position()
	await _aim_at(z.global_position + Vector3.UP * 1.2, 30)
	await _aim_at(z.global_position + Vector3.UP * 1.2, 4)
	var aim := rig.get_aim_ray()
	var hit := WeaponTrace.hitscan(_player.get_world_3d().direct_space_state, aim.origin, aim.direction, from, 60.0, [_player.get_rid()] as Array[RID])
	Input.action_release("aim")
	_check(hit.get("collider") is Hitbox, "round a corner the shot leans out to where the crosshair is")
	for w in wall:
		w.queue_free()
	_manager.despawn_all()


## Run with more frames than physics ticks, body and gun must glide along together.
func _test_steady() -> void:
	Engine.physics_ticks_per_second = 20
	Input.action_press("move_forward")
	await _wait(1.0)
	var gun := _player.model.weapon.mounts[0]
	var least := INF
	var most := 0.0
	var last := gun.get_global_transform_interpolated().origin
	var gap := 0.0
	for i in 40:
		await get_tree().process_frame
		var now := gun.get_global_transform_interpolated().origin
		least = minf(least, now.distance_to(last))
		most = maxf(most, now.distance_to(last))
		last = now
		gap = maxf(gap, absf(now.distance_to(_player.get_global_transform_interpolated().origin) - 1.2))
	Input.action_release("move_forward")
	Engine.physics_ticks_per_second = 60
	_check(least > 0.02 and most < 0.2 and gap < 0.6, "between physics ticks the gun glides with the body (%.3f to %.3f m per frame, %.2f m off)" % [least, most, gap])


## Left and centred: the same rooms, the same free view.
func _test_sides() -> void:
	var rig := _player.camera_rig
	_player.global_position = _spot
	rig.yaw = _yaw
	rig.pitch = 0.0
	await _tap("shoulder_swap")
	_check(rig.shoulder_side == -1.0 and Settings.get_value("camera_side") == -1.0, "the key goes to the other shoulder, and the settings know")
	await _wait(1.5)
	_check(_from_head().distance_to(Vector3(-rig.shoulder_offset, 0, rig.arm_length)) < 0.04, "over the left shoulder %s" % _from_head())
	for id: String in ["wall left", "corner left", "alley"]:
		await _test_room(id)
	Settings.set_value("camera_side", 0.0, false)
	rig.yaw = _yaw
	rig.pitch = 0.0
	await _wait(1.5)
	_check(_from_head().distance_to(Vector3(0, rig.centred_height, rig.arm_length)) < 0.04 and _shown(), "centred: straight behind, over the head, the body is there %s" % _from_head())
	for id: String in ["wall behind", "alley", "low room"]:
		await _test_room(id)
	rig.pitch = 0.0
	await _wait(1.0)
	var wall := build(get_parent(), _spot + Basis(Vector3.UP, _yaw) * Vector3(0, 0, 1.0), _yaw, ["back"])
	await _wait(0.5)
	_check(rig.arm.get_hit_length() < 1.6 and _from_head().z < 1.6, "the spring arm feels the wall behind (%.2f of %.2f m)" % [rig.arm.get_hit_length(), rig.arm.spring_length])
	for w in wall:
		w.queue_free()
	await _tap("shoulder_swap")
	_check(rig.shoulder_side == 1.0, "from the middle the key goes to the right shoulder")
	Input.action_press("aim")
	await _wait(0.2)
	await _tap("aim_shoulder")
	Input.action_release("aim")
	_check(rig.shoulder_side == -1.0, "aiming, the other key does it, too")
	Settings.set_value("camera_side", 1.0, false)


## What is chosen is still there after a restart.
func _test_file() -> void:
	var before: Dictionary = Settings._values.duplicate()
	Settings.set_value("camera_side", -1.0)
	Settings._values = Settings.DEFAULTS.duplicate()
	Settings.load_settings()
	_check(Settings.get_value("camera_side") == -1.0, "the choice is saved in a file")
	Settings._values = before
	Settings.save_settings()


## Where the camera hangs, as seen from the head along the view.
func _from_head() -> Vector3:
	var rig := _player.camera_rig
	return rig.pitch_node.to_local(rig.mount.global_position)


func _in_wall() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.1
	q.shape = shape
	q.transform.origin = _player.camera_rig.camera.global_position
	q.collision_mask = Layers.WORLD | Layers.STRUCTURE
	return not _player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## The crosshair lands on the player's own opaque body, or on a wall right in front of the lens.
func _blocked() -> bool:
	var rig := _player.camera_rig
	var aim := rig.get_aim_ray()
	var feet := _player.global_position
	var parts := [[0.0, 1.45, 0.28], [1.45, 1.68, 0.16]]       # from, to, how thick: the head is narrower than the shoulders
	for part: Array in parts:
		var near := Geometry3D.get_closest_points_between_segments(aim.origin, aim.origin + aim.direction * 5.0, feet + Vector3.UP * part[0], feet + Vector3.UP * part[1])
		if near[0].distance_to(near[1]) < part[2] and _shown() and near[0].distance_to(aim.origin) > 0.5:
			return true
	var hit := WeaponTrace.ray(_player.get_world_3d().direct_space_state, aim.origin, aim.origin + aim.direction * 0.8, [_player.get_rid()] as Array[RID])
	if hit.is_empty() or hit.collider is Hitbox:
		return false
	# Unless the player really stands with the face to it.
	var own := WeaponTrace.ray(_player.get_world_3d().direct_space_state, _player.get_shoulder_position(), _player.get_shoulder_position() + aim.direction * 1.2, [_player.get_rid()] as Array[RID])
	return own.is_empty()


## All of the player's own body is drawn, whatever is near the lens.
func _shown() -> bool:
	var m := _player.model
	return m.visible and m._mesh.is_visible_in_tree() and m._mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Where the player is in the picture, and that the slider in the settings does something.
func _test_place() -> void:
	var rig := _player.camera_rig
	rig.pitch = 0.0
	await _wait(1.0)
	var eye := _player.global_transform.affine_inverse() * rig.camera.global_position
	_check(eye.y > 1.45 and eye.y < 1.8, "the camera is level with the head, not above it (%.2f m)" % eye.y)
	var size := Vector2(1600, 900)
	var half := tan(deg_to_rad(rig.camera.fov) * 0.5)
	var head := rig.camera.global_transform.affine_inverse() * (_player.global_position + Vector3.UP * 1.65)
	var x := 0.5 + head.x / (-head.z * half * size.x / size.y) * 0.5
	_check(x > 0.33 and x < 0.46, "over the right shoulder: the player stands left of the middle (%.2f)" % x)
	var before: float = Settings.get_value("camera_fov")
	var was := rig.camera.fov
	Settings.set_value("camera_fov", 110.0, false)
	await _wait(1.0)
	_check(rig.camera.fov > was + 15.0, "the FOV setting widens the view (%.0f to %.0f degrees)" % [was, rig.camera.fov])
	Settings.set_value("camera_fov", before, false)
	await _wait(1.0)
