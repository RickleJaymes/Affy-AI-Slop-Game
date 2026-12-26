## Floodlights and wire fences: they work while a generator runs close by.
class_name PoweredStructure
extends Structure

const ASK := 0.5
const JOLT := 0.6                      ## seconds between two shocks
const JOLT_LITRES := 0.005
const ZAP := preload("res://assets/audio/generated/fence_zap.wav")

var live := false

var _ask := randf() * ASK
var _wait := 0.0
var _source: GeneratorStructure
var _manager: ZombieManager
var _lamp: SpotLight3D
var _damage := 0.0


func _ready() -> void:
	super()
	_manager = get_tree().get_first_node_in_group("zombie_manager") as ZombieManager
	_damage = data.spike_damage
	if data.kind == StructureData.Kind.FLOODLIGHT:
		_lamp = SpotLight3D.new()
		_lamp.position = Vector3(0, data.size.y - 0.12, -0.2)
		_lamp.rotation.x = -0.2
		_lamp.light_color = Color(0.93, 0.96, 1.0)
		_lamp.light_energy = 24.0
		_lamp.spot_range = 34.0
		_lamp.spot_angle = 46.0
		_lamp.spot_angle_attenuation = 0.7
		_lamp.spot_attenuation = 0.7
		_lamp.light_specular = 0.12
		_lamp.light_volumetric_fog_energy = 0.7
		_lamp.distance_fade_enabled = true
		_lamp.distance_fade_begin = 70.0
		_lamp.distance_fade_length = 20.0
		_lamp.visible = false
		_lamp.add_to_group(Exposure.LAMPS)
		add_child(_lamp)


func strengthen(role: PlayerRole) -> void:
	super(role)
	_damage = data.spike_damage * role.mult(&"trap_damage")


func _physics_process(delta: float) -> void:
	_ask -= delta
	if _ask <= 0.0:
		_ask = ASK
		_source = GeneratorStructure.powers(get_tree(), global_position)
		if live != (_source != null):
			live = _source != null
			model.light_up(live)
			if _lamp:
				_lamp.visible = live
	if live and data.kind == StructureData.Kind.FENCE:
		_wait -= delta
		if _wait <= 0.0 and is_instance_valid(_source):
			Net.as_ghost(Net.guest, global_position, func() -> void: _wait = JOLT if _shock() else 0.12)


## Whoever touches the wire gets it. True if somebody did.
func _shock() -> bool:
	var to_fence := global_transform.affine_inverse()
	var hit := false
	for z in _manager.alive_zombies():
		if z.global_position.distance_squared_to(global_position) > 6.0:
			continue
		var at := to_fence * z.global_position
		if absf(at.x) > data.size.x * 0.5 + 0.2 or absf(at.z) > 0.85 + 0.3 * (z.data.width_scale - 1.0):
			continue
		var chest := z.global_position + Vector3.UP * 1.1
		var dealt := z.health.take_damage(DamageInfo.create(_damage, DamageInfo.Type.ENVIRONMENT, chest, (z.global_position - global_position).normalized(), null))
		Fx.damage_number(chest, dealt, false, not z.is_alive())
		if z.is_alive() and not z.data.boss:
			z.add_knockback(global_basis.z * signf(at.z) * 2.5)
			z.stagger()
		if not hit:
			SkillFx.spark(get_parent(), global_transform * Vector3(at.x, 1.1, 0), chest)
		hit = true
	if hit:
		_source.draw_off(JOLT_LITRES)
		AudioManager.play_3d(ZAP, global_position, -6.0, 0.12, 6.0, 45.0)
	return hit
