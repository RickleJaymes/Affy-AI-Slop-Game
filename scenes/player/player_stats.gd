## Stamina. Hunger and thirst live in PlayerNeeds, health in the Health component.
class_name PlayerStats
extends Node

signal stamina_changed(current: float, maximum: float)

@export var max_stamina := 300.0
@export var stamina_regen := 54.0        ## per second
@export var regen_delay := 0.5           ## seconds after spending before regen starts
@export var exhausted_recover := 60.0    ## after hitting 0, sprint unlocks again at this value

var stamina := 0.0
## True after stamina hit zero, until it recovers to `exhausted_recover`.
var exhausted := false
## Lowered by PlayerNeeds when thirsty.
var regen_multiplier := 1.0
var _regen_timer := 0.0

@onready var _role := $"../Role" as PlayerRole


func _ready() -> void:
	stamina = max_stamina


func _physics_process(delta: float) -> void:
	if _regen_timer > 0.0:
		_regen_timer -= delta
	elif stamina < max_stamina:
		_set_stamina(stamina + stamina_regen * regen_multiplier * _role.mult(&"stamina_regen") * delta)
	if exhausted and stamina >= exhausted_recover:
		exhausted = false


## Continuous drain (sprinting). Returns false once empty.
func drain(amount: float) -> bool:
	_regen_timer = regen_delay
	_set_stamina(stamina - amount)
	if stamina <= 0.0:
		exhausted = true
		return false
	return true


## One-off cost (jump, melee swing). Only spends if affordable.
func try_spend(amount: float) -> bool:
	if exhausted or stamina < amount:
		return false
	_regen_timer = regen_delay
	_set_stamina(stamina - amount)
	return true


func restore(amount: float) -> void:
	_set_stamina(stamina + amount)


func _set_stamina(value: float) -> void:
	var clamped := clampf(value, 0.0, max_stamina)
	if is_equal_approx(clamped, stamina):
		return
	stamina = clamped
	if get_parent() is Teammate:
		return
	stamina_changed.emit(stamina, max_stamina)
	Events.player_stamina_changed.emit(stamina, max_stamina)
