## A wall the dead can't get through: people, bullets and grenades can. Touching it hurts them. On
## every computer it is there, but only its owner's does the hurting.
class_name Firewall
extends StaticBody3D

const HEIGHT := 2.7
const THICK := 0.5
const TICK := 0.4
const RISE := 0.35
const SHADER := preload("res://assets/shaders/firewall.gdshader")
const UP_SOUND := preload("res://assets/audio/generated/firewall_up.wav")
const DENIED := preload("res://assets/audio/generated/fence_zap.wav")
const DOWN_SOUND := preload("res://assets/audio/generated/sentry_off.wav")

var width := 8.0
var damage := 45.0                  ## per second
var time_left := 9.0

var _ghost := Net.ghost
var _tick := 0.0
var _age := 0.0
var _hot := 0.0
var _pane := MeshInstance3D.new()
var _mat := ShaderMaterial.new()


func _ready() -> void:
	add_to_group("firewall")
	collision_layer = Layers.FIREWALL
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, HEIGHT, THICK)
	shape.shape = box
	shape.position.y = HEIGHT * 0.5
	add_child(shape)
	_mat.shader = SHADER
	_mat.set_shader_parameter("size", Vector2(width, HEIGHT))
	var q := QuadMesh.new()
	q.size = Vector2(width, HEIGHT)
	q.material = _mat
	_pane.mesh = q
	_pane.position.y = HEIGHT * 0.5
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pane)
	AudioManager.play_3d(UP_SOUND, global_position + Vector3.UP, 0.0, 0.03, 10.0, 60.0)


func _process(delta: float) -> void:
	_hot = move_toward(_hot, 0.0, delta * 1.6)
	_mat.set_shader_parameter("up", minf(_age / RISE, 1.0) * clampf(time_left / RISE, 0.0, 1.0))
	_mat.set_shader_parameter("hot", _hot)


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	_tick -= delta
	if time_left <= 0.0:
		AudioManager.play_3d(DOWN_SOUND, global_position + Vector3.UP, -8.0, 0.03, 6.0, 40.0)
		queue_free()
	elif _tick <= 0.0:
		_tick = TICK
		Net.as_ghost(_ghost, global_position, _deny)


## Access denied.
func _deny() -> void:
	var inside := global_transform.affine_inverse()
	var push := global_basis.z
	var sparks := 0
	for z in (get_tree().get_first_node_in_group("zombie_manager") as ZombieManager).alive_zombies():
		if z.global_position.distance_squared_to(global_position) > width * width or z.is_hacked():
			continue
		var at := inside * z.global_position
		if absf(at.x) > width * 0.5 + 0.3 or absf(at.z) > THICK * 0.5 + 0.55 * z.data.width_scale or absf(at.y) > 1.6:
			continue
		var side := signf(at.z) if at.z != 0.0 else -1.0
		var chest := z.global_position + Vector3.UP * 1.1
		var dealt := z.health.take_damage(DamageInfo.create(damage * TICK, DamageInfo.Type.ENVIRONMENT, chest, push * side, null))
		if not _ghost:
			Fx.damage_number(chest, dealt, false, not z.is_alive())
		if z.is_alive() and not z.data.boss:
			z.add_knockback(push * side * 4.0)
			z.slow(1.0)
		_hot = 1.0
		if sparks < 2:
			sparks += 1
			SkillFx.spark(get_parent(), global_transform * Vector3(at.x, 1.3, 0), chest)
	if sparks > 0:
		AudioManager.play_3d(DENIED, global_position + Vector3.UP, -7.0, 0.15, 6.0, 40.0)
