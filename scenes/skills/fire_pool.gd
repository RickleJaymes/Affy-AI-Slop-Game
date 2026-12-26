## Burning ground. Hurts zombies standing in it, never the player.
class_name FirePool
extends Node3D

const TICK := 0.4
const SOUND := preload("res://assets/audio/loops/fire.ogg")

static var _flames: ParticleProcessMaterial
static var _smoke: ParticleProcessMaterial

var _data: ThrownData
var _follow: Node3D              # a fire that walks along, as a ring with room in the middle
var _left := 0.0
var _tick := 0.0
var _light: OmniLight3D
var _parts: Array[GPUParticles3D] = []
var _ghost := Net.ghost               # a friend's, for show


static func light(parent: Node, at: Vector3, data: ThrownData, follow: Node3D = null) -> FirePool:
	var f := FirePool.new()
	f._follow = follow
	for old in parent.get_children():        # only one of these at a time
		if follow and old is FirePool and old._follow == follow:
			old.queue_free()
	f._data = data
	f._left = data.burn_time
	# Spread out on the floor below, also when it broke against a wall.
	var space := (parent as Node3D).get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 6.0, Layers.WORLD | Layers.STRUCTURE))
	f.position = hit.position if hit else at
	parent.add_child(f)
	return f


func _ready() -> void:
	Events.noise_emitted.emit(global_position, 18.0, self)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.2)
	_light.omni_range = _data.radius * 3.0
	_light.position.y = 1.0
	_light.add_to_group(Exposure.LAMPS)
	add_child(_light)
	_parts = [SkillFx.flames(_data.radius * 0.85, 110, 1.45), SkillFx.fire_smoke(_data.radius * 0.7, 14)]
	for p in _parts:
		if _follow:
			(p.process_material as ParticleProcessMaterial).emission_ring_radius = _data.radius * 0.95
			(p.process_material as ParticleProcessMaterial).emission_ring_inner_radius = _data.radius * 0.8
		add_child(p)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SOUND
	sound.unit_size = 9.0
	sound.bus = AudioManager.EFFECTS
	sound.volume_db = 4.0
	add_child(sound)
	sound.play()


func _physics_process(delta: float) -> void:
	if is_instance_valid(_follow):
		global_position = _follow.global_position + Vector3.UP * 0.05
	_left -= delta
	_tick -= delta
	_light.light_energy = (3.2 + sin(Time.get_ticks_msec() * 0.021) * 0.5 + randf() * 0.5) * clampf(_left, 0.0, 1.0)
	if _left <= 0.0:
		for p in _parts:
			p.emitting = false
		if _left < -2.0:
			queue_free()
	elif _tick <= 0.0:
		_tick = TICK
		Net.as_ghost(_ghost, global_position, _burn)


func _burn() -> void:
	for z in (get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		var to := z.global_position - global_position
		if absf(to.y) < 1.5 and Vector2(to.x, to.z).length() < _data.radius:
			var at := z.global_position + Vector3.UP
			z.health.take_damage(DamageInfo.create(_data.damage * TICK, DamageInfo.Type.FIRE, at, Vector3.UP, null))
			z.ignite()
