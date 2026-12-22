## Quick-use bar input and the timed use of consumables (bandages, food, drinks).
class_name ItemUse
extends Node

var _stack: ItemStack
var _time := 0.0

@onready var _player := get_parent() as Player


func _unhandled_input(event: InputEvent) -> void:
	if not _player.has_control():
		return
	for i in _player.inventory.hotbar_size:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			activate_slot(i)


func _physics_process(delta: float) -> void:
	if _stack == null:
		return
	# Attacking interrupts; the item isn't spent.
	if _player.health.is_dead() or (_player.has_control() and Input.is_action_just_pressed("fire")):
		cancel()
		return
	_time += delta
	if _time >= _stack.item.use_time:
		_finish()


func is_active() -> bool:
	return _stack != null


func current_item() -> ItemData:
	return _stack.item if _stack else null


## 0..1 while using something, -1 otherwise.
func progress() -> float:
	return clampf(_time / _stack.item.use_time, 0.0, 1.0) if _stack else -1.0


## Equips a weapon or starts using a consumable, whichever the slot holds.
func activate_slot(index: int) -> void:
	var stack := _player.inventory.slots[index]
	if stack == null:
		return
	if stack.item.is_weapon():
		cancel()
		_player.builder.cancel()
		_player.weapons.equip(index)
	elif stack.item.is_structure():
		_player.builder.start(stack)
	elif stack.item.is_consumable():
		_start(stack)


func cancel() -> void:
	_stack = null


func _start(stack: ItemStack) -> void:
	if _stack == stack:
		return
	if not _would_help(stack.item):
		Events.notice.emit("You don't need that right now", Events.NOTICE_WARN)
		return
	_player.weapons.interrupt()
	_player.builder.cancel()
	_stack = stack
	_time = 0.0
	AudioManager.play_2d(stack.item.use_sound, -4.0, 0.05)


func _finish() -> void:
	var item := _stack.item
	var index := _player.inventory.slots.find(_stack)
	_stack = null
	if index < 0:
		return   # it was dropped or stored meanwhile
	_player.inventory.remove_at(index, 1)
	var good := _player.role.mult(&"nourish")
	_player.health.heal(item.heal * good)
	_player.needs.add_food(item.food * good)
	_player.needs.add_water(item.water * good)
	_player.stats.restore(item.stamina)


func _would_help(item: ItemData) -> bool:
	return (item.heal > 0.0 and _player.health.health < _player.health.max_health) \
			or (item.food > 0.0 and _player.needs.food < 97.0) \
			or (item.water > 0.0 and _player.needs.water < 97.0) \
			or (item.stamina > 0.0 and _player.stats.stamina < _player.stats.max_stamina * 0.9)
