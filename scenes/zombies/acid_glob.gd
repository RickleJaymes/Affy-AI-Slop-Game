## Acid in flight: arcs toward a spot, splashes on whatever it meets and leaves a pool.
class_name AcidGlob
extends Node3D

const SPLASH := preload("res://assets/audio/generated/acid_splash.wav")
const GRAVITY := 12.0

static var _mesh: SphereMesh

var _speed := Vector3.ZERO
var _data: SpecialData
var _life := 4.0


static func spit(parent: Node3D, from: Vector3, target: Vector3, data: SpecialData) -> AcidGlob:
	var g := AcidGlob.new()
	g._data = data
	var to := target - from
	var time := clampf(Vector2(to.x, to.z).length() / 13.0, 0.35, 1.5)
	g._speed = Vector3(to.x / time, to.y / time + GRAVITY * time * 0.5, to.z / time)
	g.position = parent.to_local(from)
	parent.add_child(g)
	return g


func _ready() -> void:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.13
		_mesh.height = 0.26
		_mesh.radial_segments = 10
		_mesh.rings = 6
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.35, 0.5, 0.06)
		m.roughness = 0.1
		m.emission_enabled = true
		m.emission = SpecialMoves.ACID
		m.emission_energy_multiplier = 0.9
		_mesh.material = m
	for i in 3:
		var drop := MeshInstance3D.new()
		drop.mesh = _mesh
		drop.scale = Vector3.ONE * (1.0 - i * 0.28)
		drop.position = Vector3(randf_range(-0.1, 0.1), randf_range(-0.05, 0.05), 0.16 * i)
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drop)


func _physics_process(delta: float) -> void:
	_life -= delta
	_speed.y -= GRAVITY * delta
	var step := _speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + step, Layers.WORLD | Layers.STRUCTURE))
	var close := Party.standing(get_tree()).any(func(p: Player) -> bool: return (global_position + step).distance_to(p.global_position + Vector3.UP) < 0.75)
	if hit.is_empty() and not close and _life > 0.0:
		global_position += step
		if _speed.length() > 0.1:
			look_at(global_position + _speed, Vector3.UP if absf(_speed.normalized().y) < 0.98 else Vector3.RIGHT)
		return
	var at: Vector3 = hit.position if hit else global_position
	_splash(at, hit.get("collider") as Structure)


func _splash(at: Vector3, wall: Structure) -> void:
	set_physics_process(false)
	SkillFx.acid_burst(get_parent(), at, _data.radius * 0.7)
	AudioManager.play_3d(SPLASH, at, 2.0, 0.08, 9.0, 50.0)
	for player in Party.standing(get_tree()):
		if not Net.guest and at.distance_to(player.global_position + Vector3.UP * 0.7) < _data.radius:
			var dir := (player.global_position - at).normalized()
			player.health.take_damage(DamageInfo.create(_data.power * ZombieManager.fury, DamageInfo.Type.ZOMBIE, player.get_shoulder_position(), dir, null))
	if wall and not Net.guest:
		wall.health.take_damage(DamageInfo.create(_data.power * 3.0 * ZombieManager.fury, DamageInfo.Type.ZOMBIE, at, _speed.normalized(), null))
	AcidPool.create(get_parent(), at, _data.radius * 0.8, _data.power * 0.55, 5.0)
	queue_free()
