## Practice target with head/body hitboxes. Flinches when hit, topples on death, stands back up.
class_name TargetDummy
extends Node3D

@export var respawn_time := 3.0

@onready var pivot: Node3D = $Pivot
@onready var health: HealthComponent = $Health
@onready var torso: MeshInstance3D = $Pivot/Torso

var _flash_mat: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_flash_mat = (torso.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
	torso.material_override = _flash_mat


func _on_damaged(info: DamageInfo) -> void:
	_flash()
	if health.is_dead():
		return
	var dir := _local_dir(info.direction)
	var amount := clampf(info.amount / 120.0, 0.05, 0.3)
	_restart_tween()
	_tween.tween_property(pivot, "rotation", Vector3(dir.z * amount, 0, -dir.x * amount), 0.06)
	_tween.tween_property(pivot, "rotation", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _on_died(info: DamageInfo) -> void:
	var dir := _local_dir(info.direction)
	_restart_tween()
	_tween.tween_property(pivot, "rotation", Vector3(dir.z, 0, -dir.x) * (PI * 0.47), 0.45) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(respawn_time)
	_tween.tween_property(pivot, "rotation", Vector3.ZERO, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(health.reset)


func _flash() -> void:
	var t := create_tween()
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.3, 0.2)
	_flash_mat.emission_energy_multiplier = 1.5
	t.tween_property(_flash_mat, "emission_energy_multiplier", 0.0, 0.15)


func _restart_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()


## Hit direction in local space, flattened and normalized.
func _local_dir(world_dir: Vector3) -> Vector3:
	var d := global_basis.inverse() * world_dir
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD
