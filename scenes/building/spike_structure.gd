## Spike trap: doesn't block, but slows and hurts zombies on it and wears out doing so.
class_name SpikeStructure
extends Structure

var _area := Area3D.new()
var _timer := 0.0
var _damage := 0.0
var _wear := 0.0


func _ready() -> void:
	super()
	collision_layer = Layers.TRAP
	_damage = data.spike_damage
	_wear = data.spike_wear
	_area.collision_layer = 0
	_area.collision_mask = Layers.ZOMBIE
	_area.monitorable = false
	var cs := CollisionShape3D.new()
	cs.shape = _shape.shape
	cs.position = _shape.position
	_area.add_child(cs)
	add_child(_area)
	_area.body_entered.connect(func(body: Node3D) -> void:
		if body is Zombie and not Net.guest:
			body.slow(data.spike_interval * 1.5))


func strengthen(role: PlayerRole) -> void:
	super(role)
	_damage = data.spike_damage * role.mult(&"trap_damage")
	_wear = data.spike_wear * role.mult(&"trap_wear")


func _physics_process(delta: float) -> void:
	if Net.guest:
		return                         # the host's spikes do it
	_timer -= delta
	# Stays ready while empty, so the first one to step on it is hurt at once.
	if _timer > 0.0 or not _area.has_overlapping_bodies():
		return
	_timer = data.spike_interval
	var hurt := 0
	for body in _area.get_overlapping_bodies():
		var z := body as Zombie
		if z == null or not z.is_alive():
			continue
		hurt += 1
		z.slow(data.spike_interval * 1.5)
		var at := z.global_position + Vector3.UP * 0.4
		z.health.take_damage(DamageInfo.create(_damage, DamageInfo.Type.ENVIRONMENT, at, Vector3.DOWN, null))
		Fx.impact(at, Vector3.UP, &"flesh", false)
	if hurt > 0:
		health.take_damage(DamageInfo.create(_wear * hurt, DamageInfo.Type.ENVIRONMENT,
				global_position, Vector3.DOWN, null))


func _on_damaged(_info: DamageInfo) -> void:
	pass   # wear, not a blow: no shake or splinters
