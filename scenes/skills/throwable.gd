## Something thrown: flies in an arc, bounces, comes to rest and expires after `time_left`.
## Uses one ray per tick instead of a rigid body, so it can't get stuck in thin walls.
class_name Throwable
extends Node3D

signal pulsed        ## every `pulse_every` seconds once it lies still
signal expired
signal landed(at: Vector3, normal: Vector3)       ## first touch

const BOUNCE_SOUND := preload("res://assets/audio/generated/item_drop.wav")
const RADIUS := 0.06

var velocity := Vector3.ZERO
var time_left := 2.0
var pulse_every := 0.0

var _resting := false
var _pulse := 0.0
var _body := MeshInstance3D.new()
var _ghost := Net.ghost               # thrown by a friend, for show

static var _meshes := {}


static func launch(parent: Node, mesh: Mesh, from: Vector3, speed: Vector3, life: float) -> Throwable:
	var t := Throwable.new()
	t.velocity = speed
	t.time_left = life
	t.position = from
	t._body.mesh = mesh
	t.add_child(t._body)
	parent.add_child(t)
	return t


func _physics_process(delta: float) -> void:
	Net.as_ghost(_ghost, global_position, _live.bind(delta))


func _live(delta: float) -> void:
	if not _resting:
		_fly(delta)
	elif pulse_every > 0.0:
		_pulse -= delta
		if _pulse <= 0.0:
			_pulse = pulse_every
			pulsed.emit()
	time_left -= delta
	if time_left <= 0.0:
		set_physics_process(false)
		expired.emit()
		queue_free()


func _fly(delta: float) -> void:
	velocity.y -= 14.0 * delta
	var step := velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position, global_position + step + step.normalized() * RADIUS, Layers.WORLD | Layers.STRUCTURE | Layers.ZOMBIE))
	if hit.is_empty():
		if _ghost and Engine.get_physics_frames() % 2 == 0:      # a friend's is hard to spot otherwise
			Fx.streak(global_position - step, global_position + step, Color(0.55, 0.42, 0.25), 0.35)
		global_position += step
		_body.rotate_object_local(Vector3(0.6, 0.0, 0.8), velocity.length() * delta * 1.4)
		return
	global_position = hit.position + hit.normal * RADIUS
	landed.emit(global_position, hit.normal)
	if hit.collider is Zombie:
		velocity = hit.normal * 0.8      # drops at its feet
		return
	velocity = velocity.bounce(hit.normal) * Vector3(0.32, 0.42, 0.32)
	if velocity.length() > 1.2:
		AudioManager.play_3d(BOUNCE_SOUND, global_position, -6.0, 0.2, 4.0, 30.0)
	elif hit.normal.y > 0.6:
		_resting = true
		_body.rotation = Vector3(0, _body.rotation.y, 0) if pulse_every > 0.0 else _body.rotation


## For meshes whose origin isn't their middle: material, offset of the mesh and starting turn.
func dress(material: Material, offset: Vector3, turn: Basis) -> void:
	var mesh := _body.mesh
	_body.mesh = null
	_body.basis = turn.orthonormalized()
	var inner := MeshInstance3D.new()
	inner.mesh = mesh
	inner.material_override = material
	inner.position = offset
	_body.add_child(inner)


func body() -> Node3D:
	return _body


## Animals land on their feet.
func stand_up() -> void:
	_body.rotation = Vector3(0, _body.rotation.y, 0)


static func grenade_mesh() -> Mesh:
	if not _meshes.has("grenade"):
		var kit := MeshKit.new()
		var body: Array[Vector2] = [Vector2(0, -0.055), Vector2(0.03, -0.045), Vector2(0.042, -0.01), Vector2(0.04, 0.025), Vector2(0.02, 0.048), Vector2(0, 0.05)]
		kit.lathe(body, Transform3D.IDENTITY, Color(0.13, 0.16, 0.09), 0.1, 0.6, 12)
		kit.block(Vector3(0.026, 0.03, 0.026), MeshKit.place(Vector3(0, 0.06, 0)), Color(0.4, 0.4, 0.38), 0.8, 0.4, 0.004)
		kit.block(Vector3(0.014, 0.075, 0.008), MeshKit.place(Vector3(0.03, 0.035, 0), Vector3(0, 0, 0.35)), Color(0.4, 0.4, 0.38), 0.8, 0.4, 0.002)
		_meshes["grenade"] = kit.commit()
	return _meshes["grenade"]


static func mine_mesh() -> Mesh:
	if not _meshes.has("mine"):
		var kit := MeshKit.new()
		var body: Array[Vector2] = [Vector2(0, -0.05), Vector2(0.13, -0.05), Vector2(0.14, -0.02), Vector2(0.1, 0.02), Vector2(0, 0.03)]
		kit.lathe(body, Transform3D.IDENTITY, Color(0.62, 0.42, 0.05), 0.3, 0.6, 14)
		kit.rod(Vector3(0, 0.02, 0), Vector3(0, 0.06, 0), 0.035, Color(0.6, 0.05, 0.03), 0.1, 0.4, 12)
		for i in 3:
			var out := Vector3(0.1, 0, 0).rotated(Vector3.UP, TAU * i / 3.0)
			kit.rod(out + Vector3(0, -0.02, 0), out * 1.7 + Vector3(0, -0.05, 0), 0.01, Color(0.3, 0.3, 0.3), 0.8, 0.4, 6)
		_meshes["mine"] = kit.commit()
	return _meshes["mine"]


static func decoy_mesh() -> Mesh:
	if not _meshes.has("decoy"):
		var kit := MeshKit.new()
		kit.block(Vector3(0.15, 0.1, 0.07), MeshKit.place(Vector3(0, 0.0, 0)), Color(0.6, 0.1, 0.07), 0.0, 0.5, 0.012)
		for x: float in [-0.038, 0.038]:
			kit.rod(Vector3(x, 0, 0.03), Vector3(x, 0, 0.042), 0.028, Color(0.05, 0.05, 0.05), 0.2, 0.7, 14)
		kit.rod(Vector3(0.055, 0.045, 0), Vector3(0.075, 0.2, 0), 0.004, Color(0.6, 0.6, 0.6), 0.9, 0.3, 6)
		_meshes["decoy"] = kit.commit()
	return _meshes["decoy"]
