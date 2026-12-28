## Quick-use bar input and the timed use of consumables (bandages, food, drinks).
class_name ItemUse
extends Node

## So friends see it fly.
signal thrown(item: StringName, from: Vector3, speed: Vector3)

var _stack: ItemStack
var _time := 0.0
var _next_throw := 0
var _served := false             # not from the backpack

@onready var _player := get_parent() as Player


func _unhandled_input(event: InputEvent) -> void:
	if not _player.can_look():
		return
	if event.is_action_pressed("heal"):
		patch_up()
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
	elif stack.item.thrown:
		_throw(index, stack.item)
	elif stack.item.is_structure():
		_player.builder.start(stack)
	elif stack.item.is_consumable():
		_start(stack)


## The slot with the best thing against hunger or thirst: the biggest that is of full use, or else what wastes the least.
## Dirty water only if there is nothing else. -1 if there is nothing.
func best_meal(drink: bool) -> int:
	var slots := _player.inventory.slots
	var missing := maxf(100.0 - (_player.needs.water if drink else _player.needs.food), 1.0)
	var best := -1
	var most := 0.0
	for i in slots.size():
		if slots[i] == null or not slots[i].item.is_consumable():
			continue
		var item := slots[i].item
		var good := item.water if drink else item.food
		if good > missing + 5.0:
			good = missing * missing / good
		if item.infects > 0.0:
			good *= 0.01
		if good > most:
			most = good
			best = i
	return best


func patch_up() -> void:
	if is_active():
		return
	var best := best_medicine()
	if best:
		_start(best)
	else:
		Events.notice.emit("Nothing to patch yourself up with", Events.NOTICE_WARN)


## Whatever medicine fits best: the smallest that is enough, else the strongest there is.
func best_medicine() -> ItemStack:
	var missing := _player.health.max_health - _player.health.health
	var good := _player.role.mult(&"nourish")
	var best: ItemStack = null
	if _player.wounds.bleeding:                 # first things first, and not with the good stuff. A dirty rag only if there is nothing else
		for s in _player.inventory.slots:
			if s and s.item.stops_bleeding and (best == null or [s.item.infects, s.item.heal] < [best.item.infects, best.item.heal]):
				best = s
		if best:
			return best
	if missing < 0.5 and _player.wounds.infection > 0.0 and not _player.wounds.fights():      # nothing left to treat but that
		for s in _player.inventory.slots:
			if s and s.item.cures > 0.0 and (best == null or s.item.cures > best.item.cures):
				best = s
		return best
	for s in _player.inventory.slots:
		if s == null or s.item.category != ItemData.Category.MEDICAL or s.item.heal <= 0.0:
			continue
		if best == null:
			best = s
		elif best.item.heal * good < missing:
			best = s if s.item.heal > best.item.heal else best
		elif s.item.heal * good >= missing and s.item.heal < best.item.heal:
			best = s
	return best


func _throw(index: int, item: ItemData) -> void:
	if _next_throw > Engine.get_physics_frames():
		return
	_next_throw = Engine.get_physics_frames() + Engine.physics_ticks_per_second * 7 / 10
	cancel()
	_player.weapons.interrupt()
	_player.builder.cancel()
	_player.inventory.remove_at(index, 1)
	var aim := _player.camera_rig.get_aim_ray()
	var from := _player.get_shoulder_position() + (aim.direction as Vector3) * 0.5
	var speed := (aim.direction as Vector3) * 15.0 + Vector3.UP * 3.2 + _player.velocity * 0.5
	toss(item, from, speed)


## Lets it fly, wherever it came from.
func toss(item: ItemData, from: Vector3, speed: Vector3) -> void:
	ThrownBomb.throw(_player.get_parent(), item, from, speed)
	thrown.emit(item.id, from, speed)
	_player.model.kick(1.2)
	AudioManager.play_2d(preload("res://assets/audio/generated/melee_swing.wav"), -6.0, 0.1)


func cancel() -> void:
	_stack = null


## Something handed over a counter, used on the spot.
func serve(item: ItemData) -> void:
	_player.weapons.interrupt()
	_player.builder.cancel()
	_stack = ItemStack.create(item)
	_served = true
	_time = 0.0
	AudioManager.play_2d(item.use_sound, -4.0, 0.05)


func _start(stack: ItemStack) -> void:
	if _stack == stack:
		return
	if not _would_help(stack.item):
		Events.notice.emit("You don't need that right now", Events.NOTICE_WARN)
		return
	_player.weapons.interrupt()
	_player.builder.cancel()
	_stack = stack
	_served = false
	_time = 0.0
	AudioManager.play_2d(stack.item.use_sound, -4.0, 0.05)


func _finish() -> void:
	var item := _stack.item
	var index := _player.inventory.slots.find(_stack)
	_stack = null
	if not _served:
		if index < 0:
			return   # it was dropped or stored meanwhile
		_player.inventory.remove_at(index, 1)
	var good := _player.role.mult(&"nourish")
	_player.health.heal(item.heal * good)
	_player.needs.add_food(item.food * good)
	_player.needs.add_water(item.water * good)
	_player.stats.restore(item.stamina)
	if item.stops_bleeding:
		_player.wounds.bandage()
	if item.cures > 0.0:
		_player.wounds.treat(item.cures * good)
	if item.infects > 0.0 and randf() < item.infects:
		_player.wounds.infect(4.0)
		Events.notice.emit("That wasn't clean", Events.NOTICE_WARN)


func _would_help(item: ItemData) -> bool:
	return (item.heal > 0.0 and _player.health.health < _player.health.max_health) \
			or (item.food > 0.0 and _player.needs.food < 97.0) \
			or (item.water > 0.0 and _player.needs.water < 97.0) \
			or (item.stops_bleeding and _player.wounds.bleeding) or (item.cures > 0.0 and _player.wounds.infection > 0.0) \
			or (item.stamina > 0.0 and _player.stats.stamina < _player.stats.max_stamina * 0.9)
