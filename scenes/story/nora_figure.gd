## Nora, sitting against the wheel of a coach, and later under a sheet.
class_name NoraFigure
extends Node3D

var _body: ZombieModel


func _ready() -> void:
	var health := HealthComponent.new()
	add_child(health)
	_body = ZombieModel.new()
	add_child(_body)
	_body.build(health)
	_body.setup(StoryLine.NORA)
	_body.set_hitboxes_active(false)
	_body.pose_sitting()


func lie_down() -> void:
	_body.queue_free()
	var sheet := MeshInstance3D.new()
	sheet.mesh = preload("res://assets/models/covered_body.res")
	sheet.material_override = preload("res://assets/materials/prop.tres")
	add_child(sheet)
